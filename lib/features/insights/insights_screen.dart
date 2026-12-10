import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../stats/stats_service.dart';
import 'ai_advisor.dart';
import 'rules_engine.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  final Map<DateTime, String> _aiAnswers = {};
  bool _aiLoading = false;
  bool? _hasKey;

  @override
  void initState() {
    super.initState();
    _checkKey();
  }

  Future<void> _checkKey() async {
    final k = await ref.read(aiAdvisorProvider).apiKey();
    if (mounted) setState(() => _hasKey = k != null);
  }

  @override
  Widget build(BuildContext context) {
    final txns = ref.watch(transactionsProvider).value;
    final stats = ref.watch(statsServiceProvider);
    final budgets = ref.watch(budgetsProvider).value ?? const [];
    final month = ref.watch(selectedMonthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sfaturi'),
        actions: const [MonthSelector(), SizedBox(width: 8)],
      ),
      body: (txns == null || stats == null)
          ? const Center(child: CircularProgressIndicator())
          : Builder(builder: (context) {
              final engine = InsightsEngine(stats);
              final insights = engine.analyze(
                all: txns,
                month: month,
                budgets: {for (final b in budgets) b.categoryId: b.monthlyLimit},
              );
              return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    'Analiza pentru ${monthYear(month)}, pe baza regulilor locale '
                    '(datele nu părăsesc dispozitivul).',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                for (final i in insights) _InsightCard(i),
                _aiSection(context, stats, txns, month, insights),
              ]);
            }),
    );
  }

  Widget _aiSection(BuildContext context, StatsService stats, List<Txn> txns, DateTime month,
      List<Insight> local) {
    final answer = _aiAnswers[month];
    return SectionCard(
      title: 'Sfaturi AI (Claude)',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_hasKey == false)
          const Text('Adaugă o cheie API Anthropic în Setări → Sfaturi AI ca să primești '
              'și o analiză personalizată. Se trimit doar totaluri pe categorii și '
              'numele comercianților, fără numere de cont sau card.')
        else ...[
          const Text('Trimite totalurile pe categorii din ultimele 4 luni și primești '
              'un plan personalizat de economisire.'),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              onPressed: _aiLoading || _hasKey != true
                  ? null
                  : () async {
                      setState(() => _aiLoading = true);
                      try {
                        final months = stats.lastMonths(txns, month, 4);
                        final payload = AiAdvisor.buildPayload(
                            stats: stats, months: months, localInsights: local);
                        final text = await ref.read(aiAdvisorProvider).advise(payload);
                        setState(() => _aiAnswers[month] = text);
                      } catch (e) {
                        if (context.mounted) showSnack(context, '$e', error: true);
                      } finally {
                        if (mounted) setState(() => _aiLoading = false);
                      }
                    },
              icon: _aiLoading
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome),
              label: Text(answer == null ? 'Cere sfaturi AI' : 'Generează din nou'),
            ),
          ),
        ],
        if (answer != null) ...[
          const Divider(height: 32),
          SimpleMarkdown(answer),
        ],
      ]),
    );
  }
}

class _InsightCard extends StatelessWidget {
  final Insight insight;
  const _InsightCard(this.insight);

  static const _icons = {
    'savings': Icons.savings,
    'trend_up': Icons.trending_up,
    'trend_down': Icons.trending_down,
    'pie': Icons.pie_chart,
    'restaurant': Icons.restaurant,
    'cart': Icons.shopping_cart,
    'fuel': Icons.local_gas_station,
    'repeat': Icons.autorenew,
    'currency': Icons.currency_exchange,
    'casino': Icons.casino,
    'warning': Icons.warning_amber,
    'bank': Icons.account_balance,
    'cash': Icons.payments,
    'budget': Icons.account_balance_wallet,
    'coins': Icons.toll,
    'calendar': Icons.calendar_today,
    'info': Icons.info_outline,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (insight.level) {
      InsightLevel.good => Colors.green.shade600,
      InsightLevel.info => scheme.primary,
      InsightLevel.warning => Colors.orange.shade700,
      InsightLevel.alert => scheme.error,
    };
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_icons[insight.icon] ?? Icons.lightbulb_outline, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(insight.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(insight.message),
              if (insight.potentialSaving != null && insight.potentialSaving! > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Chip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.savings, size: 16),
                    label: Text('Economie posibilă: ~${money(insight.potentialSaving!)}/lună'),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Afișare minimală de Markdown (titluri, liste, **bold**), suficientă pentru
/// răspunsul AI, fără dependențe suplimentare.
class SimpleMarkdown extends StatelessWidget {
  final String text;
  const SimpleMarkdown(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final widgets = <Widget>[];
    for (final raw in text.split('\n')) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: 6));
      } else if (line.startsWith('#')) {
        final level = line.indexOf(RegExp(r'[^#]'));
        widgets.add(Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text.rich(_inline(line.substring(level).trim()),
              style: (level <= 2 ? t.titleMedium : t.titleSmall)
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ));
      } else if (RegExp(r'^\s*([-*]|\d+\.)\s').hasMatch(line)) {
        final m = RegExp(r'^(\s*)([-*]|\d+\.)\s(.*)$').firstMatch(line)!;
        final indent = m.group(1)!.length * 6.0;
        final bullet = m.group(2)!.endsWith('.') ? m.group(2)! : '•';
        widgets.add(Padding(
          padding: EdgeInsets.only(left: 8 + indent, bottom: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 22, child: Text(bullet)),
            Expanded(child: Text.rich(_inline(m.group(3)!))),
          ]),
        ));
      } else if (line.startsWith('|')) {
        widgets.add(Text(line, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)));
      } else {
        widgets.add(Text.rich(_inline(line)));
      }
    }
    return SelectionArea(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: widgets),
    );
  }

  TextSpan _inline(String s) {
    final spans = <TextSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*');
    var last = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > last) spans.add(TextSpan(text: s.substring(last, m.start)));
      spans.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.w700)));
      last = m.end;
    }
    if (last < s.length) spans.add(TextSpan(text: s.substring(last)));
    return TextSpan(children: spans);
  }
}
