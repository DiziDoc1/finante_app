import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/core/sync/sync_security.dart';
import 'package:finante_app/core/sync/sync_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('serverul acceptă doar adrese din rețeaua locală', () {
    bool local(String a) => isLocalNetworkAddress(InternetAddress(a));
    for (final a in ['127.0.0.1', '10.0.0.5', '172.16.0.1', '172.31.255.254', '192.168.1.20',
        '169.254.10.10', '::1', 'fd12:3456::1', 'fe80::1']) {
      expect(local(a), isTrue, reason: a);
    }
    for (final a in ['8.8.8.8', '172.15.0.1', '172.32.0.1', '192.169.0.1', '100.64.0.1',
        '2001:4860:4860::8888']) {
      expect(local(a), isFalse, reason: a);
    }
  });

  test('comparația codului și dovada PC-ului', () {
    expect(constantTimeEquals('Bearer abc', 'Bearer abc'), isTrue);
    expect(constantTimeEquals('Bearer abc', 'Bearer abd'), isFalse);
    expect(constantTimeEquals('Bearer abc', 'Bearer abcd'), isFalse);
    expect(constantTimeEquals('', ''), isTrue);

    final p = pairingProof('cod', 'aa');
    expect(p, pairingProof('cod', 'aa'));
    expect(p, isNot(pairingProof('cod', 'ab')), reason: 'alt certificat');
    expect(p, isNot(pairingProof('alt', 'aa')), reason: 'alt cod');
  });

  test('certificatul generat merge pentru un server TLS', () async {
    final id = ServerIdentity.generate();
    expect(id.fingerprint, hasLength(64));
    final server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4, 0, id.securityContext());
    addTearDown(() => server.close(force: true));
    server.listen((r) => r.response
      ..write('ok')
      ..close());

    String? seen;
    final client = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..badCertificateCallback = (cert, _, _) {
        seen = certFingerprint(cert.der);
        return seen == id.fingerprint;
      };
    addTearDown(() => client.close(force: true));
    final res = await (await client.getUrl(Uri.parse('https://127.0.0.1:${server.port}/'))).close();
    expect(res.statusCode, 200);
    expect(seen, id.fingerprint);

    // Un client care așteaptă alt certificat refuză conexiunea.
    final strict = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..badCertificateCallback = (cert, _, _) => false;
    addTearDown(() => strict.close(force: true));
    await expectLater(
        strict.getUrl(Uri.parse('https://127.0.0.1:${server.port}/')).then((r) => r.close()),
        throwsA(isA<HandshakeException>()));
  });

  test('codul QR: amprenta e opțională (asocieri vechi și manuale)', () {
    const withFp = PairingInfo(['192.168.1.5'], 8787, 'tok', fingerprint: 'ff');
    final back = PairingInfo.decode(withFp.encode())!;
    expect(back.fingerprint, 'ff');
    expect(back.hosts, ['192.168.1.5']);

    final old = PairingInfo.decode('{"app":"finante","h":["10.0.0.2"],"p":8787,"t":"x"}')!;
    expect(old.fingerprint, isNull);
    expect(old.withFingerprint('aa').fingerprint, 'aa');
    expect(PairingInfo.decode('{"app":"altceva"}'), isNull);
  });

  test('jurnalul de notificări se curăță', () async {
    final db = AppDatabase(NativeDatabase.memory(), isServer: false);
    addTearDown(db.close);
    final now = DateTime(2026, 12, 10);
    Future<void> log(String pkg, String status, Duration age) => db.logNotification(
        RawNotificationsCompanion.insert(
            packageName: pkg,
            title: 't',
            body: 'b',
            postedAt: now.subtract(age).millisecondsSinceEpoch,
            status: status));

    await log('org.telegram.messenger', 'ignored', const Duration(days: 8)); // se șterge
    await log('org.telegram.messenger', 'ignored', const Duration(days: 2)); // rămâne
    await log('md.maib', 'parsed', const Duration(days: 30)); // rămâne
    await log('md.maib', 'parsed', const Duration(days: 91)); // se șterge

    expect(await db.pruneRawNotifications(now: now), 2);
    final left = await db.select(db.rawNotifications).get();
    expect(left.map((n) => '${n.packageName}/${n.status}'),
        unorderedEquals(['org.telegram.messenger/ignored', 'md.maib/parsed']));
  });

  test('adresele din codul QR: adaptorul Hyper-V extern contează, rețelele interne la final', () {
    InternetAddress ip(String a) => InternetAddress(a);
    expect(
        pickLanAddresses([
          ('vEthernet (Default Switch)', ip('172.20.16.1')),
          ('vEthernet (WAN)', ip('192.168.0.200')),
          ('vEthernet (WSL (Hyper-V firewall))', ip('172.28.80.1')),
          ('Cloudflare WARP', ip('100.96.0.2')),
          ('Ethernet 2', ip('10.0.0.7')),
          ('Loopback Pseudo-Interface 1', ip('127.0.0.1')),
          ('Wi-Fi', ip('169.254.3.4')),
          ('Public', ip('8.8.8.8')),
        ]),
        ['192.168.0.200', '10.0.0.7', '172.20.16.1', '172.28.80.1']);
  });
}
