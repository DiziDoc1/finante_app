import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../db/database.dart';
import 'sync_server.dart';

class SyncResult {
  final int pushed;
  final int pulled;
  final String host;
  const SyncResult(this.pushed, this.pulled, this.host);
}

class SyncException implements Exception {
  final String message;
  SyncException(this.message);
  @override
  String toString() => message;
}

/// Clientul de sincronizare de pe telefon.
class SyncClient {
  final AppDatabase db;
  final http.Client _http;
  bool _busy = false;

  SyncClient(this.db, {http.Client? client}) : _http = client ?? http.Client();

  Future<PairingInfo?> pairing() async {
    final raw = await db.getValue('pairing');
    return raw == null ? null : PairingInfo.decode(raw);
  }

  Future<void> savePairing(PairingInfo p) => db.setValue('pairing', p.encode());

  Future<void> unpair() async {
    await db.setValue('pairing', null);
    await db.setValue('sync_cursor', null);
    await db.setValue('sync_host', null);
  }

  /// Verifică dacă PC-ul răspunde la una din adrese. Întoarce adresa bună.
  Future<String?> findServer(PairingInfo p) async {
    final preferred = await db.getValue('sync_host');
    final hosts = [?preferred, ...p.hosts.where((h) => h != preferred)];
    for (final h in hosts) {
      try {
        final r = await _http
            .get(Uri.parse('http://$h:${p.port}/health'))
            .timeout(const Duration(seconds: 3));
        if (r.statusCode == 200 && (jsonDecode(r.body) as Map)['app'] == 'finante') {
          await db.setValue('sync_host', h);
          return h;
        }
      } catch (_) {}
    }
    return null;
  }

  /// Trimite modificările locale, apoi aduce modificările de pe PC.
  Future<SyncResult> sync({String deviceName = 'Telefon'}) async {
    if (_busy) throw SyncException('Sincronizarea rulează deja.');
    _busy = true;
    try {
      final p = await pairing();
      if (p == null) throw SyncException('Telefonul nu este asociat cu PC-ul.');
      final host = await findServer(p);
      if (host == null) {
        throw SyncException('PC-ul nu răspunde. Verifică să fie pornită aplicația pe '
            'PC și ca telefonul să fie în aceeași rețea Wi-Fi.');
      }
      final base = 'http://$host:${p.port}';
      final headers = {
        'authorization': 'Bearer ${p.token}',
        'content-type': 'application/json; charset=utf-8',
      };

      // 1. Push
      final dirty = await db.dirtyRows();
      if (!dirty.isEmpty) {
        final r = await _http
            .post(Uri.parse('$base/sync/push'),
                headers: headers,
                body: jsonEncode({...dirty.toJson(), 'deviceName': deviceName}))
            .timeout(const Duration(seconds: 30));
        _check(r);
        await db.markClean(dirty);
      }

      // 2. Pull
      final since = int.tryParse(await db.getValue('sync_cursor') ?? '0') ?? 0;
      final r = await _http
          .get(Uri.parse('$base/sync/pull?since=$since'), headers: headers)
          .timeout(const Duration(seconds: 60));
      _check(r);
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final bundle = SyncBundle.fromJson(j);
      final applied = await db.applyRemote(bundle);
      await db.setValue('sync_cursor', '${j['cursor'] ?? since}');
      await db.setValue('last_sync', DateTime.now().toIso8601String());
      return SyncResult(dirty.length, applied, host);
    } finally {
      _busy = false;
    }
  }

  void _check(http.Response r) {
    if (r.statusCode == 401) {
      throw SyncException('Codul de asociere nu mai e valid. Scanează din nou codul QR de pe PC.');
    }
    if (r.statusCode != 200) {
      throw SyncException('Eroare server (${r.statusCode}): ${r.body}');
    }
  }
}
