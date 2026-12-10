import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/background.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/sync/sync_client.dart';
import '../../core/sync/sync_server.dart';
import '../../l10n/l10n.dart';
import '../../ui/common.dart';

/// Pe PC: starea serverului și codul QR pentru asociere.
class DesktopSyncSection extends ConsumerStatefulWidget {
  const DesktopSyncSection({super.key});

  @override
  ConsumerState<DesktopSyncSection> createState() => _DesktopSyncSectionState();
}

class _DesktopSyncSectionState extends ConsumerState<DesktopSyncSection> {
  PairingInfo? _info;
  List<PairedDevice> _devices = const [];
  bool _showQr = false;
  Timer? _refresh;
  late final SyncServer _server = ref.read(syncServerProvider);

  @override
  void initState() {
    super.initState();
    _load();
    _refresh = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!mounted) return;
      // Asocierea se închide singură după 10 minute: ascundem și codul QR.
      if (_showQr && !_server.pairingOpen) _showQr = false;
      await _load();
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    _server.closePairing();
    super.dispose();
  }

  Future<void> _load() async {
    final info = await _server.pairingInfo();
    final devices = await _server.devices();
    if (mounted) {
      setState(() {
        _info = info;
        _devices = devices;
      });
    }
  }

  void _toggleQr() {
    setState(() => _showQr = !_showQr);
    if (_showQr) {
      _server.openPairing();
    } else {
      _server.closePairing();
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = ref.watch(syncServerProvider);
    final info = _info;
    return SectionCard(
      title: tr.syncWithPhone,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(server.running ? Icons.cloud_done : Icons.cloud_off,
              color: server.running ? Colors.green : Theme.of(context).colorScheme.error),
          title: Text(server.running ? tr.serverRunning(server.port) : tr.serverStopped),
          subtitle: Text([
            if (info != null && info.hosts.isNotEmpty) tr.addresses(info.hosts.join(', ')),
            if (server.lastSyncAt != null)
              tr.lastSync(dateTime(server.lastSyncAt!)) +
                  (server.lastClient != null ? ' (${server.lastClient})' : ''),
          ].join('\n')),
          trailing: server.running
              ? null
              : FilledButton(
                  onPressed: () async {
                    try {
                      await server.start();
                    } catch (e) {
                      if (context.mounted) showSnack(context, '$e', error: true);
                    }
                    setState(() {});
                  },
                  child: Text(tr.start)),
        ),
        const SizedBox(height: 8),
        Text(tr.syncDesktopHelp),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton.tonalIcon(
            onPressed: _toggleQr,
            icon: const Icon(Icons.qr_code),
            label: Text(_showQr ? tr.hideQr : tr.showQr),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(tr.newCodeTitle),
                  content: Text(tr.newCodeMessage),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false), child: Text(tr.cancel)),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true), child: Text(tr.generate)),
                  ],
                ),
              );
              if (ok == true) {
                await server.regenerateToken();
                await _load();
              }
            },
            child: Text(tr.newCode),
          ),
        ]),
        if (_showQr && info != null) ...[
          const SizedBox(height: 16),
          Center(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(8),
              child: QrImageView(data: info.encode(), size: 240, backgroundColor: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: SelectableText(
              tr.manualPairInfo(info.hosts.isEmpty ? '?' : info.hosts.first, info.token),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 4),
          Text(tr.pairingWindowHelp,
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ],
        const SizedBox(height: 16),
        Text(tr.pairedDevices, style: Theme.of(context).textTheme.labelLarge),
        if (_devices.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(tr.noPairedDevices),
          ),
        for (final d in _devices)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.smartphone),
            title: Text(d.name),
            subtitle: Text(d.lastSeen == null
                ? tr.deviceAdded(dateTime(d.addedAt))
                : tr.lastSync(dateTime(d.lastSeen!))),
            trailing: IconButton(
              tooltip: tr.removeDevice,
              icon: const Icon(Icons.link_off),
              onPressed: () async {
                await server.removeDevice(d.id);
                await _load();
              },
            ),
          ),
      ]),
    );
  }
}

/// Pe telefon: asocierea cu PC-ul și sincronizarea manuală.
class PhoneSyncSection extends ConsumerStatefulWidget {
  const PhoneSyncSection({super.key});

  @override
  ConsumerState<PhoneSyncSection> createState() => _PhoneSyncSectionState();
}

class _PhoneSyncSectionState extends ConsumerState<PhoneSyncSection> {
  PairingInfo? _pairing;
  String? _lastSync;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await ref.read(syncClientProvider).pairing();
    final l = await ref.read(dbProvider).getValue('last_sync');
    if (mounted) {
      setState(() {
        _pairing = p;
        _lastSync = l;
      });
    }
  }

  Future<void> _pair(PairingInfo info) async {
    final client = ref.read(syncClientProvider);
    await client.savePairingForRegistration(info);
    String? host;
    try {
      host = await client.findServer(info);
    } on SyncException catch (e) {
      await _load();
      if (mounted) showSnack(context, '$e', error: true);
      return;
    }
    await _load();
    if (!mounted) return;
    if (host == null) {
      showSnack(context, tr.pairedNoResponse, error: true);
    } else {
      showSnack(context, tr.pairedSyncing(host));
      await ref.read(backgroundProvider).syncNow();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(syncStatusProvider);
    final paired = _pairing != null;
    return SectionCard(
      title: tr.syncWithPc,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(paired ? Icons.link : Icons.link_off,
              color: paired ? Colors.green : Theme.of(context).colorScheme.error),
          title: Text(paired ? tr.pairedWithPc : tr.notPaired),
          subtitle: Text([
            if (_lastSync != null) tr.lastSync(dateTime(DateTime.parse(_lastSync!))),
            if (status.message != null) status.message!,
            if (!paired) tr.phoneNotPairedHelp,
          ].join('\n')),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: () async {
              final raw = await Navigator.of(context).push<String>(
                  MaterialPageRoute(builder: (_) => const _QrScanPage()));
              if (raw == null) return;
              final info = PairingInfo.decode(raw);
              if (info == null) {
                if (context.mounted) showSnack(context, tr.unknownQr, error: true);
                return;
              }
              await _pair(info);
            },
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(paired ? tr.scanAgain : tr.scanQr),
          ),
          OutlinedButton(
            onPressed: () => _manualPair(context),
            child: Text(tr.enterManually),
          ),
          if (paired)
            FilledButton.tonalIcon(
              onPressed: status.running
                  ? null
                  : () async {
                      await ref.read(backgroundProvider).tick(manual: true);
                      await _load();
                    },
              icon: status.running
                  ? const SizedBox(
                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.sync),
              label: Text(tr.syncNow),
            ),
          if (paired)
            TextButton(
              onPressed: () async {
                await ref.read(syncClientProvider).unpair();
                await _load();
              },
              child: Text(tr.unpair),
            ),
        ]),
      ]),
    );
  }

  Future<void> _manualPair(BuildContext context) async {
    final host = TextEditingController();
    final token = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.manualPairTitle),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr.manualPairHelp),
          const SizedBox(height: 12),
          TextField(
              controller: host,
              decoration: InputDecoration(labelText: tr.pcAddressLabel)),
          TextField(controller: token, decoration: InputDecoration(labelText: tr.codeLabel)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr.pair)),
        ],
      ),
    );
    if (ok == true && host.text.trim().isNotEmpty && token.text.trim().isNotEmpty) {
      await _pair(PairingInfo([host.text.trim()], syncPort, token.text.trim()));
    }
  }
}

class _QrScanPage extends StatefulWidget {
  const _QrScanPage();

  @override
  State<_QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<_QrScanPage> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr.scanPcCode)),
      body: MobileScanner(
        onDetect: (capture) {
          if (_done) return;
          for (final b in capture.barcodes) {
            final v = b.rawValue;
            if (v != null && v.contains('finante')) {
              _done = true;
              Navigator.of(context).pop(v);
              return;
            }
          }
        },
      ),
    );
  }
}
