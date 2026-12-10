import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import 'add_food_sheet.dart';
import 'nutrition_providers.dart';
import 'nutrition_service.dart';

const activityLevels = [1.2, 1.375, 1.55, 1.725];
const paces = [0.0, 0.25, 0.5, 0.75];

String activityLabel(double a) => switch (a) {
      1.375 => tr.activityLight,
      1.55 => tr.activityModerate,
      1.725 => tr.activityHigh,
      _ => tr.activitySedentary,
    };

/// Profilul pentru ținta de calorii și alimentele adăugate de utilizator.
class NutritionProfileScreen extends ConsumerStatefulWidget {
  const NutritionProfileScreen({super.key});

  @override
  ConsumerState<NutritionProfileScreen> createState() => _NutritionProfileScreenState();
}

class _NutritionProfileScreenState extends ConsumerState<NutritionProfileScreen> {
  String _sex = 'male';
  final _birthYear = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _target = TextEditingController();
  double _activity = 1.2;
  double _pace = 0.5;
  bool _loaded = false;

  void _load(NutritionProfile? p, BodyWeight? w) {
    if (_loaded) return;
    _loaded = true;
    if (w != null) _weight.text = fmtNum(w.kg);
    if (p == null) return;
    _sex = p.sex;
    _birthYear.text = '${p.birthYear}';
    _height.text = fmtNum(p.heightCm);
    _activity = activityLevels.contains(p.activity) ? p.activity : 1.2;
    _pace = paces.contains(p.paceKg) ? p.paceKg : 0.5;
    if (p.targetKg != null) _target.text = fmtNum(p.targetKg!);
  }

  int? get _year {
    final y = int.tryParse(_birthYear.text.trim());
    final now = DateTime.now().year;
    return y != null && y >= now - 100 && y <= now - 14 ? y : null;
  }

  double? _range(TextEditingController c, double min, double max) {
    final v = parseNum(c.text);
    return v != null && v >= min && v <= max ? v : null;
  }

  bool get _valid =>
      _year != null && _range(_height, 120, 230) != null && _range(_weight, 30, 300) != null;

  Future<void> _save() async {
    if (!_valid) return;
    final db = ref.read(dbProvider);
    final kg = _range(_weight, 30, 300)!;
    await db.saveProfile(NutritionProfilesCompanion(
      sex: Value(_sex),
      birthYear: Value(_year!),
      heightCm: Value(_range(_height, 120, 230)!),
      activity: Value(_activity),
      targetKg: Value(_range(_target, 30, 300)),
      paceKg: Value(_pace),
      deleted: const Value(false),
    ));
    final last = ref.read(latestWeightProvider);
    if (last == null || (last.kg - kg).abs() >= 0.05) {
      await db.saveWeight(DateTime.now(), kg);
    }
    if (mounted) showSnack(context, tr.profileSaved);
  }

  Widget _field(TextEditingController c, String label, String suffix, {bool decimal = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.,]' : r'[0-9]'))],
          decoration: InputDecoration(labelText: label, suffixText: suffix, border: const OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final weight = ref.watch(latestWeightProvider);
    final target = ref.watch(targetProvider);
    final foods = ref.watch(customFoodsProvider).value ?? const <Food>[];
    if (profile.hasValue && ref.watch(weightsProvider).hasValue) _load(profile.value, weight);

    return Scaffold(
      appBar: AppBar(leading: const HomeButton(), title: Text(tr.navProfile)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SectionCard(
            title: tr.profileTitle,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'male', label: Text(tr.sexMale)),
                  ButtonSegment(value: 'female', label: Text(tr.sexFemale)),
                ],
                selected: {_sex},
                onSelectionChanged: (s) => setState(() => _sex = s.first),
              ),
              const SizedBox(height: 12),
              _field(_birthYear, tr.birthYear, '', decimal: false),
              _field(_height, tr.heightLabel, 'cm'),
              _field(_weight, tr.currentWeight, 'kg'),
              _field(_target, tr.targetWeight, 'kg'),
              DropdownButtonFormField<double>(
                initialValue: _activity,
                decoration: InputDecoration(labelText: tr.activityLabel, border: const OutlineInputBorder()),
                items: [
                  for (final a in activityLevels)
                    DropdownMenuItem(value: a, child: Text(activityLabel(a))),
                ],
                onChanged: (v) => setState(() => _activity = v ?? 1.2),
              ),
              const SizedBox(height: 12),
              Text(tr.paceLabel, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<double>(
                segments: [
                  for (final p in paces)
                    ButtonSegment(value: p, label: Text(p == 0 ? tr.paceKeep : '${p.toString().replaceAll('.', ',')} kg')),
                ],
                selected: {_pace},
                onSelectionChanged: (s) => setState(() => _pace = s.first),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _valid ? _save : null, child: Text(tr.save)),
            ]),
          ),
          if (target != null) _TargetCard(target: target),
          SectionCard(
            title: tr.myFoods,
            child: foods.isEmpty
                ? Text(tr.myFoodsEmpty, style: Theme.of(context).textTheme.bodySmall)
                : Column(children: [
                    for (final f in foods)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(f.name),
                        subtitle: Text(tr.kcalPer100(fmtNum(f.kcal))),
                        trailing: IconButton(
                          tooltip: tr.delete,
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => ref.read(dbProvider).saveFood(
                              f.toCompanion(false).copyWith(deleted: const Value(true))),
                        ),
                      ),
                  ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(tr.nutritionDisclaimer, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  final NutritionTarget target;
  const _TargetCard({required this.target});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SectionCard(
      title: tr.dailyTarget,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${target.kcal.round()} kcal', style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        Text(tr.macrosLine('${target.protein.round()}', '${target.fat.round()}', '${target.carbs.round()}')),
        const SizedBox(height: 8),
        Text(tr.maintenanceLine('${target.maintenance.round()}', '${target.bmr.round()}'), style: t.bodySmall),
        Text(tr.bmiLine(fmtNum(double.parse(target.bmi.toStringAsFixed(1)))), style: t.bodySmall),
        if (target.underweight)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(tr.underweightWarning, style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error)),
          ),
        if (target.clampedToMinimum)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(tr.targetClamped, style: t.bodyMedium),
          ),
      ]),
    );
  }
}
