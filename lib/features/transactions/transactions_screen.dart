import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' show ImageSource;
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/text_utils.dart';
import '../../l10n/l10n.dart';
import '../categories/defaults.dart';
import '../../ui/common.dart';
import '../../ui/motion.dart';
import '../import/import_actions.dart';
import '../import/receipt_scanner.dart';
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

/// Filtru după tip, setat din plăcile de pe Panou: 'expense' | 'income' |
/// 'transfer' (tipul categoriei părinte, ca în statistici).
class TxnKindFilter extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? kind) => state = kind;
}

final txnKindFilterProvider = NotifierProvider<TxnKindFilter, String?>(TxnKindFilter.new);

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _query = '';
  bool _allMonths = false;
  DateTime? _shownMonth;

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider);
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final catMap = {for (final c in cats) c.id: c};
    final month = ref.watch(selectedMonthProvider);
    final catFilter = ref.watch(txnCategoryFilterProvider);
    final kindFilter = ref.watch(txnKindFilterProvider);
    // Lista alunecă în sensul lunii; la schimbarea filtrului doar se estompează.
    final listDirection =
        _shownMonth != null && _shownMonth != month ? ref.read(selectedMonthProvider.notifier).direction : 0;
    _shownMonth = month;
    String kindOf(String? id) {
      final c = catMap[id ?? Cat.other];
      if (c == null) return 'expense';
      return (c.parentId != null ? catMap[c.parentId]?.kind : null) ?? c.kind;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.navTransactions),
        actions: [
          if (!_allMonths) const MonthSelector(),
          IconButton(
            tooltip: _allMonths ? tr.onlySelectedMonth : tr.allMonths,
            icon: Icon(_allMonths ? Icons.calendar_month : Icons.all_inclusive),
            onPressed: () => setState(() => _allMonths = !_allMonths),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMenu(context),
        icon: const Icon(Icons.add),
        label: Text(tr.add),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(children: [
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: tr.searchTxnHint,
                  isDense: true,
                  border: const OutlineInputBorder(),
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
        AnimatedSize(
          duration: motionDuration(context, Motion.fast),
          curve: Motion.enter,
          child: kindFilter == null
              ? const SizedBox(width: double.infinity)
              : Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                avatar: Icon(switch (kindFilter) {
                  'income' => Icons.trending_up,
                  'transfer' => Icons.swap_horiz,
                  _ => Icons.shopping_bag,
                }, size: 18),
                label: Text(switch (kindFilter) {
                  'income' => tr.catIncome,
                  'transfer' => tr.catTransfer,
                  _ => tr.expenses,
                }),
                onDeleted: () => ref.read(txnKindFilterProvider.notifier).set(null),
              ),
            ),
          ),
        ),
        Expanded(
          child: DirectionalSwitcher(
            switchKey: '${_allMonths ? 'all' : month}|$kindFilter|$catFilter',
            direction: listDirection,
            child: txAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(tr.errorMessage('$e'))),
            data: (all) {
              final q = matchForm(_query);
              final filtered = all.where((t) {
                if (!_allMonths &&
                    (t.date.isBefore(month) || !t.date.isBefore(nextMonth(month)))) {
                  return false;
                }
                if (kindFilter != null && kindOf(t.categoryId) != kindFilter) return false;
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
                  title: tr.noTransactionsYet,
                  message: isDesktop ? tr.noTransactionsHelpDesktop : tr.noTransactionsHelpPhone,
                  action: FilledButton.icon(
                    onPressed: () => pickAndImportStatement(context, ref),
                    icon: const Icon(Icons.upload_file),
                    label: Text(tr.importPdf),
                  ),
                );
              }
              if (filtered.isEmpty) {
                // Luna aleasă e goală, dar există date în altă lună (ex. extras vechi).
                final monthEmpty = !_allMonths &&
                    !all.any((t) => !t.date.isBefore(month) && t.date.isBefore(nextMonth(month)));
                if (monthEmpty) {
                  final latest = all.first.date; // lista e ordonată descrescător
                  return EmptyState(
                    icon: Icons.event_busy,
                    title: tr.noDataThisMonth,
                    message: tr.changeMonthFilterSearch,
                    action: FilledButton.icon(
                      onPressed: () => ref.read(selectedMonthProvider.notifier).set(latest),
                      icon: const Icon(Icons.history),
                      label: Text(tr.goToLatestMonth(monthYear(latest))),
                    ),
                  );
                }
                return EmptyState(
                  icon: Icons.filter_alt_off,
                  title: tr.nothingFound,
                  message: tr.changeMonthFilterSearch,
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
                    Text(tr.txnCount(filtered.length),
                        style: Theme.of(context).textTheme.bodySmall),
                    const Spacer(),
                    Text('${tr.netBalance}: ', style: Theme.of(context).textTheme.bodySmall),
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
            title: Text(tr.importStatementTitle),
            subtitle: Text(tr.importFromMaibHelp),
            onTap: () {
              Navigator.pop(ctx);
              pickAndImportStatement(context, ref);
            },
          ),
          if (receiptScanSupported) ...[
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(tr.receiptScan),
              subtitle: Text(tr.receiptScanHint),
              onTap: () {
                Navigator.pop(ctx);
                scanReceipt(context, ref);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(tr.receiptFromGallery),
              onTap: () {
                Navigator.pop(ctx);
                scanReceipt(context, ref, source: ImageSource.gallery);
              },
            ),
          ],
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(tr.addManually),
            subtitle: Text(tr.addManuallyHint),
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
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Tooltip(
                message: tr.fromNotificationTooltip,
                child: const Icon(Icons.notifications_active, size: 14)),
          ),
        if (txn.source == 'manual')
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Tooltip(message: tr.addedManually, child: const Icon(Icons.edit, size: 14)),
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
      tooltip: tr.filterByCategory,
      onSelected: (v) => onSelected(v == '__all' ? null : v),
      itemBuilder: (_) => [
        PopupMenuItem(value: '__all', child: Text(tr.allCategories)),
        for (final c in orderedCategories(categories))
          PopupMenuItem(
            value: c.id,
            child: Padding(
              padding: EdgeInsets.only(left: c.parentId == null ? 0 : 20),
              child: Row(children: [
                CategoryAvatar(c, size: 24),
                const SizedBox(width: 8),
                Text(c.label),
              ]),
            ),
          ),
      ],
      child: Chip(
        avatar: Icon(selected == null ? Icons.filter_list : iconFor(map[selected]?.icon), size: 18),
        label: Text(selected == null ? tr.all : (map[selected]?.label ?? '?')),
        onDeleted: selected == null ? null : () => onSelected(null),
      ),
    );
  }
}
