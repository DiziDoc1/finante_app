import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../../ui/motion.dart';
import '../home/hub_screen.dart' show kg;
import 'add_food_sheet.dart';
import 'nutrition_providers.dart';
import 'nutrition_service.dart';

/// Fila „Greutate”: notare zilnică, grafic cu media pe 7 zile și ținta.
class WeightScreen extends ConsumerWidget {
  const WeightScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref, BodyWeight? last) async {
    final ctrl = TextEditingController(text: last == null ? '' : fmtNum(last.kg));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.addWeight),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: const InputDecoration(suffixText: 'kg', border: OutlineInputBorder()),
          onSubmitted: (s) => Navigator.pop(ctx, parseNum(s)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, parseNum(ctrl.text)), child: Text(tr.save)),
        ],
      ),
    );
    if (v != null && v >= 30 && v <= 300) {
      await ref.read(dbProvider).saveWeight(DateTime.now(), v);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weights = ref.watch(weightsProvider).value ?? const <BodyWeight>[];
    final profile = ref.watch(profileProvider).value;
    final last = weights.isEmpty ? null : weights.last;
    final trend = weightTrend(weights);
    final perWeek = lossPerWeek(weights);
    final targetKg = profile?.targetKg;
    final eta = last == null || targetKg == null
        ? null
        : estimatedTargetDate(trend.last.$2, targetKg,
            perWeek != null && perWeek > 0 ? perWeek : (profile?.paceKg ?? 0));

    return Scaffold(
      appBar: AppBar(leading: const HomeButton(), title: Text(tr.navWeight)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _add(context, ref, last),
        icon: const Icon(Icons.add),
        label: Text(tr.addWeight),
      ),
      body: weights.isEmpty
          ? EmptyState(icon: Icons.monitor_weight, title: tr.noWeightsTitle, message: tr.noWeightsBody)
          : ListView(
              padding: const EdgeInsets.only(bottom: 96),
              children: [
                SectionCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(kg(last!.kg),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
                    Text(tr.weightTrendLine(kg(trend.last.$2))),
                    if (perWeek != null)
                      Text(perWeek >= 0
                          ? tr.weightLossRate(fmtNum(double.parse(perWeek.toStringAsFixed(2))))
                          : tr.weightGainRate(fmtNum(double.parse((-perWeek).toStringAsFixed(2))))),
                    if (targetKg != null)
                      Text(eta == null
                          ? tr.targetWeightLine(kg(targetKg))
                          : tr.targetEta(kg(targetKg), dateShort(eta))),
                  ]),
                ),
                if (weights.length >= 2)
                  SectionCard(
                    title: tr.weightChart,
                    child: SizedBox(
                      height: 220,
                      child: ChartReveal(
                        dataKey: weights.length,
                        builder: (context, t) =>
                            _WeightChart(weights: weights, trend: trend, targetKg: targetKg, reveal: t),
                      ),
                    ),
                  ),
                SectionCard(
                  title: tr.weightHistory,
                  child: Column(children: [
                    for (final w in weights.reversed.take(60))
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(kg(w.kg)),
                        subtitle: Text(dateShort(w.date)),
                        trailing: IconButton(
                          tooltip: tr.delete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => ref.read(dbProvider).deleteWeight(w),
                        ),
                      ),
                  ]),
                ),
              ],
            ),
    );
  }
}

class _WeightChart extends StatelessWidget {
  final List<BodyWeight> weights;
  final List<(DateTime, double)> trend;
  final double? targetKg;

  /// 0 → 1: cât din linie e desenat (de la stânga la dreapta).
  final double reveal;
  const _WeightChart(
      {required this.weights, required this.trend, required this.targetKg, this.reveal = 1});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final start = weights.first.date;
    double x(DateTime d) => d.difference(start).inDays.toDouble();
    final values = [...weights.map((w) => w.kg), ?targetKg];
    final minY = values.reduce((a, b) => a < b ? a : b) - 1;
    final maxY = values.reduce((a, b) => a > b ? a : b) + 1;
    // Linia se desenează de la stânga la dreapta: doar punctele până la
    // [reveal] din intervalul de timp.
    final maxX = x(weights.last.date);
    bool shown(DateTime d) => maxX == 0 || x(d) <= maxX * reveal + 0.001;
    return LineChart(
        duration: reveal < 1 ? Duration.zero : motionDuration(context, Motion.medium),
        LineChartData(
      minX: 0,
      maxX: maxX,
      minY: minY.floorToDouble(),
      maxY: maxY.ceilToDouble(),
      gridData: const FlGridData(drawVerticalLine: false),
      borderData: FlBorderData(show: false),
      extraLinesData: ExtraLinesData(horizontalLines: [
        if (targetKg != null)
          HorizontalLine(y: targetKg!, color: Colors.green, strokeWidth: 1.5, dashArray: [6, 4]),
      ]),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 28,
            interval: (x(weights.last.date) / 4).clamp(1, 1000).toDouble(),
            getTitlesWidget: (v, meta) {
              final d = start.add(Duration(days: v.round()));
              return SideTitleWidget(
                meta: meta,
                child: Text('${d.day}.${d.month.toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.bodySmall),
              );
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 36,
            getTitlesWidget: (v, meta) => SideTitleWidget(
              meta: meta,
              child: Text(v.toStringAsFixed(0), style: Theme.of(context).textTheme.bodySmall),
            ),
          ),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: [for (final w in weights) if (shown(w.date)) FlSpot(x(w.date), w.kg)],
          color: scheme.outline,
          barWidth: 0,
          dotData: const FlDotData(show: true),
        ),
        LineChartBarData(
          spots: [for (final t in trend) if (shown(t.$1)) FlSpot(x(t.$1), t.$2)],
          color: scheme.primary,
          barWidth: 3,
          isCurved: true,
          dotData: const FlDotData(show: false),
        ),
      ],
    ));
  }
}
