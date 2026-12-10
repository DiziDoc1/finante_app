import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/background.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/sync/sync_server.dart';
import '../../ui/common.dart';

/// Pe PC: starea serverului și codul QR pentru asociere.
class DesktopSyncSection extends ConsumerStatefulWidget {
  const DesktopSyncSection({super.key});

  @override
  ConsumerState<DesktopSyncSection> createState() => _DesktopSyncSectionState();
}

class _DesktopSyncSectionState extends ConsumerState<DesktopSyncSection> {
  PairingInfo? _info;
  bool _showQr = false;
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _load();
    _refresh = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final info = await ref.read(syncServerProvider).pairingInfo();
    if (mounted) setState(() => _info = info);
  }

  @override
  Widget build(BuildContext context) {
    final server = ref.watch(syncServerProvider);
    final info = _info;
    return SectionCard(
      title: 'Sincronizare cu telefonul',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(server.running ? Icons.cloud_done : Icons.cloud_off,
              color: server.running ? Colors.green : Theme.of(context).colorScheme.error),
          title: Text(server.running
              ? 'Serverul rulează pe portul ${server.port}'
              : 'Serverul este oprit'),
          subtitle: Text([
            if (info != null && info.hosts.isNotEmpty) 'Adrese: ${info.hosts.join(', ')}',
            if (server.lastSyncAt != null)
              'Ultima sincronizare: ${dateTime(server.lastSyncAt!)}'
                  '${server.lastClient != null ? ' (${server.lastClient})' : ''}',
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
                  child: const Text('Pornește')),
        ),
        const SizedBox(height: 8),
        const Text('Pe telefon: Setări → Sincronizare → Scanează codul QR. Telefonul '
            'și PC-ul trebuie să fie în aceeași rețea Wi-Fi. La prima pornire, Windows '
            'poate cere permisiunea în Firewall: alege „Rețele private”.'),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton.tonalIcon(
            onPressed: () => setState(() => _showQr = !_showQr),
            icon: const Icon(Icons.qr_code),
            label: Text(_showQr ? 'Ascunde codul QR' : 'Arată codul QR'),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Generezi un cod nou?'),
                  content: const Text('Telefoanele asociate deja vor trebui să scaneze '
                      'din nou codul QR.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false), child: const Text('Anulează')),
                    FilledButton(
                        onPressed: () => Navigator.pop(ctx, true), child: const Text('Generează')),
                  ],
                ),
              );
              if (ok == true) {
                await server.regenerateToken();
                await _load();
              }
            },
            child: const Text('Cod nou'),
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
              'Manual: adresa ${info.hosts.isEmpty ? '?' : info.hosts.first}, '
              'cod ${info.token}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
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
    await client.savePairing(info);
    final host = await client.findServer(info);
    await _load();
    if (!mounted) return;
    if (host == null) {
      showSnack(context, 'Asociat, dar PC-ul nu răspunde acum. Verifică Wi-Fi-ul.', error: true);
    } else {
      showSnack(context, 'Asociat cu PC-ul ($host). Se sincronizează…');
      await ref.read(backgroundProvider).syncNow();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(syncStatusProvider);
    final paired = _pairing != null;
    return SectionCard(
      title: 'Sincronizare cu PC-ul',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(paired ? Icons.link : Icons.link_off,
              color: paired ? Colors.green : Theme.of(context).colorScheme.error),
          title: Text(paired ? 'Asociat cu PC-ul' : 'Neasociat'),
          subtitle: Text([
            if (_lastSync != null) 'Ultima sincronizare: ${dateTime(DateTime.parse(_lastSync!))}',
            if (status.message != null) status.message!,
            if (!paired) 'Baza de date principală este pe PC. Asociază telefonul ca să '
                'trimită acolo plățile din notificări.',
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
                if (context.mounted) showSnack(context, 'Cod QR necunoscut.', error: true);
                return;
              }
              await _pair(info);
            },
            icon: const Icon(Icons.qr_code_scanner),
            label: Text(paired ? 'Scanează din nou' : 'Scanează codul QR'),
          ),
          OutlinedButton(
            onPressed: () => _manualPair(context),
            child: const Text('Introdu manual'),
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
              label: const Text('Sincronizează acum'),
            ),
          if (paired)
            TextButton(
              onPressed: () async {
                await ref.read(syncClientProvider).unpair();
                await _load();
              },
              child: const Text('Dezasociază'),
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
        title: const Text('Asociere manuală'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Datele apar pe PC sub codul QR.'),
          const SizedBox(height: 12),
          TextField(
              controller: host,
              decoration: const InputDecoration(labelText: 'Adresa PC (ex. 192.168.1.20)')),
          TextField(controller: token, decoration: const InputDecoration(labelText: 'Cod')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Anulează')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Asociază')),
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
      appBar: AppBar(title: const Text('Scanează codul de pe PC')),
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
