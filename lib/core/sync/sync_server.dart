import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

import '../db/database.dart';
import 'sync_security.dart';

const syncPort = 8787;

/// 3 = HTTPS, PC verificat după amprentă, telefon verificat prin semnătură
/// (2 = fără semnătura telefonului, 1 = HTTP simplu).
const syncProtocolVersion = 3;

/// Cel mai mare pachet acceptat la `/sync/push`.
const maxPushBytes = 64 * 1024 * 1024;

/// Datele din codul QR afișat pe PC.
class PairingInfo {
  final List<String> hosts;
  final int port;
  final String token;

  /// Amprenta SHA-256 a certificatului PC-ului. Lipsește la asocierea manuală
  /// și la asocierile făcute de versiunile vechi; telefonul o află atunci la
  /// prima conexiune, verificând dovada [pairingProof].
  final String? fingerprint;

  const PairingInfo(this.hosts, this.port, this.token, {this.fingerprint});

  PairingInfo withFingerprint(String fp) =>
      PairingInfo(hosts, port, token, fingerprint: fp);

  String encode() => jsonEncode({
        'app': 'finante',
        'h': hosts,
        'p': port,
        't': token,
        if (fingerprint != null) 'f': fingerprint,
      });

  static PairingInfo? decode(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['app'] != 'finante') return null;
      return PairingInfo(
          [for (final h in j['h'] as List) h as String], j['p'] as int, j['t'] as String,
          fingerprint: j['f'] as String?);
    } catch (_) {
      return null;
    }
  }
}

/// Un telefon asociat cu PC-ul: cheia lui publică (vezi [DeviceKey]).
class PairedDevice {
  final String id;
  final String name;
  final String publicKey;
  final DateTime addedAt;
  final DateTime? lastSeen;
  const PairedDevice(this.id, this.name, this.publicKey, this.addedAt, this.lastSeen);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'publicKey': publicKey,
        'addedAt': addedAt.millisecondsSinceEpoch,
        if (lastSeen != null) 'lastSeen': lastSeen!.millisecondsSinceEpoch,
      };

  static PairedDevice fromJson(Map<String, dynamic> j) => PairedDevice(
      j['id'] as String,
      j['name'] as String,
      j['publicKey'] as String,
      DateTime.fromMillisecondsSinceEpoch(j['addedAt'] as int),
      j['lastSeen'] == null ? null : DateTime.fromMillisecondsSinceEpoch(j['lastSeen'] as int));

  PairedDevice seenNow() => PairedDevice(id, name, publicKey, addedAt, DateTime.now());
}

/// Server HTTPS mic care rulează în aplicația de pe PC. Telefonul îi trimite
/// modificările lui (push) și primește modificările de pe PC (pull).
///
/// Verificarea în ambele sensuri, la fiecare sincronizare:
/// * telefonul verifică PC-ul: certificatul cu amprenta din codul QR și
///   dovada [pairingProof] de la `/health`;
/// * PC-ul verifică telefonul: îi dă o provocare nouă (`/challenge`), iar
///   telefonul o semnează cu cheia lui ([DeviceKey]), înregistrată la asociere.
///   Doar atunci primește o sesiune de 10 minute pentru push/pull.
///
/// Codul de asociere servește doar la înregistrarea unui telefon nou și doar
/// cât timp codul QR e afișat pe PC ([openPairing]).
class SyncServer {
  final AppDatabase db;
  HttpServer? _server;
  String? _token;
  Future<ServerIdentity>? _identity;
  DateTime? lastSyncAt;
  String? lastClient;
  DateTime? _pairingUntil;
  final _challenges = <String, DateTime>{};
  final _sessions = <String, ({String deviceId, DateTime expires})>{};

  static const pairingWindow = Duration(minutes: 10);
  static const challengeLifetime = Duration(minutes: 1);
  static const sessionLifetime = Duration(minutes: 10);

  SyncServer(this.db);

  bool get running => _server != null;
  int get port => _server?.port ?? syncPort;

  Future<String> token() async {
    if (_token != null) return _token!;
    var t = await db.getValue('sync_token');
    if (t == null) {
      t = randomToken();
      await db.setValue('sync_token', t);
    }
    return _token = t;
  }

  /// Cod nou: telefoanele asociate sunt deconectate și trebuie să scaneze din
  /// nou codul QR.
  Future<void> regenerateToken() async {
    _token = randomToken();
    await db.setValue('sync_token', _token);
    await _saveDevices(const []);
    _sessions.clear();
  }

  /// Permite asocierea unui telefon nou (cât timp codul QR e afișat).
  void openPairing([Duration d = pairingWindow]) => _pairingUntil = DateTime.now().add(d);
  void closePairing() => _pairingUntil = null;
  bool get pairingOpen => _pairingUntil != null && DateTime.now().isBefore(_pairingUntil!);

  Future<List<PairedDevice>> devices() async {
    final raw = await db.getValue('sync_devices');
    if (raw == null) return [];
    return [
      for (final j in jsonDecode(raw) as List) PairedDevice.fromJson(j as Map<String, dynamic>)
    ];
  }

  Future<void> _saveDevices(List<PairedDevice> list) =>
      db.setValue('sync_devices', jsonEncode([for (final d in list) d.toJson()]));

  Future<void> removeDevice(String id) async {
    await _saveDevices([for (final d in await devices()) if (d.id != id) d]);
    _sessions.removeWhere((_, s) => s.deviceId == id);
  }

  /// Certificatul TLS al PC-ului; se generează la prima pornire. Apelurile
  /// simultane (serverul și ecranul cu codul QR) primesc același certificat.
  Future<ServerIdentity> identity() => _identity ??= _loadIdentity();

  Future<ServerIdentity> _loadIdentity() async {
    final cert = await db.getValue('sync_tls_cert');
    final key = await db.getValue('sync_tls_key');
    if (cert != null && key != null) return ServerIdentity(cert, key);
    final id = await Isolate.run(ServerIdentity.generate);
    await db.setValue('sync_tls_cert', id.certPem);
    await db.setValue('sync_tls_key', id.keyPem);
    return id;
  }

  Future<PairingInfo> pairingInfo() async => PairingInfo(
      await localAddresses(), port, await token(),
      fingerprint: (await identity()).fingerprint);

  /// Adresele IPv4 din rețeaua locală (Wi-Fi / Ethernet), puse în codul QR.
  static Future<List<String>> localAddresses() async {
    try {
      final ifs = await NetworkInterface.list(type: InternetAddressType.IPv4);
      return pickLanAddresses([
        for (final i in ifs)
          for (final a in i.addresses) (i.name, a)
      ]);
    } catch (_) {
      return [];
    }
  }

  Future<void> start() async {
    if (_server != null) return;
    await db.initStamp();
    await token();
    final id = await identity();
    final router = Router()
      ..get('/health', (Request r) async => _json({
            'app': 'finante',
            'protocol': syncProtocolVersion,
            'serverTime': db.clock().millisecondsSinceEpoch,
            'proof': pairingProof(await token(), id.fingerprint),
          }))
      ..post('/pair', _pair)
      ..get('/challenge', _challenge)
      ..post('/session', (Request r) => _session(r, id.fingerprint))
      ..post('/sync/push', _push)
      ..get('/sync/pull', _pull);

    final handler = const Pipeline()
        .addMiddleware(_localNetworkOnly())
        .addMiddleware(_auth())
        .addHandler(router.call);
    _server = await io.serve(handler, InternetAddress.anyIPv4, syncPort,
        securityContext: id.securityContext(), shared: true);
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Middleware _localNetworkOnly() => (inner) => (req) {
        final info = req.context['shelf.io.connection_info'] as HttpConnectionInfo?;
        if (info == null || !isLocalNetworkAddress(info.remoteAddress)) {
          return Response.forbidden('local network only');
        }
        return inner(req);
      };

  /// `/pair` cere codul de asociere; `/sync/*` cere o sesiune deschisă cu
  /// semnătura telefonului. `/health`, `/challenge` și `/session` nu dau acces
  /// la date.
  Middleware _auth() => (inner) => (req) async {
        final path = req.url.path;
        final h = req.headers['authorization'] ?? '';
        if (path == 'pair') {
          if (!constantTimeEquals(h, 'Bearer ${await token()}')) {
            return Response(401, body: 'token invalid');
          }
        } else if (path.startsWith('sync/')) {
          final now = DateTime.now();
          _sessions.removeWhere((_, s) => s.expires.isBefore(now));
          final s = h.startsWith('Bearer ') ? _sessions[h.substring(7)] : null;
          if (s == null) return Response(401, body: 'session invalid');
          return inner(req.change(context: {'finante.device': s.deviceId}));
        }
        return inner(req);
      };

  Future<Response> _pair(Request req) async {
    if (!pairingOpen) return Response.forbidden('pairing closed');
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final publicKey = body['publicKey'] as String? ?? '';
    if (!isDevicePublicKey(publicKey)) return Response(400, body: 'bad key');
    final name = (body['name'] as String?)?.trim();
    final id = deviceIdOf(publicKey);
    final list = [
      for (final d in await devices()) if (d.id != id) d,
      PairedDevice(
          id, name == null || name.isEmpty ? 'Telefon' : name, publicKey, DateTime.now(), null),
    ];
    await _saveDevices(list);
    return _json({'ok': true, 'deviceId': id});
  }

  Response _challenge(Request req) {
    final now = DateTime.now();
    _challenges.removeWhere((_, exp) => exp.isBefore(now));
    if (_challenges.length > 256) _challenges.clear();
    final nonce = randomToken(32);
    _challenges[nonce] = now.add(challengeLifetime);
    return _json({'nonce': nonce});
  }

  Future<Response> _session(Request req, String serverFingerprint) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final nonce = body['nonce'] as String? ?? '';
    final deviceId = body['deviceId'] as String? ?? '';
    final signature = body['signature'] as String? ?? '';
    // Provocarea se folosește o singură dată.
    final exp = _challenges.remove(nonce);
    if (exp == null || exp.isBefore(DateTime.now())) {
      return Response(401, body: 'challenge invalid');
    }
    final list = await devices();
    final device = list.where((d) => d.id == deviceId).firstOrNull;
    if (device == null) return Response(401, body: 'device unknown');
    final message =
        sessionMessage(nonce: nonce, serverFingerprint: serverFingerprint, deviceId: deviceId);
    if (!verifyDeviceSignature(device.publicKey, message, signature)) {
      return Response(401, body: 'signature invalid');
    }
    final session = randomToken(32);
    _sessions[session] = (deviceId: deviceId, expires: DateTime.now().add(sessionLifetime));
    await _saveDevices([for (final d in list) d.id == deviceId ? d.seenNow() : d]);
    return _json({'session': session, 'expiresIn': sessionLifetime.inSeconds});
  }

  Future<String?> _deviceName(Request req) async {
    final id = req.context['finante.device'] as String?;
    return (await devices()).where((d) => d.id == id).firstOrNull?.name;
  }

  Future<Response> _push(Request req) async {
    if ((req.contentLength ?? 0) > maxPushBytes) {
      return Response(413, body: 'too large');
    }
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final bundle = SyncBundle.fromJson(body);
    final applied = await db.applyRemote(bundle);
    await _reconcileAfterPush(bundle);
    lastSyncAt = DateTime.now();
    lastClient = await _deviceName(req);
    return _json({'ok': true, 'received': bundle.length, 'applied': applied});
  }

  /// Notificările și importurile venite de pe telefon pot dubla rânduri deja
  /// importate pe PC sau pot fi capete ale unui transfer între cardurile
  /// proprii: se corectează aici, iar telefonul primește corecturile la pull.
  Future<void> _reconcileAfterPush(SyncBundle b) async {
    if (b.transactions.isEmpty && b.ownAccounts.isEmpty) return;
    DateTime? from, to;
    if (b.ownAccounts.isEmpty) {
      for (final t in b.transactions) {
        if (from == null || t.date.isBefore(from)) from = t.date;
        if (to == null || t.date.isAfter(to)) to = t.date;
      }
    }
    try {
      await db.reconcile(from: from, to: to);
    } catch (e) {
      stderr.writeln('Corectarea după sincronizare a eșuat: $e');
    }
  }

  Future<Response> _pull(Request req) async {
    final since = int.tryParse(req.url.queryParameters['since'] ?? '0') ?? 0;
    final b = await db.changedSince(since);
    lastSyncAt = DateTime.now();
    lastClient = await _deviceName(req);
    return _json({
      ...b.toJson(),
      'cursor': b.isEmpty ? since : b.maxServerStamp,
    });
  }

  static Response _json(Object o) => Response.ok(jsonEncode(o),
      headers: {'content-type': 'application/json; charset=utf-8'});
}

/// Alege adresele la care telefonul poate găsi PC-ul: doar adrese private
/// (rețeaua de acasă). Un adaptor Hyper-V „extern” (ex. „vEthernet (WAN)”)
/// poartă adresa reală a PC-ului, deci contează. Rețelele interne pentru mașini
/// virtuale și containere (Default Switch, WSL, Docker, VMware, VirtualBox) vin
/// la final, doar ca rezervă. 192.168.x.x (Wi-Fi-ul de acasă, de obicei) primele.
List<String> pickLanAddresses(List<(String, InternetAddress)> addresses) {
  const internal = ['default switch', 'wsl', 'docker', 'vmware', 'virtualbox', 'vbox'];
  final lan = <String>[];
  final fallback = <String>[];
  for (final (name, a) in addresses) {
    if (a.type != InternetAddressType.IPv4 || a.isLoopback || a.isLinkLocal) continue;
    if (!isLocalNetworkAddress(a)) continue;
    final n = name.toLowerCase();
    (internal.any(n.contains) ? fallback : lan).add(a.address);
  }
  int rank(String ip) => ip.startsWith('192.168.') ? 0 : (ip.startsWith('10.') ? 1 : 2);
  lan.sort((a, b) => rank(a) - rank(b));
  return [...lan, ...fallback];
}
