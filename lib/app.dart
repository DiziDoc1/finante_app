import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'features/insights/insights_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/stats/dashboard_screen.dart';
import 'features/stats/stats_screen.dart';
import 'features/transactions/transactions_screen.dart';

class FinanteApp extends StatelessWidget {
  const FinanteApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness b) => ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF00897B), brightness: b),
          useMaterial3: true,
          cardTheme: const CardThemeData(elevation: 0.5),
        );
    return MaterialApp(
      title: 'Finanțe',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      locale: const Locale('ro'),
      supportedLocales: const [Locale('ro'), Locale('en')],
      // Include și delegații Widgets și Cupertino.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const HomeShell(),
    );
  }
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  static const _destinations = [
    (Icons.dashboard_outlined, Icons.dashboard, 'Panou'),
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Tranzacții'),
    (Icons.bar_chart_outlined, Icons.bar_chart, 'Statistici'),
    (Icons.lightbulb_outline, Icons.lightbulb, 'Sfaturi'),
    (Icons.settings_outlined, Icons.settings, 'Setări'),
  ];

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(onNavigate: _go),
      const TransactionsScreen(),
      const StatsScreen(),
      const InsightsScreen(),
      const SettingsScreen(),
    ];
    final body = IndexedStack(index: _index, children: pages);

    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth >= 800) {
        return Scaffold(
          body: Row(children: [
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: _go,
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
          selectedIndex: _index,
          onDestinationSelected: _go,
          destinations: [
            for (final d in _destinations)
              NavigationDestination(icon: Icon(d.$1), selectedIcon: Icon(d.$2), label: d.$3),
          ],
        ),
      );
    });
  }
}
