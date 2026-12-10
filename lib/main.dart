import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/background.dart';
import 'core/db/database.dart';
import 'core/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ro');

  // Pe PC baza de date e cea principală; telefonul are o copie sincronizată.
  final db = AppDatabase.open(isServer: isDesktop);

  late final BackgroundServices background;
  final container = ProviderContainer(overrides: [
    dbProvider.overrideWithValue(db),
    backgroundProvider.overrideWith((ref) => background),
  ]);
  background = BackgroundServices(container);
  await background.start();

  runApp(UncontrolledProviderScope(container: container, child: const FinanteApp()));
}
