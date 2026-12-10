import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import 'food_catalog.dart';
import 'nutrition_service.dart';

final builtinFoodsProvider =
    FutureProvider<List<FoodItem>>((ref) => FoodCatalog.loadBuiltin());

final customFoodsProvider =
    StreamProvider<List<Food>>((ref) => ref.watch(dbProvider).watchFoods());

/// Catalogul complet (inclus + alimentele utilizatorului), null cât se încarcă.
final catalogProvider = Provider<FoodCatalog?>((ref) {
  final builtin = ref.watch(builtinFoodsProvider).value;
  final custom = ref.watch(customFoodsProvider).value;
  if (builtin == null || custom == null) return null;
  return FoodCatalog([...custom.map(FoodItem.fromRow), ...builtin]);
});

final profileProvider =
    StreamProvider<NutritionProfile?>((ref) => ref.watch(dbProvider).watchProfile());

final weightsProvider =
    StreamProvider<List<BodyWeight>>((ref) => ref.watch(dbProvider).watchWeights());

/// Ultima greutate notată.
final latestWeightProvider = Provider<BodyWeight?>((ref) {
  final w = ref.watch(weightsProvider).value;
  return w == null || w.isEmpty ? null : w.last;
});

/// Ținta zilnică (null până există profil și o greutate).
final targetProvider = Provider<NutritionTarget?>((ref) {
  final p = ref.watch(profileProvider).value;
  final w = ref.watch(latestWeightProvider);
  if (p == null || w == null) return null;
  return targetFor(p, w.kg);
});

/// Ziua afișată în fila „Azi”.
class SelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() => dayOf(DateTime.now());

  /// Sensul ultimei schimbări (+1 înainte, −1 înapoi), pentru animații.
  int direction = 0;

  void set(DateTime d) {
    final n = dayOf(d);
    direction = n.compareTo(state).sign;
    state = n;
  }

  void shift(int days) => set(state.add(Duration(days: days)));
}

final selectedDayProvider = NotifierProvider<SelectedDay, DateTime>(SelectedDay.new);

final dayEntriesProvider = StreamProvider<List<FoodEntry>>((ref) {
  final d = ref.watch(selectedDayProvider);
  return ref.watch(dbProvider).watchFoodEntries(d, d.add(const Duration(days: 1)));
});

/// Jurnalul ultimelor 90 de zile (istoric, sfaturi, alimente frecvente).
final recentEntriesProvider = StreamProvider<List<FoodEntry>>((ref) {
  final today = dayOf(DateTime.now());
  return ref.watch(dbProvider).watchFoodEntries(
      today.subtract(const Duration(days: 89)), today.add(const Duration(days: 1)));
});

/// De câte ori a fost adăugat fiecare aliment (pentru sortarea căutării).
final foodUsageProvider = Provider<Map<String, int>>((ref) {
  final entries = ref.watch(recentEntriesProvider).value ?? const [];
  final m = <String, int>{};
  for (final e in entries) {
    m[e.foodId] = (m[e.foodId] ?? 0) + 1;
  }
  return m;
});
