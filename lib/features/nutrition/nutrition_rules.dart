import '../../core/db/database.dart';
import '../../l10n/l10n.dart';
import '../insights/rules_engine.dart' show Insight, InsightLevel;
import 'food_catalog.dart';
import 'nutrition_service.dart';

/// Băuturi cu zahăr și alcool din catalogul inclus.
const sugaryDrinks = {'b:suc_portocale', 'b:suc_mere', 'b:compot', 'b:cola', 'b:energizant', 'b:kvas'};
const alcoholDrinks = {'b:bere', 'b:vin_rosu_sec', 'b:vin_alb_sec', 'b:vin_dulce', 'b:vodca'};

/// Agregatele ultimelor 7 zile încheiate (fără ziua de azi, care e în curs).
class WeekStats {
  final int daysLogged;
  final DayTotals avg;
  final double sweetShare;
  final double alcoholShare;
  final double snackShare;
  final double produceGramsPerDay;
  final List<(String, int)> topFoods;

  const WeekStats({
    required this.daysLogged,
    required this.avg,
    required this.sweetShare,
    required this.alcoholShare,
    required this.snackShare,
    required this.produceGramsPerDay,
    required this.topFoods,
  });

  factory WeekStats.of(List<FoodEntry> entries, FoodCatalog? catalog, DateTime now) {
    final today = dayOf(now);
    final from = today.subtract(const Duration(days: 7));
    final week = entries.where((e) => !e.date.isBefore(from) && e.date.isBefore(today)).toList();
    final days = week.map((e) => dayOf(e.date)).toSet().length;
    final total = DayTotals.of(week);
    String group(FoodEntry e) => catalog?.byId(e.foodId)?.group ?? '';
    double kcalWhere(bool Function(FoodEntry) f) => week.where(f).fold(0.0, (s, e) => s + e.kcal);
    double share(double v) => total.kcal <= 0 ? 0 : v / total.kcal;
    final counts = <String, int>{};
    for (final e in week) {
      counts[e.name] = (counts[e.name] ?? 0) + 1;
    }
    final top = counts.entries.toList()..sort((a, b) => b.value - a.value);
    return WeekStats(
      daysLogged: days,
      avg: days == 0
          ? const DayTotals()
          : DayTotals(
              kcal: total.kcal / days,
              protein: total.protein / days,
              fat: total.fat / days,
              carbs: total.carbs / days),
      sweetShare: share(kcalWhere((e) => group(e) == 'Dulciuri' || sugaryDrinks.contains(e.foodId))),
      alcoholShare: share(kcalWhere((e) => alcoholDrinks.contains(e.foodId))),
      snackShare: share(kcalWhere((e) => e.meal == 'snack')),
      produceGramsPerDay: days == 0
          ? 0
          : week
                  .where((e) => const {'Legume', 'Fructe'}.contains(group(e)))
                  .fold(0.0, (s, e) => s + e.grams) /
              days,
      topFoods: [for (final t in top.take(15)) (t.key, t.value)],
    );
  }
}

/// Alimente bogate în proteine și sărace în calorii: întâi cele pe care
/// utilizatorul le mănâncă deja, apoi din catalog.
List<FoodItem> proteinSuggestions(FoodCatalog catalog, Map<String, int> usage, {int take = 4}) {
  bool lean(FoodItem f) => f.kcal > 0 && f.protein * 4 / f.kcal >= 0.35 && f.protein >= 10;
  final known = catalog.items.where((f) => lean(f) && (usage[f.id] ?? 0) > 0).toList()
    ..sort((a, b) => (usage[b.id] ?? 0) - (usage[a.id] ?? 0));
  final others = catalog.items.where((f) => lean(f) && (usage[f.id] ?? 0) == 0).toList()
    ..sort((a, b) => (b.protein / b.kcal).compareTo(a.protein / a.kcal));
  return [...known, ...others].take(take).toList();
}

/// Sfaturi locale (fără internet) despre alimentație.
List<Insight> nutritionInsights({
  required List<FoodEntry> entries,
  required NutritionProfile? profile,
  required NutritionTarget? target,
  required List<BodyWeight> weights,
  required FoodCatalog? catalog,
  Map<String, int> usage = const {},
  DateTime? now,
}) {
  final n = now ?? DateTime.now();
  final w = WeekStats.of(entries, catalog, n);
  final out = <Insight>[];
  String r(double v) => v.round().toString();
  String pct(double v) => '${(v * 100).round()}%';

  if (profile == null || target == null) {
    out.add(Insight(title: tr.nInsProfileTitle, message: tr.nInsProfileBody, level: InsightLevel.info, icon: 'info'));
  }
  if (w.daysLogged < 3) {
    out.add(Insight(
        title: tr.nInsLogMoreTitle,
        message: tr.nInsLogMoreBody('${w.daysLogged}'),
        level: InsightLevel.info,
        icon: 'calendar'));
    if (w.daysLogged == 0) return out;
  }

  if (target != null) {
    final diff = w.avg.kcal - target.kcal;
    final minKcal = minKcalFor(profile?.sex ?? 'male');
    if (w.avg.kcal < minKcal * 0.95 && w.daysLogged >= 3) {
      out.add(Insight(
          title: tr.nInsTooLowTitle,
          message: tr.nInsTooLowBody(r(w.avg.kcal), r(minKcal)),
          level: InsightLevel.alert,
          icon: 'warning'));
    } else if (diff > target.kcal * 0.1) {
      out.add(Insight(
          title: tr.nInsOverTitle,
          message: tr.nInsOverBody(r(w.avg.kcal), r(target.kcal), r(diff * 7 / kcalPerKg * 1000)),
          level: InsightLevel.warning,
          icon: 'trend_up'));
    } else if (diff.abs() <= target.kcal * 0.1) {
      out.add(Insight(
          title: tr.nInsOnTargetTitle,
          message: tr.nInsOnTargetBody(r(w.avg.kcal), r(target.kcal)),
          level: InsightLevel.good,
          icon: 'savings'));
    }

    if (w.avg.protein < target.protein * 0.8) {
      final ideas = catalog == null ? const <FoodItem>[] : proteinSuggestions(catalog, usage);
      out.add(Insight(
          title: tr.nInsProteinTitle,
          message: tr.nInsProteinBody(r(w.avg.protein), r(target.protein),
              ideas.map((f) => f.name).join(', ')),
          level: InsightLevel.warning,
          icon: 'restaurant'));
    }
  }

  if (w.sweetShare > 0.15) {
    out.add(Insight(
        title: tr.nInsSweetsTitle,
        message: tr.nInsSweetsBody(pct(w.sweetShare)),
        level: InsightLevel.warning,
        icon: 'cart'));
  }
  if (w.alcoholShare > 0.05) {
    out.add(Insight(
        title: tr.nInsAlcoholTitle,
        message: tr.nInsAlcoholBody(pct(w.alcoholShare)),
        level: InsightLevel.info,
        icon: 'info'));
  }
  if (w.snackShare > 0.25) {
    out.add(Insight(
        title: tr.nInsSnacksTitle,
        message: tr.nInsSnacksBody(pct(w.snackShare)),
        level: InsightLevel.info,
        icon: 'repeat'));
  }
  if (w.daysLogged >= 3 && w.produceGramsPerDay < 300) {
    out.add(Insight(
        title: tr.nInsProduceTitle,
        message: tr.nInsProduceBody(r(w.produceGramsPerDay)),
        level: InsightLevel.info,
        icon: 'restaurant'));
  }

  // Greutatea nu mai scade de 2 săptămâni, deși ținta e mai jos.
  final targetKg = profile?.targetKg;
  if (targetKg != null && weights.length >= 4) {
    final trend = weightTrend(weights);
    final rate = lossPerWeek(weights, days: 14);
    final span = trend.last.$1.difference(trend.first.$1).inDays;
    if (span >= 14 && rate != null && rate < 0.1 && trend.last.$2 > targetKg) {
      out.add(Insight(
          title: tr.nInsPlateauTitle,
          message: tr.nInsPlateauBody,
          level: InsightLevel.info,
          icon: 'trend_down'));
    }
  }
  return out;
}

/// Datele trimise la Claude pentru planul de mese: doar agregate, fără date
/// personale în afara celor din profil.
Map<String, dynamic> mealPlanPayload({
  required NutritionProfile? profile,
  required NutritionTarget? target,
  required double? currentKg,
  required WeekStats week,
  required double? monthlyFoodBudget,
  DateTime? now,
}) =>
    {
      if (profile != null) ...{
        'sex': profile.sex == 'female' ? 'femeie' : 'bărbat',
        'varsta': ageIn(profile.birthYear, now ?? DateTime.now()),
        'inaltime_cm': profile.heightCm.round(),
        if (profile.targetKg != null) 'greutate_tinta_kg': profile.targetKg,
        'ritm_kg_pe_saptamana': profile.paceKg,
      },
      'greutate_actuala_kg': ?currentKg,
      if (target != null)
        'tinta_zilnica': {
          'kcal': target.kcal.round(),
          'proteine_g': target.protein.round(),
          'grasimi_g': target.fat.round(),
          'carbohidrati_g': target.carbs.round(),
        },
      'media_ultimelor_7_zile': {
        'zile_notate': week.daysLogged,
        'kcal': week.avg.kcal.round(),
        'proteine_g': week.avg.protein.round(),
        'grasimi_g': week.avg.fat.round(),
        'carbohidrati_g': week.avg.carbs.round(),
        'procent_dulciuri_si_bauturi_dulci': (week.sweetShare * 100).round(),
        'procent_gustari': (week.snackShare * 100).round(),
      },
      'alimente_frecvente': [for (final f in week.topFoods) f.$1],
      'buget_lunar_produse_mdl': ?monthlyFoodBudget?.round(),
    };
