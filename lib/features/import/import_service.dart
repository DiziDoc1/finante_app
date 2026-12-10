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
            await db.saveTransaction(
                existing.toCompanion(false).copyWith(deleted: const Value(false)));
            added++;
          } else {
            skipped++;
          }
          continue;
        }

        var categoryId = cat.categorize(
            description: t.description, merchant: t.merchant, amount: t.amount);
        // Depunere de numerar la bancomat = bani proprii, nu venit.
        if (categoryId == Cat.cash && t.amount > 0) categoryId = Cat.transfer;
        var locked = false;
        String? note;

        // Plățile cu cardul pot exista deja din notificări: le înlocuim cu
        // linia din extras (mai exactă), păstrând categoria aleasă manual.
        if (t.section == 'card') {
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
          source: 'statement',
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

  /// Procesează o notificare primită pe telefon. Întoarce tranzacția creată
  /// sau null dacă notificarea a fost ignorată.
  Future<String?> ingestNotification({
    required String packageName,
    required String title,
    required String text,
    required DateTime postedAt,
  }) async {
    // Codurile de unică folosință nu se salvează nicăieri.
    if (isSecretCode('$title\n$text')) return null;
    final posted = postedAt.millisecondsSinceEpoch;
    if (await db.notificationSeen(packageName, posted, text)) return null;

    final parsed = NotificationParser().parse(
        packageName: packageName, title: title, text: text, postedAt: postedAt);
    if (parsed == null) {
      // Textul unei notificări care nu e plată se păstrează doar în modul
      // diagnostic (ca să vezi ce trimite banca); altfel doar amprenta.
      final untilMs = int.tryParse(await db.getValue('notif_capture_all_until') ?? '');
      final diagnostic = untilMs != null && DateTime.now().millisecondsSinceEpoch < untilMs;
      await db.logNotification(RawNotificationsCompanion.insert(
          packageName: packageName,
          title: diagnostic ? title : '',
          body: diagnostic ? text : redactedNotificationBody(text),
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
    // Transferurile maib au deja un nume curat; plățile se normalizează
    // („LINELLA 118” → „Linella”).
    final merchant = parsed.description == parsed.merchant
        ? normalizeMerchant(parsed.merchant)
        : parsed.merchant;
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
      description: parsed.description,
      merchant: merchant,
      cardLast4: Value(parsed.cardLast4),
      categoryId: Value(cat.categorize(
          description: parsed.description,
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
