import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/app.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/core/providers.dart';
import 'package:finante_app/features/import/import_service.dart';
import 'package:finante_app/features/insights/ai_advisor.dart';
import 'package:finante_app/features/update/update_service.dart';
import 'package:finante_app/features/update/update_ui.dart';
import 'package:finante_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_maib_pdf.dart';

/// Tokenul GitHub stă în secure storage, care nu există în teste.
class _NoTokenUpdates extends UpdateService {
  @override
  Future<String?> token() async => null;
}

class _NoKeyAdvisor extends AiAdvisor {
  @override
  Future<String?> apiKey() async => null;
}

/// Luna curentă fixă (decembrie), după un extras pe noiembrie.
class _Dec extends SelectedMonth {
  @override
  DateTime build() => DateTime(2026, 12);
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  tearDown(() => applyLocale(const Locale('ro')));

  test('textele și formatarea urmează limba aleasă', () async {
    for (final l in appLocales) {
      await initializeDateFormatting(l.languageCode);
    }
    applyLocale(const Locale('ru'));
    expect(tr.navDashboard, 'Обзор');
    expect(tr.paymentsCount(3), '3 платежа');
    applyLocale(const Locale('en'));
    expect(tr.navDashboard, 'Dashboard');
    expect(tr.paymentsCount(1), '1 payment');
    applyLocale(const Locale('ro'));
    expect(tr.paymentsCount(5), '5 plăți');
  });

  testWidgets(
    'luna goală duce la datele importate; limba se schimbă și se salvează',
    timeout: const Timeout(Duration(minutes: 2)),
    (tester) async {
      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.runAsync(() async {
        for (final l in appLocales) {
          await initializeDateFormatting(l.languageCode);
        }
      });
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final db = AppDatabase(NativeDatabase.memory(), isServer: true);
      await tester.runAsync(() => ImportService(db).importMaibPdf(sampleStatement()));

      final container = ProviderContainer(overrides: [
        dbProvider.overrideWithValue(db),
        aiAdvisorProvider.overrideWithValue(_NoKeyAdvisor()),
        updateServiceProvider.overrideWithValue(_NoTokenUpdates()),
        selectedMonthProvider.overrideWith(() => _Dec()),
      ]);
      addTearDown(container.dispose);
      container.read(localeProvider.notifier).init(const Locale('ro'));

      await tester.pumpWidget(
          UncontrolledProviderScope(container: container, child: const FinanteApp()));
      await settle();

      // Decembrie e gol: Panoul oferă trecerea la ultima lună cu date.
      expect(find.text('Nicio tranzacție în această lună'), findsOneWidget);
      await tester.tap(find.textContaining('Mergi la ultima lună cu date'));
      await settle();
      expect(container.read(selectedMonthProvider), DateTime(2026, 11));
      expect(find.text('Cheltuieli pe categorii'), findsOneWidget);

      // Setări → Русский
      await tester.tap(find.text('Setări').first);
      await settle();
      await tester.tap(find.text('Русский'));
      await settle();
      expect(find.text('Обзор'), findsWidgets);
      expect(find.text('Настройки'), findsWidgets);
      expect(await tester.runAsync(() => db.getValue('locale')), 'ru');

      // Fila rămâne Setări după reconstruire; Panoul e tradus.
      await tester.tap(find.text('Обзор').first);
      await settle();
      expect(find.text('Расходы по категориям'), findsOneWidget);
      expect(find.text('Ноябрь 2026'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    },
  );
}
