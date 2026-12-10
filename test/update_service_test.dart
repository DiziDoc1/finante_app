import 'dart:convert';

import 'package:finante_app/features/update/update_service.dart';
import 'package:finante_app/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> release(String tag, {List<String> assets = const ['Finante.apk', 'Finante-Setup.exe']}) => {
      'tag_name': tag,
      'draft': false,
      'prerelease': false,
      'assets': [
        for (final (i, a) in assets.indexed) {'id': 100 + i, 'name': a, 'size': 1000 + i},
      ],
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('numărul build-ului din eticheta release-ului', () {
    expect(buildOfTag('v1.0.0.9'), 9);
    expect(buildOfTag('1.2.3.120'), 120);
    expect(buildOfTag('signing-keys'), isNull);
    expect(buildOfTag('v1.0'), isNull);
  });

  test('release-ul și fișierul potrivit pentru dispozitiv', () {
    final r = parseRelease(release('v1.0.0.9'), 'Finante-Setup.exe')!;
    expect(r.build, 9);
    expect(r.version, '1.0.0.9');
    expect(r.assetId, 101);
    expect(r.size, 1001);
    expect(parseRelease(release('v1.0.0.9', assets: ['Finante.apk']), 'Finante-Setup.exe'), isNull);
    expect(parseRelease({...release('v1.0.0.9'), 'draft': true}, 'Finante.apk'), isNull);
    expect(parseRelease(release('signing-keys'), 'Finante.apk'), isNull);
  });

  test('GitHub: depozit privat fără token și ultima versiune', () async {
    final notFound = UpdateService(client: MockClient((_) async => http.Response('{}', 404)));
    await expectLater(notFound.latest(assetName: 'Finante.apk'),
        throwsA(isA<UpdateException>().having((e) => e.message, 'message', tr.updateErrNotFound)));

    Uri? asked;
    final ok = UpdateService(client: MockClient((req) async {
      asked = req.url;
      return http.Response(jsonEncode(release('v1.0.0.12')), 200);
    }));
    final r = await ok.latest(assetName: 'Finante.apk');
    expect(asked.toString(), 'https://api.github.com/repos/$githubRepo/releases/latest');
    expect(r.build, 12);
    expect(r.assetName, 'Finante.apk');
  });

  test('un build local nu caută actualizări', () async {
    expect(currentBuild, 0);
    final svc = UpdateService(
        client: MockClient((_) async => fail('nu trebuie să întrebe GitHub')));
    expect(await svc.check(), isNull);
  });
}
