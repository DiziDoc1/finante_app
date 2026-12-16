import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../import/own_transfers.dart';

/// Cardurile și conturile utilizatorului: banii mutați între ele sunt
/// transferuri, nu venituri. Se învață din extrase; se pot corecta aici.
class OwnAccountsSection extends ConsumerWidget {
  const OwnAccountsSection({super.key});

  static String label(Endpoint id) => id.startsWith('card:')
      ? tr.ownCardLabel(id.substring(5))
      : tr.ownAccountLabel(id.substring(id.indexOf(':') + 1));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(dbProvider);
    return SectionCard(
      title: tr.ownAccountsTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr.ownAccountsHint),
        const SizedBox(height: 12),
        StreamBuilder<List<OwnAccount>>(
          stream: db.watchOwnAccounts(),
          builder: (context, s) {
            final list = s.data ?? const <OwnAccount>[];
            return Wrap(spacing: 8, runSpacing: 8, children: [
              if (s.hasData && list.isEmpty) Text(tr.ownAccountsEmpty),
              for (final a in list)
                InputChip(
                  avatar: Icon(a.id.startsWith('card:')
                      ? Icons.credit_card
                      : Icons.account_balance_outlined),
                  label: Text(label(a.id)),
                  onDeleted: () async {
                    await db.setOwnAccount(a.id, own: false);
                    // Fără acest capăt, regulile decid din nou categoria.
                    await db.recategorizeAll();
                  },
                ),
              ActionChip(
                avatar: const Icon(Icons.add),
                label: Text(tr.ownAddCard),
                onPressed: () => _addCard(context, db),
              ),
            ]);
          },
        ),
        StreamBuilder<Map<String, List<String>>>(
          stream: db.watchForeignCards(),
          builder: (context, s) {
            final cards = [...?s.data?.keys]..sort();
            if (cards.isEmpty) return const SizedBox.shrink();
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: 16),
              Text(tr.foreignCardsTitle, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(tr.foreignCardsHint, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in cards)
                  ActionChip(
                    avatar: const Icon(Icons.block),
                    label: Text(tr.ownCardLabel(c)),
                    onPressed: () => _acceptForeign(context, db, c),
                  ),
              ]),
            ]);
          },
        ),
      ]),
    );
  }

  Future<void> _acceptForeign(BuildContext context, AppDatabase db, String last4) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.foreignCardAcceptTitle(last4)),
        content: Text(tr.foreignCardAcceptBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr.foreignCardAccept)),
        ],
      ),
    );
    if (ok == true) await db.acceptForeignCard(last4);
  }

  Future<void> _addCard(BuildContext context, AppDatabase db) async {
    final c = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.ownAddCard),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 4,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(hintText: tr.ownAddCardHint),
          onSubmitted: (t) => Navigator.pop(ctx, t),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr.save)),
        ],
      ),
    );
    if (v == null || !RegExp(r'^\d{4}$').hasMatch(v)) return;
    await db.setOwnAccount(cardEnd(v), own: true);
    await db.reconcileOwnTransfers();
  }
}

/// „Verifică și corectează datele”: dubluri și transferuri proprii, pe tot
/// istoricul.
Future<void> reconcileAllData(BuildContext context, WidgetRef ref) async {
  final r = await ref.read(dbProvider).reconcile();
  if (!context.mounted) return;
  showSnack(
      context,
      r.isEmpty
          ? tr.reconcileNothing
          : [
              tr.reconcileDone(r.duplicates, r.ownTransfers),
              if (r.foreignRemoved > 0) tr.reconcileForeign(r.foreignRemoved),
            ].join(' '));
}
