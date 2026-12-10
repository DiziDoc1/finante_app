import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/background.dart';
import '../../core/db/database.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../l10n/l10n.dart';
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
  DateTime? _diagnosticUntil;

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
    final until = await diagnosticModeUntil(db);
    if (!mounted) return;
    setState(() {
      _granted = granted;
      _packages = raw == null
          ? defaultNotificationPackages
          : [for (final p in jsonDecode(raw) as List) p as String];
      _diagnosticUntil = until;
    });
  }

  Future<void> _save() async {
    final db = ref.read(dbProvider);
    await db.setValue('notif_packages', jsonEncode(_packages));
    await ref.read(backgroundProvider).applyNotificationConfig();
  }

  Future<void> _setDiagnostic(bool on) async {
    final db = ref.read(dbProvider);
    await setDiagnosticMode(db, on);
    final until = await diagnosticModeUntil(db);
    if (mounted) setState(() => _diagnosticUntil = until);
    await ref.read(backgroundProvider).applyNotificationConfig();
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: tr.bankNotifications,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(_granted == true ? Icons.notifications_active : Icons.notifications_off,
              color: _granted == true ? Colors.green : Theme.of(context).colorScheme.error),
          title: Text(_granted == true ? tr.notifAccessGranted : tr.notifAccessDenied),
          subtitle: Text(tr.notifAccessHelp),
          trailing: _granted == true
              ? null
              : FilledButton(
                  onPressed: NotificationBridge.openPermissionSettings,
                  child: Text(tr.allow)),
        ),
        if (_granted == false)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(tr.notifRestrictedHelp,
                style: Theme.of(context).textTheme.bodySmall),
          ),
        const SizedBox(height: 8),
        Text(tr.watchedApps, style: Theme.of(context).textTheme.labelLarge),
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
            label: Text(tr.add),
            onPressed: () async {
              final c = TextEditingController();
              final v = await showDialog<String>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(tr.appPackage),
                  content: TextField(
                    controller: c,
                    decoration: InputDecoration(hintText: tr.appPackageHint),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, c.text.trim()),
                        child: Text(tr.add)),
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
          value: _diagnosticUntil != null,
          onChanged: _setDiagnostic,
          title: Text(tr.diagnosticMode),
          subtitle: Text([
            if (_diagnosticUntil != null) tr.diagnosticModeUntil(hm(_diagnosticUntil!)),
            tr.diagnosticModeHelp,
          ].join('\n')),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const RawNotificationsPage())),
            icon: const Icon(Icons.list_alt),
            label: Text(tr.recentNotifications),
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
        title: Text(tr.receivedNotifications),
        actions: [
          IconButton(
            tooltip: tr.checkNow,
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              final n = await ref.read(backgroundProvider).tick(manual: true);
              if (context.mounted) showSnack(context, tr.newFromNotifications(n));
            },
          ),
        ],
      ),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (items) => items.isEmpty
            ? EmptyState(
                icon: Icons.notifications_none,
                title: tr.noNotificationsYet,
                message: tr.noNotificationsHelp)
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
                    title: Text(n.title.isEmpty ? tr.noTitle : n.title),
                    subtitle: Text(
                        '${isRedactedNotificationBody(n.body) ? tr.notifTextNotSaved : n.body}\n${n.packageName} · '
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
