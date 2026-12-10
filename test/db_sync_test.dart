import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/core/sync/sync_client.dart';
import 'package:finante_app/core/sync/sync_security.dart';
import 'package:finante_app/core/sync/sync_server.dart';
import 'package:finante_app/features/categories/defaults.dart';
import 'package:finante_app/features/import/import_service.dart';
import 'package:finante_app/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_maib_pdf.dart';

AppDatabase memDb({required bool server}) =>
    AppDatabase(NativeDatabase.memory(), isServer: server);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('baza nouă conține categoriile și regulile implicite', () async {
    final db = memDb(server: true);
    final cats = await db.allCategories();
    expect(cats.map((c) => c.name), containsAll(['Sport', 'Automobil', 'Combustibil',
        'Piese / Accesorii', 'Produse', 'Divertisment', 'Altele']));
    expect(cats.firstWhere((c) => c.id == Cat.fuel).parentId, Cat.auto);
    expect((await db.allRules()).length, defaultRules.length);
    await db.close();
  });

  test('importul extrasului: categorii, fără dubluri la re-import', () async {
    final db = memDb(server: true);
    final svc = ImportService(db);
    final r1 = await svc.importMaibPdf(sampleStatement());
    expect(r1.added, 19);
    expect(r1.skippedDuplicates, 0);

    final r2 = await svc.importMaibPdf(sampleStatement());
    expect(r2.added, 0);
    expect(r2.skippedDuplicates, 19);

    final all = await db.transactionsBetween(DateTime(2026, 11), DateTime(2026, 12));
    expect(all.length, 19);
    final linella = all.where((t) => t.merchant == 'Linella');
    expect(linella.every((t) => t.categoryId == Cat.food), isTrue);
    expect(all.every((t) => t.serverUpdatedAt > 0), isTrue, reason: 'PC-ul ștampilează rândurile');
    await db.close();
  });

  test('notificarea e înlocuită de linia din extras, păstrând categoria manuală', () async {
    final db = memDb(server: true);
    final svc = ImportService(db);
    final id = await svc.ingestNotification(
      packageName: 'com.google.android.apps.walletnfcrel',
      title: 'Linella',
      text: '82,00 L cu Mastercard •••• 1234',
      postedAt: DateTime(2026, 11, 4, 18, 20),
    );
    expect(id, isNotNull);

    // Utilizatorul schimbă categoria manual.
    final n = (await db.transactionsBetween(DateTime(2026, 11), DateTime(2026, 12))).single;
    expect(n.categoryId, Cat.food);
    await db.saveTransaction(n.toCompanion(false).copyWith(
        categoryId: const Value(Cat.other), categoryLocked: const Value(true),
        note: const Value('cadou')));

    // Aceeași notificare a doua oară → ignorată.
    expect(
        await svc.ingestNotification(
          packageName: 'com.google.android.apps.walletnfcrel',
          title: 'Linella',
          text: '82,00 L cu Mastercard •••• 1234',
          postedAt: DateTime(2026, 11, 4, 18, 20),
        ),
        isNull);

    final r = await svc.importMaibPdf(sampleStatement());
    expect(r.mergedWithNotifications, 1);
    final all = await db.transactionsBetween(DateTime(2026, 11), DateTime(2026, 12));
    expect(all.length, 19, reason: 'notificarea a fost ștearsă logic');
    final merged = all.firstWhere((t) => t.merchant == 'Linella' && t.amount == -82.0);
    expect(merged.source, 'statement');
    expect(merged.categoryId, Cat.other);
    expect(merged.categoryLocked, isTrue);
    expect(merged.note, 'cadou');
    await db.close();
  });

  test('„ține minte” creează regulă și recategorizează', () async {
    final db = memDb(server: true);
    await ImportService(db).importMaibPdf(sampleStatement());
    await db.rememberMerchant('Grill Zona', Cat.food);
    final changed = await db.recategorizeAll();
    expect(changed, 1);
    final all = await db.transactionsBetween(DateTime(2026, 11), DateTime(2026, 12));
    expect(all.firstWhere((t) => t.merchant == 'Grill Zona').categoryId, Cat.food);
    await db.close();
  });

  test('sincronizare HTTP reală telefon ↔ PC', () async {
    final pc = memDb(server: true);
    final phone = memDb(server: false);
    final server = SyncServer(pc);
    await server.start();
    addTearDown(() async {
      await server.stop();
      await pc.close();
      await phone.close();
    });

    final client = SyncClient(phone);
    await client.savePairing(PairingInfo(['127.0.0.1'], syncPort, await server.token()));
    server.openPairing(); // codul QR afișat pe PC: telefonul se poate înregistra

    // 1. Pe PC se importă extrasul.
    await ImportService(pc).importMaibPdf(sampleStatement());

    // 2. Pe telefon vine o notificare nouă (decembrie).
    await ImportService(phone).ingestNotification(
      packageName: 'com.google.android.apps.walletnfcrel',
      title: 'Decathlon',
      text: '450,00 L',
      postedAt: DateTime(2026, 12, 3, 12),
    );

    // 3. Telefonul sincronizează: trimite notificarea, primește extrasul.
    final r = await client.sync();
    expect(r.pushed, 1);
    expect(r.pulled, greaterThanOrEqualTo(19));

    final onPc = await pc.transactionsBetween(DateTime(2026, 12), DateTime(2027));
    expect(onPc.single.merchant, 'Decathlon');
    expect(onPc.single.categoryId, Cat.sport);

    final onPhone = await phone.transactionsBetween(DateTime(2026, 11), DateTime(2027));
    expect(onPhone.length, 20);
    expect((await phone.dirtyRows()).isEmpty, isTrue);

    // 4. Pe PC se modifică o categorie → ajunge pe telefon la următoarea sincronizare.
    final dec = onPc.single;
    await pc.saveTransaction(
        dec.toCompanion(false).copyWith(categoryId: const Value(Cat.other), categoryLocked: const Value(true)));
    final r2 = await client.sync();
    expect(r2.pushed, 0);
    final phoneDec = (await phone.transactionsBetween(DateTime(2026, 12), DateTime(2027))).single;
    expect(phoneDec.categoryId, Cat.other);

    // 5. Ștergerea pe telefon se propagă pe PC.
    await phone.deleteTransaction(phoneDec);
    await client.sync();
    expect(await pc.transactionsBetween(DateTime(2026, 12), DateTime(2027)), isEmpty);

    // 6. Token greșit → eroare clară.
    await client.savePairing(PairingInfo(['127.0.0.1'], syncPort, 'gresit'));
    await expectLater(client.sync(), throwsA(isA<SyncException>()));
  });

  test('telefonul nu trimite nimic unui PC care nu își poate dovedi identitatea', () async {
    final pc = memDb(server: true);
    final phone = memDb(server: false);
    final server = SyncServer(pc);
    await server.start();
    addTearDown(() async {
      await server.stop();
      await pc.close();
      await phone.close();
    });
    final token = await server.token();
    final realFp = (await server.identity()).fingerprint;
    final client = SyncClient(phone);

    // Certificatul se păstrează în baza PC-ului, nu se schimbă la repornire.
    expect((await SyncServer(pc).identity()).fingerprint, realFp);

    // La prima pornire, apelurile simultane primesc același certificat.
    final fresh = SyncServer(memDb(server: true));
    final both = await Future.wait([fresh.identity(), fresh.identity()]);
    expect(both[0].fingerprint, both[1].fingerprint);
    await fresh.db.close();

    // Codul QR conține amprenta certificatului.
    final qr = PairingInfo.decode((await server.pairingInfo()).encode())!;
    expect(qr.fingerprint, realFp);
    expect(qr.token, token);

    // Asociere manuală (fără amprentă): telefonul verifică dovada și reține amprenta.
    await client.savePairing(PairingInfo(['127.0.0.1'], syncPort, token));
    expect(await client.findServer((await client.pairing())!), '127.0.0.1');
    expect((await client.pairing())!.fingerprint, realFp);

    await ImportService(phone).ingestNotification(
      packageName: 'com.google.android.apps.walletnfcrel',
      title: 'Decathlon',
      text: '450,00 L',
      postedAt: DateTime(2026, 12, 3, 12),
    );
    final untrusted = isA<SyncException>().having((e) => e.message, 'message', tr.syncErrUntrusted);

    // Alt certificat decât cel din codul QR → nu se trimite nici codul, nici datele.
    await client.savePairing(PairingInfo(['127.0.0.1'], syncPort, token, fingerprint: 'ab' * 32));
    await expectLater(client.sync(), throwsA(untrusted));

    // Cod greșit → dovada PC-ului nu se potrivește → nimic trimis.
    await client.savePairing(PairingInfo(['127.0.0.1'], syncPort, 'gresit'));
    await expectLater(client.sync(), throwsA(untrusted));

    expect(server.lastSyncAt, isNull, reason: 'PC-ul nu a primit nicio cerere autentificată');
    expect((await phone.dirtyRows()).isEmpty, isFalse, reason: 'notificarea a rămas netrimisă');

    // Cu asocierea corectă (și codul QR afișat pe PC), sincronizarea merge.
    server.openPairing();
    await client.savePairing(qr);
    final r = await client.sync();
    expect(r.pushed, 1);
    expect(r.clockSkew.inMinutes.abs(), lessThan(1));
  });

  test('o modificare bate mereu versiunea peste care a fost făcută', () async {
    final db = AppDatabase(NativeDatabase.memory(), isServer: false, clock: () => DateTime(2020));
    addTearDown(db.close);
    final y2020 = DateTime(2020).millisecondsSinceEpoch;
    final y2030 = DateTime(2030).millisecondsSinceEpoch;
    expect(db.editStamp(null), y2020);
    expect(db.editStamp(y2030), y2030 + 1, reason: 'versiunea veche are o oră „din viitor”');
    db.clockOffsetMs = 1000;
    expect(db.editStamp(null), y2020 + 1000, reason: 'ora telefonului corectată la ora PC-ului');
  });

  test('ceasul greșit al telefonului nu decide ce modificare rămâne', () async {
    final pc = memDb(server: true);
    // Ceasul telefonului rămâne în urmă cu 2 ore.
    final phone = AppDatabase(NativeDatabase.memory(),
        isServer: false, clock: () => DateTime.now().subtract(const Duration(hours: 2)));
    final server = SyncServer(pc);
    await server.start();
    addTearDown(() async {
      await server.stop();
      await pc.close();
      await phone.close();
    });
    final client = SyncClient(phone);
    final qr = await server.pairingInfo();
    await client.savePairingForRegistration(
        PairingInfo(['127.0.0.1'], syncPort, qr.token, fingerprint: qr.fingerprint));
    server.openPairing();
    await ImportService(pc).importMaibPdf(sampleStatement());
    await client.sync();
    expect(phone.clockOffsetMs, closeTo(const Duration(hours: 2).inMilliseconds, 5000));

    final t = (await pc.transactionsBetween(DateTime(2026, 11), DateTime(2026, 12))).first;
    // Întâi se modifică pe PC...
    await pc.saveTransaction(t.toCompanion(false).copyWith(note: const Value('PC')));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    // ...apoi pe telefon, încă pe copia veche: modificarea mai nouă câștigă,
    // deși ceasul telefonului arată cu 2 ore mai devreme.
    final mine = (await phone.transactionsBetween(DateTime(2026, 11), DateTime(2026, 12)))
        .firstWhere((x) => x.id == t.id);
    await phone.saveTransaction(mine.toCompanion(false).copyWith(note: const Value('telefon')));
    await client.sync();

    Future<String?> noteOn(AppDatabase db) async =>
        (await db.transactionsBetween(DateTime(2026, 11), DateTime(2026, 12)))
            .firstWhere((x) => x.id == t.id)
            .note;
    expect(await noteOn(pc), 'telefon');
    expect(await noteOn(phone), 'telefon');
  });

  test('PC-ul verifică telefonul la fiecare sincronizare', () async {
    final pc = memDb(server: true);
    final phone = memDb(server: false);
    final server = SyncServer(pc);
    await server.start();
    addTearDown(() async {
      await server.stop();
      await pc.close();
      await phone.close();
    });
    final client = SyncClient(phone);
    final qr = await server.pairingInfo();
    await client.savePairingForRegistration(
        PairingInfo(['127.0.0.1'], syncPort, qr.token, fingerprint: qr.fingerprint));
    await ImportService(phone).ingestNotification(
      packageName: 'com.google.android.apps.walletnfcrel',
      title: 'Decathlon',
      text: '450,00 L',
      postedAt: DateTime(2026, 12, 3, 12),
    );
    Matcher error(String m) => throwsA(isA<SyncException>().having((e) => e.message, 'message', m));

    // 1. Codul QR nu e afișat pe PC → un telefon nou nu e acceptat, chiar cu codul corect.
    await expectLater(client.sync(), error(tr.syncErrPairingClosed));
    expect(await server.devices(), isEmpty);
    expect(server.lastSyncAt, isNull);

    // 2. Cu codul QR afișat, telefonul își înregistrează cheia și sincronizează.
    server.openPairing();
    expect((await client.sync()).pushed, 1);
    server.closePairing();
    final device = (await server.devices()).single;
    expect(device.id, (await client.deviceKey()).id);
    expect(device.lastSeen, isNotNull);
    // Următoarele sincronizări merg cu asocierea închisă: telefonul semnează provocarea.
    expect((await client.sync()).pushed, 0);

    final raw = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..badCertificateCallback = (_, _, _) => true;
    addTearDown(() => raw.close(force: true));
    Future<(int, String)> call(String method, String path, {String? auth, Object? body}) async {
      final req = await raw.openUrl(method, Uri.parse('https://127.0.0.1:$syncPort$path'));
      if (auth != null) req.headers.set('authorization', 'Bearer $auth');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final res = await req.close();
      return (res.statusCode, await res.transform(utf8.decoder).join());
    }

    // 3. Cine are doar codul de asociere nu ajunge la date.
    expect((await call('GET', '/sync/pull?since=0', auth: qr.token)).$1, 401);

    // 4. O semnătură cu altă cheie nu deschide o sesiune.
    final nonce = jsonDecode((await call('GET', '/challenge')).$2)['nonce'] as String;
    final forged = DeviceKey.generate().sign(
        sessionMessage(nonce: nonce, serverFingerprint: qr.fingerprint!, deviceId: device.id));
    expect(
        (await call('POST', '/session',
                body: {'deviceId': device.id, 'nonce': nonce, 'signature': forged}))
            .$1,
        401);

    // 5. Telefonul eliminat pe PC nu mai sincronizează.
    await server.removeDevice(device.id);
    await expectLater(client.sync(), error(tr.syncErrDeviceRevoked));

    // 6. „Cod nou” pe PC: telefonul vechi află că trebuie să scaneze din nou codul QR.
    await server.regenerateToken();
    await expectLater(client.sync(), error(tr.syncErrBadToken));
  });
}
