import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/text_utils.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../../ui/motion.dart';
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
      appBar: AppBar(title: Text(tr.categoriesAndBudgets)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref, null, parentId: null),
        icon: const Icon(Icons.add),
        label: Text(tr.category),
      ),
      body: _CategoryList(
        ordered: ordered,
        budgets: budgets,
        onEdit: (c, parentId) => _edit(context, ref, c, parentId: parentId),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Category? c,
      {required String? parentId}) async {
    final db = ref.read(dbProvider);
    final name = TextEditingController(text: c?.label ?? '');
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
              ? (parentId == null ? tr.newCategory : tr.newSubcategory)
              : tr.editCategory),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: name,
                autofocus: c == null,
                decoration: InputDecoration(labelText: tr.nameLabel),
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
                  decoration: InputDecoration(
                      labelText: tr.monthlyBudgetLabel,
                      helperText: tr.monthlyBudgetHelp),
                ),
              ],
            ]),
          ),
          actions: [
            if (c != null && !const [Cat.other, Cat.income, Cat.transfer].contains(c.id))
              TextButton(
                  onPressed: () => Navigator.pop(ctx, 'delete'), child: Text(tr.delete)),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
            FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: Text(tr.save)),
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
      name: Value(c?.nameFromInput(name.text.trim()) ?? name.text.trim()),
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

/// Lista categoriilor: subcategoriile se desfac lin sub părinte (săgeata),
/// iar apăsarea pe rând deschide editarea.
class _CategoryList extends StatefulWidget {
  final List<Category> ordered;
  final Map<String, double> budgets;
  final void Function(Category? c, String? parentId) onEdit;
  const _CategoryList({required this.ordered, required this.budgets, required this.onEdit});

  @override
  State<_CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends State<_CategoryList> {
  final _open = <String>{};

  Widget _tile(Category c, {required bool hasChildren}) {
    final open = _open.contains(c.id);
    return ListTile(
      contentPadding: EdgeInsets.only(left: c.parentId == null ? 16 : 48, right: 8),
      leading: CategoryAvatar(c, size: c.parentId == null ? 40 : 32),
      title: Text(c.label, style: TextStyle(fontWeight: c.parentId == null ? FontWeight.w600 : null)),
      subtitle: Text([
        if (c.kind == 'income') tr.kindIncome,
        if (c.kind == 'transfer') tr.kindTransfer,
        if (widget.budgets[c.id] != null)
          tr.budgetPerMonth(money(widget.budgets[c.id]!, short: true)),
      ].join(' · ')),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (c.parentId == null && c.kind == 'expense')
          IconButton(
            tooltip: tr.addSubcategory,
            icon: const Icon(Icons.subdirectory_arrow_right),
            onPressed: () => widget.onEdit(null, c.id),
          ),
        if (hasChildren)
          IconButton(
            icon: AnimatedRotation(
              turns: open ? 0.5 : 0,
              duration: motionDuration(context, Motion.medium),
              curve: Motion.enter,
              child: const Icon(Icons.expand_more),
            ),
            onPressed: () {
              selectionHaptic();
              setState(() => open ? _open.remove(c.id) : _open.add(c.id));
            },
          ),
      ]),
      onTap: () => widget.onEdit(c, c.parentId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parents = widget.ordered.where((c) => c.parentId == null);
    return ListView(padding: const EdgeInsets.only(bottom: 88), children: [
      Padding(padding: const EdgeInsets.all(16), child: Text(tr.categoriesHelp)),
      for (final p in parents) ...[
        () {
          final children = widget.ordered.where((c) => c.parentId == p.id).toList();
          return Column(children: [
            _tile(p, hasChildren: children.isNotEmpty),
            AnimatedSize(
              duration: motionDuration(context, Motion.medium),
              curve: Motion.enter,
              alignment: Alignment.topCenter,
              child: !_open.contains(p.id)
                  ? const SizedBox(width: double.infinity)
                  : Column(children: [
                      for (final (i, c) in children.indexed)
                        FadeSlideIn(index: i, child: _tile(c, hasChildren: false)),
                    ]),
            ),
          ]);
        }(),
      ],
    ]);
  }
}
