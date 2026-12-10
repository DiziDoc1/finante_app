import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/features/categories/defaults.dart';
import 'package:finante_app/features/insights/rules_engine.dart';
import 'package:finante_app/features/stats/stats_service.dart';
import 'package:flutter_test/flutter_test.dart';

List<Category> cats() => [
      for (final c in defaultCategories)
        Category(
          id: c.id,
          name: c.name,
          parentId: c.parentId,
          kind: c.kind,
          color: c.color,
          icon: c.icon,
          sortOrder: c.sortOrder,
          updatedAt: 0,
          serverUpdatedAt: 0,
          dirty: false,
          deleted: false,
        )
    ];

var _n = 0;
Txn tx(DateTime d, double amount, String merchant, String cat,
        {String? origCur, String? desc}) =>
    Txn(
      id: 't${_n++}',
      date: d,
      amount: amount,
      currency: 'MDL',
      originalAmount: amount,
      originalCurrency: origCur ?? 'MDL',
      fee: 0,
      description: desc ?? merchant,
      merchant: merchant,
      categoryId: cat,
      categoryLocked: false,
      source: 'statement',
      updatedAt: 0,
      serverUpdatedAt: 0,
      dirty: false,
      deleted: false,
    );

void main() {
  final stats = StatsService(cats());

  // Trei luni „normale” și o lună (noiembrie) cu mai multe restaurante.
  final data = <Txn>[];
  for (final m in [8, 9, 10]) {
    for (var i = 1; i <= 8; i++) {
      data.add(tx(DateTime(2026, m, i * 3), -90, 'Linella', Cat.food));
    }
    data.add(tx(DateTime(2026, m, 5), -300, 'Grill Zona', Cat.restaurants));
    data.add(tx(DateTime(2026, m, 2), -100, 'Spotify', Cat.streaming, origCur: 'USD'));
    data.add(tx(DateTime(2026, m, 10), -500, 'Now Oil', Cat.fuel));
  }
  for (var i = 1; i <= 12; i++) {
    data.add(tx(DateTime(2026, 11, i * 2), -85, 'Linella', Cat.food));
  }
  for (var i = 1; i <= 6; i++) {
    data.add(tx(DateTime(2026, 11, i * 4), -250, 'Tasty Kebab', Cat.restaurants));
  }
  for (var i = 1; i <= 7; i++) {
    data.add(tx(DateTime(2026, 11, i * 4), -90, 'Now Oil', Cat.fuel));
  }
  data.add(tx(DateTime(2026, 11, 2), -101, 'Spotify', Cat.streaming, origCur: 'USD'));
  data.add(tx(DateTime(2026, 11, 3), -82, 'Bingo Club', Cat.gambling));
  data.add(tx(DateTime(2026, 11, 8), -1.44, 'Credit maib', Cat.credit,
      desc: 'Achitare Penalitate PD PS'));
  data.add(tx(DateTime(2026, 11, 9), 3000, 'Transfer primit', Cat.transfer));
  data.add(tx(DateTime(2026, 11, 2), 7.70, 'Cashback maib', Cat.income));

  test('rezumatul lunii exclude transferurile și veniturile', () {
    final s = stats.summarize(data, DateTime(2026, 11));
    expect(s.spent, closeTo(12 * 85 + 6 * 250 + 7 * 90 + 101 + 82 + 1.44, 0.001));
    expect(s.income, 7.70);
    expect(s.transfersIn, 3000);
    expect(s.rootSpent(Cat.fun), 6 * 250 + 101 + 82);
    expect(s.merchants.first.merchant, 'Tasty Kebab');
  });

  test('sfaturile pentru noiembrie', () {
    final insights = InsightsEngine(stats).analyze(
      all: data,
      month: DateTime(2026, 11),
      budgets: {Cat.food: 900},
      now: DateTime(2026, 12, 10),
    );
    final titles = insights.map((i) => i.title).join('\n');

    expect(insights.first.title, startsWith('Potențial de economisire'));
    expect(titles, contains('Divertisment: +'));
    expect(titles, contains('Mâncatul în oraș'));
    expect(titles, contains('12 drumuri la magazin'));
    expect(titles, contains('Combustibil: 7 alimentări'));
    expect(titles, contains('Abonamente'));
    expect(titles, contains('Plăți în valută'));
    expect(titles, contains('Jocuri de noroc'));
    expect(titles, contains('penalități'));
    expect(titles, contains('Buget depășit: Produse'));

    final gambling = insights.firstWhere((i) => i.title.startsWith('Jocuri'));
    expect(gambling.level, InsightLevel.alert);
    expect(gambling.potentialSaving, 82);
  });

  test('luna curentă afișează proiecția', () {
    final insights = InsightsEngine(stats).analyze(
      all: data,
      month: DateTime(2026, 11),
      now: DateTime(2026, 11, 15),
    );
    expect(insights.any((i) => i.title == 'Luna e în desfășurare'), isTrue);
  });

  test('lună fără date', () {
    final insights =
        InsightsEngine(stats).analyze(all: data, month: DateTime(2025, 1), now: DateTime(2026, 12));
    expect(insights.single.title, 'Nicio cheltuială în această lună');
  });
}
