import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/db/database.dart';
import '../core/format.dart';
import '../core/providers.dart';
import '../features/categories/defaults.dart';
import '../l10n/l10n.dart';
import 'motion.dart';

const categoryIcons = <String, IconData>{
  'sport': Icons.fitness_center,
  'car': Icons.directions_car,
  'fuel': Icons.local_gas_station,
  'parts': Icons.build,
  'wash': Icons.local_car_wash,
  'cart': Icons.shopping_cart,
  'fun': Icons.celebration,
  'restaurant': Icons.restaurant,
  'casino': Icons.casino,
  'tv': Icons.live_tv,
  'bill': Icons.receipt_long,
  'category': Icons.category,
  'bag': Icons.shopping_bag,
  'care': Icons.spa,
  'cash': Icons.payments,
  'bank': Icons.account_balance,
  'income': Icons.trending_up,
  'transfer': Icons.swap_horiz,
  'salary': Icons.work,
  'received': Icons.call_received,
  'send': Icons.call_made,
  'home': Icons.home,
  'pets': Icons.pets,
  'kids': Icons.child_care,
  'travel': Icons.flight,
  'gift': Icons.card_giftcard,
  'education': Icons.school,
  'health': Icons.local_hospital,
  'phone': Icons.smartphone,
};

IconData iconFor(String? name) => categoryIcons[name] ?? Icons.category;

class CategoryAvatar extends StatelessWidget {
  final Category? category;
  final double size;
  const CategoryAvatar(this.category, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final color = Color(category?.color ?? 0xFF9E9E9E);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(size / 3.2),
      ),
      child: Icon(iconFor(category?.icon), color: color, size: size * 0.55),
    );
  }
}

/// Text pentru o sumă: roșu pentru ieșiri, verde pentru intrări.
class AmountText extends StatelessWidget {
  final double amount;
  final TextStyle? style;
  final bool colored;
  const AmountText(this.amount, {super.key, this.style, this.colored = true});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final positive = amount > 0;
    return Text(
      '${positive ? '+' : ''}${money(amount)}',
      style: (style ?? Theme.of(context).textTheme.titleMedium)?.copyWith(
        color: !colored ? null : (positive ? Colors.green.shade600 : scheme.onSurface),
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class MonthSelector extends ConsumerWidget {
  const MonthSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final ctrl = ref.read(selectedMonthProvider.notifier);
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: tr.prevMonth,
          onPressed: () {
            selectionHaptic();
            ctrl.previous();
          },
          icon: const Icon(Icons.chevron_left),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => ctrl.set(now),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: DirectionalSwitcher(
              switchKey: month,
              direction: ctrl.direction,
              offset: 0.4,
              child: Text(monthYear(month), style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
        ),
        IconButton(
          tooltip: tr.nextMonth,
          onPressed: isCurrent
              ? null
              : () {
                  selectionHaptic();
                  ctrl.next();
                },
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  const SectionCard(
      {super.key,
      this.title,
      required this.child,
      this.trailing,
      this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Expanded(
                      child: Text(title!,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600))),
                  ?trailing,
                ]),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const EmptyState(
      {super.key, required this.icon, required this.title, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(title, style: t.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(message, style: t.bodyMedium, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ]),
      ),
    );
  }
}

void showSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(msg),
    backgroundColor: error ? Theme.of(context).colorScheme.error : null,
  ));
}

/// Afișează numele complet „Părinte › Copil”.
String categoryPath(Map<String, Category> cats, String? id) {
  final c = cats[id];
  if (c == null) return tr.uncategorized;
  final p = c.parentId == null ? null : cats[c.parentId];
  return p == null ? c.label : '${p.label} › ${c.label}';
}

/// Listă ordonată de categorii: părinte, apoi copiii lui.
List<Category> orderedCategories(List<Category> all) {
  final roots = all.where((c) => c.parentId == null).toList()
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  final out = <Category>[];
  for (final r in roots) {
    out.add(r);
    out.addAll(all.where((c) => c.parentId == r.id).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder)));
  }
  return out;
}

/// Buton care închide modulul și revine la panoul central (Acasă).
class HomeButton extends ConsumerWidget {
  const HomeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
        tooltip: tr.navHome,
        icon: const Icon(Icons.apps),
        onPressed: () => ref.read(appModuleProvider.notifier).open(null),
      );
}

/// Conținutul unei luni: alunecă la schimbarea lunii, iar un gest orizontal
/// (ca în calendarul iPhone) trece la luna anterioară / următoare.
class MonthContent extends ConsumerWidget {
  final Widget child;
  final bool swipe;
  const MonthContent({super.key, required this.child, this.swipe = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final ctrl = ref.read(selectedMonthProvider.notifier);
    final content = DirectionalSwitcher(switchKey: month, direction: ctrl.direction, child: child);
    if (!swipe) return content;
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v > 300) {
          selectionHaptic();
          ctrl.previous();
        } else if (v < -300 && !isCurrent) {
          selectionHaptic();
          ctrl.next();
        }
      },
      child: content,
    );
  }
}
