import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/text_utils.dart';
import '../../ui/common.dart';
import '../categories/defaults.dart';

/// Deschide editorul pentru o tranzacție existentă sau una nouă (txn == null).
Future<void> showTransactionEditor(BuildContext context, WidgetRef ref, Txn? txn) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _Editor(txn: txn),
    ),
  );
}

class _Editor extends ConsumerStatefulWidget {
  final Txn? txn;
  const _Editor({required this.txn});

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final TextEditingController _merchant;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String? _categoryId;
  late DateTime _date;
  bool _remember = true;
  bool _expense = true;

  bool get _isNew => widget.txn == null;

  @override
  void initState() {
    super.initState();
    final t = widget.txn;
    _merchant = TextEditingController(text: t?.merchant ?? '');
    _amount = TextEditingController(text: t == null ? '' : t.amount.abs().toStringAsFixed(2));
    _note = TextEditingController(text: t?.note ?? '');
    _categoryId = t?.categoryId ?? Cat.other;
    _date = t?.date ?? DateTime.now();
    _expense = (t?.amount ?? -1) <= 0;
  }

  @override
  void dispose() {
    _merchant.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Textul după care se creează regula „ține minte”.
  String get _rulePattern {
    final t = widget.txn;
    if (t == null) return _merchant.text.trim();
    // Preferăm numele normalizat ("Linella"), care prinde toate magazinele.
    return matchForm(t.merchant).isNotEmpty ? t.merchant : t.description;
  }

  Future<void> _save() async {
    final db = ref.read(dbProvider);
    final t = widget.txn;
    final categoryChanged = t != null && t.categoryId != _categoryId;
    if (_isNew) {
      final v = parseLocaleAmount(_amount.text);
      if (v == null || v == 0 || _merchant.text.trim().isEmpty) {
        showSnack(context, 'Completează comerciantul și suma.', error: true);
        return;
      }
      await db.saveTransaction(TransactionsCompanion.insert(
        id: newId(),
        date: _date,
        amount: _expense ? -v.abs() : v.abs(),
        description: _merchant.text.trim(),
        merchant: _merchant.text.trim(),
        categoryId: Value(_categoryId),
        categoryLocked: const Value(true),
        source: 'manual',
        note: Value(_note.text.trim().isEmpty ? null : _note.text.trim()),
        updatedAt: 0,
      ));
    } else {
      var c = t!.toCompanion(false).copyWith(
        categoryId: Value(_categoryId),
        categoryLocked: Value(t.categoryLocked || categoryChanged),
        note: Value(_note.text.trim().isEmpty ? null : _note.text.trim()),
        merchant: Value(_merchant.text.trim().isEmpty ? t.merchant : _merchant.text.trim()),
      );
      if (t.source == 'manual') {
        final v = parseLocaleAmount(_amount.text);
        if (v != null && v != 0) {
          c = c.copyWith(amount: Value(_expense ? -v.abs() : v.abs()), date: Value(_date));
        }
      }
      await db.saveTransaction(c);
      if (categoryChanged && _remember && _categoryId != null) {
        await db.rememberMerchant(_rulePattern, _categoryId!);
        final n = await db.recategorizeAll();
        if (mounted && n > 0) {
          showSnack(context, 'Regulă salvată; am recategorisit încă $n tranzacții.');
        }
      }
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ștergi tranzacția?'),
        content: const Text('Tranzacția va fi ștearsă de pe toate dispozitivele.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Anulează')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Șterge')),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(dbProvider).deleteTransaction(widget.txn!);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider).value ?? const [];
    final catMap = {for (final c in cats) c.id: c};
    final t = widget.txn;
    final canEditAmount = _isNew || t?.source == 'manual';
    final categoryChanged = t != null && t.categoryId != _categoryId;
    final text = Theme.of(context).textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_isNew ? 'Tranzacție nouă' : 'Detalii tranzacție', style: text.titleLarge),
            const SizedBox(height: 16),
            if (!canEditAmount) ...[
              Center(child: AmountText(t!.amount, style: text.headlineMedium)),
              Center(
                child: Text(
                  [
                    dateTime(t.date),
                    if (t.originalCurrency != null && t.originalCurrency != t.currency)
                      '${t.originalAmount?.toStringAsFixed(2)} ${t.originalCurrency}',
                    if (t.cardLast4 != null) 'card •${t.cardLast4}',
                  ].join(' · '),
                  style: text.bodySmall,
                ),
              ),
              const SizedBox(height: 8),
              Text(t.description,
                  style: text.bodySmall?.copyWith(fontStyle: FontStyle.italic),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _merchant,
              decoration: const InputDecoration(
                  labelText: 'Comerciant', border: OutlineInputBorder()),
            ),
            if (canEditAmount) ...[
              const SizedBox(height: 12),
              Row(children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Cheltuială')),
                    ButtonSegment(value: false, label: Text('Venit')),
                  ],
                  selected: {_expense},
                  onSelectionChanged: (s) => setState(() => _expense = s.first),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Sumă (lei)', border: OutlineInputBorder()),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(dayLong(_date)),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2015),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (d != null) setState(() => _date = d);
                },
              ),
            ],
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: catMap.containsKey(_categoryId) ? _categoryId : null,
              isExpanded: true,
              decoration: const InputDecoration(
                  labelText: 'Categorie', border: OutlineInputBorder()),
              items: [
                for (final c in orderedCategories(cats))
                  DropdownMenuItem(
                    value: c.id,
                    child: Padding(
                      padding: EdgeInsets.only(left: c.parentId == null ? 0 : 24),
                      child: Row(children: [
                        CategoryAvatar(c, size: 26),
                        const SizedBox(width: 10),
                        Flexible(child: Text(c.name, overflow: TextOverflow.ellipsis)),
                      ]),
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _categoryId = v),
            ),
            if (categoryChanged)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _remember,
                onChanged: (v) => setState(() => _remember = v ?? false),
                title: Text('Ține minte: „$_rulePattern” → '
                    '${catMap[_categoryId]?.name ?? ''}'),
                subtitle: const Text('Se aplică și tranzacțiilor viitoare și celor '
                    'necategorisite manual.'),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(
                  labelText: 'Notă (opțional)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 20),
            Row(children: [
              if (!_isNew)
                TextButton.icon(
                  onPressed: _delete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Șterge'),
                ),
              const Spacer(),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Anulează')),
              const SizedBox(width: 8),
              FilledButton(onPressed: _save, child: const Text('Salvează')),
            ]),
          ],
        ),
      ),
    );
  }
}
