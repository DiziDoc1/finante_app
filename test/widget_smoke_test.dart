import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/app.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/core/providers.dart';
import 'package:finante_app/features/import/import_service.dart';
import 'package:finante_app/features/insights/ai_advisor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_maib_pdf.dart';

class _NoKeyAdvisor extends AiAdvisor {
  @override
  Future<String?> apiKey() async => null;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'aplicația afișează toate ecranele cu date importate',
    timeout: const Timeout(Duration(minutes: 2)),
    (tester) async {
      // Interogările drift rulează în afara timpului simulat al testului.
      Future<void> settle() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tester.runAsync(() => initializeDateFormatting('ro'));
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final db = AppDatabase(NativeDatabase.memory(), isServer: true);
      await tester.runAsync(() => ImportService(db).importMaibPdf(sampleStatement()));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
            aiAdvisorProvider.overrideWithValue(_NoKeyAdvisor()),
            selectedMonthProvider.overrideWith(() => _Nov()),
          ],
          child: const FinanteApp(),
        ),
      );
      await settle();

      // Panoul central → Finanțe
      expect(find.text('Alimentație'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.account_balance_wallet));
      await settle();

      // Panou
      expect(find.text('Cheltuieli pe categorii'), findsOneWidget);
      expect(find.text('Top comercianți'), findsOneWidget);
      expect(find.text('Noiembrie 2026'), findsWidgets);

      // Luna anterioară: eticheta și conținutul alunecă spre Octombrie.
      await tester.tap(find.byIcon(Icons.chevron_left).first);
      await settle();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Octombrie 2026'), findsWidgets);
      expect(find.text('Noiembrie 2026'), findsNothing);
      await tester.tap(find.byIcon(Icons.chevron_right).first);
      await settle();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Noiembrie 2026'), findsWidgets);

      // Tranzacții
      await tester.tap(find.text('Tranzacții').first);
      await settle();
      expect(find.text('19 tranzacții'), findsOneWidget);

      // Statistici
      await tester.tap(find.text('Statistici').first);
      await settle();
      expect(find.text('Cheltuieli lunare'), findsOneWidget);

      // Sfaturi
      await tester.tap(find.text('Sfaturi').first);
      await settle();
      expect(find.textContaining('Potențial de economisire'), findsOneWidget);

      // Înapoi: Sfaturi → Panou → panoul central
      await tester.binding.handlePopRoute();
      await settle();
      expect(find.text('Cheltuieli pe categorii'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle();
      expect(find.text('Alimentație'), findsOneWidget);

      // Alimentație: fila Azi cere profilul
      await tester.tap(find.byIcon(Icons.restaurant));
      await settle();
      expect(find.text('Mic dejun'), findsOneWidget);
      expect(find.text('Completează profilul'), findsWidgets);
      await tester.binding.handlePopRoute();
      await settle();
      expect(find.text('Alimentație'), findsOneWidget);

      // Demontăm interfața; streamurile drift se închid singure.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    },
  );
}

class _Nov extends SelectedMonth {
  @override
  DateTime build() => DateTime(2026, 11);
}
