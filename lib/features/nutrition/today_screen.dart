import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../../ui/motion.dart';
import 'add_food_sheet.dart';
import 'nutrition_providers.dart';
import 'nutrition_service.dart';

/// Fila „Azi”: caloriile rămase, macronutrienții și mesele zilei.
class TodayScreen extends ConsumerWidget {
  final ValueChanged<int> onNavigate;
  const TodayScreen({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final entries = ref.watch(dayEntriesProvider).value ?? const <FoodEntry>[];
    final target = ref.watch(targetProvider);
    final profile = ref.watch(profileProvider);
    final weight = ref.watch(latestWeightProvider);
    final totals = DayTotals.of(entries);

    return Scaffold(
      appBar: AppBar(
        leading: const HomeButton(),
        title: Text(tr.navToday),
        actions: const [_DaySelector(), SizedBox(width: 8)],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          final ctrl = ref.read(selectedDayProvider.notifier);
          if (v > 300) {
            selectionHaptic();
            ctrl.shift(-1);
          } else if (v < -300 && day.isBefore(dayOf(DateTime.now()))) {
            selectionHaptic();
            ctrl.shift(1);
          }
        },
        child: DirectionalSwitcher(
          switchKey: day,
          direction: ref.read(selectedDayProvider.notifier).direction,
          child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (profile.hasValue && (profile.value == null || weight == null))
            Card(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.person),
                title: Text(tr.profileNeededTitle),
                subtitle: Text(tr.profileNeededBody),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => onNavigate(4),
              ),
            ),
          _SummaryCard(totals: totals, target: target),
          for (final meal in meals)
            _MealCard(
              meal: meal,
              day: day,
              entries: entries.where((e) => e.meal == meal).toList(),
            ),
        ],
      ),
        ),
      ),
    );
  }
}

class _DaySelector extends ConsumerWidget {
  const _DaySelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final ctrl = ref.read(selectedDayProvider.notifier);
    final today = dayOf(DateTime.now());
    final label = day == today
        ? tr.today
        : day == today.subtract(const Duration(days: 1))
            ? tr.yesterday
            : dateShort(day);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
          onPressed: () {
            selectionHaptic();
            ctrl.shift(-1);
          },
          icon: const Icon(Icons.chevron_left)),
      InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () async {
          final picked = await showDatePicker(
            context: context,
            initialDate: day,
            firstDate: DateTime(2020),
            lastDate: today,
          );
          if (picked != null) ctrl.set(picked);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: DirectionalSwitcher(
            switchKey: day,
            direction: ctrl.direction,
            offset: 0.4,
            child: Text(label, style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
      ),
      IconButton(
        onPressed: day.isBefore(today)
            ? () {
                selectionHaptic();
                ctrl.shift(1);
              }
            : null,
        icon: const Icon(Icons.chevron_right),
      ),
    ]);
  }
}

class _SummaryCard extends StatelessWidget {
  final DayTotals totals;
  final NutritionTarget? target;
  const _SummaryCard({required this.totals, required this.target});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final goal = target?.kcal;
    final left = goal == null ? null : goal - totals.kcal;
    final over = left != null && left < 0;
    return SectionCard(
      child: Row(children: [
        SizedBox(
          width: 120,
          height: 120,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: goal == null || goal <= 0 ? 0 : (totals.kcal / goal).clamp(0, 1)),
                duration: motionDuration(context, Motion.chart),
                curve: Motion.playful,
                builder: (_, v, _) => CircularProgressIndicator(
                  value: v.clamp(0, 1),
                  strokeWidth: 10,
                  strokeCap: StrokeCap.round,
                  backgroundColor: scheme.surfaceContainerHighest,
                  color: over ? scheme.error : scheme.primary,
                ),
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedNumber(
                  value: totals.kcal,
                  format: (v) => fmtNum(v.roundToDouble()),
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              Text(goal == null ? 'kcal' : '/ ${fmtNum(goal.roundToDouble())}', style: t.bodySmall),
            ]),
          ]),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              left == null
                  ? tr.kcalEaten(fmtNum(totals.kcal.roundToDouble()))
                  : over
                      ? tr.kcalOver(fmtNum((-left).roundToDouble()))
                      : tr.kcalLeft(fmtNum(left.roundToDouble())),
              style: t.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600, color: over ? scheme.error : null),
            ),
            const SizedBox(height: 10),
            _MacroBar(label: tr.proteinLabel, value: totals.protein, goal: target?.protein, color: Colors.red.shade400),
            _MacroBar(label: tr.fatLabel, value: totals.fat, goal: target?.fat, color: Colors.amber.shade700),
            _MacroBar(label: tr.carbsLabel, value: totals.carbs, goal: target?.carbs, color: Colors.blue.shade400),
          ]),
        ),
      ]),
    );
  }
}

class _MacroBar extends StatelessWidget {
  final String label;
  final double value;
  final double? goal;
  final Color color;
  const _MacroBar({required this.label, required this.value, required this.goal, required this.color});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          goal == null
              ? '$label ${value.round()} g'
              : '$label ${value.round()} / ${goal!.round()} g',
          style: t.bodySmall,
        ),
        const SizedBox(height: 2),
        TweenAnimationBuilder<double>(
          tween: Tween(end: goal == null || goal! <= 0 ? 0 : (value / goal!).clamp(0, 1)),
          duration: motionDuration(context, Motion.chart),
          curve: Motion.enter,
          builder: (_, v, _) => LinearProgressIndicator(
            value: v,
            color: color,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ]),
    );
  }
}

class _MealCard extends ConsumerWidget {
  final String meal;
  final DateTime day;
  final List<FoodEntry> entries;
  const _MealCard({required this.meal, required this.day, required this.entries});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kcal = DayTotals.of(entries).kcal;
    return SectionCard(
      title: entries.isEmpty ? mealLabel(meal) : '${mealLabel(meal)} · ${fmtNum(kcal.roundToDouble())} kcal',
      trailing: IconButton(
        tooltip: tr.add,
        icon: const Icon(Icons.add_circle_outline),
        onPressed: () => showAddFoodSheet(context, day, meal),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: AnimatedSize(
        duration: motionDuration(context, Motion.medium),
        curve: Motion.enter,
        alignment: Alignment.topCenter,
        child: entries.isEmpty
          ? Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(tr.mealEmpty, style: Theme.of(context).textTheme.bodySmall),
            )
          : Column(children: [
              for (final e in entries)
                Dismissible(
                  key: ValueKey(e.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 16),
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: const Icon(Icons.delete),
                  ),
                  onDismissed: (_) => ref.read(dbProvider).deleteFoodEntry(e),
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(e.name),
                    subtitle: Text('${fmtNum(e.grams.roundToDouble())} g'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text('${fmtNum(e.kcal.roundToDouble())} kcal'),
                      IconButton(
                        tooltip: tr.delete,
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => ref.read(dbProvider).deleteFoodEntry(e),
                      ),
                    ]),
                  ),
                ),
            ]),
      ),
    );
  }
}
