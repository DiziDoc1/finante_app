import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/text_utils.dart';
import '../../ui/common.dart';
import 'defaults.dart';

const _palette = [
  0xFF43A047, 0xFF1E88E5, 0xFFFB8C00, 0xFF8E24AA, 0xFF00897B, 0xFFE53935,
  0xFF6D4C41, 0xFF3949AB, 0xFFC0CA33, 0xFFD81B60, 0xFF546E7A, 0xFF757575,
];

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final budgets = {
      for (final b in ref.watch(budgetsProvider).value ?? const <Budget>[])
        b.categoryId: b.monthlyLimit
    };
    final ordered = orderedCategories(cats);
    return Scaffold(
      appBar: AppBar(title: const Text('Categorii și bugete')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref, null, parentId: null),
        icon: const Icon(Icons.add),
        label: const Text('Categorie'),
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 88), children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('Atinge o categorie ca s-o redenumești, să-i schimbi culoarea sau '
              'să-i setezi un buget lunar. Categoriile „Venituri” și „Transferuri” nu '
              'intră în totalul cheltuielilor.'),
        ),
        for (final c in ordered)
          ListTile(
            contentPadding: EdgeInsets.only(left: c.parentId == null ? 16 : 48, right: 8),
            leading: CategoryAvatar(c, size: c.parentId == null ? 40 : 32),
            title: Text(c.name,
                style: TextStyle(fontWeight: c.parentId == null ? FontWeight.w600 : null)),
            subtitle: Text([
              if (c.kind == 'income') 'venit',
              if (c.kind == 'transfer') 'transfer (exclus din cheltuieli)',
              if (budgets[c.id] != null) 'buget ${money(budgets[c.id]!, short: true)}/lună',
            ].join(' · ')),
            trailing: c.parentId == null && c.kind == 'expense'
                ? IconButton(
                    tooltip: 'Adaugă subcategorie',
                    icon: const Icon(Icons.subdirectory_arrow_right),
                    onPressed: () => _edit(context, ref, null, parentId: c.id),
                  )
                : null,
            onTap: () => _edit(context, ref, c, parentId: c.parentId),
          ),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Category? c,
      {required String? parentId}) async {
    final db = ref.read(dbProvider);
    final name = TextEditingController(text: c?.name ?? '');
    final budgets = await db.allBudgets();
    final existingBudget = budgets.where((b) => b.categoryId == c?.id).firstOrNull;
    final budget = TextEditingController(
        text: existingBudget == null ? '' : existingBudget.monthlyLimit.toStringAsFixed(0));
    var color = c?.color ?? _palette[DateTime.now().millisecond % _palette.length];
    var icon = c?.icon ?? 'category';
    if (!context.mounted) return;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(c == null
              ? (parentId == null ? 'Categorie nouă' : 'Subcategorie nouă')
              : 'Editează categoria'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: name,
                autofocus: c == null,
                decoration: const InputDecoration(labelText: 'Nume'),
              ),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final p in _palette)
                  InkWell(
                    onTap: () => setState(() => color = p),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Color(p),
                      child: color == p
                          ? const Icon(Icons.check, size: 16, color: Colors.white)
                          : null,
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              Wrap(spacing: 4, runSpacing: 4, children: [
                for (final e in categoryIcons.entries)
                  IconButton(
                    isSelected: icon == e.key,
                    onPressed: () => setState(() => icon = e.key),
                    icon: Icon(e.value, color: icon == e.key ? Color(color) : null),
                  ),
              ]),
              if ((c?.kind ?? 'expense') == 'expense') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: budget,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Buget lunar (lei, opțional)',
                      helperText: 'Primești un avertisment la 80% și la depășire.'),
                ),
              ],
            ]),
          ),
          actions: [
            if (c != null && !const [Cat.other, Cat.income, Cat.transfer].contains(c.id))
              TextButton(
                  onPressed: () => Navigator.pop(ctx, 'delete'), child: const Text('Șterge')),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anulează')),
            FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: const Text('Salvează')),
          ],
        ),
      ),
    );

    if (result == 'delete' && c != null) {
      await db.deleteCategory(c);
      return;
    }
    if (result != 'save' || name.text.trim().isEmpty) return;
    final id = c?.id ?? newId();
    var sortOrder = c?.sortOrder;
    if (sortOrder == null) {
      final all = await db.allCategories();
      final siblings = all.where((x) => x.parentId == parentId).map((x) => x.sortOrder);
      final base = parentId == null ? 0 : (all.firstWhere((x) => x.id == parentId).sortOrder);
      sortOrder = (siblings.isEmpty ? base : siblings.reduce((a, b) => a > b ? a : b)) + 1;
    }
    await db.saveCategory(CategoriesCompanion(
      id: Value(id),
      name: Value(name.text.trim()),
      parentId: Value(parentId),
      kind: Value(c?.kind ?? 'expense'),
      color: Value(color),
      icon: Value(icon),
      sortOrder: Value(sortOrder),
      deleted: const Value(false),
    ));
    final b = parseLocaleAmount(budget.text);
    if (b != existingBudget?.monthlyLimit) {
      await db.saveBudget(id, b);
    }
  }
}
