import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/background.dart';
import 'core/db/database.dart';
import 'core/providers.dart';
import 'features/stats/stats_service.dart';
import 'l10n/l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  for (final l in appLocales) {
    await initializeDateFormatting(l.languageCode);
  }

  // Pe PC baza de date e cea principală; telefonul are o copie sincronizată.
  final db = AppDatabase.open(isServer: isDesktop);
  await db.loadClockOffset();

  late final BackgroundServices background;
  final container = ProviderContainer(overrides: [
    dbProvider.overrideWithValue(db),
    backgroundProvider.overrideWith((ref) => background),
  ]);

  // Limba salvată (sau a sistemului la prima pornire).
  final saved = await db.getValue('locale');
  container.read(localeProvider.notifier).init(
      appLocales.firstWhere((l) => l.languageCode == saved,
          orElse: defaultLocale));

  // Dacă luna curentă nu are încă tranzacții, deschidem ultima lună cu date
  // (de ex. după importul unui extras pe lunile trecute).
  final latest = await db.latestTransactionDate();
  if (latest != null && latest.isBefore(monthStart(DateTime.now()))) {
    container.read(selectedMonthProvider.notifier).set(latest);
  }

  background = BackgroundServices(container);
  await background.start();

  runApp(UncontrolledProviderScope(container: container, child: const FinanteApp()));
}
