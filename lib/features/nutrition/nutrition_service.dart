import 'dart:math' as math;

import '../../core/db/database.dart';

/// Mesele zilei, în ordinea afișării.
const meals = ['breakfast', 'lunch', 'dinner', 'snack'];

/// Pragul minim de calorii sub care nu se coboară ținta (siguranță).
double minKcalFor(String sex) => sex == 'female' ? 1200 : 1500;

/// ~7700 kcal ≈ 1 kg de grăsime.
const kcalPerKg = 7700.0;

/// Ținta zilnică și macronutrienții, calculați din profil și greutate.
class NutritionTarget {
  final double bmr;
  final double maintenance;
  final double kcal;
  final double protein;
  final double fat;
  final double carbs;
  final double bmi;

  /// true dacă ținta a fost ridicată la pragul minim de siguranță.
  final bool clampedToMinimum;

  /// true dacă IMC-ul e sub 18,5: nu se recomandă deficit.
  final bool underweight;

  const NutritionTarget({
    required this.bmr,
    required this.maintenance,
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.bmi,
    required this.clampedToMinimum,
    required this.underweight,
  });
}

int ageIn(int birthYear, DateTime now) => now.year - birthYear;

/// Metabolismul bazal după Mifflin–St Jeor.
double bmrFor({
  required String sex,
  required double kg,
  required double heightCm,
  required int age,
}) =>
    10 * kg + 6.25 * heightCm - 5 * age + (sex == 'female' ? -161 : 5);

NutritionTarget targetFor(NutritionProfile p, double kg, {DateTime? now}) {
  final age = ageIn(p.birthYear, now ?? DateTime.now());
  final bmr = bmrFor(sex: p.sex, kg: kg, heightCm: p.heightCm, age: age);
  final maintenance = bmr * p.activity;
  final h = p.heightCm / 100;
  final bmi = kg / (h * h);
  final underweight = bmi < 18.5;
  final wantsToLose = p.targetKg != null && p.targetKg! < kg && !underweight;
  final deficit = wantsToLose ? p.paceKg * kcalPerKg / 7 : 0.0;
  var kcal = maintenance - deficit;
  final min = minKcalFor(p.sex);
  final clamped = kcal < min && maintenance > min;
  if (clamped) kcal = min;
  // Proteine 1,6 g/kg (din greutatea țintă dacă e mai mică, cu limită
  // rezonabilă), grăsimi 27% din calorii, carbohidrații restul.
  final proteinKg = math.min(kg, math.max(p.targetKg ?? kg, kg * 0.8));
  final protein = 1.6 * proteinKg;
  final fat = kcal * 0.27 / 9;
  final carbs = math.max(0.0, (kcal - protein * 4 - fat * 9) / 4);
  return NutritionTarget(
    bmr: bmr,
    maintenance: maintenance,
    kcal: kcal,
    protein: protein,
    fat: fat,
    carbs: carbs,
    bmi: bmi,
    clampedToMinimum: clamped,
    underweight: underweight,
  );
}

/// Totalul unei liste de linii din jurnal.
class DayTotals {
  final double kcal;
  final double protein;
  final double fat;
  final double carbs;
  const DayTotals({this.kcal = 0, this.protein = 0, this.fat = 0, this.carbs = 0});

  factory DayTotals.of(Iterable<FoodEntry> entries) {
    var k = 0.0, p = 0.0, f = 0.0, c = 0.0;
    for (final e in entries) {
      k += e.kcal;
      p += e.protein;
      f += e.fat;
      c += e.carbs;
    }
    return DayTotals(kcal: k, protein: p, fat: f, carbs: c);
  }
}

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// Totaluri pe zile (doar zilele cu cel puțin o linie).
Map<DateTime, DayTotals> totalsByDay(Iterable<FoodEntry> entries) {
  final groups = <DateTime, List<FoodEntry>>{};
  for (final e in entries) {
    groups.putIfAbsent(dayOf(e.date), () => []).add(e);
  }
  return {for (final g in groups.entries) g.key: DayTotals.of(g.value)};
}

/// Media mobilă pe 7 zile a greutății (ultimele 7 zile calendaristice până
/// la fiecare măsurătoare). Netezește variațiile zilnice de apă.
List<(DateTime, double)> weightTrend(List<BodyWeight> weights) {
  final sorted = [...weights]..sort((a, b) => a.date.compareTo(b.date));
  return [
    for (final w in sorted)
      (
        w.date,
        () {
          final from = w.date.subtract(const Duration(days: 6));
          final win = sorted.where((x) => !x.date.isBefore(from) && !x.date.isAfter(w.date));
          return win.map((x) => x.kg).reduce((a, b) => a + b) / win.length;
        }(),
      ),
  ];
}

/// Viteza de slăbire (kg pe săptămână, pozitiv = scade) din trendul ultimelor
/// [days] zile; null dacă nu sunt destule date.
double? lossPerWeek(List<BodyWeight> weights, {int days = 28}) {
  final trend = weightTrend(weights);
  if (trend.length < 2) return null;
  final last = trend.last;
  final from = last.$1.subtract(Duration(days: days));
  final first = trend.firstWhere((t) => !t.$1.isBefore(from));
  final span = last.$1.difference(first.$1).inDays;
  if (span < 7) return null;
  return (first.$2 - last.$2) / span * 7;
}

/// Data estimată la care se atinge [targetKg], la ritmul [perWeek] (kg/săpt.).
DateTime? estimatedTargetDate(double currentKg, double targetKg, double perWeek,
    {DateTime? from}) {
  if (perWeek <= 0 || currentKg <= targetKg) return null;
  final weeks = (currentKg - targetKg) / perWeek;
  return (from ?? DateTime.now()).add(Duration(days: (weeks * 7).round()));
}
