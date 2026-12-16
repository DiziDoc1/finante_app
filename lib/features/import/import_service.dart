import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../../core/db/database.dart';
import '../../core/text_utils.dart';
import '../../l10n/l10n.dart';
import '../categories/defaults.dart';
import 'maib_statement_parser.dart';
import 'notification_parser.dart';
import 'own_transfers.dart';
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

  /// Dubluri scoase de analiza de după import (vezi [AppDatabase.reconcile]).
  final int duplicatesRemoved;

  /// Rânduri recunoscute ca transfer între cardurile proprii.
  final int ownTransfers;
  final List<String> warnings;
  final DateTime? periodStart;
  final DateTime? periodEnd;

  const ImportResult({
    required this.added,
    required this.skippedDuplicates,
    required this.mergedWithNotifications,
    this.duplicatesRemoved = 0,
    this.ownTransfers = 0,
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
    DateTime? first, last;

    await db.transaction(() async {
      // Cardurile și contul din extras sunt ale utilizatorului.
      await db.learnOwnAccounts({
        if (st.accountNumber != null) accountEnd(st.accountNumber!),
        for (final t in st.transactions)
          ...ownEndsFromStatementRow(
              description: t.description, section: t.section, cardLast4: t.cardLast4),
      });
      final own = await db.ownEndpoints();

      for (final t in st.transactions) {
        if (first == null || t.date.isBefore(first!)) first = t.date;
        if (last == null || t.date.isAfter(last!)) last = t.date;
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

        // Plățile și transferurile pot exista deja din notificări: le
        // înlocuim cu linia din extras (mai exactă), păstrând categoria
        // aleasă manual. Comisioanele nu au notificare proprie.
        if (!matchForm(t.description).startsWith('COMISION')) {
          final match = await db.findNotificationMatch(t.date, t.amount, t.originalAmount,
              originalCurrency: t.originalCurrency, cardLast4: t.cardLast4, own: own);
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

    // Analiza de după import: dubluri rămase și transferuri între cardurile
    // proprii, în perioada extrasului.
    final fixed = await db.reconcile(
        from: st.periodStart ?? first, to: st.periodEnd ?? last);

    return ImportResult(
      added: added,
      skippedDuplicates: skipped,
      mergedWithNotifications: merged,
      duplicatesRemoved: fixed.duplicates,
      ownTransfers: fixed.ownTransfers,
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

    // Pentru valută străină nu știm suma exactă în lei până la extras:
    // folosim un curs aproximativ, corectat la importul extrasului.
    final isLocal = parsed.currency == 'MDL';
    final rate = approxRatesToMdl[parsed.currency] ?? 1.0;
    final amountMdl = round2(parsed.amount * rate);
    // Aplicația maib anunță doar cardurile maib ale utilizatorului: cardul ei
    // e al lui (nu revine unul scos de el din listă).
    if (packageName.startsWith('md.maib') && parsed.cardLast4 != null) {
      await db.learnOwnAccounts({cardEnd(parsed.cardLast4!)});
    }
    final own = await db.ownEndpoints();

    // Plățile cu alte carduri (de ex. Revolut adăugat în Google Wallet) nu se
    // socotesc. Aplicația maib anunță doar cardurile maib, deci ale tale.
    if (!packageName.startsWith('md.maib') && AppDatabase.isForeignCard(parsed.cardLast4, own)) {
      await db.noteForeignCard(parsed.cardLast4!);
      await db.logNotification(RawNotificationsCompanion.insert(
          packageName: packageName,
          title: '',
          body: redactedNotificationBody(text),
          postedAt: posted,
          status: 'ignored'));
      return null;
    }

    // Aceeași plată poate genera notificări și de la Google Wallet și de la
    // maib: dacă există deja una cu aceeași sumă, același semn și același
    // card în ultimele 10 minute, o ignorăm pe a doua. Dacă extrasul cu
    // această operațiune e deja importat, notificarea nu mai adaugă nimic.
    final dup = await db.findNotificationMatch(postedAt, amountMdl, parsed.amount,
        originalCurrency: parsed.currency, cardLast4: parsed.cardLast4, own: own);
    final inStatement = await db.findStatementMatch(postedAt, amountMdl,
        originalAmount: parsed.amount,
        originalCurrency: parsed.currency,
        cardLast4: parsed.cardLast4,
        own: own);
    final same = (dup != null && dup.date.difference(postedAt).inMinutes.abs() <= 10)
        ? dup
        : inStatement;
    if (same != null) {
      await db.logNotification(RawNotificationsCompanion.insert(
          packageName: packageName,
          title: title,
          body: text,
          postedAt: posted,
          transactionId: Value(same.id),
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
    await db.saveTransaction(TransactionsCompanion.insert(
      id: id,
      date: postedAt,
      amount: amountMdl,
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
    // Un transfer către/de pe un card propriu nu e venit sau cheltuială.
    await db.reconcileOwnTransfers(from: postedAt, to: postedAt);
    return id;
  }
}
