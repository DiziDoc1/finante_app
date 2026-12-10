import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/core/sync/sync_client.dart';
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

    // Cu asocierea corectă, sincronizarea merge și raportează diferența de ceas.
    await client.savePairing(qr);
    final r = await client.sync();
    expect(r.pushed, 1);
    expect(r.clockSkew.inMinutes.abs(), lessThan(1));
  });
}
