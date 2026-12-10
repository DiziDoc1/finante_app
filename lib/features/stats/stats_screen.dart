import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../categories/defaults.dart';
import 'stats_service.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  int _months = 6;
  int? _touched;

  @override
  Widget build(BuildContext context) {
    final txns = ref.watch(transactionsProvider).value;
    final stats = ref.watch(statsServiceProvider);
    final month = ref.watch(selectedMonthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistici'),
        actions: [
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 3, label: Text('3 luni')),
              ButtonSegment(value: 6, label: Text('6')),
              ButtonSegment(value: 12, label: Text('12')),
            ],
            selected: {_months},
            onSelectionChanged: (s) => setState(() => _months = s.first),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: (txns == null || stats == null)
          ? const Center(child: CircularProgressIndicator())
          : txns.isEmpty
              ? const EmptyState(
                  icon: Icons.bar_chart,
                  title: 'Nu sunt date',
                  message: 'Importă cel puțin un extras ca să vezi statistici.')
              : _body(context, stats, stats.lastMonths(txns, month, _months)),
    );
  }

  Widget _body(BuildContext context, StatsService stats, List<MonthSummary> months) {
    final cats = stats.categories;
    final rootIds = <String>{for (final m in months) ...m.byRoot.keys}.toList()
      ..sort((a, b) => (cats[a]?.sortOrder ?? 999).compareTo(cats[b]?.sortOrder ?? 999));
    final maxY = months.map((m) => m.spent).fold<double>(0, (a, b) => a > b ? a : b);
    final withData = months.where((m) => m.expenseCount > 0).toList();
    final avg = withData.isEmpty
        ? 0.0
        : withData.map((m) => m.spent).reduce((a, b) => a + b) / withData.length;
    final cur = months.last;
    final prev = months.length > 1 ? months[months.length - 2] : null;

    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      SectionCard(
        title: 'Cheltuieli lunare',
        trailing: Text('medie ${money(avg, short: true)}',
            style: Theme.of(context).textTheme.bodySmall),
        child: SizedBox(
          height: 260,
          child: BarChart(BarChartData(
            maxY: maxY <= 0 ? 100 : maxY * 1.15,
            gridData: const FlGridData(drawVerticalLine: false),
            borderData: FlBorderData(show: false),
            extraLinesData: ExtraLinesData(horizontalLines: [
              if (avg > 0)
                HorizontalLine(
                    y: avg,
                    color: Theme.of(context).colorScheme.outline,
                    strokeWidth: 1,
                    dashArray: [6, 4]),
            ]),
            barTouchData: BarTouchData(
              touchCallback: (e, r) {
                if (e.isInterestedForInteractions) {
                  setState(() => _touched = r?.spot?.touchedBarGroupIndex);
                }
              },
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                  '${monthYear(months[g.x].month)}\n${money(months[g.x].spent)}',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 48,
                  getTitlesWidget: (v, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text(money(v, short: true).replaceAll(' lei', ''),
                        style: const TextStyle(fontSize: 10)),
                  ),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text(monthShort(months[v.toInt()].month),
                        style: const TextStyle(fontSize: 11)),
                  ),
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < months.length; i++)
                BarChartGroupData(x: i, barRods: [
                  BarChartRodData(
                    toY: months[i].spent < 0 ? 0 : months[i].spent,
                    width: months.length > 8 ? 14 : 24,
                    borderRadius: BorderRadius.circular(4),
                    rodStackItems: _stack(months[i], rootIds, cats),
                    borderSide: _touched == i
                        ? BorderSide(color: Theme.of(context).colorScheme.onSurface, width: 1.5)
                        : BorderSide.none,
                  ),
                ]),
            ],
          )),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 12, runSpacing: 4, children: [
          for (final id in rootIds)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                      color: Color(cats[id]?.color ?? 0xFF9E9E9E), shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text(cats[id]?.name ?? id, style: Theme.of(context).textTheme.bodySmall),
            ]),
        ]),
      ),
      SectionCard(
        title: 'Comparație ${monthName(cur.month)} vs '
            '${prev == null ? '-' : monthName(prev.month)}',
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(3),
            1: FlexColumnWidth(2),
            2: FlexColumnWidth(2),
            3: FlexColumnWidth(1.4),
          },
          children: [
            TableRow(children: [
              _h(context, 'Categorie'),
              _h(context, monthShort(cur.month), end: true),
              _h(context, prev == null ? '' : monthShort(prev.month), end: true),
              _h(context, '±', end: true),
            ]),
            for (final id in rootIds)
              _compareRow(context, cats[id]?.name ?? id, cur.rootSpent(id), prev?.rootSpent(id)),
            _compareRow(context, 'Total', cur.spent, prev?.spent, bold: true),
          ],
        ),
      ),
      _fuelCard(context, months),
    ]);
  }

  List<BarChartRodStackItem> _stack(
      MonthSummary m, List<String> roots, Map<String, dynamic> cats) {
    final items = <BarChartRodStackItem>[];
    var y = 0.0;
    for (final id in roots) {
      final v = m.rootSpent(id);
      if (v <= 0) continue;
      items.add(BarChartRodStackItem(y, y + v, Color(cats[id]?.color ?? 0xFF9E9E9E)));
      y += v;
    }
    return items;
  }

  Widget _h(BuildContext context, String t, {bool end = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            textAlign: end ? TextAlign.end : TextAlign.start,
            style: Theme.of(context).textTheme.labelMedium),
      );

  TableRow _compareRow(BuildContext context, String name, double a, double? b,
      {bool bold = false}) {
    final style = TextStyle(fontWeight: bold ? FontWeight.w700 : null);
    String pct = '';
    Color? color;
    if (b != null && b > 0) {
      final d = (a - b) / b * 100;
      pct = '${d >= 0 ? '+' : ''}${d.toStringAsFixed(0)}%';
      color = d > 10 ? Theme.of(context).colorScheme.error : (d < -10 ? Colors.green.shade600 : null);
    }
    return TableRow(children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(name, style: style)),
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(money(a, short: true), textAlign: TextAlign.end, style: style)),
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(b == null ? '' : money(b, short: true), textAlign: TextAlign.end, style: style)),
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(pct, textAlign: TextAlign.end, style: style.copyWith(color: color))),
    ]);
  }

  Widget _fuelCard(BuildContext context, List<MonthSummary> months) {
    final rows = [
      for (final m in months)
        (m.month, m.byCategory[Cat.fuel] ?? 0, m.countByCategory[Cat.fuel] ?? 0)
    ].where((r) => r.$3 > 0).toList();
    if (rows.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: 'Automobil – combustibil',
      child: Column(children: [
        for (final r in rows)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.local_gas_station),
            title: Text(monthYear(r.$1)),
            subtitle: Text('${r.$3} alimentări · medie ${money(r.$2 / r.$3)}'),
            trailing: Text(money(r.$2), style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }
}
