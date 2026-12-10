import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../core/db/database.dart';
import '../../core/text_utils.dart';

/// Un aliment care se poate adăuga în jurnal: din catalogul inclus în
/// aplicație sau adăugat de utilizator. Valorile sunt la 100 g.
class FoodItem {
  final String id;
  final String name;
  final String group;
  final double kcal;
  final double protein;
  final double fat;
  final double carbs;
  final String? unitName;
  final double? unitGrams;
  final bool custom;

  FoodItem({
    required this.id,
    required this.name,
    this.group = '',
    required this.kcal,
    this.protein = 0,
    this.fat = 0,
    this.carbs = 0,
    this.unitName,
    this.unitGrams,
    this.custom = false,
  });

  factory FoodItem.fromRow(Food f) => FoodItem(
        id: f.id,
        name: f.name,
        kcal: f.kcal,
        protein: f.protein,
        fat: f.fat,
        carbs: f.carbs,
        unitName: f.unitName,
        unitGrams: f.unitGrams,
        custom: true,
      );

  /// Valorile pentru [grams] grame.
  ({double kcal, double protein, double fat, double carbs}) forGrams(double grams) {
    final k = grams / 100;
    return (kcal: kcal * k, protein: protein * k, fat: fat * k, carbs: carbs * k);
  }

  late final String searchKey = matchForm(name);
}

/// Catalogul inclus (assets/foods_ro.json) plus alimentele utilizatorului.
class FoodCatalog {
  final List<FoodItem> items;
  final Map<String, FoodItem> _byId;

  FoodCatalog(this.items) : _byId = {for (final i in items) i.id: i};

  FoodItem? byId(String id) => _byId[id];

  /// Citește catalogul din JSON-ul inclus (id-urile primesc prefixul „b:”).
  static List<FoodItem> parseBuiltin(String json) {
    final list = (jsonDecode(json) as Map<String, dynamic>)['foods'] as List;
    return [
      for (final r in list.cast<List>())
        FoodItem(
          id: 'b:${r[0]}',
          name: r[1] as String,
          group: r[2] as String,
          kcal: (r[3] as num).toDouble(),
          protein: (r[4] as num).toDouble(),
          fat: (r[5] as num).toDouble(),
          carbs: (r[6] as num).toDouble(),
          unitName: r.length > 7 ? r[7] as String? : null,
          unitGrams: r.length > 8 ? (r[8] as num?)?.toDouble() : null,
        ),
    ];
  }

  static List<FoodItem>? _builtinCache;

  static Future<List<FoodItem>> loadBuiltin() async =>
      _builtinCache ??= parseBuiltin(await rootBundle.loadString('assets/foods_ro.json'));

  /// Caută ignorând diacriticele și ordinea cuvintelor. Fără text: întâi
  /// alimentele folosite des ([usage] = de câte ori a fost adăugat fiecare id).
  List<FoodItem> search(String query, {Map<String, int> usage = const {}}) {
    final words = matchForm(query).split(' ').where((w) => w.isNotEmpty).toList();
    final hits = words.isEmpty
        ? [...items]
        : items.where((i) => words.every(i.searchKey.contains)).toList();
    int score(FoodItem i) {
      var s = (usage[i.id] ?? 0) * 10;
      if (words.isNotEmpty && i.searchKey.startsWith(words.first)) s += 5;
      if (i.custom) s += 2;
      return s;
    }

    hits.sort((a, b) {
      final d = score(b) - score(a);
      return d != 0 ? d : a.name.compareTo(b.name);
    });
    return hits;
  }
}
