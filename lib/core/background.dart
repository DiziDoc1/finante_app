import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/import/notification_bridge.dart';
import '../features/import/notification_parser.dart';
import 'providers.dart';

/// Pe telefon: golește coada de notificări și sincronizează cu PC-ul la
/// pornire, la revenirea în aplicație și la fiecare 5 minute.
/// Pe PC: pornește serverul de sincronizare.
class BackgroundServices with WidgetsBindingObserver {
  final ProviderContainer container;
  Timer? _timer;

  BackgroundServices(this.container);

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    if (isDesktop) {
      try {
        await container.read(syncServerProvider).start();
      } catch (e) {
        debugPrint('Serverul de sincronizare nu a pornit: $e');
      }
      return;
    }
    await applyNotificationConfig();
    unawaited(tick());
    _timer = Timer.periodic(const Duration(minutes: 5), (_) => tick());
  }

  Future<void> applyNotificationConfig() async {
    final db = container.read(dbProvider);
    final raw = await db.getValue('notif_packages');
    final packages = raw == null
        ? defaultNotificationPackages
        : [for (final p in jsonDecode(raw) as List) p as String];
    final captureAll = await db.getValue('notif_capture_all') == '1';
    await NotificationBridge.configure(packages, captureAll: captureAll);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isDesktop) tick();
  }

  /// Procesează notificările noi și sincronizează (dacă e asociat).
  Future<int> tick({bool manual = false}) async {
    var added = 0;
    try {
      final items = await NotificationBridge.drain();
      final importer = container.read(importServiceProvider);
      for (final n in items) {
        final id = await importer.ingestNotification(
            packageName: n.packageName, title: n.title, text: n.text, postedAt: n.postedAt);
        if (id != null) added++;
      }
    } catch (e) {
      debugPrint('Eroare la citirea notificărilor: $e');
    }
    await syncNow(silent: !manual);
    return added;
  }

  Future<void> syncNow({bool silent = false}) async {
    final client = container.read(syncClientProvider);
    final status = container.read(syncStatusProvider.notifier);
    if (await client.pairing() == null) return;
    final prev = container.read(syncStatusProvider);
    status.update(SyncStatus(running: true, message: 'Se sincronizează…', lastOk: prev.lastOk));
    try {
      final r = await client.sync();
      status.update(SyncStatus(
          message: 'Sincronizat cu PC-ul (${r.pushed} trimise, ${r.pulled} primite)',
          lastOk: DateTime.now()));
    } catch (e) {
      status.update(SyncStatus(message: '$e', error: true, lastOk: prev.lastOk));
    }
  }

  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

final backgroundProvider = Provider<BackgroundServices>((ref) => throw UnimplementedError());
