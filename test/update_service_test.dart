import 'dart:convert';
import 'dart:io';

import 'package:finante_app/features/update/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _release(String tag, {bool draft = false}) => {
      'tag_name': tag,
      'draft': draft,
      'prerelease': false,
      'assets': [
        {
          'name': 'Finante.apk',
          'browser_download_url': 'https://github.com/$updateRepo/releases/download/$tag/Finante.apk',
        },
        {
          'name': 'Finante-Setup.exe',
          'browser_download_url': 'https://github.com/$updateRepo/releases/download/$tag/Finante-Setup.exe',
        },
      ],
    };

void main() {
  test('build number comes from the last part of the tag', () {
    expect(buildFromTag('v1.0.0.6'), 6);
    expect(buildFromTag('v1.1.0.123'), 123);
    expect(buildFromTag('signing-keys'), isNull);
  });

  test('parses a published release with both installers', () {
    final r = parseRelease(_release('v1.1.0.12'))!;
    expect(r.version, '1.1.0');
    expect(r.build, 12);
    expect(r.apkUrl.toString(), endsWith('/v1.1.0.12/Finante.apk'));
    expect(r.setupUrl.toString(), endsWith('/v1.1.0.12/Finante-Setup.exe'));
  });

  test('ignores drafts and tags without a build number', () {
    expect(parseRelease(_release('v1.1.0.12', draft: true)), isNull);
    expect(parseRelease(_release('signing-keys')), isNull);
  });

  group('availableUpdate', () {
    UpdateService service(int status, Object body) => UpdateService(
        client: MockClient((req) async {
          expect(req.url.path, '/repos/$updateRepo/releases/latest');
          return http.Response(jsonEncode(body), status);
        }));

    test('offers a newer build', () async {
      final r = await service(200, _release('v1.1.0.12'))
          .availableUpdate(const InstalledVersion('1.0.0', 6));
      // Tests run on the desktop; the update exists for Windows.
      expect(r?.build, Platform.isWindows || Platform.isAndroid ? 12 : null);
    });

    test('no update for the same or an older build', () async {
      expect(await service(200, _release('v1.1.0.12'))
          .availableUpdate(const InstalledVersion('1.1.0', 12)), isNull);
      expect(await service(200, _release('v1.0.0.6'))
          .availableUpdate(const InstalledVersion('1.1.0', 12)), isNull);
    });

    test('no release yet is not an error', () async {
      expect(await service(404, {'message': 'Not Found'})
          .availableUpdate(const InstalledVersion('1.0.0', 1)), isNull);
    });

    test('GitHub errors are reported', () async {
      expect(service(500, {}).availableUpdate(const InstalledVersion('1.0.0', 1)),
          throwsA(isA<HttpException>()));
    });
  });
}
