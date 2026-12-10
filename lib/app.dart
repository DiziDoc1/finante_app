import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers.dart';
import 'features/home/hub_screen.dart';
import 'features/insights/insights_screen.dart';
import 'features/nutrition/nutrition_history_screen.dart';
import 'features/nutrition/nutrition_insights_screen.dart';
import 'features/nutrition/profile_screen.dart';
import 'features/nutrition/today_screen.dart';
import 'features/nutrition/weight_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/stats/dashboard_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/transactions/transactions_screen.dart';
import 'features/update/update_ui.dart';
import 'l10n/l10n.dart';
import 'ui/motion.dart';

class FinanteApp extends ConsumerWidget {
  const FinanteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    ThemeData theme(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00897B), brightness: b),
          useMaterial3: true,
          cardTheme: const CardThemeData(elevation: 0.5),
          pageTransitionsTheme: const PageTransitionsTheme(builders: {
            TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
            TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          }),
        );
    return MaterialApp(
      onGenerateTitle: (_) => tr.appTitle,
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      locale: locale,
      supportedLocales: appLocales,
      // Include delegații Material, Widgets și Cupertino.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      // Cheia reconstruiește toate ecranele când se schimbă limba.
      // UpdateGate sits above the keyed shell, so it checks once per launch.
      home: UpdateGate(child: HomeShell(key: ValueKey(locale))),
    );
  }
}

/// Rădăcina: panoul central (Acasă) sau modulul deschis. Înapoi duce întâi la
/// prima filă a modulului, apoi la Acasă; doar de pe Acasă închide aplicația.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final module = ref.watch(appModuleProvider);
    final financeTab = ref.watch(homeTabProvider);
    final nutritionTab = ref.watch(nutritionTabProvider);
    return PopScope(
      canPop: module == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (module == 'finance' && financeTab != 0) {
          ref.read(homeTabProvider.notifier).set(0);
        } else if (module == 'nutrition' && nutritionTab != 0) {
          ref.read(nutritionTabProvider.notifier).set(0);
        } else {
          ref.read(appModuleProvider.notifier).open(null);
        }
      },
      // Modulul „iese” din cartea apăsată: zoom + estompare.
      child: AnimatedSwitcher(
        duration: motionDuration(context, Motion.medium),
        switchInCurve: Motion.enter,
        switchOutCurve: Motion.exit,
        transitionBuilder: (child, anim) {
          final incoming = child.key == ValueKey(module);
          final scale = incoming
              ? Tween(begin: module == null ? 1.04 : 0.94, end: 1.0)
              : Tween(begin: module == null ? 0.94 : 1.04, end: 1.0);
          return FadeTransition(
            opacity: anim,
            child: ScaleTransition(scale: scale.animate(anim), child: child),
          );
        },
        child: KeyedSubtree(
          key: ValueKey(module),
          child: switch (module) {
            'finance' => const FinanceShell(),
            'nutrition' => const NutritionShell(),
            _ => const HubScreen(),
          },
        ),
      ),
    );
  }
}

class FinanceShell extends ConsumerWidget {
  const FinanceShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(homeTabProvider);
    void go(int i) => ref.read(homeTabProvider.notifier).set(i);
    return ModuleShell(
      index: index,
      onSelect: go,
      icon: Icons.account_balance_wallet,
      destinations: [
        (Icons.dashboard_outlined, Icons.dashboard, tr.navDashboard),
        (Icons.receipt_long_outlined, Icons.receipt_long, tr.navTransactions),
        (Icons.bar_chart_outlined, Icons.bar_chart, tr.navStats),
        (Icons.lightbulb_outline, Icons.lightbulb, tr.navInsights),
        (Icons.settings_outlined, Icons.settings, tr.navSettings),
      ],
      pages: [
        DashboardScreen(onNavigate: go),
        const TransactionsScreen(),
        const StatsScreen(),
        const InsightsScreen(),
        const SettingsScreen(),
      ],
    );
  }
}

class NutritionShell extends ConsumerWidget {
  const NutritionShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(nutritionTabProvider);
    void go(int i) => ref.read(nutritionTabProvider.notifier).set(i);
    return ModuleShell(
      index: index,
      onSelect: go,
      icon: Icons.restaurant,
      destinations: [
        (Icons.today_outlined, Icons.today, tr.navToday),
        (Icons.insights_outlined, Icons.insights, tr.navHistory),
        (Icons.monitor_weight_outlined, Icons.monitor_weight, tr.navWeight),
        (Icons.lightbulb_outline, Icons.lightbulb, tr.navInsights),
        (Icons.person_outline, Icons.person, tr.navProfile),
      ],
      pages: [
        TodayScreen(onNavigate: go),
        const NutritionHistoryScreen(),
        const WeightScreen(),
        const NutritionInsightsScreen(),
        const NutritionProfileScreen(),
      ],
    );
  }
}

/// Meniul unui modul: bară laterală pe ecrane late, bară jos pe telefon.
class ModuleShell extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final IconData icon;
  final List<(IconData, IconData, String)> destinations;
  final List<Widget> pages;

  const ModuleShell({
    super.key,
    required this.index,
    required this.onSelect,
    required this.icon,
    required this.destinations,
    required this.pages,
  });

  @override
  Widget build(BuildContext context) {
    final body = FadeIndexedStack(index: index, children: pages);
    void select(int i) {
      if (i != index) selectionHaptic();
      onSelect(i);
    }
    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 800) {
        return Scaffold(
          body: Row(children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: select,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
              ),
              destinations: [
                for (final d in destinations)
                  NavigationRailDestination(
                      icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: Text(d.$3)),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: body),
          ]),
        );
      }
      return Scaffold(
        body: body,
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: select,
          destinations: [
            for (final d in destinations)
              NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
          ],
        ),
      );
    });
  }
}
