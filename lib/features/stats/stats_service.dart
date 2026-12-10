import '../../core/db/database.dart';
import '../categories/defaults.dart';

DateTime monthStart(DateTime d) => DateTime(d.year, d.month);
DateTime nextMonth(DateTime d) => DateTime(d.year, d.month + 1);
DateTime prevMonth(DateTime d) => DateTime(d.year, d.month - 1);

class MerchantTotal {
  final String merchant;
  final double amount;
  final int count;
  final String? categoryId;
  const MerchantTotal(this.merchant, this.amount, this.count, this.categoryId);
  double get average => count == 0 ? 0 : amount / count;
}

class MonthSummary {
  final DateTime month;

  /// Total cheltuit (categorii de tip „expense”), pozitiv.
  final double spent;
  final double income;

  /// Venituri pe categoria exactă (Salariu, Transferuri primite, Venituri).
  final Map<String, double> incomeByCategory;

  /// Bani trimiși altor persoane (net, după retururi). Nu intră la cheltuieli
  /// și nici la mutările între conturile tale.
  final double sentToOthers;

  /// Mutări între conturile tale.
  final double transfersIn;
  final double transfersOut;

  /// Cheltuieli pe categoria de nivel 1 (părinte).
  final Map<String, double> byRoot;

  /// Cheltuieli pe categoria exactă (inclusiv subcategorii).
  final Map<String, double> byCategory;
  final Map<String, int> countByCategory;
  final List<MerchantTotal> merchants;
  final int expenseCount;

  const MonthSummary({
    required this.month,
    required this.spent,
    required this.income,
    this.incomeByCategory = const {},
    this.sentToOthers = 0,
    required this.transfersIn,
    required this.transfersOut,
    required this.byRoot,
    required this.byCategory,
    required this.countByCategory,
    required this.merchants,
    required this.expenseCount,
  });

  double rootSpent(String id) => byRoot[id] ?? 0;

  double get salary => incomeByCategory[Cat.salary] ?? 0;

  /// Cât din venituri s-a dus pe cheltuieli (0.64 = 64%); null fără venituri.
  double? get spentShareOfIncome => income > 0 ? spent / income : null;

  /// Ce a rămas din venituri după cheltuieli și banii trimiși altora.
  double get leftFromIncome => income - spent - sentToOthers;
}

/// Agregări pentru dashboard, statistici și sfaturi.
class StatsService {
  final Map<String, Category> categories;
  StatsService(List<Category> cats) : categories = {for (final c in cats) c.id: c};

  String rootOf(String? categoryId) {
    final c = categories[categoryId ?? Cat.other];
    if (c == null) return Cat.other;
    return c.parentId ?? c.id;
  }

  String kindOf(String? categoryId) {
    final c = categories[categoryId ?? Cat.other];
    if (c == null) return 'expense';
    if (c.parentId != null) {
      return categories[c.parentId]?.kind ?? c.kind;
    }
    return c.kind;
  }

  /// [untilDay]: dacă e dat, ia în calcul doar zilele 1..untilDay ale lunii
  /// (pentru comparații corecte cu o lună în curs).
  MonthSummary summarize(List<Txn> all, DateTime month, {int? untilDay}) {
    final from = monthStart(month);
    var to = nextMonth(month);
    if (untilDay != null) {
      final cut = DateTime(month.year, month.month, untilDay + 1);
      if (cut.isBefore(to)) to = cut;
    }
    double spent = 0, income = 0, sent = 0, tIn = 0, tOut = 0;
    final incomeByCat = <String, double>{};
    var count = 0;
    final byRoot = <String, double>{};
    final byCat = <String, double>{};
    final cntCat = <String, int>{};
    final merch = <String, (double, int, String?)>{};

    for (final t in all) {
      if (t.deleted || t.date.isBefore(from) || !t.date.isBefore(to)) continue;
      final kind = kindOf(t.categoryId);
      if (kind == 'income') {
        income += t.amount;
        final cid = t.categoryId ?? Cat.income;
        incomeByCat.update(cid, (x) => x + t.amount, ifAbsent: () => t.amount);
        continue;
      }
      if (kind == 'transfer' && t.categoryId == Cat.sent) {
        sent += -t.amount;
        continue;
      }
      if (kind == 'transfer') {
        if (t.amount > 0) {
          tIn += t.amount;
        } else {
          tOut += -t.amount;
        }
        continue;
      }
      final v = -t.amount; // cheltuială pozitivă, retur negativ
      final cid = t.categoryId ?? Cat.other;
      spent += v;
      if (t.amount < 0) count++;
      byRoot.update(rootOf(cid), (x) => x + v, ifAbsent: () => v);
      byCat.update(cid, (x) => x + v, ifAbsent: () => v);
      cntCat.update(cid, (x) => x + 1, ifAbsent: () => 1);
      final m = merch[t.merchant];
      merch[t.merchant] =
          (m == null ? v : m.$1 + v, (m?.$2 ?? 0) + 1, m?.$3 ?? cid);
    }

    final merchants = [
      for (final e in merch.entries)
        MerchantTotal(e.key, e.value.$1, e.value.$2, e.value.$3)
    ]..sort((a, b) => b.amount.compareTo(a.amount));

    return MonthSummary(
      month: from,
      spent: spent,
      income: income,
      incomeByCategory: incomeByCat,
      sentToOthers: sent,
      transfersIn: tIn,
      transfersOut: tOut,
      byRoot: byRoot,
      byCategory: byCat,
      countByCategory: cntCat,
      merchants: merchants,
      expenseCount: count,
    );
  }

  /// Rezumate pentru ultimele [n] luni, terminând cu [month] (inclusiv).
  List<MonthSummary> lastMonths(List<Txn> all, DateTime month, int n) {
    final out = <MonthSummary>[];
    var m = monthStart(month);
    for (var i = 0; i < n; i++) {
      out.insert(0, summarize(all, m));
      m = prevMonth(m);
    }
    return out;
  }
}
