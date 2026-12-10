import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finante_app/core/db/database.dart';
import 'package:finante_app/features/import/import_service.dart';
import 'package:finante_app/features/import/notification_parser.dart';
import 'package:flutter_test/flutter_test.dart';

// Toate exemplele sunt fictive.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  AppDatabase memDb() => AppDatabase(NativeDatabase.memory(), isServer: false);

  group('coduri de unică folosință', () {
    test('se recunosc', () {
      for (final s in [
        'Codul de confirmare: 482913. Nu-l comunica nimănui.',
        'Your verification code is 5521',
        'OTP 90817263 pentru plata la SHOP',
        'Parola unică 4402 pentru 3-D Secure',
        'Ваш код: 7731',
        'PIN: 1234',
      ]) {
        expect(isSecretCode(s), isTrue, reason: s);
      }
    });

    test('plățile și transferurile nu sunt coduri', () {
      for (final s in [
        'Achitare cu succes în sumă de 145 MDL la LINELLA. Sold: 2500 MDL',
        'Transferul în sumă de 2500 MDL către contul 22500000001 a fost efectuat',
        '82,00 L cu Mastercard •••• 1234',
        'Plata cu cardul ***1234 a fost confirmată: 1200 MDL',
      ]) {
        expect(isSecretCode(s), isFalse, reason: s);
      }
    });
  });

  group('jurnalul de notificări', () {
    test('un cod nu se salvează deloc', () async {
      final db = memDb();
      final id = await ImportService(db).ingestNotification(
          packageName: 'md.maib',
          title: 'maib',
          text: 'Codul de confirmare: 482913',
          postedAt: DateTime(2026, 12, 1, 10));
      expect(id, isNull);
      expect(await db.select(db.rawNotifications).get(), isEmpty);
    });

    test('o notificare care nu e plată se salvează fără text, iar dublura e recunoscută', () async {
      final db = memDb();
      final svc = ImportService(db);
      Future<String?> send() => svc.ingestNotification(
          packageName: 'md.maib',
          title: 'Ofertă',
          text: 'Ai o ofertă nouă de credit',
          postedAt: DateTime(2026, 12, 1, 10));
      expect(await send(), isNull);
      expect(await send(), isNull);
      final rows = await db.select(db.rawNotifications).get();
      expect(rows, hasLength(1));
      expect(rows.single.title, '');
      expect(isRedactedNotificationBody(rows.single.body), isTrue);
      expect(rows.single.body, isNot(contains('credit')));
    });

    test('în modul diagnostic textul se păstrează', () async {
      final db = memDb();
      await db.setValue('notif_capture_all_until',
          '${DateTime.now().add(const Duration(minutes: 30)).millisecondsSinceEpoch}');
      await ImportService(db).ingestNotification(
          packageName: 'com.example.bank',
          title: 'Bank',
          text: 'Mesaj de test',
          postedAt: DateTime(2026, 12, 1, 10));
      final row = (await db.select(db.rawNotifications).get()).single;
      expect(row.body, 'Mesaj de test');
    });

    test('migrarea v3 șterge textul notificărilor nerecunoscute deja salvate', () async {
      final db = memDb();
      Future<void> log(String body, String status) => db.logNotification(
          RawNotificationsCompanion.insert(
              packageName: 'md.maib',
              title: 'T',
              body: body,
              postedAt: 1,
              status: status));
      await log('Mesaj privat', 'ignored');
      await log('Achitare 145 MDL', 'parsed');
      await db.redactIgnoredNotifications();
      final rows = await db.select(db.rawNotifications).get();
      final ignored = rows.firstWhere((r) => r.status == 'ignored');
      expect(ignored.body, redactedNotificationBody('Mesaj privat'));
      expect(ignored.title, '');
      expect(rows.firstWhere((r) => r.status == 'parsed').body, 'Achitare 145 MDL');
      // Aceeași notificare primită din nou e tot dublură.
      expect(await db.notificationSeen('md.maib', 1, 'Mesaj privat'), isTrue);
    });
  });

  test('pachetul Google Play Services nu mai e urmărit implicit', () {
    expect(defaultNotificationPackages, isNot(contains('com.google.android.gms')));
  });

  test('Google Play Services e scos și din lista salvată', () async {
    final db = memDb();
    await db.setValue('notif_packages', '["com.google.android.gms","md.maib"]');
    await db.dropGooglePlayServicesFromNotifications();
    expect(await db.getValue('notif_packages'), '["md.maib"]');
  });
}

