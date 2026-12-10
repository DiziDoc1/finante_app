import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_router/shelf_router.dart';

import '../db/database.dart';

const syncPort = 8787;
const syncProtocolVersion = 1;

/// Datele din codul QR afișat pe PC.
class PairingInfo {
  final List<String> hosts;
  final int port;
  final String token;
  const PairingInfo(this.hosts, this.port, this.token);

  String encode() => jsonEncode({'app': 'finante', 'h': hosts, 'p': port, 't': token});

  static PairingInfo? decode(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (j['app'] != 'finante') return null;
      return PairingInfo(
          [for (final h in j['h'] as List) h as String], j['p'] as int, j['t'] as String);
    } catch (_) {
      return null;
    }
  }
}

/// Server HTTP mic care rulează în aplicația de pe PC. Telefonul îi trimite
/// modificările lui (push) și primește modificările de pe PC (pull).
class SyncServer {
  final AppDatabase db;
  HttpServer? _server;
  String? _token;
  DateTime? lastSyncAt;
  String? lastClient;

  SyncServer(this.db);

  bool get running => _server != null;
  int get port => _server?.port ?? syncPort;

  Future<String> token() async {
    if (_token != null) return _token!;
    var t = await db.getValue('sync_token');
    if (t == null) {
      t = _randomToken();
      await db.setValue('sync_token', t);
    }
    return _token = t;
  }

  Future<void> regenerateToken() async {
    _token = _randomToken();
    await db.setValue('sync_token', _token);
  }

  static String _randomToken() {
    final r = Random.secure();
    return base64Url.encode(List<int>.generate(24, (_) => r.nextInt(256))).replaceAll('=', '');
  }

  Future<PairingInfo> pairingInfo() async =>
      PairingInfo(await localAddresses(), port, await token());

  /// Adresele IPv4 din rețeaua locală (Wi-Fi / Ethernet).
  static Future<List<String>> localAddresses() async {
    final out = <String>[];
    try {
      final ifs = await NetworkInterface.list(type: InternetAddressType.IPv4);
      for (final i in ifs) {
        final name = i.name.toLowerCase();
        if (name.contains('vethernet') || name.contains('virtual') || name.contains('vmware') ||
            name.contains('vbox') || name.contains('wsl') || name.contains('docker')) {
          continue;
        }
        for (final a in i.addresses) {
          if (!a.isLoopback && !a.isLinkLocal) out.add(a.address);
        }
      }
    } catch (_) {}
    // Adresele de tip 192.168.x.x sunt cel mai probabil Wi-Fi-ul de acasă.
    out.sort((a, b) => (b.startsWith('192.168.') ? 1 : 0) - (a.startsWith('192.168.') ? 1 : 0));
    return out;
  }

  Future<void> start() async {
    if (_server != null) return;
    await db.initStamp();
    await token();
    final router = Router()
      ..get('/health', (Request r) => _json({
            'app': 'finante',
            'protocol': syncProtocolVersion,
            'serverTime': DateTime.now().millisecondsSinceEpoch,
          }))
      ..post('/sync/push', _push)
      ..get('/sync/pull', _pull);

    final handler = const Pipeline().addMiddleware(_auth()).addHandler(router.call);
    _server = await io.serve(handler, InternetAddress.anyIPv4, syncPort, shared: true);
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Middleware _auth() => (inner) => (req) async {
        if (req.url.path == 'health') return inner(req);
        final h = req.headers['authorization'] ?? '';
        if (h != 'Bearer ${await token()}') {
          return Response(401, body: 'token invalid');
        }
        return inner(req);
      };

  Future<Response> _push(Request req) async {
    final body = jsonDecode(await req.readAsString()) as Map<String, dynamic>;
    final bundle = SyncBundle.fromJson(body);
    final applied = await db.applyRemote(bundle);
    lastSyncAt = DateTime.now();
    lastClient = body['deviceName'] as String?;
    return _json({'ok': true, 'received': bundle.length, 'applied': applied});
  }

  Future<Response> _pull(Request req) async {
    final since = int.tryParse(req.url.queryParameters['since'] ?? '0') ?? 0;
    final b = await db.changedSince(since);
    lastSyncAt = DateTime.now();
    return _json({
      ...b.toJson(),
      'cursor': b.isEmpty ? since : b.maxServerStamp,
    });
  }

  static Response _json(Object o) => Response.ok(jsonEncode(o),
      headers: {'content-type': 'application/json; charset=utf-8'});
}
