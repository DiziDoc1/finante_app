import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/text_utils.dart';
import '../../ui/common.dart';
import '../import/import_actions.dart';
import '../stats/stats_service.dart';
import 'transaction_edit_sheet.dart';

/// Filtrul de categorie poate fi setat și din alte ecrane (ex. Panou).
class TxnCategoryFilter extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? id) => state = id;
}

final txnCategoryFilterProvider =
    NotifierProvider<TxnCategoryFilter, String?>(TxnCategoryFilter.new);

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _query = '';
  bool _allMonths = false;

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider);
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final catMap = {for (final c in cats) c.id: c};
    final month = ref.watch(selectedMonthProvider);
    final catFilter = ref.watch(txnCategoryFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tranzacții'),
        actions: [
          if (!_allMonths) const MonthSelector(),
          IconButton(
            tooltip: _allMonths ? 'Doar luna selectată' : 'Toate lunile',
            icon: Icon(_allMonths ? Icons.calendar_month : Icons.all_inclusive),
            onPressed: () => setState(() => _allMonths = !_allMonths),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMenu(context),
        icon: const Icon(Icons.add),
        label: const Text('Adaugă'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(children: [
            Expanded(
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Caută comerciant, descriere, notă…',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(width: 8),
            _CategoryFilterButton(
              categories: cats,
              selected: catFilter,
              onSelected: (id) => ref.read(txnCategoryFilterProvider.notifier).set(id),
            ),
          ]),
        ),
        Expanded(
          child: txAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Eroare: $e')),
            data: (all) {
              final q = matchForm(_query);
              final filtered = all.where((t) {
                if (!_allMonths &&
                    (t.date.isBefore(month) || !t.date.isBefore(nextMonth(month)))) {
                  return false;
                }
                if (catFilter != null &&
                    t.categoryId != catFilter &&
                    catMap[t.categoryId]?.parentId != catFilter) {
                  return false;
                }
                if (q.isNotEmpty) {
                  final hay = matchForm('${t.merchant} ${t.description} ${t.note ?? ''}');
                  if (!hay.contains(q)) return false;
                }
                return true;
              }).toList();

              if (all.isEmpty) {
                return EmptyState(
                  icon: Icons.receipt_long,
                  title: 'Nicio tranzacție încă',
                  message: 'Importă extrasul PDF din aplicația maib'
                      '${isDesktop ? '' : ' sau activează citirea notificărilor din Setări'}.',
                  action: FilledButton.icon(
                    onPressed: () => pickAndImportStatement(context, ref),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('Importă extras PDF'),
                  ),
                );
              }
              if (filtered.isEmpty) {
                return const EmptyState(
                  icon: Icons.filter_alt_off,
                  title: 'Nimic găsit',
                  message: 'Schimbă luna, filtrul sau căutarea.',
                );
              }

              final total = filtered.fold<double>(0, (a, t) => a + t.amount);
              final rows = <Object>[];
              DateTime? lastDay;
              for (final t in filtered) {
                final d = DateTime(t.date.year, t.date.month, t.date.day);
                if (lastDay != d) {
                  rows.add(d);
                  lastDay = d;
                }
                rows.add(t);
              }
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Row(children: [
                    Text('${filtered.length} tranzacții',
                        style: Theme.of(context).textTheme.bodySmall),
                    const Spacer(),
                    Text('Sold net: ', style: Theme.of(context).textTheme.bodySmall),
                    AmountText(total, style: Theme.of(context).textTheme.bodyMedium),
                  ]),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final r = rows[i];
                      if (r is DateTime) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Text(dayHeader(r),
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.primary)),
                        );
                      }
                      final t = r as Txn;
                      return TransactionTile(txn: t, categories: catMap);
                    },
                  ),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }

  void _showAddMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text('Importă extras maib (PDF)'),
            subtitle: const Text('Din aplicația maib: Cont → Extras → PDF'),
            onTap: () {
              Navigator.pop(ctx);
              pickAndImportStatement(context, ref);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: const Text('Adaugă manual'),
            subtitle: const Text('Ex. o plată cash'),
            onTap: () {
              Navigator.pop(ctx);
              showTransactionEditor(context, ref, null);
            },
          ),
        ]),
      ),
    );
  }
}

class TransactionTile extends ConsumerWidget {
  final Txn txn;
  final Map<String, Category> categories;
  const TransactionTile({super.key, required this.txn, required this.categories});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = categories[txn.categoryId];
    final sub = <String>[
      categoryPath(categories, txn.categoryId),
      if (txn.originalCurrency != null && txn.originalCurrency != txn.currency)
        '${txn.originalAmount?.abs().toStringAsFixed(2)} ${txn.originalCurrency}',
      if (txn.note != null && txn.note!.isNotEmpty) txn.note!,
    ];
    return ListTile(
      leading: CategoryAvatar(c),
      title: Row(children: [
        Flexible(child: Text(txn.merchant, overflow: TextOverflow.ellipsis)),
        if (txn.source == 'notification')
          const Padding(
            padding: EdgeInsets.only(left: 6),
            child: Tooltip(
                message: 'Din notificare (se confirmă la importul extrasului)',
                child: Icon(Icons.notifications_active, size: 14)),
          ),
        if (txn.source == 'manual')
          const Padding(
            padding: EdgeInsets.only(left: 6),
            child: Tooltip(message: 'Adăugată manual', child: Icon(Icons.edit, size: 14)),
          ),
      ]),
      subtitle: Text(sub.join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: AmountText(txn.amount),
      onTap: () => showTransactionEditor(context, ref, txn),
    );
  }
}

class _CategoryFilterButton extends StatelessWidget {
  final List<Category> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;
  const _CategoryFilterButton(
      {required this.categories, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final map = {for (final c in categories) c.id: c};
    return PopupMenuButton<String>(
      tooltip: 'Filtrează după categorie',
      onSelected: (v) => onSelected(v == '__all' ? null : v),
      itemBuilder: (_) => [
        const PopupMenuItem(value: '__all', child: Text('Toate categoriile')),
        for (final c in orderedCategories(categories))
          PopupMenuItem(
            value: c.id,
            child: Padding(
              padding: EdgeInsets.only(left: c.parentId == null ? 0 : 20),
              child: Row(children: [
                CategoryAvatar(c, size: 24),
                const SizedBox(width: 8),
                Text(c.name),
              ]),
            ),
          ),
      ],
      child: Chip(
        avatar: Icon(selected == null ? Icons.filter_list : iconFor(map[selected]?.icon), size: 18),
        label: Text(selected == null ? 'Toate' : (map[selected]?.name ?? '?')),
        onDeleted: selected == null ? null : () => onSelected(null),
      ),
    );
  }
}
