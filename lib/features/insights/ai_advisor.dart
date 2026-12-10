import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../../l10n/l10n.dart';
import '../stats/stats_service.dart';
import 'rules_engine.dart';

/// Sfaturi generate de Claude, pe baza **totalurilor agregate** (fără
/// descrieri de tranzacții, fără numere de cont sau card).
///
/// Cheia API se salvează în Windows Credential Manager / Android Keystore,
/// prin flutter_secure_storage. Se folosește HTTP direct, pentru că Dart
/// nu are un SDK Anthropic oficial.
class AiAdvisor {
  static const _keyName = 'anthropic_api_key';
  static const model = 'claude-opus-5-5';
  final FlutterSecureStorage _storage;
  final http.Client _http;

  AiAdvisor({FlutterSecureStorage? storage, http.Client? client})
      : _storage = storage ?? const FlutterSecureStorage(),
        _http = client ?? http.Client();

  Future<String?> apiKey() => _storage.read(key: _keyName);
  Future<void> setApiKey(String? key) => key == null || key.trim().isEmpty
      ? _storage.delete(key: _keyName)
      : _storage.write(key: _keyName, value: key.trim());

  /// Datele trimise: totaluri pe categorii pentru ultimele luni, top
  /// comercianți (doar nume comerciale, ex. „Linella”) și sfaturile locale.
  static Map<String, dynamic> buildPayload({
    required StatsService stats,
    required List<MonthSummary> months,
    required List<Insight> localInsights,
  }) {
    String name(String id) => stats.categories[id]?.name ?? id;
    final last = months.last;
    return {
      'moneda': 'MDL',
      'luna_analizata': '${last.month.year}-${last.month.month.toString().padLeft(2, '0')}',
      'luni': [
        for (final m in months)
          {
            'luna': '${m.month.year}-${m.month.month.toString().padLeft(2, '0')}',
            'total_cheltuieli': m.spent.round(),
            'pe_categorii': {
              for (final e in m.byCategory.entries)
                name(e.key): e.value.round(),
            },
          }
      ],
      'top_comercianti_luna': [
        for (final x in last.merchants.take(12))
          {
            'comerciant': x.merchant,
            'categorie': name(x.categoryId ?? ''),
            'total': x.amount.round(),
            'nr_plati': x.count,
          }
      ],
      'observatii_locale': [for (final i in localInsights) i.title],
    };
  }

  /// [system] și [instruction] înlocuiesc rolul și cererea implicite
  /// (sfaturi financiare), ex. pentru planul de mese din Alimentație.
  Future<String> advise(Map<String, dynamic> payload,
      {String? system, String? instruction}) async {
    final key = await apiKey();
    if (key == null) {
      throw StateError(tr.aiErrNoKey);
    }
    final body = {
      'model': model,
      'max_tokens': 16000,
      'output_config': {'effort': 'low'},
      'fallbacks': 'default',
      'system': system ??
          'Ești un consilier financiar personal pentru un utilizator '
          'din Republica Moldova (sume în lei moldovenești, MDL). Răspunzi '
          'în limba ${const {'ro': 'română', 'ru': 'rusă', 'en': 'engleză'}[currentLang]}, '
          'concret și prietenos. Primești doar totaluri '
          'agregate pe categorii și comercianți.',
      'messages': [
        {
          'role': 'user',
          'content': '${instruction ?? 'Analizează cheltuielile mele și dă-mi 5–7 sfaturi '
              'practice de economisire pentru luna următoare, ordonate după '
              'impact. Pentru fiecare sfat: un titlu scurt, de ce (cu cifre '
              'din date) și cât aș putea economisi aproximativ pe lună. '
              'Încheie cu o propunere de buget lunar pe categorii. '
              'Folosește Markdown simplu (titluri ##, liste).'}\n\n'
              'Date:\n${const JsonEncoder.withIndent('  ').convert(payload)}',
        }
      ],
    };

    final res = await _http.post(
      Uri.parse('https://api.anthropic.com/v1/messages'),
      headers: {
        'content-type': 'application/json',
        'x-api-key': key,
        'anthropic-version': '2026-10-21',
        'anthropic-beta': 'server-side-fallback-2026-07-01',
      },
      body: jsonEncode(body),
    );
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      final err = (j['error'] as Map?)?['message'] ?? res.body;
      throw Exception(tr.aiErrApi(res.statusCode, '$err'));
    }
    if (j['stop_reason'] == 'refusal') {
      throw Exception(tr.aiErrRefusal);
    }
    final text = (j['content'] as List)
        .whereType<Map>()
        .where((b) => b['type'] == 'text')
        .map((b) => b['text'] as String)
        .join('\n')
        .trim();
    if (text.isEmpty) throw Exception(tr.aiErrEmpty);
    return text;
  }
}
