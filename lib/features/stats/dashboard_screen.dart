import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../categories/defaults.dart';
import '../../ui/common.dart';
import '../../ui/motion.dart';
import '../import/import_actions.dart';
import '../transactions/transactions_screen.dart';
import 'stats_service.dart';

class DashboardScreen extends ConsumerWidget {
  /// Navigare către alt tab (indexul din meniul principal).
  final ValueChanged<int> onNavigate;
  const DashboardScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txns = ref.watch(transactionsProvider);
    final stats = ref.watch(statsServiceProvider);
    final month = ref.watch(selectedMonthProvider);
    final sync = ref.watch(syncStatusProvider);

    return Scaffold(
      appBar: AppBar(
        leading: const HomeButton(),
        title: Text(tr.navDashboard),
        actions: const [MonthSelector(), SizedBox(width: 8)],
      ),
      body: txns.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(tr.errorMessage('$e'))),
        data: (all) {
          if (stats == null) return const Center(child: CircularProgressIndicator());
          if (all.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_wallet,
              title: tr.welcome,
              message: tr.welcomeMessage,
              action: FilledButton.icon(
                onPressed: () => pickAndImportStatement(context, ref),
                icon: const Icon(Icons.upload_file),
                label: Text(tr.importPdf),
              ),
            );
          }
          final cur = stats.summarize(all, month);
          final prev = stats.summarize(all, prevMonth(month));
          final now = DateTime.now();
          final showReportBanner = now.day <= 7 &&
              month.year == now.year &&
              month.month == now.month &&
              prev.expenseCount > 0;
          // Luna aleasă nu are nicio tranzacție, dar există date în alte luni.
          final monthEmpty =
              !all.any((t) => !t.date.isBefore(month) && t.date.isBefore(nextMonth(month)));
          final latest = all.first.date; // lista e ordonată descrescător

          return MonthContent(child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (!isDesktop && sync.message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Row(children: [
                    Icon(sync.error ? Icons.sync_problem : Icons.sync,
                        size: 16,
                        color: sync.error ? Theme.of(context).colorScheme.error : null),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(sync.message!,
                            style: Theme.of(context).textTheme.bodySmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis)),
                  ]),
                ),
              if (monthEmpty)
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(tr.noDataThisMonth),
                    subtitle: Text(tr.goToLatestMonth(monthYear(latest))),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => ref.read(selectedMonthProvider.notifier).set(latest),
                  ),
                ),
              if (showReportBanner)
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.lightbulb),
                    title: Text(tr.reportReady(monthName(prevMonth(month)))),
                    subtitle: Text(tr.reportReadySubtitle),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      ref.read(selectedMonthProvider.notifier).previous();
                      onNavigate(3);
                    },
                  ),
                ),
              _SummaryRow(
                cur: cur,
                // Luna în curs se compară cu aceleași zile din luna trecută.
                prev: month.year == now.year && month.month == now.month
                    ? stats.summarize(all, prevMonth(month), untilDay: now.day)
                    : prev,
                partial: month.year == now.year && month.month == now.month,
                onTap: (kind) {
                  ref.read(txnCategoryFilterProvider.notifier).set(null);
                  ref.read(txnKindFilterProvider.notifier).set(kind);
                  onNavigate(1);
                },
              ),
              if (cur.income > 0) _IncomeCard(summary: cur, stats: stats),
              SectionCard(
                title: tr.spendingByCategory,
                child: cur.spent <= 0
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(tr.noSpendingThisMonth, textAlign: TextAlign.center))
                    : _CategoryBreakdown(
                        summary: cur,
                        stats: stats,
                        onCategoryTap: (id) {
                          ref.read(txnKindFilterProvider.notifier).set(null);
                          ref.read(txnCategoryFilterProvider.notifier).set(id);
                          onNavigate(1);
                        },
                      ),
              ),
              if (cur.merchants.isNotEmpty)
                SectionCard(
                  title: tr.topMerchants,
                  child: Column(children: [
                    for (final m in cur.merchants.take(7))
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: CategoryAvatar(stats.categories[m.categoryId], size: 32),
                        title: Text(m.merchant),
                        subtitle: Text(
                            '${tr.paymentsCount(m.count)} · ${tr.average(money(m.average))}'),
                        trailing: Text(money(m.amount),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                  ]),
                ),
            ],
          ));
        },
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final MonthSummary cur;
  final MonthSummary prev;
  final bool partial;

  /// Apăsare pe o placă: 'expense' | 'income' | 'transfer'.
  final ValueChanged<String> onTap;
  const _SummaryRow(
      {required this.cur, required this.prev, this.partial = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final diff = prev.spent > 0 ? (cur.spent - prev.spent) / prev.spent * 100 : null;
    final scheme = Theme.of(context).colorScheme;
    Widget tile(String label, double value,
            {required String kind, String? sub, Color? subColor, IconData? icon}) =>
        Expanded(
          child: PressScale(
          child: Card(
            margin: const EdgeInsets.all(6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onTap(kind),
              child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (icon != null) Icon(icon, size: 16, color: scheme.primary),
                  if (icon != null) const SizedBox(width: 6),
                  Text(label, style: Theme.of(context).textTheme.labelMedium),
                ]),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedNumber(
                      value: value,
                      format: (v) => money(v, short: true),
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                if (sub != null)
                  Text(sub,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: subColor)),
              ]),
              ),
            ),
          ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(children: [
        tile(
          tr.expenses,
          cur.spent,
          icon: Icons.shopping_bag,
          kind: 'expense',
          sub: diff == null
              ? tr.paymentsCount(cur.expenseCount)
              : '${diff >= 0 ? '▲' : '▼'} ${diff.abs().toStringAsFixed(0)}% '
                  '${tr.comparedTo('${partial ? '1–${DateTime.now().day} ' : ''}${monthShort(prev.month)}')}',
          subColor: diff == null ? null : (diff > 0 ? scheme.error : Colors.green.shade600),
        ),
        tile(tr.catIncome, cur.income,
            icon: Icons.trending_up,
            kind: 'income',
            sub: cur.salary > 0
                ? tr.salaryAmount(money(cur.salary, short: true))
                : tr.incomeHint),
        tile(tr.catTransfer, cur.transfersIn - cur.transfersOut,
            icon: Icons.swap_horiz,
            kind: 'transfer',
            sub: '+${money(cur.transfersIn, short: true)} / '
                '-${money(cur.transfersOut, short: true)}'),
      ]),
    );
  }
}

/// Venituri pe surse și cât din ele s-a dus pe cheltuieli / la alte persoane.
class _IncomeCard extends StatelessWidget {
  final MonthSummary summary;
  final StatsService stats;
  const _IncomeCard({required this.summary, required this.stats});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    String pct(double v) => '${(v * 100).round()}%';
    final share = s.spentShareOfIncome ?? 0;

    final sources = s.incomeByCategory.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    String sourceName(String id) =>
        id == Cat.income ? tr.otherIncome : (stats.categories[id]?.label ?? id);

    final spent = s.spent.clamp(0, double.infinity).toDouble();
    final sent = s.sentToOthers.clamp(0, double.infinity).toDouble();
    final left = s.leftFromIncome.clamp(0, double.infinity).toDouble();
    final parts = [
      (tr.expenses, spent, scheme.error),
      (tr.catSent, sent, Colors.blueGrey),
      (tr.leftFromIncome, left, Colors.green.shade600),
    ].where((p) => p.$2 > 0).toList();

    final top = s.byRoot.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SectionCard(
      title: tr.fromIncome,
      trailing: Text(money(s.income), style: text.titleSmall),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final e in sources)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              CategoryAvatar(stats.categories[e.key], size: 24),
              const SizedBox(width: 8),
              Expanded(child: Text(sourceName(e.key))),
              Text(money(e.value)),
            ]),
          ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 14,
            child: Row(children: [
              for (final p in parts)
                Expanded(
                  flex: (p.$2 * 1000 / (spent + sent + left)).round().clamp(1, 1000000),
                  child: Container(color: p.$3),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(spacing: 12, runSpacing: 4, children: [
          for (final p in parts)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: p.$3, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text('${p.$1} ${money(p.$2, short: true)} (${pct(p.$2 / s.income)})',
                  style: text.bodySmall),
            ]),
        ]),
        const SizedBox(height: 8),
        Text(
          s.leftFromIncome < 0 && share > 1
              ? tr.spentMoreThanIncome(money(s.spent - s.income))
              : tr.incomeSpentShare(pct(share)),
          style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        if (top.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(tr.incomeWentTo, style: text.labelLarge),
          const SizedBox(height: 4),
          for (final e in top.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(
                    width: 120,
                    child: Text(stats.categories[e.key]?.label ?? e.key,
                        overflow: TextOverflow.ellipsis, style: text.bodySmall)),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (e.value / s.income).clamp(0, 1).toDouble(),
                      minHeight: 8,
                      color: Color(stats.categories[e.key]?.color ?? 0xFF9E9E9E),
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                    width: 44,
                    child: Text(pct(e.value / s.income),
                        textAlign: TextAlign.end, style: text.bodySmall)),
              ]),
            ),
        ],
      ]),
    );
  }
}

class _CategoryBreakdown extends StatefulWidget {
  final MonthSummary summary;
  final StatsService stats;
  final ValueChanged<String> onCategoryTap;
  const _CategoryBreakdown(
      {required this.summary, required this.stats, required this.onCategoryTap});

  @override
  State<_CategoryBreakdown> createState() => _CategoryBreakdownState();
}

class _CategoryBreakdownState extends State<_CategoryBreakdown> {
  String? _expanded;

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final cats = widget.stats.categories;
    final roots = s.byRoot.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final rootsTotal = roots.fold(0.0, (a, e) => a + e.value);

    // Plăcinta „se desenează” în cerc: o felie transparentă ocupă la început
    // tot cercul și se micșorează la zero.
    final chart = SizedBox(
      height: 200,
      child: ChartReveal(
        dataKey: s.month,
        builder: (context, t) => PieChart(
          duration: t < 1 ? Duration.zero : motionDuration(context, Motion.medium),
          curve: Motion.enter,
          PieChartData(
            sectionsSpace: 2,
            centerSpaceRadius: 50,
            startDegreeOffset: -90,
            sections: [
              for (final e in roots)
                PieChartSectionData(
                  value: e.value,
                  color: Color(cats[e.key]?.color ?? 0xFF9E9E9E)
                      .withValues(alpha: _expanded == null || _expanded == e.key ? 1 : 0.35),
                  radius: _expanded == e.key ? 54 : 44,
                  title: t > 0.9 && e.value / s.spent >= 0.07
                      ? '${(e.value / s.spent * 100).toStringAsFixed(0)}%'
                      : '',
                  titleStyle: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              if (t < 1)
                PieChartSectionData(
                  value: t < 0.001 ? rootsTotal * 1000 : rootsTotal * (1 - t) / t,
                  color: Colors.transparent,
                  radius: 44,
                  title: '',
                ),
            ],
          ),
        ),
      ),
    );

    final legend = Column(children: [
      for (final e in roots) ...[
        _legendRow(context, cats[e.key], e.value, s.spent, isRoot: true),
        // Subcategoriile se desfac lin sub categoria apăsată.
        AnimatedSize(
          duration: motionDuration(context, Motion.medium),
          curve: Motion.enter,
          alignment: Alignment.topCenter,
          child: _expanded != e.key
              ? const SizedBox(width: double.infinity)
              : Column(children: [
                  for (final (i, sub) in (s.byCategory.entries
                          .where((x) => cats[x.key]?.parentId == e.key || (x.key == e.key))
                          .toList()
                        ..sort((a, b) => b.value.compareTo(a.value)))
                      .indexed)
                    FadeSlideIn(
                      index: i,
                      child: _legendRow(context, cats[sub.key], sub.value, e.value, isRoot: false),
                    ),
                ]),
        ),
      ]
    ]);

    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth > 700) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 260, child: chart),
          const SizedBox(width: 24),
          Expanded(child: legend),
        ]);
      }
      return Column(children: [chart, const SizedBox(height: 12), legend]);
    });
  }

  Widget _legendRow(BuildContext context, Category? c, double value, double total,
      {required bool isRoot}) {
    final hasChildren =
        isRoot && widget.stats.categories.values.any((x) => x.parentId == c?.id);
    final pct = total > 0 ? value / total : 0.0;
    return InkWell(
      onTap: () {
        if (hasChildren) {
          selectionHaptic();
          setState(() => _expanded = _expanded == c?.id ? null : c?.id);
        } else if (c != null) {
          widget.onCategoryTap(c.id);
        }
      },
      onLongPress: c == null ? null : () => widget.onCategoryTap(c.id),
      child: Padding(
        padding: EdgeInsets.fromLTRB(isRoot ? 0 : 28, 6, 0, 6),
        child: Row(children: [
          CategoryAvatar(c, size: isRoot ? 32 : 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(c?.label ?? tr.catOther,
                      style: TextStyle(fontWeight: isRoot ? FontWeight.w600 : null)),
                ),
                Text(money(value), style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: pct.clamp(0, 1).toDouble()),
                      duration: motionDuration(context, Motion.chart),
                      curve: Motion.enter,
                      builder: (_, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        color: Color(c?.color ?? 0xFF9E9E9E),
                        backgroundColor: Color(c?.color ?? 0xFF9E9E9E).withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 40,
                  child: Text('${(pct * 100).toStringAsFixed(0)}%',
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodySmall),
                ),
              ]),
            ]),
          ),
          if (hasChildren)
            AnimatedRotation(
              turns: _expanded == c?.id ? 0.5 : 0,
              duration: motionDuration(context, Motion.medium),
              curve: Motion.enter,
              child: const Icon(Icons.expand_more, size: 20),
            )
          else
            const SizedBox(width: 20),
        ]),
      ),
    );
  }
}
