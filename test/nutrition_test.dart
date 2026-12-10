import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/features/nutrition/food_catalog.dart';
import 'package:finante_app/features/nutrition/nutrition_rules.dart';
import 'package:finante_app/features/nutrition/nutrition_service.dart';
import 'package:flutter_test/flutter_test.dart';

AppDatabase memDb({required bool server}) =>
    AppDatabase(NativeDatabase.memory(), isServer: server);

NutritionProfile profile({
  String sex = 'male',
  int birthYear = 1996,
  double heightCm = 180,
  double activity = 1.2,
  double? targetKg = 80,
  double paceKg = 0.5,
}) =>
    NutritionProfile(
      id: 'me',
      sex: sex,
      birthYear: birthYear,
      heightCm: heightCm,
      activity: activity,
      targetKg: targetKg,
      paceKg: paceKg,
      updatedAt: 0,
      serverUpdatedAt: 0,
      dirty: false,
      deleted: false,
    );

FoodEntry entry(String foodId, String name, DateTime date, double kcal,
        {String meal = 'lunch', double grams = 100, double protein = 0}) =>
    FoodEntry(
      id: '$foodId-${date.toIso8601String()}-$meal-$kcal',
      date: date,
      meal: meal,
      foodId: foodId,
      name: name,
      grams: grams,
      kcal: kcal,
      protein: protein,
      fat: 0,
      carbs: 0,
      updatedAt: 0,
      serverUpdatedAt: 0,
      dirty: false,
      deleted: false,
    );

BodyWeight weight(DateTime d, double kg) => BodyWeight(
    id: 'w-$d', date: d, kg: kg, updatedAt: 0, serverUpdatedAt: 0, dirty: false, deleted: false);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 12, 10);
  final builtin = FoodCatalog.parseBuiltin(File('assets/foods_ro.json').readAsStringSync());

  group('ținta de calorii', () {
    test('Mifflin–St Jeor cu deficit din ritm', () {
      final t = targetFor(profile(), 90, now: now);
      // 10·90 + 6,25·180 − 5·30 + 5 = 1880
      expect(t.bmr, 1880);
      expect(t.maintenance, closeTo(2256, 0.01));
      expect(t.kcal, closeTo(2256 - 550, 0.01));
      expect(t.clampedToMinimum, isFalse);
      expect(t.protein, closeTo(1.6 * 80, 0.01));
      expect(t.protein * 4 + t.fat * 9 + t.carbs * 4, closeTo(t.kcal, 0.5));
    });

    test('nu coboară sub minimul sigur', () {
      final t = targetFor(
          profile(sex: 'female', heightCm: 160, targetKg: 50, paceKg: 0.75), 55,
          now: now);
      expect(t.kcal, 1200);
      expect(t.clampedToMinimum, isTrue);
    });

    test('fără deficit dacă IMC < 18,5', () {
      final t = targetFor(profile(targetKg: 45), 55, now: now);
      expect(t.underweight, isTrue);
      expect(t.kcal, t.maintenance);
    });

    test('fără deficit la menținere sau fără țintă', () {
      expect(targetFor(profile(targetKg: null), 90, now: now).kcal,
          closeTo(2256, 0.01));
      expect(targetFor(profile(targetKg: 95), 90, now: now).kcal, closeTo(2256, 0.01));
    });
  });

  group('catalog', () {
    test('valori valide și id-uri unice', () {
      expect(builtin.length, greaterThan(250));
      expect(builtin.map((f) => f.id).toSet().length, builtin.length);
      for (final f in builtin) {
        expect(f.kcal, greaterThanOrEqualTo(0), reason: f.name);
        expect(f.protein + f.fat + f.carbs, lessThanOrEqualTo(100.5), reason: f.name);
        if (f.unitGrams != null) expect(f.unitGrams, greaterThan(0), reason: f.name);
        // Energia din macronutrienți se potrivește cu caloriile (alcoolul
        // dă 7 kcal/g și nu apare în macronutrienți).
        if (!alcoholDrinks.contains(f.id) && f.kcal >= 20) {
          final fromMacros = f.protein * 4 + f.fat * 9 + f.carbs * 4;
          expect((fromMacros - f.kcal).abs(), lessThanOrEqualTo(f.kcal * 0.25 + 10),
              reason: '${f.name}: $fromMacros vs ${f.kcal}');
        }
      }
    });

    test('căutare fără diacritice, alimentele folosite întâi', () {
      final c = FoodCatalog(builtin);
      expect(c.search('mamaliga').first.name, startsWith('Mămăligă'));
      expect(c.search('BRANZA').every((f) => matchesDiacritics(f.name, 'branza')), isTrue);
      final eggs = c.search('ou');
      final usedId = eggs[1].id;
      expect(c.search('ou', usage: {usedId: 3}).first.id, usedId);
    });

    test('valori pe porție', () {
      final egg = builtin.firstWhere((f) => f.id == 'b:ou');
      final n = egg.forGrams(egg.unitGrams! * 2);
      expect(n.kcal, closeTo(egg.kcal * egg.unitGrams! * 2 / 100, 0.001));
    });
  });

  group('greutate', () {
    test('media pe 7 zile și ritmul', () {
      final ws = [
        for (var i = 0; i < 29; i++) weight(DateTime(2026, 11, 1).add(Duration(days: i)), 90 - i * 0.1),
      ];
      final trend = weightTrend(ws);
      expect(trend.first.$2, 90);
      // ultimele 7 valori: 87,8 … 87,2 → media 87,5
      expect(trend.last.$2, closeTo(87.5, 0.001));
      // Trendul pornește de la 90 (o singură valoare) → 2,5 kg în 28 de zile.
      expect(lossPerWeek(ws), closeTo(0.625, 0.001));
    });

    test('data estimată pentru țintă', () {
      expect(estimatedTargetDate(90, 85, 0.5, from: now), now.add(const Duration(days: 70)));
      expect(estimatedTargetDate(80, 85, 0.5), isNull);
      expect(estimatedTargetDate(90, 85, 0), isNull);
    });
  });

  group('sfaturi locale', () {
    test('dulciuri, proteine puține și peste țintă', () {
      final c = FoodCatalog(builtin);
      final p = profile();
      final t = targetFor(p, 90, now: now);
      final entries = [
        for (var d = 1; d <= 5; d++) ...[
          entry('b:ciocolata_lapte', 'Ciocolată', now.subtract(Duration(days: d)), 900, meal: 'snack'),
          entry('b:paine_alba', 'Pâine', now.subtract(Duration(days: d)), 1300, protein: 40),
        ],
      ];
      final ins = nutritionInsights(
          entries: entries, profile: p, target: t, weights: const [], catalog: c, now: now);
      final titles = ins.map((i) => i.title).toList();
      expect(titles, containsAll(['Peste țintă', 'Prea puține proteine', 'Multe dulciuri', 'Multe gustări']));
      expect(ins.firstWhere((i) => i.title == 'Prea puține proteine').message, contains('Idei:'));
    });

    test('mâncatul prea puțin e semnalat ca alertă', () {
      final p = profile();
      final entries = [
        for (var d = 1; d <= 4; d++) entry('b:mar', 'Măr', now.subtract(Duration(days: d)), 800, protein: 200),
      ];
      final ins = nutritionInsights(
          entries: entries,
          profile: p,
          target: targetFor(p, 90, now: now),
          weights: const [],
          catalog: FoodCatalog(builtin),
          now: now);
      expect(ins.map((i) => i.title), contains('Mănânci prea puțin'));
    });

    test('planul pentru Claude conține doar agregate', () {
      final week = WeekStats.of(
          [entry('b:ou', 'Ou', now.subtract(const Duration(days: 1)), 155, protein: 13)],
          FoodCatalog(builtin),
          now);
      final payload = mealPlanPayload(
          profile: profile(), target: null, currentKg: 90, week: week, monthlyFoodBudget: 3200.4, now: now);
      expect(payload['varsta'], 30);
      expect(payload['alimente_frecvente'], ['Ou']);
      expect(payload['buget_lunar_produse_mdl'], 3200);
      expect(payload.containsKey('tinta_zilnica'), isFalse);
    });
  });

  group('baza de date și sincronizare', () {
    test('jurnalul, greutatea și profilul ajung de pe telefon pe PC', () async {
      final phone = memDb(server: false);
      final pc = memDb(server: true);
      final day = DateTime(2026, 12, 9);
      await phone.saveFood(FoodsCompanion.insert(
          id: 'u1', name: 'Plăcintă de la bunica', kcal: 280, updatedAt: 0));
      await phone.saveFoodEntry(FoodEntriesCompanion.insert(
          id: 'e1', date: day, meal: 'lunch', foodId: 'u1', name: 'Plăcintă de la bunica',
          grams: 150, kcal: 420, updatedAt: 0));
      await phone.saveWeight(day, 88.4);
      await phone.saveWeight(day, 88.2); // aceeași zi: se înlocuiește
      await phone.saveProfile(const NutritionProfilesCompanion(
          sex: Value('female'), birthYear: Value(1990), heightCm: Value(168)));

      final out = await phone.dirtyRows();
      expect(out.foods.length, 1);
      expect(out.foodEntries.length, 1);
      expect(out.weights.length, 1);
      expect(out.profiles.length, 1);
      // Trecem prin JSON, ca în sincronizarea reală.
      await pc.applyRemote(SyncBundle.fromJson(out.toJson()));
      await phone.markClean(out);
      expect((await phone.dirtyRows()).isEmpty, isTrue);

      expect((await pc.allFoods()).single.name, 'Plăcintă de la bunica');
      expect((await pc.foodEntriesBetween(day, day.add(const Duration(days: 1)))).single.kcal, 420);
      expect((await pc.allWeights()).single.kg, 88.2);
      expect((await pc.profile())!.heightCm, 168);

      // Ștergerea pe PC ajunge înapoi pe telefon.
      final e = (await pc.foodEntriesBetween(day, day.add(const Duration(days: 1)))).single;
      await pc.deleteFoodEntry(e);
      await phone.applyRemote(await pc.changedSince(0));
      expect(await phone.foodEntriesBetween(day, day.add(const Duration(days: 1))), isEmpty);

      await phone.close();
      await pc.close();
    });

    test('migrarea v4 → v5 adaugă tabelele fără să atingă datele', () async {
      final dir = Directory.systemTemp.createTempSync('finante_mig');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/db.sqlite');
      // O bază v4: schema completă minus tabelele de alimentație.
      var db = AppDatabase(NativeDatabase(file), isServer: true);
      final cats = (await db.allCategories()).length;
      for (final t in ['foods', 'food_entries', 'body_weights', 'nutrition_profiles']) {
        await db.customStatement('DROP TABLE $t');
      }
      await db.customStatement('PRAGMA user_version = 4');
      await db.close();

      db = AppDatabase(NativeDatabase(file), isServer: true);
      expect((await db.allCategories()).length, cats);
      await db.saveWeight(DateTime(2026, 12, 1), 80);
      expect((await db.allWeights()).single.kg, 80);
      await db.close();
    });

    test('un pachet fără câmpurile noi (versiune veche) se citește', () {
      final b = SyncBundle.fromJson({'transactions': [], 'categories': [], 'rules': [], 'budgets': []});
      expect(b.foods, isEmpty);
      expect(b.isEmpty, isTrue);
    });
  });
}

bool matchesDiacritics(String name, String q) =>
    name.toLowerCase().replaceAll('â', 'a').replaceAll('ă', 'a').contains(q);
