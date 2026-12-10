import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../core/text_utils.dart';
import '../../ui/common.dart';

class RulesScreen extends ConsumerStatefulWidget {
  const RulesScreen({super.key});

  @override
  ConsumerState<RulesScreen> createState() => _RulesScreenState();
}

class _RulesScreenState extends ConsumerState<RulesScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(rulesProvider).value ?? const [];
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final catMap = {for (final c in cats) c.id: c};
    final q = matchForm(_q);
    final filtered = rules
        .where((r) =>
            q.isEmpty ||
            matchForm(r.pattern).contains(q) ||
            matchForm(catMap[r.categoryId]?.name ?? '').contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reguli de categorizare'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final n = await ref.read(dbProvider).recategorizeAll();
              if (context.mounted) showSnack(context, 'Am recategorisit $n tranzacții.');
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Re-aplică'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, null, cats),
        icon: const Icon(Icons.add),
        label: const Text('Regulă'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Caută text sau categorie',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('Dacă descrierea tranzacției conține textul (cuvânt întreg, fără '
              'diacritice), tranzacția primește categoria. Regulile tale au prioritate '
              'peste cele implicite.'),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final r = filtered[i];
              return ListTile(
                leading: CategoryAvatar(catMap[r.categoryId], size: 32),
                title: Text(r.isRegex ? 'regex: ${r.pattern}' : r.pattern),
                subtitle: Text('${categoryPath(catMap, r.categoryId)} · '
                    '${r.fromUser ? 'regula ta' : 'implicită'} · prioritate ${r.priority}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => ref
                      .read(dbProvider)
                      .saveRule(r.toCompanion(false).copyWith(deleted: const Value(true))),
                ),
                onTap: () => _edit(context, r, cats),
              );
            },
          ),
        ),
      ]),
    );
  }

  Future<void> _edit(BuildContext context, CategoryRule? r, List<Category> cats) async {
    final pattern = TextEditingController(text: r?.pattern ?? '');
    var categoryId = r?.categoryId ?? cats.first.id;
    var isRegex = r?.isRegex ?? false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(r == null ? 'Regulă nouă' : 'Editează regula'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: pattern,
              autofocus: true,
              decoration: const InputDecoration(
                  labelText: 'Textul căutat', hintText: 'ex. DECATHLON'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: categoryId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categorie'),
              items: [
                for (final c in orderedCategories(cats))
                  DropdownMenuItem(
                    value: c.id,
                    child: Padding(
                      padding: EdgeInsets.only(left: c.parentId == null ? 0 : 16),
                      child: Text(c.name),
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => categoryId = v ?? categoryId),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: isRegex,
              onChanged: (v) => setState(() => isRegex = v ?? false),
              title: const Text('Expresie regulată (avansat)'),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Anulează')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvează')),
          ],
        ),
      ),
    );
    if (ok != true || pattern.text.trim().isEmpty) return;
    if (isRegex) {
      try {
        RegExp(pattern.text.trim());
      } catch (_) {
        if (context.mounted) showSnack(context, 'Expresie regulată invalidă.', error: true);
        return;
      }
    }
    await ref.read(dbProvider).saveRule(CategoryRulesCompanion(
          id: Value(r?.id ?? newId()),
          pattern: Value(pattern.text.trim()),
          isRegex: Value(isRegex),
          categoryId: Value(categoryId),
          priority: Value(r?.priority ?? 60),
          fromUser: const Value(true),
          deleted: const Value(false),
        ));
  }
}
