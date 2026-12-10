import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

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

  /// Ceasul PC-ului minus ceasul telefonului. Telefonul îl folosește ca să
  /// noteze modificările în ora PC-ului (vezi [AppDatabase.editStamp]), deci
  /// un ceas greșit pe telefon nu mai influențează ce versiune câștigă.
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
/// La fiecare sincronizare, înainte de orice date:
/// 1. verifică PC-ul: HTTPS doar cu certificatul PC-ului asociat (amprenta din
///    codul QR sau, la asocierea manuală, aflată cu dovada [pairingProof]);
/// 2. se dovedește pe sine: semnează cu cheia telefonului ([DeviceKey]) o
///    provocare nouă de la PC și primește o sesiune scurtă.
/// Codul de asociere se trimite doar la prima înregistrare a telefonului.
class SyncClient {
  final AppDatabase db;
  bool _busy = false;

  SyncClient(this.db);

  Future<PairingInfo?> pairing() async {
    final raw = await db.getValue('pairing');
    return raw == null ? null : PairingInfo.decode(raw);
  }

  Future<void> savePairing(PairingInfo p) => db.setValue('pairing', p.encode());

  Future<void> savePairingForRegistration(PairingInfo p) async {
    await savePairing(p);
    await db.setValue('device_registered', null);
  }

  Future<void> unpair() async {
    await db.setValue('pairing', null);
    await db.setValue('sync_cursor', null);
    await db.setValue('sync_host', null);
    await db.setValue('device_registered', null);
  }

  /// Cheia acestui telefon; se generează o singură dată.
  Future<DeviceKey> deviceKey() async {
    final priv = await db.getValue('device_key_private');
    final pub = await db.getValue('device_key_public');
    if (priv != null && pub != null) return DeviceKey(priv, pub);
    final k = await Isolate.run(DeviceKey.generate);
    await db.setValue('device_key_private', k.privatePem);
    await db.setValue('device_key_public', k.publicPem);
    return k;
  }

  /// Înregistrează cheia telefonului pe PC (o singură dată per PC). Merge doar
  /// cât timp codul QR e afișat pe PC.
  Future<void> _register(
      http.Client client, String base, PairingInfo p, DeviceKey key, String name) async {
    final r = await client
        .post(Uri.parse('$base/pair'),
            headers: {
              'authorization': 'Bearer ${p.token}',
              'content-type': 'application/json; charset=utf-8',
            },
            body: jsonEncode({'name': name, 'publicKey': key.publicPem}))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode == 403) throw SyncException(tr.syncErrPairingClosed);
    _check(r);
    await db.setValue('device_registered', p.fingerprint);
  }

  /// Deschide o sesiune: semnează provocarea PC-ului cu cheia telefonului.
  /// Întoarce null dacă PC-ul nu (mai) cunoaște telefonul.
  Future<String?> _openSession(
      http.Client client, String base, String serverFingerprint, DeviceKey key) async {
    final c = await client.get(Uri.parse('$base/challenge')).timeout(const Duration(seconds: 15));
    _check(c);
    final nonce = (jsonDecode(c.body) as Map<String, dynamic>)['nonce'] as String;
    final signature = key.sign(sessionMessage(
        nonce: nonce, serverFingerprint: serverFingerprint, deviceId: key.id));
    final r = await client
        .post(Uri.parse('$base/session'),
            headers: {'content-type': 'application/json; charset=utf-8'},
            body: jsonEncode({'deviceId': key.id, 'nonce': nonce, 'signature': signature}))
        .timeout(const Duration(seconds: 15));
    if (r.statusCode == 401) return null;
    _check(r);
    return (jsonDecode(r.body) as Map<String, dynamic>)['session'] as String;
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
    var staleToken = false;
    for (final h in hosts) {
      final probe = await _probe(h, p.port);
      if (probe == null) continue;
      final (:fingerprint, :body, sentAt: _, receivedAt: _) = probe;
      final proofOk = body['proof'] is String &&
          constantTimeEquals(body['proof'] as String, pairingProof(p.token, fingerprint));
      final pinOk = p.fingerprint == null || p.fingerprint == fingerprint;
      if (pinOk && !proofOk && p.fingerprint != null) {
        // E chiar PC-ul asociat (are cheia certificatului), dar codul s-a
        // schimbat („Cod nou” pe PC).
        staleToken = true;
        continue;
      }
      if (!proofOk || !pinOk) {
        untrusted = true;
        continue;
      }
      if (p.fingerprint == null) await savePairing(p.withFingerprint(fingerprint));
      await db.setValue('sync_host', h);
      final serverTime = (body['serverTime'] as num?)?.toInt();
      var skew = Duration.zero;
      if (serverTime != null) {
        // Ora PC-ului corespunde mijlocului cererii (fără întârzierea rețelei).
        skew = Duration(milliseconds: serverTime - (probe.sentAt + probe.receivedAt) ~/ 2);
        await db.setClockOffset(skew.inMilliseconds);
      }
      return _Found(h, fingerprint, skew);
    }
    if (untrusted) throw SyncException(tr.syncErrUntrusted);
    if (staleToken) throw SyncException(tr.syncErrBadToken);
    return null;
  }

  /// Cere `/health` fără să trimită nimic secret. Acceptă orice certificat,
  /// dar întoarce amprenta lui, ca apelantul să verifice dovada.
  Future<({String fingerprint, Map<String, dynamic> body, int sentAt, int receivedAt})?> _probe(
      String host, int port) async {
    String? seen;
    final hc = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..connectionTimeout = const Duration(seconds: 3)
      ..badCertificateCallback = (cert, _, _) {
        seen = certFingerprint(cert.der);
        return true;
      };
    try {
      final req = await hc.getUrl(Uri.parse('https://$host:$port/health'));
      final sentAt = db.clock().millisecondsSinceEpoch;
      final res = await req.close().timeout(const Duration(seconds: 3));
      final receivedAt = db.clock().millisecondsSinceEpoch;
      final text = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 3));
      if (res.statusCode != 200 || seen == null) return null;
      final body = jsonDecode(text);
      if (body is! Map<String, dynamic> || body['app'] != 'finante') return null;
      return (fingerprint: seen!, body: body, sentAt: sentAt, receivedAt: receivedAt);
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
      final pinned = (await pairing())!; // cu amprenta reținută de _find
      final key = await deviceKey();
      final client = _pinnedClient(found.fingerprint);
      try {
        if (await db.getValue('device_registered') != found.fingerprint) {
          await _register(client, base, pinned, key, deviceName);
        }
        var session = await _openSession(client, base, found.fingerprint, key);
        if (session == null) {
          // PC-ul nu mai cunoaște telefonul (eliminat sau cod nou): se poate
          // înregistra din nou doar dacă pe PC e afișat codul QR.
          await db.setValue('device_registered', null);
          try {
            await _register(client, base, pinned, key, deviceName);
          } on SyncException {
            throw SyncException(tr.syncErrDeviceRevoked);
          }
          session = await _openSession(client, base, found.fingerprint, key);
          if (session == null) throw SyncException(tr.syncErrDeviceRevoked);
        }
        final headers = {
          'authorization': 'Bearer $session',
          'content-type': 'application/json; charset=utf-8',
        };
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
