import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../categories/defaults.dart' show Cat;
import '../insights/insights_screen.dart' show InsightCard, SimpleMarkdown;
import 'nutrition_providers.dart';
import 'nutrition_rules.dart';

/// Fila „Sfaturi” din Alimentație: reguli locale + plan de mese de la Claude.
class NutritionInsightsScreen extends ConsumerStatefulWidget {
  const NutritionInsightsScreen({super.key});

  @override
  ConsumerState<NutritionInsightsScreen> createState() => _NutritionInsightsScreenState();
}

class _NutritionInsightsScreenState extends ConsumerState<NutritionInsightsScreen> {
  String? _answer;
  bool _loading = false;
  bool? _hasKey;

  @override
  void initState() {
    super.initState();
    ref.read(aiAdvisorProvider).apiKey().then((k) {
      if (mounted) setState(() => _hasKey = k != null);
    });
  }

  /// Bugetul lunar pentru „Produse” din Finanțe: totalul lunii trecute.
  double? _foodBudget() {
    final stats = ref.read(statsServiceProvider);
    final txns = ref.read(transactionsProvider).value;
    if (stats == null || txns == null || txns.isEmpty) return null;
    final now = DateTime.now();
    final v = stats.summarize(txns, DateTime(now.year, now.month - 1)).byRoot[Cat.food];
    return v == null || v <= 0 ? null : v;
  }

  Map<String, dynamic> _payload() => mealPlanPayload(
        profile: ref.read(profileProvider).value,
        target: ref.read(targetProvider),
        currentKg: ref.read(latestWeightProvider)?.kg,
        week: WeekStats.of(ref.read(recentEntriesProvider).value ?? const [],
            ref.read(catalogProvider), DateTime.now()),
        monthlyFoodBudget: _foodBudget(),
      );

  Future<void> _askClaude() async {
    final payload = _payload();
    // Înainte de trimitere, utilizatorul vede exact ce pleacă.
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.mealPlanSendTitle),
        content: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr.mealPlanSendBody),
            const SizedBox(height: 12),
            SelectableText(const JsonEncoder.withIndent('  ').convert(payload),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr.send)),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _loading = true);
    try {
      final lang = const {'ro': 'română', 'ru': 'rusă', 'en': 'engleză'}[currentLang];
      final text = await ref.read(aiAdvisorProvider).advise(
            payload,
            system: 'Ești un nutriționist prietenos pentru un utilizator din Republica '
                'Moldova care vrea să slăbească sănătos. Răspunzi în limba $lang, concret. '
                'Folosești alimente obișnuite în Moldova și România, accesibile ca preț. '
                'Nu recomanzi niciodată sub ținta de calorii primită și amintești că '
                'sfaturile sunt generale, nu medicale.',
            instruction: 'Pe baza datelor de mai jos: 1) 3–5 observații despre cum mănânc acum '
                '(cu cifre din date); 2) un plan de mese pe 3 zile (mic dejun, prânz, cină, '
                'gustare) care respectă ținta de calorii și proteine, cu gramaje și kcal '
                'aproximative, folosind pe cât posibil alimentele mele frecvente; '
                '3) o listă de cumpărături pentru o săptămână, încadrată în bugetul pentru '
                'produse dacă există. Folosește Markdown simplu (titluri ##, liste).',
          );
      if (mounted) setState(() => _answer = text);
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final insights = nutritionInsights(
      entries: ref.watch(recentEntriesProvider).value ?? const [],
      profile: ref.watch(profileProvider).value,
      target: ref.watch(targetProvider),
      weights: ref.watch(weightsProvider).value ?? const [],
      catalog: ref.watch(catalogProvider),
      usage: ref.watch(foodUsageProvider),
    );
    return Scaffold(
      appBar: AppBar(leading: const HomeButton(), title: Text(tr.navInsights)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(tr.nutritionInsightsIntro, style: Theme.of(context).textTheme.bodySmall),
          ),
          for (final i in insights) InsightCard(i),
          SectionCard(
            title: tr.mealPlanTitle,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(_hasKey == false ? tr.mealPlanNoKey : tr.mealPlanHelp),
              if (_hasKey == true) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: _loading ? null : _askClaude,
                    icon: _loading
                        ? const SizedBox(
                            width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.auto_awesome),
                    label: Text(_answer == null ? tr.mealPlanAsk : tr.regenerate),
                  ),
                ),
              ],
              if (_answer != null) ...[
                const Divider(height: 32),
                SimpleMarkdown(_answer!),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(tr.nutritionDisclaimer, style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
