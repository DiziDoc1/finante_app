import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../../core/db/database.dart';
import '../../core/text_utils.dart';
import '../../l10n/l10n.dart';
import '../categories/defaults.dart';
import 'maib_statement_parser.dart';
import 'notification_parser.dart';
import 'pdf_words.dart';

/// Cursuri aproximative, folosite doar până vine extrasul cu suma exactă.
const approxRatesToMdl = <String, double>{
  'MDL': 1.0,
  'EUR': 19.6,
  'USD': 17.6,
  'RON': 3.9,
  'GBP': 22.8,
  'UAH': 0.42,
};

class ImportResult {
  final int added;
  final int skippedDuplicates;
  final int mergedWithNotifications;
  final List<String> warnings;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  const ImportResult({
    required this.added,
    required this.skippedDuplicates,
    required this.mergedWithNotifications,
    required this.warnings,
    this.periodStart,
    this.periodEnd,
  });
}

/// Importă extrase și notificări în baza de date, cu categorizare și
/// eliminarea dublurilor.
class ImportService {
  final AppDatabase db;
  ImportService(this.db);

  /// Importă un extras maib în format PDF.
  Future<ImportResult> importMaibPdf(Uint8List bytes) async {
    final words = extractPdfWords(bytes);
    final st = MaibStatementParser().parse(words);
    return importStatement(st);
  }

  Future<ImportResult> importStatement(ParsedStatement st) async {
    final cat = await db.categorizer();
    var added = 0, skipped = 0, merged = 0;

    await db.transaction(() async {
      for (final t in st.transactions) {
        final hash = t.hash;
        final existing = await db.txnByHash(hash);
        if (existing != null) {
          if (existing.deleted) {
            // Re-importul extrasului readuce rândurile șterse.
            await db.saveTransaction(existing.toCompanion(false).copyWith(
                deleted: const Value(false), amount: Value(t.amount)));
            added++;
          } else {
            // Versiunile vechi scădeau comisionul de două ori: re-importul
            // aceluiași extras corectează suma.
            if (existing.source == 'statement' && (existing.amount - t.amount).abs() > 0.004) {
              await db.saveTransaction(existing.toCompanion(false).copyWith(amount: Value(t.amount)));
            }
            // Dublura lăsată de versiunile vechi (descriere tăiată la schimbarea
            // paginii, în alt extras) dispare.
            final twin = await _sameRowOtherText(t, excludeId: existing.id);
            if (twin != null) await db.deleteTransaction(twin);
            skipped++;
          }
          continue;
        }

        // Același rând, importat înainte cu descrierea tăiată (sfârșitul ei era
        // pe pagina următoare): îl completăm, nu-l dublăm.
        final twin = await _sameRowOtherText(t);
        if (twin != null) {
          await db.saveTransaction(twin.toCompanion(false).copyWith(
              description: Value(t.description),
              externalHash: Value(hash),
              amount: Value(t.amount)));
          skipped++;
          continue;
        }

        final isFee = t.merchant == 'Comision bancar';
        // Plată „în procesare”: dacă o avem deja (din notificare sau dintr-un
        // extras anterior), n-o mai adăugăm.
        if (t.pending &&
            await db.findNotificationMatch(t.date, t.amount, t.originalAmount) != null) {
          skipped++;
          continue;
        }

        var categoryId = cat.categorize(
            description: t.description, merchant: t.merchant, amount: t.amount);
        // Depunere de numerar la bancomat = bani proprii, nu venit.
        if (categoryId == Cat.cash && t.amount > 0) categoryId = Cat.transfer;
        var locked = false;
        String? note;

        // Plățile cu cardul pot exista deja din notificări sau ca „în
        // procesare” dintr-un extras anterior: le înlocuim cu linia din extras
        // (mai exactă), păstrând categoria aleasă manual.
        if (t.section == 'card' && !t.pending && !isFee) {
          final match =
              await db.findNotificationMatch(t.date, t.amount, t.originalAmount);
          if (match != null) {
            merged++;
            if (match.categoryLocked && match.categoryId != null) {
              categoryId = match.categoryId!;
              locked = true;
            }
            note = match.note;
            await db.deleteTransaction(match);
          }
        }

        await db.saveTransaction(TransactionsCompanion.insert(
          id: newId(),
          date: t.date,
          amount: t.amount,
          currency: Value(st.accountCurrency),
          originalAmount: Value(t.originalAmount),
          originalCurrency: Value(t.originalCurrency),
          description: t.description,
          merchant: t.merchant,
          cardLast4: Value(t.cardLast4),
          categoryId: Value(categoryId),
          categoryLocked: Value(locked),
          source: t.pending ? 'pending' : 'statement',
          externalHash: Value(hash),
          balanceAfter: Value(t.balanceAfter),
          note: Value(note),
          updatedAt: 0, // completat de saveTransaction
        ));
        added++;
      }
    });

    return ImportResult(
      added: added,
      skippedDuplicates: skipped,
      mergedWithNotifications: merged,
      warnings: st.warnings,
      periodStart: st.periodStart,
      periodEnd: st.periodEnd,
    );
  }

  /// Un rând din extras salvat deja, cu aceeași dată, sume și sold, dar cu o
  /// descriere care e doar începutul celei noi (sau invers).
  Future<Txn?> _sameRowOtherText(StatementTxn t, {String? excludeId}) async {
    final rows = await (db.select(db.transactions)
          ..where((x) =>
              x.date.equals(t.date) & x.source.equals('statement') & x.deleted.equals(false)))
        .get();
    final mine = matchForm(t.description);
    for (final r in rows) {
      if (r.id == excludeId) continue;
      final amountOk = (r.amount - t.amount).abs() < 0.005 ||
          (t.hashAmount != null && (r.amount - t.hashAmount!).abs() < 0.005);
      final balanceOk = r.balanceAfter == null
          ? t.balanceAfter == null
          : t.balanceAfter != null && (r.balanceAfter! - t.balanceAfter!).abs() < 0.005;
      final originalOk = r.originalCurrency == t.originalCurrency &&
          (r.originalAmount == null || (r.originalAmount! - t.originalAmount).abs() < 0.005);
      if (!amountOk || !balanceOk || !originalOk) continue;
      final theirs = matchForm(r.description);
      // Aceeași descriere și alt hash = alt rând (diferă data procesării).
      if (theirs == mine) continue;
      if (theirs.startsWith(mine) || mine.startsWith(theirs)) return r;
    }
    return null;
  }

  /// Procesează o notificare primită pe telefon. Întoarce tranzacția creată
  /// sau null dacă notificarea a fost ignorată.
  Future<String?> ingestNotification({
    required String packageName,
    required String title,
    required String text,
    required DateTime postedAt,
  }) async {
    final posted = postedAt.millisecondsSinceEpoch;
    if (await db.notificationSeen(packageName, posted, text)) return null;

    final parsed = NotificationParser().parse(
        packageName: packageName, title: title, text: text, postedAt: postedAt);
    if (parsed == null) {
      await db.logNotification(RawNotificationsCompanion.insert(
          packageName: packageName,
          title: title,
          body: text,
          postedAt: posted,
          status: 'ignored'));
      return null;
    }

    final hash = sha1
        .convert(utf8.encode('notif|$packageName|$posted|$title|$text'))
        .toString();

    // Aceeași plată poate genera notificări și de la Google Wallet și de la
    // maib: dacă există deja una cu aceeași sumă în ultimele 10 minute, o
    // ignorăm pe a doua.
    final dup = await db.findNotificationMatch(postedAt, parsed.amount, parsed.amount);
    if (dup != null && dup.date.difference(postedAt).inMinutes.abs() <= 10) {
      await db.logNotification(RawNotificationsCompanion.insert(
          packageName: packageName,
          title: title,
          body: text,
          postedAt: posted,
          transactionId: Value(dup.id),
          status: 'duplicate'));
      return null;
    }

    final cat = await db.categorizer();
    final merchant = normalizeMerchant(parsed.merchant);
    final id = newId();
    // Pentru valută străină nu știm suma exactă în lei până la extras:
    // folosim un curs aproximativ, corectat la importul extrasului.
    final isLocal = parsed.currency == 'MDL';
    final rate = approxRatesToMdl[parsed.currency] ?? 1.0;
    await db.saveTransaction(TransactionsCompanion.insert(
      id: id,
      date: postedAt,
      amount: round2(parsed.amount * rate),
      currency: const Value('MDL'),
      originalAmount: Value(parsed.amount),
      originalCurrency: Value(parsed.currency),
      description: parsed.merchant,
      merchant: merchant,
      cardLast4: Value(parsed.cardLast4),
      categoryId: Value(cat.categorize(
          description: parsed.merchant,
          merchant: merchant,
          amount: parsed.amount)),
      source: 'notification',
      externalHash: Value(hash),
      note: Value(isLocal
          ? null
          : tr.fxNoteApprox(parsed.currency)),
      updatedAt: 0,
    ));
    await db.logNotification(RawNotificationsCompanion.insert(
        packageName: packageName,
        title: title,
        body: text,
        postedAt: posted,
        transactionId: Value(id),
        status: 'parsed'));
    return id;
  }
}
