import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../../ui/motion.dart';
import 'add_food_sheet.dart';
import 'nutrition_providers.dart';
import 'nutrition_service.dart';

/// Fila „Istoric”: calorii pe zile față de țintă și mediile perioadei.
class NutritionHistoryScreen extends ConsumerStatefulWidget {
  const NutritionHistoryScreen({super.key});

  @override
  ConsumerState<NutritionHistoryScreen> createState() => _NutritionHistoryScreenState();
}

class _NutritionHistoryScreenState extends ConsumerState<NutritionHistoryScreen> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(recentEntriesProvider).value ?? const <FoodEntry>[];
    final target = ref.watch(targetProvider);
    final today = dayOf(DateTime.now());
    final days = [for (var i = _days - 1; i >= 0; i--) today.subtract(Duration(days: i))];
    final byDay = totalsByDay(entries);
    final logged = days.where(byDay.containsKey).toList();
    DayTotals avg() {
      if (logged.isEmpty) return const DayTotals();
      final n = logged.length;
      final s = DayTotals.of(entries.where((e) => logged.contains(dayOf(e.date))));
      return DayTotals(kcal: s.kcal / n, protein: s.protein / n, fat: s.fat / n, carbs: s.carbs / n);
    }

    final a = avg();
    final scheme = Theme.of(context).colorScheme;
    final maxKcal = [
      ...days.map((d) => byDay[d]?.kcal ?? 0),
      target?.kcal ?? 0,
    ].reduce((x, y) => x > y ? x : y);

    return Scaffold(
      appBar: AppBar(leading: const HomeButton(), title: Text(tr.navHistory)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 7, label: Text(tr.lastNDays('7'))),
                ButtonSegment(value: 30, label: Text(tr.lastNDays('30'))),
              ],
              selected: {_days},
              onSelectionChanged: (s) {
                selectionHaptic();
                setState(() => _days = s.first);
              },
            ),
          ),
          SectionCard(
            title: tr.kcalPerDay,
            child: SizedBox(
              height: 220,
              child: ChartReveal(
                dataKey: _days,
                builder: (context, t) => BarChart(
                  duration: t < 1 ? Duration.zero : motionDuration(context, Motion.medium),
                  BarChartData(
                maxY: maxKcal <= 0 ? 2000 : maxKcal * 1.15,
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                extraLinesData: ExtraLinesData(horizontalLines: [
                  if (target != null)
                    HorizontalLine(y: target.kcal, color: Colors.green, strokeWidth: 1.5, dashArray: [6, 4]),
                ]),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      getTitlesWidget: (v, meta) => SideTitleWidget(
                        meta: meta,
                        child: Text(v.toStringAsFixed(0), style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (v, meta) {
                        final i = v.toInt();
                        if (i < 0 || i >= days.length) return const SizedBox.shrink();
                        if (_days > 7 && i % 5 != 0 && i != days.length - 1) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          child: Text('${days[i].day}', style: Theme.of(context).textTheme.bodySmall),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < days.length; i++)
                    BarChartGroupData(x: i, barRods: [
                      BarChartRodData(
                        toY: (byDay[days[i]]?.kcal ?? 0) * staggered(t, i, days.length),
                        width: _days > 7 ? 6 : 18,
                        color: target != null && (byDay[days[i]]?.kcal ?? 0) > target.kcal * 1.05
                            ? scheme.error
                            : scheme.primary,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ]),
                ],
              ))),
            ),
          ),
          SectionCard(
            title: tr.periodAverages,
            child: logged.isEmpty
                ? Text(tr.noFoodLogged, style: Theme.of(context).textTheme.bodySmall)
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr.avgKcalLine(fmtNum(a.kcal.roundToDouble()),
                        target == null ? '—' : fmtNum(target.kcal.roundToDouble()))),
                    Text(tr.macrosLine('${a.protein.round()}', '${a.fat.round()}', '${a.carbs.round()}')),
                    Text(tr.daysLogged('${logged.length}', '$_days')),
                  ]),
          ),
        ],
      ),
    );
  }
}
