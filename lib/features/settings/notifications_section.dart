import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/background.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../ui/common.dart';
import '../import/notification_bridge.dart';
import '../import/notification_parser.dart';

/// Setările pentru citirea notificărilor de plată (doar Android).
class NotificationsSection extends ConsumerStatefulWidget {
  const NotificationsSection({super.key});

  @override
  ConsumerState<NotificationsSection> createState() => _NotificationsSectionState();
}

class _NotificationsSectionState extends ConsumerState<NotificationsSection>
    with WidgetsBindingObserver {
  bool? _granted;
  List<String> _packages = defaultNotificationPackages;
  bool _captureAll = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    final granted = await NotificationBridge.isPermissionGranted();
    final raw = await db.getValue('notif_packages');
    final all = await db.getValue('notif_capture_all') == '1';
    if (!mounted) return;
    setState(() {
      _granted = granted;
      _packages = raw == null
          ? defaultNotificationPackages
          : [for (final p in jsonDecode(raw) as List) p as String];
      _captureAll = all;
    });
  }

  Future<void> _save() async {
    final db = ref.read(dbProvider);
    await db.setValue('notif_packages', jsonEncode(_packages));
    await db.setValue('notif_capture_all', _captureAll ? '1' : '0');
    await ref.read(backgroundProvider).applyNotificationConfig();
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Notificări bancare',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(_granted == true ? Icons.notifications_active : Icons.notifications_off,
              color: _granted == true ? Colors.green : Theme.of(context).colorScheme.error),
          title: Text(_granted == true
              ? 'Acces la notificări: permis'
              : 'Acces la notificări: nepermis'),
          subtitle: const Text('Aplicația citește doar notificările de la aplicațiile '
              'din lista de mai jos (Google Wallet, maib) și extrage suma și comerciantul.'),
          trailing: _granted == true
              ? null
              : FilledButton(
                  onPressed: NotificationBridge.openPermissionSettings,
                  child: const Text('Permite')),
        ),
        const SizedBox(height: 8),
        Text('Aplicații urmărite', style: Theme.of(context).textTheme.labelLarge),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final p in _packages)
            InputChip(
              label: Text(p),
              onDeleted: () {
                setState(() => _packages = [..._packages]..remove(p));
                _save();
              },
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('Adaugă'),
            onPressed: () async {
              final c = TextEditingController();
              final v = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Pachet aplicație'),
                  content: TextField(
                    controller: c,
                    decoration: const InputDecoration(hintText: 'ex. md.maib.mobile'),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Anulează')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, c.text.trim()),
                        child: const Text('Adaugă')),
                  ],
                ),
              );
              if (v != null && v.isNotEmpty) {
                setState(() => _packages = [..._packages, v]);
                await _save();
              }
            },
          ),
        ]),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _captureAll,
          onChanged: (v) {
            setState(() => _captureAll = v);
            _save();
          },
          title: const Text('Mod diagnostic'),
          subtitle: const Text('Salvează notificările de la orice aplicație, ca să afli '
              'numele pachetului băncii. Oprește-l după aceea.'),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const RawNotificationsPage())),
            icon: const Icon(Icons.list_alt),
            label: const Text('Ultimele notificări primite'),
          ),
        ),
      ]),
    );
  }
}

class RawNotificationsPage extends ConsumerWidget {
  const RawNotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_rawProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificări primite'),
        actions: [
          IconButton(
            tooltip: 'Verifică acum',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              final n = await ref.read(backgroundProvider).tick(manual: true);
              if (context.mounted) showSnack(context, '$n tranzacții noi din notificări.');
            },
          ),
        ],
      ),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) => items.isEmpty
            ? const EmptyState(
                icon: Icons.notifications_none,
                title: 'Nicio notificare încă',
                message: 'Fă o plată cu cardul sau cu Google Pay. Notificarea va apărea aici.')
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final n = items[i];
                  final (icon, color) = switch (n.status) {
                    'parsed' => (Icons.check_circle, Colors.green),
                    'duplicate' => (Icons.copy, Colors.orange),
                    _ => (Icons.block, Colors.grey),
                  };
                  return ListTile(
                    leading: Icon(icon, color: color),
                    title: Text(n.title.isEmpty ? '(fără titlu)' : n.title),
                    subtitle: Text('${n.body}\n${n.packageName} · '
                        '${dateTime(DateTime.fromMillisecondsSinceEpoch(n.postedAt))}'),
                    isThreeLine: true,
                  );
                },
              ),
      ),
    );
  }
}

final _rawProvider = StreamProvider((ref) => ref.watch(dbProvider).watchRecentNotifications());
