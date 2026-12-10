import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/core/providers.dart';
import 'package:finante_app/features/categories/categories_screen.dart';
import 'package:finante_app/ui/motion.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('fără animații în sistem, duratele devin zero', (tester) async {
    late Duration on, off;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      on = motionDuration(c, Motion.medium);
      return MediaQuery(
        data: MediaQuery.of(c).copyWith(disableAnimations: true),
        child: Builder(builder: (c2) {
          off = motionDuration(c2, Motion.medium);
          return const SizedBox();
        }),
      );
    })));
    expect(on, Motion.medium);
    expect(off, Duration.zero);
  });

  testWidgets('DirectionalSwitcher trece la conținutul nou', (tester) async {
    Widget app(int n) => MaterialApp(
        home: DirectionalSwitcher(switchKey: n, direction: 1, child: Text('luna $n')));
    await tester.pumpWidget(app(1));
    await tester.pumpWidget(app(2));
    await tester.pump(const Duration(milliseconds: 100));
    // În timpul tranziției se văd ambele, apoi rămâne doar cea nouă.
    expect(find.text('luna 1'), findsOneWidget);
    expect(find.text('luna 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('luna 1'), findsNothing);
    expect(find.text('luna 2'), findsOneWidget);
  });

  testWidgets('subcategoriile se desfac sub categoria părinte', (tester) async {
    final db = AppDatabase(NativeDatabase.memory(), isServer: true);
    // Baza se deschide (și primește categoriile implicite) în timp real.
    await tester.runAsync(db.allCategories);
    // Interogările drift rulează în afara timpului simulat al testului.
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(ProviderScope(
      overrides: [dbProvider.overrideWithValue(db)],
      child: const MaterialApp(home: CategoriesScreen()),
    ));
    await settle();
    expect(find.text('Automobil'), findsOneWidget);
    expect(find.text('Combustibil'), findsNothing);
    final row = find.ancestor(of: find.text('Automobil'), matching: find.byType(ListTile));
    await tester.tap(find.descendant(of: row, matching: find.byIcon(Icons.expand_more)));
    await settle();
    expect(find.text('Combustibil'), findsOneWidget);
    // Demontăm interfața; streamurile drift se închid singure.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
