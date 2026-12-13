import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';
import '../categories/categories_screen.dart';
import '../categories/rules_screen.dart';
import '../import/import_actions.dart';
import '../import/notification_bridge.dart';
import '../update/update_service.dart';
import '../update/update_ui.dart';
import 'notifications_section.dart';
import 'own_accounts_section.dart';
import 'sync_section.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(tr.navSettings)),
      body: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const _LanguageSection(),
        if (isDesktop) const DesktopSyncSection() else const PhoneSyncSection(),
        if (NotificationBridge.supported) const NotificationsSection(),
        SectionCard(
          title: tr.settingsData,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.upload_file),
              title: Text(tr.importStatementTitle),
              subtitle: Text(tr.importStatementSubtitle),
              onTap: () => pickAndImportStatement(context, ref),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.auto_fix_high),
              title: Text(tr.reconcileTitle),
              subtitle: Text(tr.reconcileSubtitle),
              onTap: () => reconcileAllData(context, ref),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.category),
              title: Text(tr.categoriesAndBudgets),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const CategoriesScreen())),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.rule),
              title: Text(tr.categoryRules),
              subtitle: Text(tr.categoryRulesSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const RulesScreen())),
            ),
          ]),
        ),
        const OwnAccountsSection(),
        const _AiKeySection(),
        if (updatesSupported) const UpdateSection(),
        if (isDesktop)
          SectionCard(
            title: tr.settingsAbout,
            child: FutureBuilder(
              future: _dataDir,
              builder: (_, s) => SelectableText(
                tr.settingsDbPath('${s.data ?? '…'}\\finante.sqlite'),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Folderul bazei de date, citit o singură dată (în teste nu există, iar
/// secțiunea arată „…”).
final Future<String> _dataDir =
    getApplicationSupportDirectory().then((d) => d.path, onError: (_) => '…');

class _LanguageSection extends ConsumerWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider);
    return SectionCard(
      title: tr.language,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr.languageSubtitle),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: [
            for (final l in appLocales)
              ButtonSegment(value: l.languageCode, label: Text(localeNames[l.languageCode]!)),
          ],
          selected: {current.languageCode},
          onSelectionChanged: (s) => ref
              .read(localeProvider.notifier)
              .set(appLocales.firstWhere((l) => l.languageCode == s.first)),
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
      title: tr.aiTitle,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr.aiDescription),
        const SizedBox(height: 12),
        Row(children: [
          Icon(_hasKey == true ? Icons.key : Icons.key_off,
              color: _hasKey == true ? Colors.green : null),
          const SizedBox(width: 8),
          Expanded(child: Text(_hasKey == true ? tr.aiKeySaved : tr.aiNoKey)),
          if (_hasKey == true)
            TextButton(
              onPressed: () async {
                await ref.read(aiAdvisorProvider).setApiKey(null);
                await _load();
              },
              child: Text(tr.delete),
            ),
          FilledButton.tonal(
            onPressed: () async {
              final c = TextEditingController();
              final v = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(tr.aiKeyDialogTitle),
                  content: TextField(
                    controller: c,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'sk-ant-…'),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, c.text), child: Text(tr.save)),
                  ],
                ),
              );
              if (v != null && v.trim().isNotEmpty) {
                await ref.read(aiAdvisorProvider).setApiKey(v);
                await _load();
                if (context.mounted) showSnack(context, tr.aiKeySavedSnack);
              }
            },
            child: Text(_hasKey == true ? tr.change : tr.aiAddKey),
          ),
        ]),
      ]),
    );
  }
}
