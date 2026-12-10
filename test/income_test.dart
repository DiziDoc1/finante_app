import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/features/categories/categorizer.dart';
import 'package:finante_app/features/categories/defaults.dart';
import 'package:finante_app/features/import/maib_statement_parser.dart';
import 'package:finante_app/features/import/pdf_words.dart';
import 'package:finante_app/features/stats/stats_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_maib_pdf.dart';
import 'insights_test.dart' show cats, tx;

void main() {
  final c = Categorizer.defaults();
  String cat(String description, double amount, {String? merchant}) => c.categorize(
      description: description, merchant: merchant ?? description, amount: amount);

  group('reguli pentru venituri și transferuri', () {
    test('salariul are categoria proprie', () {
      expect(cat('Transfer Plata pentru Salariu pentru luna 10', 12000, merchant: 'Salariu'),
          Cat.salary);
      expect(cat('Transfer Plata pentru salariu', 12000), Cat.salary);
    });

    test('banii primiți de la alte persoane sunt venit', () {
      expect(cat('P2P de intrare pe cardul 539702***1234', 1500), Cat.received);
      expect(cat('Transfer MIA de intrare pe contul 22500000002', 700), Cat.received);
    });

    test('mutările între conturile proprii nu sunt nici venit, nici cheltuială', () {
      expect(cat('A2A de iesire de pe cardul 539702***1234 pe cont 22500000001', -4000),
          Cat.transfer);
      expect(cat('A2A de intrare pe cardul 539702***1234', 4000), Cat.transfer);
    });

    test('banii trimiși altora au categoria lor', () {
      expect(cat('P2P de iesire de pe cardul 539702***1234', -1000), Cat.sent);
      expect(cat('MAIB P2P', -300), Cat.sent);
    });

    test('comisionul unui transfer rămâne comision', () {
      expect(cat('Comision MAIB P2P', -30, merchant: 'Comision bancar'), Cat.credit);
    });
  });

  group('extrasul cardului salarial', () {
    final st = MaibStatementParser().parse(extractPdfWords(salaryStatement()));
    String catOf(StatementTxn t) =>
        c.categorize(description: t.description, merchant: t.merchant, amount: t.amount);

    test('nume clare pentru salariu și transferuri', () {
      final names = st.transactions.map((t) => t.merchant).toList();
      expect(names, containsAll(<String>[
        'Salariu',
        'Transfer între conturile tale',
        'Transfer primit',
        'Transfer primit (MIA)',
        'Transfer trimis',
      ]));
    });

    test('suma în lei care include comisionul nu se dublează', () {
      final p2p = st.transactions.where((t) => t.description == 'MAIB P2P').toList();
      expect(p2p.map((t) => t.amount), [-300.00, 300.00]);
      final fees = st.transactions.where((t) => t.merchant == 'Comision bancar').toList();
      expect(fees.map((t) => t.amount), [-30.00, 30.00]);
      // Totalul ieșirilor e cel din coloana „ieșiri” a extrasului.
      final out = st.transactions.where((t) => t.amount < 0).fold<double>(0, (a, t) => a - t.amount);
      expect(out, closeTo(4000 + 1000 + 330 + 200, 0.001));
    });

    test('rândurile identice din același extras nu sunt dubluri', () {
      final twin = buildFakeMaibStatement(accountRows: const [
        FakeRow('2026-11-05', '2026-11-05', ['A2A de iesire pe cont 22500000001'], '-200.00', 'MDL',
            out: '200.00', balance: '1 000.00'),
        FakeRow('2026-11-05', '2026-11-05', ['P2P de intrare pe cardul', '539702***1234'], '200.00', 'MDL',
            inn: '200.00', balance: '1 200.00'),
        FakeRow('2026-11-05', '2026-11-05', ['A2A de iesire pe cont 22500000001'], '-200.00', 'MDL',
            out: '200.00', balance: '1 000.00'),
      ], cardRows: const []);
      final rows = MaibStatementParser().parse(extractPdfWords(twin)).transactions;
      expect(rows, hasLength(3));
      expect(rows.map((t) => t.hash).toSet(), hasLength(3));
      // Același extras citit din nou dă aceleași amprente (reimport fără dubluri).
      final again = MaibStatementParser().parse(extractPdfWords(twin)).transactions;
      expect(again.map((t) => t.hash).toList(), rows.map((t) => t.hash).toList());
    });

    test('categorii', () {
      final byCat = <String, double>{};
      for (final t in st.transactions) {
        byCat.update(catOf(t), (x) => x + t.amount, ifAbsent: () => t.amount);
      }
      expect(byCat[Cat.salary], 12000);
      expect(byCat[Cat.received], 2200);
      expect(byCat[Cat.transfer], -4000);
      expect(byCat[Cat.sent], -1000); // 300 trimiși și returnați
      expect(byCat[Cat.credit], 0); // comision și returul lui
      expect(byCat[Cat.food], -200);
    });
  });

  group('statistici venituri', () {
    test('venituri pe surse, bani trimiși altora și ce rămâne', () {
      final stats = StatsService(cats());
      final d = DateTime(2026, 11, 10);
      final s = stats.summarize([
        tx(d, 12000, 'Salariu', Cat.salary),
        tx(d, 2000, 'Transfer primit', Cat.received),
        tx(d, 50, 'Cashback maib', Cat.income),
        tx(d, -4000, 'Transfer între conturile tale', Cat.transfer),
        tx(d, 4000, 'Transfer între conturile tale', Cat.transfer),
        tx(d, -1000, 'Transfer trimis', Cat.sent),
        tx(d, 200, 'Transfer trimis', Cat.sent), // retur
        tx(d, -3000, 'Linella', Cat.food),
        tx(d, -1405, 'Rompetrol', Cat.fuel),
      ], DateTime(2026, 11));

      expect(s.income, 14050);
      expect(s.salary, 12000);
      expect(s.incomeByCategory[Cat.received], 2000);
      expect(s.incomeByCategory[Cat.income], 50);
      expect(s.spent, 4405);
      expect(s.sentToOthers, 800);
      expect(s.leftFromIncome, 14050 - 4405 - 800);
      expect(s.spentShareOfIncome, closeTo(4405 / 14050, 1e-9));
      // Mutările proprii nu intră nici la venituri, nici la cheltuieli.
      expect(s.transfersIn, 4000);
      expect(s.transfersOut, 4000);
    });

    test('fără venituri, procentul lipsește', () {
      final s = StatsService(cats())
          .summarize([tx(DateTime(2026, 11, 3), -100, 'Linella', Cat.food)], DateTime(2026, 11));
      expect(s.spentShareOfIncome, isNull);
    });
  });

  group('migrarea bazei de date la v2', () {
    test('regulile P2P vechi sunt înlocuite, iar tranzacțiile recategorisite', () async {
      final db = AppDatabase(NativeDatabase.memory(), isServer: true);
      addTearDown(db.close);

      // Starea unei baze v1: regulile P2P duceau la „Transferuri”, comisionul
      // avea prioritate 95, iar categoriile/regulile noi nu existau.
      const oldOut = DefaultRule('P2P DE IESIRE', Cat.transfer, priority: 100);
      const oldIn = DefaultRule('P2P DE INTRARE', Cat.transfer, priority: 100);
      for (final r in [oldOut, oldIn]) {
        await db.into(db.categoryRules).insert(CategoryRulesCompanion.insert(
            id: r.id, pattern: r.pattern, categoryId: r.categoryId, priority: const Value(100), updatedAt: 0));
      }
      final newIds = {
        for (final r in defaultRules)
          if (r.categoryId == Cat.salary || r.categoryId == Cat.received || r.categoryId == Cat.sent) r.id
      };
      await (db.delete(db.categoryRules)..where((r) => r.id.isIn(newIds))).go();
      final comision = defaultRules.firstWhere((r) => r.pattern == 'COMISION');
      await (db.update(db.categoryRules)..where((r) => r.id.equals(comision.id)))
          .write(const CategoryRulesCompanion(priority: Value(95)));

      Future<String> addTxn(String id, String desc, double amount, String category,
          {bool locked = false}) async {
        await db.saveTransaction(TransactionsCompanion.insert(
          id: id,
          date: DateTime(2026, 11, 5),
          amount: amount,
          description: desc,
          merchant: desc,
          categoryId: Value(category),
          categoryLocked: Value(locked),
          source: 'statement',
          updatedAt: 0,
        ));
        return id;
      }

      await addTxn('salary', 'Transfer Plata pentru salariu', 12000, Cat.income);
      await addTxn('in', 'P2P de intrare pe cardul 539702***1234', 1500, Cat.transfer);
      await addTxn('out', 'P2P de iesire de pe cardul 539702***1234', -1000, Cat.transfer);
      await addTxn('own', 'A2A de iesire pe cont 22500000001', -4000, Cat.transfer);
      await addTxn('fee', 'Comision MAIB P2P', -30, Cat.sent);
      await addTxn('manual', 'P2P de intrare pe cardul 539702***1234', 300, Cat.food, locked: true);

      await db.upgradeDefaultsToV2();

      final byId = {for (final t in await db.select(db.transactions).get()) t.id: t.categoryId};
      expect(byId['salary'], Cat.salary);
      expect(byId['in'], Cat.received);
      expect(byId['out'], Cat.sent);
      expect(byId['own'], Cat.transfer);
      expect(byId['fee'], Cat.credit);
      expect(byId['manual'], Cat.food, reason: 'alegerea manuală rămâne');

      final rules = await db.allRules();
      expect(rules.any((r) => r.id == oldOut.id || r.id == oldIn.id), isFalse);
      expect(rules.firstWhere((r) => r.id == comision.id).priority, 105);
      final cats = await db.select(db.categories).get();
      expect(cats.map((c) => c.id), containsAll([Cat.salary, Cat.received, Cat.sent]));
    });
  });
}
