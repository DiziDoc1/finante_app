import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../nutrition/nutrition_providers.dart';
import '../nutrition/nutrition_service.dart';

/// Panoul central: câte o carte pentru fiecare modul, cu un rezumat.
class HubScreen extends ConsumerWidget {
  const HubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void open(String m) => ref.read(appModuleProvider.notifier).open(m);
    return Scaffold(
      appBar: AppBar(title: Text(tr.appTitle)),
      body: LayoutBuilder(builder: (context, c) {
        final wide = c.maxWidth >= 800;
        final cards = [
          _ModuleCard(
            icon: Icons.account_balance_wallet,
            title: tr.moduleFinance,
            color: const Color(0xFF00897B),
            lines: _financeLines(ref),
            onTap: () => open('finance'),
          ),
          _ModuleCard(
            icon: Icons.restaurant,
            title: tr.moduleNutrition,
            color: const Color(0xFFEF6C00),
            lines: _nutritionLines(ref),
            onTap: () => open('nutrition'),
          ),
        ];
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final card in cards) Expanded(child: card),
              ])
            else
              ...cards,
          ],
        );
      }),
    );
  }

  List<String> _financeLines(WidgetRef ref) {
    final stats = ref.watch(statsServiceProvider);
    final txns = ref.watch(transactionsProvider).value;
    if (stats == null || txns == null || txns.isEmpty) return [tr.hubFinanceEmpty];
    final now = DateTime.now();
    final s = stats.summarize(txns, DateTime(now.year, now.month));
    return [
      tr.hubSpentThisMonth(money(s.spent, short: true)),
      if (s.income > 0) tr.hubLeftFromIncome(money(s.leftFromIncome, short: true)),
    ];
  }

  List<String> _nutritionLines(WidgetRef ref) {
    final target = ref.watch(targetProvider);
    final weight = ref.watch(latestWeightProvider);
    final entries = ref.watch(recentEntriesProvider).value ?? const [];
    final today = dayOf(DateTime.now());
    final eaten = DayTotals.of(entries.where((e) => dayOf(e.date) == today)).kcal;
    if (target == null && entries.isEmpty) return [tr.hubNutritionEmpty];
    return [
      target == null
          ? tr.hubKcalToday(eaten.round().toString())
          : tr.hubKcalOfTarget(eaten.round().toString(), target.kcal.round().toString()),
      if (weight != null) tr.hubWeight(kg(weight.kg)),
    ];
  }
}

/// Greutatea afișată cu o zecimală.
String kg(double v) => '${v.toStringAsFixed(1).replaceAll('.', ',')} kg';

class _ModuleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final List<String> lines;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.lines,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.all(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                for (final l in lines) Text(l, style: t.bodyMedium),
              ]),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}
