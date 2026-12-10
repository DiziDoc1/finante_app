import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import 'food_catalog.dart';
import 'nutrition_providers.dart';

String mealLabel(String meal) => switch (meal) {
      'breakfast' => tr.mealBreakfast,
      'lunch' => tr.mealLunch,
      'dinner' => tr.mealDinner,
      _ => tr.mealSnack,
    };

/// Numere scrise cu virgulă sau punct.
double? parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

String fmtNum(double v) =>
    (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1)).replaceAll('.', ',');

/// Caută un aliment și îl adaugă la [meal] în ziua [day].
Future<void> showAddFoodSheet(BuildContext context, DateTime day, String meal) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _AddFoodSheet(day: day, meal: meal),
    );

class _AddFoodSheet extends ConsumerStatefulWidget {
  final DateTime day;
  final String meal;
  const _AddFoodSheet({required this.day, required this.meal});

  @override
  ConsumerState<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends ConsumerState<_AddFoodSheet> {
  String _query = '';

  Future<void> _pick(FoodItem food) async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _QuantityDialog(food: food, day: widget.day, meal: widget.meal),
    );
    if (added == true && mounted) Navigator.pop(context);
  }

  Future<void> _newFood() async {
    final food = await showDialog<FoodItem>(
      context: context,
      builder: (_) => CustomFoodDialog(initialName: _query),
    );
    if (food != null && mounted) await _pick(food);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final usage = ref.watch(foodUsageProvider);
    final results = catalog?.search(_query, usage: usage).take(60).toList() ?? const [];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(children: [
              Expanded(
                child: Text(tr.addFoodTo(mealLabel(widget.meal)),
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              TextButton.icon(
                onPressed: _newFood,
                icon: const Icon(Icons.add),
                label: Text(tr.newFood),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: tr.searchFoodHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: catalog == null
                ? const Center(child: CircularProgressIndicator())
                : results.isEmpty
                    ? Center(
                        child: TextButton.icon(
                          onPressed: _newFood,
                          icon: const Icon(Icons.add),
                          label: Text(tr.foodNotFoundAdd(_query)),
                        ),
                      )
                    : ListView.builder(
                        itemCount: results.length,
                        itemBuilder: (_, i) {
                          final f = results[i];
                          return ListTile(
                            title: Text(f.name),
                            subtitle: Text([
                              tr.kcalPer100(fmtNum(f.kcal)),
                              if (f.unitName != null && f.unitGrams != null)
                                '${f.unitName} ≈ ${fmtNum(f.unitGrams!)} g',
                              if (f.custom) tr.myFood,
                            ].join(' · ')),
                            trailing: (usage[f.id] ?? 0) > 0 ? const Icon(Icons.history, size: 18) : null,
                            onTap: () => _pick(f),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}

/// Cantitatea: în grame sau în porții („2 buc.”), cu caloriile calculate live.
class _QuantityDialog extends ConsumerStatefulWidget {
  final FoodItem food;
  final DateTime day;
  final String meal;
  const _QuantityDialog({required this.food, required this.day, required this.meal});

  @override
  ConsumerState<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends ConsumerState<_QuantityDialog> {
  late bool _units = widget.food.unitGrams != null;
  late final _ctrl = TextEditingController(text: _units ? '1' : '100');

  double get _grams {
    final v = parseNum(_ctrl.text) ?? 0;
    return _units ? v * widget.food.unitGrams! : v;
  }

  Future<void> _save() async {
    final g = _grams;
    if (g <= 0) return;
    final n = widget.food.forGrams(g);
    await ref.read(dbProvider).saveFoodEntry(FoodEntriesCompanion.insert(
          id: newId(),
          date: widget.day,
          meal: widget.meal,
          foodId: widget.food.id,
          name: widget.food.name,
          grams: g,
          kcal: n.kcal,
          protein: Value(n.protein),
          fat: Value(n.fat),
          carbs: Value(n.carbs),
          updatedAt: 0,
        ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final n = f.forGrams(_grams);
    return AlertDialog(
      title: Text(f.name),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (f.unitGrams != null)
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text('${f.unitName} (${fmtNum(f.unitGrams!)} g)')),
              const ButtonSegment(value: false, label: Text('g')),
            ],
            selected: {_units},
            onSelectionChanged: (s) => setState(() {
              final grams = _grams;
              _units = s.first;
              _ctrl.text = fmtNum(_units ? grams / f.unitGrams! : grams);
            }),
          ),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(
            labelText: _units ? tr.quantityUnits : tr.quantityGrams,
            suffixText: _units ? f.unitName : 'g',
            border: const OutlineInputBorder(),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 12),
        Text('${fmtNum(n.kcal.roundToDouble())} kcal',
            style: Theme.of(context).textTheme.headlineSmall),
        Text(tr.macrosLine(fmtNum(n.protein), fmtNum(n.fat), fmtNum(n.carbs))),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr.cancel)),
        FilledButton(onPressed: _grams > 0 ? _save : null, child: Text(tr.add)),
      ],
    );
  }
}

/// Un aliment nou, cu valorile de pe etichetă (la 100 g).
class CustomFoodDialog extends ConsumerStatefulWidget {
  final String initialName;
  const CustomFoodDialog({super.key, this.initialName = ''});

  @override
  ConsumerState<CustomFoodDialog> createState() => _CustomFoodDialogState();
}

class _CustomFoodDialogState extends ConsumerState<CustomFoodDialog> {
  late final _name = TextEditingController(text: widget.initialName);
  final _kcal = TextEditingController();
  final _protein = TextEditingController();
  final _fat = TextEditingController();
  final _carbs = TextEditingController();
  final _unitName = TextEditingController();
  final _unitGrams = TextEditingController();

  bool get _valid => _name.text.trim().isNotEmpty && (parseNum(_kcal.text) ?? -1) >= 0;

  Future<void> _save() async {
    if (!_valid) return;
    final unitGrams = parseNum(_unitGrams.text);
    final unitName = _unitName.text.trim();
    final hasUnit = unitName.isNotEmpty && unitGrams != null && unitGrams > 0;
    final id = newId();
    final item = FoodItem(
      id: id,
      name: _name.text.trim(),
      kcal: parseNum(_kcal.text)!,
      protein: parseNum(_protein.text) ?? 0,
      fat: parseNum(_fat.text) ?? 0,
      carbs: parseNum(_carbs.text) ?? 0,
      unitName: hasUnit ? unitName : null,
      unitGrams: hasUnit ? unitGrams : null,
      custom: true,
    );
    await ref.read(dbProvider).saveFood(FoodsCompanion.insert(
          id: id,
          name: item.name,
          kcal: item.kcal,
          protein: Value(item.protein),
          fat: Value(item.fat),
          carbs: Value(item.carbs),
          unitName: Value(item.unitName),
          unitGrams: Value(item.unitGrams),
          updatedAt: 0,
        ));
    if (mounted) Navigator.pop(context, item);
  }

  Widget _num(TextEditingController c, String label, {String? suffix}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: InputDecoration(
              labelText: label, suffixText: suffix, border: const OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr.newFood),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: _name,
              decoration: InputDecoration(labelText: tr.foodName, border: const OutlineInputBorder()),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Text(tr.valuesPer100Hint, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          _num(_kcal, tr.kcalLabel, suffix: 'kcal'),
          _num(_protein, tr.proteinLabel, suffix: 'g'),
          _num(_fat, tr.fatLabel, suffix: 'g'),
          _num(_carbs, tr.carbsLabel, suffix: 'g'),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _unitName,
                decoration: InputDecoration(
                    labelText: tr.portionName, hintText: tr.portionNameHint, border: const OutlineInputBorder()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: _num(_unitGrams, tr.portionGrams, suffix: 'g')),
          ]),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr.cancel)),
        FilledButton(onPressed: _valid ? _save : null, child: Text(tr.save)),
      ],
    );
  }
}
