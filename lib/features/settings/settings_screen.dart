import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/providers.dart';
import '../../ui/common.dart';
import '../categories/categories_screen.dart';
import '../categories/rules_screen.dart';
import '../import/import_actions.dart';
import '../import/notification_bridge.dart';
import 'notifications_section.dart';
import 'sync_section.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setări')),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        if (isDesktop) const DesktopSyncSection() else const PhoneSyncSection(),
        if (NotificationBridge.supported) const NotificationsSection(),
        SectionCard(
          title: 'Date',
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.upload_file),
              title: const Text('Importă extras maib (PDF)'),
              subtitle: const Text('Poți selecta mai multe luni deodată. Re-importul '
                  'aceluiași extras nu creează dubluri.'),
              onTap: () => pickAndImportStatement(context, ref),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.category),
              title: const Text('Categorii și bugete'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.rule),
              title: const Text('Reguli de categorizare'),
              subtitle: const Text('Ce cuvinte duc la ce categorie'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const RulesScreen())),
            ),
          ]),
        ),
        const _AiKeySection(),
        if (isDesktop)
          SectionCard(
            title: 'Despre',
            child: FutureBuilder(
              future: getApplicationSupportDirectory(),
              builder: (_, s) => SelectableText(
                'Baza de date: ${s.data?.path ?? '…'}\\finante.sqlite\n'
                'Fă o copie a acestui fișier ca backup.',
              ),
            ),
          ),
      ]),
    );
  }
}

class _AiKeySection extends ConsumerStatefulWidget {
  const _AiKeySection();

  @override
  ConsumerState<_AiKeySection> createState() => _AiKeySectionState();
}

class _AiKeySectionState extends ConsumerState<_AiKeySection> {
  bool? _hasKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final k = await ref.read(aiAdvisorProvider).apiKey();
    if (mounted) setState(() => _hasKey = k != null);
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Sfaturi AI (opțional)',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Cu o cheie API Anthropic (console.anthropic.com), ecranul Sfaturi '
            'poate cere de la Claude un plan personalizat de economisire. Se trimit '
            'doar totaluri pe categorii și nume de comercianți. Costul este de câțiva '
            'cenți per analiză.'),
        const SizedBox(height: 12),
        Row(children: [
          Icon(_hasKey == true ? Icons.key : Icons.key_off,
              color: _hasKey == true ? Colors.green : null),
          const SizedBox(width: 8),
          Expanded(child: Text(_hasKey == true ? 'Cheie salvată' : 'Nicio cheie')),
          if (_hasKey == true)
            TextButton(
              onPressed: () async {
                await ref.read(aiAdvisorProvider).setApiKey(null);
                await _load();
              },
              child: const Text('Șterge'),
            ),
          FilledButton.tonal(
            onPressed: () async {
              final c = TextEditingController();
              final v = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Cheie API Anthropic'),
                  content: TextField(
                    controller: c,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'sk-ant-…'),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anulează')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Salvează')),
                  ],
                ),
              );
              if (v != null && v.trim().isNotEmpty) {
                await ref.read(aiAdvisorProvider).setApiKey(v);
                await _load();
                if (context.mounted) showSnack(context, 'Cheia a fost salvată în siguranță.');
              }
            },
            child: Text(_hasKey == true ? 'Schimbă' : 'Adaugă cheie'),
          ),
        ]),
      ]),
    );
  }
}
