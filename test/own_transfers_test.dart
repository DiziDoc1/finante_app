import 'dart:typed_data';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/features/categories/defaults.dart';
import 'package:finante_app/features/import/import_service.dart';
import 'package:finante_app/features/import/own_transfers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_maib_pdf.dart';

AppDatabase memDb() => AppDatabase(NativeDatabase.memory(), isServer: true);

const wallet = 'com.google.android.apps.walletnfcrel';
const maib = 'md.maib.maibank';

Future<List<Txn>> live(AppDatabase db) =>
    db.transactionsBetween(DateTime(2026, 10), DateTime(2027));

/// Extras sintetic al unui card: rândurile de cont date și o plată cu cardul
/// (ca banca să-l arate ca al utilizatorului).
Uint8List cardStatement(String last4, List<FakeRow> accountRows) =>
    buildFakeMaibStatement(
      card: '539702******$last4',
      accountRows: accountRows,
      cardRows: [
        FakeRow('2026-11-20', '2026-11-21', ['LINELLA $last4'], '-10.00', 'MDL',
            out: '10.00', balance: '100.00'),
      ],
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('capetele unui transfer', () {
    test('din descrierile din extras și din notificări', () {
      expect(transferEnds('A2A de iesire pe cardul 435696***6954', -500, '6954').toString(),
          'null → card:6954');
      expect(transferEnds('P2P de intrare pe cardul 435696***6954', 500, '6954').toString(),
          'null → card:6954');
      expect(transferEnds('P2P de iesire de pe cardul 539702***6895', -1000, '6895').toString(),
          'card:6895 → null');
      expect(
          transferEnds('A2A de iesire de pe cardul 435696***6954 pe cont 22526802918', -5674, '6954')
              .toString(),
          'card:6954 → acct:22526802918');
      expect(
          transferEnds('A2A de intrare de pe cont 22526802905 pe card 539702***6895', 300, '6895')
              .toString(),
          'acct:22526802905 → card:6895');
      expect(transferEnds('P2P de iesire de pe cardul ***1111 catre cardul ***2222', -50, '1111')
              .toString(),
          'card:1111 → card:2222');
      expect(transferEnds('MAIB P2P', -300, '6954').toString(), 'card:6954 → null');
    });
  });

  group('perechi ieșire / intrare', () {
    OwnTransferRow row(String id, String day, double amount, String desc, String? card,
            String cat, {bool locked = false}) =>
        OwnTransferRow(
            id: id,
            date: DateTime.parse(day),
            amount: amount,
            description: desc,
            cardLast4: card,
            categoryId: cat,
            locked: locked);
    final own = {cardEnd('1111'), cardEnd('2222')};

    test('de pe un card propriu pe altul, a doua zi: ambele sunt transferuri', () {
      final ids = findOwnTransfers([
        row('o', '2026-11-03', -500, 'P2P de iesire de pe cardul 539702***1111', '1111', Cat.sent),
        row('i', '2026-11-04', 500, 'P2P de intrare pe cardul 539702***2222', '2222', Cat.received),
      ], own);
      expect(ids, {'o', 'i'});
    });

    test('mutare din cont pe card + intrarea pe același card', () {
      final ids = findOwnTransfers([
        row('o', '2026-11-28', -500, 'A2A de iesire pe cardul 435696***1111', '1111', Cat.transfer),
        row('i', '2026-11-28', 500, 'P2P de intrare pe cardul 435696***1111', '1111', Cat.received),
      ], own);
      expect(ids, {'i'});
    });

    test('un transfer returnat pe același card nu e atins', () {
      final ids = findOwnTransfers([
        row('o', '2026-11-08', -300, 'MAIB P2P', '1111', Cat.sent),
        row('i', '2026-11-08', 300, 'MAIB P2P', '1111', Cat.sent),
      ], own);
      expect(ids, isEmpty);
    });

    test('sume diferite, zile prea departe, card străin sau categorie manuală: nimic', () {
      expect(
          findOwnTransfers([
            row('o', '2026-11-03', -500, 'P2P de iesire de pe cardul ***1111', '1111', Cat.sent),
            row('i', '2026-11-04', 499, 'P2P de intrare pe cardul ***2222', '2222', Cat.received),
          ], own),
          isEmpty);
      expect(
          findOwnTransfers([
            row('o', '2026-11-03', -500, 'P2P de iesire de pe cardul ***1111', '1111', Cat.sent),
            row('i', '2026-11-08', 500, 'P2P de intrare pe cardul ***2222', '2222', Cat.received),
          ], own),
          isEmpty);
      expect(
          findOwnTransfers([
            row('o', '2026-11-03', -500, 'P2P de iesire de pe cardul ***1111', '1111', Cat.sent),
            row('i', '2026-11-03', 500, 'P2P de intrare pe cardul ***7777', '7777', Cat.received),
          ], own),
          isEmpty);
      expect(
          findOwnTransfers([
            row('o', '2026-11-03', -500, 'P2P de iesire de pe cardul ***1111', '1111', Cat.sent,
                locked: true),
            row('i', '2026-11-03', 500, 'P2P de intrare pe cardul ***2222', '2222', Cat.received,
                locked: true),
          ], own),
          isEmpty);
    });
  });

  group('în baza de date', () {
    test('extrasele a două carduri proprii: transferul dintre ele nu e venit', () async {
      final db = memDb();
      final svc = ImportService(db);
      await svc.importMaibPdf(cardStatement('1111', const [
        FakeRow('2026-11-03', '2026-11-03', ['P2P de iesire de pe cardul', '539702***1111'],
            '-500.00', 'MDL',
            out: '500.00', balance: '600.00'),
      ]));
      final r = await svc.importMaibPdf(cardStatement('2222', const [
        FakeRow('2026-11-04', '2026-11-04', ['P2P de intrare pe cardul', '539702***2222'],
            '500.00', 'MDL',
            inn: '500.00', balance: '610.00'),
      ]));
      expect(await db.ownEndpoints(), containsAll([cardEnd('1111'), cardEnd('2222')]));
      final rows = (await live(db)).where((t) => t.amount.abs() == 500);
      expect(rows.length, 2);
      expect(rows.every((t) => t.categoryId == Cat.transfer), isTrue);
      expect(r.ownTransfers, 2);
      await db.close();
    });

    test('notificarea maib „către cardul” unui card propriu = transfer, altfel trimis', () async {
      final db = memDb();
      final svc = ImportService(db);
      await db.setOwnAccount(cardEnd('1111'), own: true);
      await db.setOwnAccount(cardEnd('2222'), own: true);
      await svc.ingestNotification(
          packageName: maib,
          title: 'maib',
          text: 'Transferul în sumă de 500 MDL de pe cardul ***1111 către cardul ***2222 '
              'a fost procesat cu succes.',
          postedAt: DateTime(2026, 11, 3, 10));
      await svc.ingestNotification(
          packageName: maib,
          title: 'maib',
          text: 'Transferul în sumă de 200 MDL de pe cardul ***1111 către cardul ***9876 '
              'a fost procesat cu succes.',
          postedAt: DateTime(2026, 11, 3, 11));
      final rows = await live(db);
      expect(rows.firstWhere((t) => t.amount == -500).categoryId, Cat.transfer);
      expect(rows.firstWhere((t) => t.amount == -200).categoryId, Cat.sent);
      await db.close();
    });

    test('notificarea venită după extras nu mai adaugă un rând', () async {
      final db = memDb();
      final svc = ImportService(db);
      await svc.importMaibPdf(sampleStatement());
      final before = (await live(db)).length;
      final id = await svc.ingestNotification(
          packageName: wallet,
          title: 'Linella',
          text: '82,00 L cu Mastercard •••• 1234',
          postedAt: DateTime(2026, 11, 4, 18, 20));
      expect(id, isNull);
      expect((await live(db)).length, before);
      // Aceeași sumă a doua zi e o plată nouă.
      final next = await svc.ingestNotification(
          packageName: wallet,
          title: 'Linella',
          text: '82,00 L cu Mastercard •••• 1234',
          postedAt: DateTime(2026, 11, 5, 9));
      expect(next, isNotNull);
      await db.close();
    });

    test('transferul din notificarea maib se unește cu rândul de cont din extras', () async {
      final db = memDb();
      final svc = ImportService(db);
      await svc.ingestNotification(
          packageName: maib,
          title: 'maib',
          text: 'Transferul în sumă de 1500 MDL pe cardul ***1234 a fost primit cu succes.',
          postedAt: DateTime(2026, 11, 6, 10));
      final r = await svc.importMaibPdf(salaryStatement());
      expect(r.mergedWithNotifications, 1);
      final rows = (await live(db)).where((t) => t.amount == 1500).toList();
      expect(rows.length, 1);
      expect(rows.single.source, 'statement');
      await db.close();
    });

    test('Wallet + maib: același card → un rând, carduri proprii diferite → două', () async {
      final db = memDb();
      final svc = ImportService(db);
      await db.setOwnAccount(cardEnd('1111'), own: true);
      await db.setOwnAccount(cardEnd('2222'), own: true);
      final t0 = DateTime(2026, 11, 4, 12);
      await svc.ingestNotification(
          packageName: wallet, title: 'Linella', text: '82,00 L cu Mastercard •••• 1111', postedAt: t0);
      await svc.ingestNotification(
          packageName: maib,
          title: 'maib',
          text: 'Achitare cu succes în sumă de 82 MDL la LINELLA 118 cu cardul ***1111.',
          postedAt: t0.add(const Duration(minutes: 1)));
      expect((await live(db)).length, 1);
      await svc.ingestNotification(
          packageName: maib,
          title: 'maib',
          text: 'Achitare cu succes în sumă de 82 MDL la LINELLA 118 cu cardul ***2222.',
          postedAt: t0.add(const Duration(minutes: 2)));
      expect((await live(db)).length, 2);
      // O returnare de aceeași sumă nu e o dublură a plății.
      await svc.ingestNotification(
          packageName: maib,
          title: 'maib',
          text: 'Transferul în sumă de 82 MDL pe cardul ***1111 a fost primit cu succes.',
          postedAt: t0.add(const Duration(minutes: 3)));
      expect((await live(db)).length, 3);
      await db.close();
    });

    test('plățile cu alte carduri (Revolut în Wallet) nu se socotesc', () async {
      final db = memDb();
      final svc = ImportService(db);
      final t0 = DateTime(2026, 12, 1, 12);
      // Fără carduri proprii cunoscute, totul se socotește (ca înainte).
      final before = await svc.ingestNotification(
          packageName: wallet, title: 'Bolt', text: '45,00 L cu Visa •••• 4821', postedAt: t0);
      expect(before, isNotNull);

      await db.setOwnAccount(cardEnd('1111'), own: true);
      // Rândul vechi e scos de analiză și ținut minte, ca să poată reveni.
      final r = await db.reconcile();
      expect(r.foreignRemoved, 1);
      expect(await live(db), isEmpty);

      final again = await svc.ingestNotification(
          packageName: wallet,
          title: 'Glovo',
          text: '120,00 L cu Visa •••• 4821',
          postedAt: t0.add(const Duration(hours: 1)));
      expect(again, isNull);
      expect((await db.foreignCards()).keys, ['4821']);

      // Cardul propriu și aplicația maib se socotesc.
      expect(
          await svc.ingestNotification(
              packageName: wallet,
              title: 'Linella',
              text: '82,00 L cu Mastercard •••• 1111',
              postedAt: t0.add(const Duration(hours: 2))),
          isNotNull);
      expect(
          await svc.ingestNotification(
              packageName: maib,
              title: 'maib',
              text: 'Achitare cu succes în sumă de 30 MDL la KAUFLAND cu cardul ***7777.',
              postedAt: t0.add(const Duration(hours: 3))),
          isNotNull);
      expect((await live(db)).length, 2);
      expect(await db.ownEndpoints(), contains(cardEnd('7777')));
      expect((await db.reconcile()).foreignRemoved, 0);
      expect((await live(db)).length, 2);

      // „E al meu”: cardul intră în listă, iar plata scoasă revine.
      await db.acceptForeignCard('4821');
      expect(await db.ownEndpoints(), contains(cardEnd('4821')));
      expect((await live(db)).where((t) => t.amount == -45).length, 1);
      expect(await db.foreignCards(), isEmpty);
      await db.close();
    });

    test('același rând de extras de două ori (telefon + PC): rămâne unul', () async {
      final db = memDb();
      Future<void> add(String id) => db.saveTransaction(TransactionsCompanion.insert(
            id: id,
            date: DateTime(2026, 11, 4),
            amount: -82,
            description: 'LINELLA 118',
            merchant: 'Linella',
            source: 'statement',
            externalHash: const Value('h1'),
            updatedAt: 0,
          ));
      await add('b');
      await add('a');
      final r = await db.reconcile();
      expect(r.duplicates, 1);
      expect((await live(db)).map((t) => t.id), ['a']);
      await db.close();
    });

    test('la actualizare: cardurile din extrasele vechi și transferurile reparate', () async {
      final db = memDb();
      Future<void> add(String id, String desc, double amount, String card, String cat) =>
          db.saveTransaction(TransactionsCompanion.insert(
            id: id,
            date: DateTime(2026, 11, 28),
            amount: amount,
            description: desc,
            merchant: desc,
            cardLast4: Value(card),
            categoryId: Value(cat),
            source: 'statement',
            updatedAt: 0,
          ));
      await add('p', 'MAIB APP ORANGE', -362, '1111', Cat.bills);
      await add('o', 'A2A de iesire pe cardul 435696***1111', -500, '1111', Cat.transfer);
      await add('i', 'P2P de intrare pe cardul 435696***1111', 500, '1111', Cat.received);
      await db.seedOwnAccountsFromStatements();
      expect(await db.ownEndpoints(), {cardEnd('1111')});
      final r = await db.reconcile();
      expect(r.ownTransfers, 1);
      expect((await live(db)).firstWhere((t) => t.id == 'i').categoryId, Cat.transfer);
      // Regulile re-aplicate nu strică transferul recunoscut.
      await db.recategorizeAll();
      expect((await live(db)).firstWhere((t) => t.id == 'i').categoryId, Cat.transfer);
      await db.close();
    });
  });
}
