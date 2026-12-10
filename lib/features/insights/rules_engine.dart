import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/text_utils.dart';
import '../../l10n/l10n.dart';
import '../categories/defaults.dart';
import '../stats/stats_service.dart';

enum InsightLevel { good, info, warning, alert }

class Insight {
  final String title;
  final String message;
  final InsightLevel level;

  /// Cât s-ar putea economisi lunar (estimare), dacă e cazul.
  final double? potentialSaving;
  final String icon;

  const Insight({
    required this.title,
    required this.message,
    required this.level,
    this.potentialSaving,
    this.icon = 'tip',
  });

  @override
  String toString() => '[$level] $title – $message';
}

/// Generează sfaturi de economisire pe baza regulilor locale (fără internet).
class InsightsEngine {
  final StatsService stats;
  InsightsEngine(this.stats);

  String _name(String id) => stats.categories[id]?.label ?? id;

  List<Insight> analyze({
    required List<Txn> all,
    required DateTime month,
    Map<String, double> budgets = const {},
    DateTime? now,
  }) {
    now ??= DateTime.now();
    final cur = stats.summarize(all, month);
    final history = <MonthSummary>[];
    var m = prevMonth(monthStart(month));
    for (var i = 0; i < 3; i++) {
      final s = stats.summarize(all, m);
      if (s.expenseCount > 0) history.add(s);
      m = prevMonth(m);
    }

    final out = <Insight>[];
    if (cur.expenseCount == 0) {
      return [
        Insight(
          title: tr.insNoSpendingTitle,
          message: tr.insNoSpendingMsg,
          level: InsightLevel.info,
          icon: 'info',
        )
      ];
    }

    final inProgress =
        now.year == month.year && now.month == month.month;
    if (inProgress) {
      final days = DateTime(month.year, month.month + 1, 0).day;
      final projected = cur.spent / now.day * days;
      out.add(Insight(
        title: tr.insInProgressTitle,
        message: tr.insInProgressMsg(money(cur.spent), now.day, money(projected)),
        level: InsightLevel.info,
        icon: 'calendar',
      ));
    }

    // 1. Total față de media lunilor anterioare.
    if (history.isNotEmpty && !inProgress) {
      final avg =
          history.map((h) => h.spent).reduce((a, b) => a + b) / history.length;
      final diff = cur.spent - avg;
      final pct = avg == 0 ? 0 : diff / avg * 100;
      if (pct > 10) {
        out.add(Insight(
          title: tr.insMoreTitle,
          message: tr.insMoreMsg(money(cur.spent), money(diff), pct.toStringAsFixed(0),
              history.length, money(avg)),
          level: InsightLevel.warning,
          icon: 'trend_up',
        ));
      } else if (pct < -5) {
        out.add(Insight(
          title: tr.insLessTitle,
          message: tr.insLessMsg(money(cur.spent), money(-diff), history.length, money(avg)),
          level: InsightLevel.good,
          icon: 'trend_down',
        ));
      }

      // 2. Categorii care au crescut.
      for (final e in cur.byRoot.entries) {
        final prevAvg = history
                .map((h) => h.rootSpent(e.key))
                .reduce((a, b) => a + b) /
            history.length;
        final d = e.value - prevAvg;
        if (prevAvg > 0 && d > 150 && d / prevAvg > 0.2) {
          out.add(Insight(
            title: '${_name(e.key)}: +${(d / prevAvg * 100).toStringAsFixed(0)}%',
            message: tr.insCatUpMsg(money(e.value), _name(e.key), money(prevAvg), money(d)),
            level: InsightLevel.warning,
            potentialSaving: d,
            icon: 'trend_up',
          ));
        }
      }
    }

    // 3. Cea mai mare categorie.
    final roots = cur.byRoot.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (roots.isNotEmpty && cur.spent > 0) {
      final top = roots.first;
      final share = top.value / cur.spent * 100;
      final second = roots.length > 1
          ? tr.insTopSecond(_name(roots[1].key), money(roots[1].value))
          : '';
      out.add(Insight(
        title: tr.insTopTitle,
        message: tr.insTopMsg(_name(top.key), money(top.value), share.toStringAsFixed(0), second),
        level: InsightLevel.info,
        icon: 'pie',
      ));
    }

    // 4. Restaurante și livrări.
    final rest = cur.byCategory[Cat.restaurants] ?? 0;
    if (rest > 800 || (cur.spent > 0 && rest / cur.spent > 0.15)) {
      final n = cur.countByCategory[Cat.restaurants] ?? 0;
      final saving = rest * 0.4;
      out.add(Insight(
        title: tr.insRestTitle(money(rest)),
        message: tr.insRestMsg(n, money(saving)),
        level: InsightLevel.warning,
        potentialSaving: saving,
        icon: 'restaurant',
      ));
    }

    // 5. Cumpărături dese la magazinul alimentar.
    final foodMerchants = cur.merchants
        .where((x) => stats.rootOf(x.categoryId) == Cat.food)
        .toList();
    final foodVisits = foodMerchants.fold<int>(0, (a, b) => a + b.count);
    final foodTotal = foodMerchants.fold<double>(0, (a, b) => a + b.amount);
    if (foodVisits >= 10) {
      final top = foodMerchants.first;
      final saving = foodTotal * 0.12;
      out.add(Insight(
        title: tr.insFoodTitle(foodVisits),
        message: tr.insFoodMsg(foodVisits, money(foodTotal), top.merchant, top.count,
            money(top.average), money(saving)),
        level: InsightLevel.info,
        potentialSaving: saving,
        icon: 'cart',
      ));
    }

    // 6. Combustibil: multe alimentări mici.
    final fuel = cur.merchants
        .where((x) => x.categoryId == Cat.fuel)
        .toList();
    final fuelCount = fuel.fold<int>(0, (a, b) => a + b.count);
    final fuelTotal = cur.byCategory[Cat.fuel] ?? 0;
    if (fuelCount >= 6) {
      final avg = fuelTotal / fuelCount;
      final stations = fuel.map((f) => f.merchant).toSet().length;
      out.add(Insight(
        title: tr.insFuelTitle(fuelCount, money(fuelTotal)),
        message: '${tr.insFuelMsg(money(avg), stations)} '
            '${avg < 200 ? '${tr.insFuelSmall} ' : ''}'
            '${tr.insFuelLoyalty(money(fuelTotal * 0.04))}',
        level: InsightLevel.info,
        potentialSaving: fuelTotal * 0.04,
        icon: 'fuel',
      ));
    }

    // 7. Abonamente (plăți recurente).
    final subs = _subscriptions(all, month);
    if (subs.isNotEmpty) {
      final total = subs.fold<double>(0, (a, b) => a + b.amount);
      out.add(Insight(
        title: tr.insSubsTitle(money(total)),
        message: tr.insSubsMsg(
            subs.map((s) => '${s.merchant} (${money(s.amount)})').join(', '),
            money(total * 12)),
        level: InsightLevel.info,
        icon: 'repeat',
      ));
    }

    // 8. Plăți în valută străină (comision de conversie).
    final fx = all.where((t) =>
        !t.deleted &&
        t.amount < 0 &&
        !t.date.isBefore(monthStart(month)) &&
        t.date.isBefore(nextMonth(month)) &&
        t.originalCurrency != null &&
        t.originalCurrency != t.currency &&
        stats.kindOf(t.categoryId) == 'expense' &&
        t.categoryId != Cat.cash);
    final fxTotal = fx.fold<double>(0, (a, b) => a - b.amount);
    if (fxTotal > 0) {
      out.add(Insight(
        title: tr.insFxTitle(money(fxTotal)),
        message: tr.insFxMsg,
        level: InsightLevel.info,
        potentialSaving: fxTotal * 0.02,
        icon: 'currency',
      ));
    }

    // 9. Jocuri de noroc.
    final gamb = cur.byCategory[Cat.gambling] ?? 0;
    if (gamb > 0) {
      out.add(Insight(
        title: tr.insGamblingTitle(money(gamb)),
        message: tr.insGamblingMsg(money(gamb)),
        level: InsightLevel.alert,
        potentialSaving: gamb,
        icon: 'casino',
      ));
    }

    // 10. Penalități, dobânzi de restanță, comisioane.
    final monthTx = all.where((t) =>
        !t.deleted &&
        !t.date.isBefore(monthStart(month)) &&
        t.date.isBefore(nextMonth(month)));
    final penalties = monthTx
        .where((t) =>
            t.amount < 0 &&
            RegExp(r'RESTANT|PENALITATE').hasMatch(matchForm(t.description)))
        .fold<double>(0, (a, b) => a - b.amount);
    if (penalties > 0) {
      out.add(Insight(
        title: tr.insPenaltyTitle,
        message: tr.insPenaltyMsg(money(penalties)),
        level: InsightLevel.alert,
        potentialSaving: penalties,
        icon: 'warning',
      ));
    }
    final fees = monthTx
        .where((t) => t.amount < 0 && matchForm(t.description).startsWith('COMISION'))
        .fold<double>(0, (a, b) => a - b.amount);
    if (fees > 0) {
      out.add(Insight(
        title: tr.insFeesTitle(money(fees)),
        message: tr.insFeesMsg,
        level: InsightLevel.warning,
        potentialSaving: fees,
        icon: 'bank',
      ));
    }

    // 11. Numerar.
    final cash = cur.byCategory[Cat.cash] ?? 0;
    if (cash > 0) {
      out.add(Insight(
        title: tr.insCashTitle(money(cash)),
        message: tr.insCashMsg,
        level: InsightLevel.info,
        icon: 'cash',
      ));
    }

    // 12. Bugete.
    for (final b in budgets.entries) {
      if (b.value <= 0) continue;
      final spentOnCat = stats.categories[b.key]?.parentId == null
          ? cur.rootSpent(b.key)
          : (cur.byCategory[b.key] ?? 0);
      final pct = spentOnCat / b.value * 100;
      if (pct >= 100) {
        out.add(Insight(
          title: tr.insBudgetOverTitle(_name(b.key)),
          message: tr.insBudgetOverMsg(money(spentOnCat), money(b.value), pct.toStringAsFixed(0)),
          level: InsightLevel.alert,
          potentialSaving: spentOnCat - b.value,
          icon: 'budget',
        ));
      } else if (pct >= 80) {
        out.add(Insight(
          title: tr.insBudgetNearTitle(_name(b.key)),
          message: tr.insBudgetNearMsg(money(spentOnCat), money(b.value), pct.toStringAsFixed(0)),
          level: InsightLevel.warning,
          icon: 'budget',
        ));
      }
    }

    // 13. Cheltuieli mici.
    final small = monthTx.where((t) =>
        t.amount < 0 && t.amount > -100 && stats.kindOf(t.categoryId) == 'expense');
    final smallTotal = small.fold<double>(0, (a, b) => a - b.amount);
    if (small.length >= 15) {
      out.add(Insight(
        title: tr.insSmallTitle,
        message: tr.insSmallMsg(small.length, money(smallTotal),
            (smallTotal / cur.spent * 100).toStringAsFixed(0)),
        level: InsightLevel.info,
        icon: 'coins',
      ));
    }

    // Rezumat la început.
    final totalSaving = out
        .map((i) => i.potentialSaving ?? 0)
        .fold<double>(0, (a, b) => a + b);
    if (totalSaving > 0) {
      out.insert(
          0,
          Insight(
            title: tr.insSavingTitle(money(totalSaving)),
            message: tr.insSavingMsg(money(totalSaving / 2 * 12)),
            level: InsightLevel.good,
            potentialSaving: null,
            icon: 'savings',
          ));
    }
    return out;
  }

  /// Comercianți din Streaming/Facturi plătiți și luna asta și într-una din
  /// ultimele 2 luni, cu sumă asemănătoare (±20%).
  List<MerchantTotal> _subscriptions(List<Txn> all, DateTime month) {
    final cur = stats.summarize(all, month);
    final p1 = stats.summarize(all, prevMonth(month));
    final p2 = stats.summarize(all, prevMonth(prevMonth(month)));
    final out = <MerchantTotal>[];
    for (final m in cur.merchants) {
      final root = stats.rootOf(m.categoryId);
      final isSubCat = m.categoryId == Cat.streaming || root == Cat.bills;
      if (!isSubCat) continue;
      bool similar(MonthSummary s) => s.merchants.any((x) =>
          x.merchant == m.merchant &&
          (x.amount - m.amount).abs() <= m.amount * 0.2);
      if (similar(p1) || similar(p2)) out.add(m);
    }
    return out;
  }
}
