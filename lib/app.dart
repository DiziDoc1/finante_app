import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers.dart';
import 'features/insights/insights_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/stats/dashboard_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/transactions/transactions_screen.dart';
import 'features/update/update_ui.dart';
import 'l10n/l10n.dart';

class FinanteApp extends ConsumerWidget {
  const FinanteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    ThemeData theme(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00897B), brightness: b),
          useMaterial3: true,
          cardTheme: const CardThemeData(elevation: 0.5),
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

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  List<(IconData, IconData, String)> get _destinations => [
        (Icons.dashboard_outlined, Icons.dashboard, tr.navDashboard),
        (Icons.receipt_long_outlined, Icons.receipt_long, tr.navTransactions),
        (Icons.bar_chart_outlined, Icons.bar_chart, tr.navStats),
        (Icons.lightbulb_outline, Icons.lightbulb, tr.navInsights),
        (Icons.settings_outlined, Icons.settings, tr.navSettings),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = ref.watch(homeTabProvider);
    void go(int i) => ref.read(homeTabProvider.notifier).set(i);
    final pages = [
      DashboardScreen(onNavigate: go),
      const TransactionsScreen(),
      const StatsScreen(),
      const InsightsScreen(),
      const SettingsScreen(),
    ];
    final body = IndexedStack(index: index, children: pages);

    // Pe telefon, gestul/butonul Înapoi duce întâi la Panou; doar de pe Panou
    // închide aplicația.
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) go(0);
      },
      child: LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 800) {
        return Scaffold(
          body: Row(children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: go,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Icon(Icons.account_balance_wallet,
                    size: 32, color: Theme.of(context).colorScheme.primary),
              ),
              destinations: [
                for (final d in _destinations)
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
          onDestinationSelected: go,
          destinations: [
            for (final d in _destinations)
              NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
          ],
        ),
      );
      }),
    );
  }
}
