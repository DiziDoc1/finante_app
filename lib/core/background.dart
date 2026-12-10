import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/import/notification_bridge.dart';
import '../features/import/notification_parser.dart';
import '../features/update/update_ui.dart';
import '../l10n/l10n.dart';
import 'db/database.dart';
import 'providers.dart';

/// Cât timp rămâne pornit modul diagnostic (notificări de la orice aplicație).
const diagnosticModeDuration = Duration(minutes: 30);

/// Momentul până la care e pornit modul diagnostic, sau null dacă e oprit.
Future<DateTime?> diagnosticModeUntil(AppDatabase db) async {
  final ms = int.tryParse(await db.getValue('notif_capture_all_until') ?? '');
  if (ms == null) return null;
  final until = DateTime.fromMillisecondsSinceEpoch(ms);
  return until.isAfter(DateTime.now()) ? until : null;
}

Future<void> setDiagnosticMode(AppDatabase db, bool on) async {
  // Cheia veche ('1' = pornit fără limită de timp) nu mai e folosită.
  await db.setValue('notif_capture_all', null);
  await db.setValue('notif_capture_all_until',
      on ? '${DateTime.now().add(diagnosticModeDuration).millisecondsSinceEpoch}' : null);
}

/// Pe telefon: golește coada de notificări și sincronizează cu PC-ul la
/// pornire, la revenirea în aplicație și la fiecare 5 minute.
/// Pe PC: pornește serverul de sincronizare.
class BackgroundServices with WidgetsBindingObserver {
  final ProviderContainer container;
  Timer? _timer;
  Timer? _updateTimer;

  BackgroundServices(this.container);

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    // Versiuni noi pe GitHub: la 15 secunde după pornire, apoi la 6 ore.
    void checkUpdates() => container.read(updateProvider.notifier).check();
    _updateTimer = Timer(const Duration(seconds: 15), () {
      checkUpdates();
      _updateTimer = Timer.periodic(const Duration(hours: 6), (_) => checkUpdates());
    });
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
    await NotificationBridge.configure(packages,
        captureAllUntil: await diagnosticModeUntil(db));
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
    try {
      await container.read(dbProvider).pruneRawNotifications();
    } catch (e) {
      debugPrint('Eroare la curățarea jurnalului de notificări: $e');
    }
    await syncNow(silent: !manual);
    return added;
  }

  Future<void> syncNow({bool silent = false}) async {
    final client = container.read(syncClientProvider);
    final status = container.read(syncStatusProvider.notifier);
    if (await client.pairing() == null) return;
    final prev = container.read(syncStatusProvider);
    status.update(SyncStatus(running: true, message: tr.syncing, lastOk: prev.lastOk));
    try {
      final r = await client.sync();
      status.update(SyncStatus(
          message: tr.syncedWithPc(r.pushed, r.pulled),
          lastOk: DateTime.now()));
    } catch (e) {
      status.update(SyncStatus(message: '$e', error: true, lastOk: prev.lastOk));
    }
  }

  void dispose() {
    _timer?.cancel();
    _updateTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}

final backgroundProvider = Provider<BackgroundServices>((ref) => throw UnimplementedError());
