import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../../l10n/l10n.dart';
import '../db/database.dart';
import 'sync_security.dart';
import 'sync_server.dart';

class SyncResult {
  final int pushed;
  final int pulled;
  final String host;

  /// Ceasul PC-ului minus ceasul telefonului. Conflictele se rezolvă după
  /// ora fiecărui dispozitiv, deci o diferență mare poate pierde corecturi.
  final Duration clockSkew;
  const SyncResult(this.pushed, this.pulled, this.host, {this.clockSkew = Duration.zero});
}

class SyncException implements Exception {
  final String message;
  SyncException(this.message);
  @override
  String toString() => message;
}

/// PC-ul găsit și verificat la una din adrese.
class _Found {
  final String host;
  final String fingerprint;
  final Duration clockSkew;
  const _Found(this.host, this.fingerprint, this.clockSkew);
}

/// Clientul de sincronizare de pe telefon.
///
/// Vorbește cu PC-ul doar prin HTTPS și are încredere doar în certificatul
/// PC-ului cu care a fost asociat: amprenta vine din codul QR sau, la
/// asocierea manuală, din prima conexiune verificată cu [pairingProof].
/// Codul de asociere se trimite numai după această verificare.
class SyncClient {
  final AppDatabase db;
  bool _busy = false;

  SyncClient(this.db);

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

  /// Verifică dacă PC-ul răspunde la una din adrese și dacă e chiar PC-ul
  /// asociat. Întoarce adresa bună, null dacă nu răspunde niciunul, sau
  /// aruncă [SyncException] dacă a răspuns cineva care nu poate dovedi că e
  /// PC-ul asociat.
  Future<String?> findServer(PairingInfo p) async => (await _find(p))?.host;

  Future<_Found?> _find(PairingInfo p) async {
    final preferred = await db.getValue('sync_host');
    final hosts = [?preferred, ...p.hosts.where((h) => h != preferred)];
    var untrusted = false;
    for (final h in hosts) {
      final probe = await _probe(h, p.port);
      if (probe == null) continue;
      final (:fingerprint, :body) = probe;
      final proofOk = body['proof'] is String &&
          constantTimeEquals(body['proof'] as String, pairingProof(p.token, fingerprint));
      final pinOk = p.fingerprint == null || p.fingerprint == fingerprint;
      if (!proofOk || !pinOk) {
        untrusted = true;
        continue;
      }
      if (p.fingerprint == null) await savePairing(p.withFingerprint(fingerprint));
      await db.setValue('sync_host', h);
      final serverTime = (body['serverTime'] as num?)?.toInt();
      final skew = serverTime == null
          ? Duration.zero
          : Duration(milliseconds: serverTime - DateTime.now().millisecondsSinceEpoch);
      return _Found(h, fingerprint, skew);
    }
    if (untrusted) throw SyncException(tr.syncErrUntrusted);
    return null;
  }

  /// Cere `/health` fără să trimită nimic secret. Acceptă orice certificat,
  /// dar întoarce amprenta lui, ca apelantul să verifice dovada.
  Future<({String fingerprint, Map<String, dynamic> body})?> _probe(String host, int port) async {
    String? seen;
    final hc = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..connectionTimeout = const Duration(seconds: 3)
      ..badCertificateCallback = (cert, _, _) {
        seen = certFingerprint(cert.der);
        return true;
      };
    try {
      final req = await hc.getUrl(Uri.parse('https://$host:$port/health'));
      final res = await req.close().timeout(const Duration(seconds: 3));
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 3));
      if (res.statusCode != 200 || seen == null) return null;
      final body = jsonDecode(text);
      if (body is! Map<String, dynamic> || body['app'] != 'finante') return null;
      return (fingerprint: seen!, body: body);
    } catch (_) {
      return null;
    } finally {
      hc.close(force: true);
    }
  }

  /// Client HTTP care acceptă doar certificatul cu amprenta [fingerprint].
  static http.Client _pinnedClient(String fingerprint) => IOClient(
      HttpClient(context: SecurityContext(withTrustedRoots: false))
        ..connectionTimeout = const Duration(seconds: 5)
        ..badCertificateCallback = (cert, _, _) => certFingerprint(cert.der) == fingerprint);

  /// Trimite modificările locale, apoi aduce modificările de pe PC.
  Future<SyncResult> sync({String deviceName = 'Telefon'}) async {
    if (_busy) throw SyncException(tr.syncErrBusy);
    _busy = true;
    try {
      final p = await pairing();
      if (p == null) throw SyncException(tr.syncErrNotPaired);
      final found = await _find(p);
      if (found == null) {
        throw SyncException(tr.syncErrNoResponse);
      }
      final base = 'https://${found.host}:${p.port}';
      final headers = {
        'authorization': 'Bearer ${p.token}',
        'content-type': 'application/json; charset=utf-8',
      };
      final client = _pinnedClient(found.fingerprint);
      try {
        // 1. Push
        final dirty = await db.dirtyRows();
        if (!dirty.isEmpty) {
          final r = await client
              .post(Uri.parse('$base/sync/push'),
                  headers: headers,
                  body: jsonEncode({...dirty.toJson(), 'deviceName': deviceName}))
              .timeout(const Duration(seconds: 30));
          _check(r);
          await db.markClean(dirty);
        }

        // 2. Pull
        final since = int.tryParse(await db.getValue('sync_cursor') ?? '0') ?? 0;
        final r = await client
            .get(Uri.parse('$base/sync/pull?since=$since'), headers: headers)
            .timeout(const Duration(seconds: 60));
        _check(r);
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        final bundle = SyncBundle.fromJson(j);
        final applied = await db.applyRemote(bundle);
        await db.setValue('sync_cursor', '${j['cursor'] ?? since}');
        await db.setValue('last_sync', DateTime.now().toIso8601String());
        return SyncResult(dirty.length, applied, found.host, clockSkew: found.clockSkew);
      } on TlsException {
        throw SyncException(tr.syncErrUntrusted);
      } finally {
        client.close();
      }
    } finally {
      _busy = false;
    }
  }

  void _check(http.Response r) {
    if (r.statusCode == 401) {
      throw SyncException(tr.syncErrBadToken);
    }
    if (r.statusCode != 200) {
      throw SyncException(tr.syncErrServer(r.statusCode, r.body));
    }
  }
}
