import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../l10n/l10n.dart';

/// Depozitul de unde vin versiunile noi (GitHub Releases).
const githubRepo = 'DiziDoc1/finante_app';

/// Numărul build-ului, pus de GitHub Actions la compilare
/// (`--dart-define=FINANTE_BUILD=<numărul rulării>`). 0 = build local, fără
/// actualizări automate.
const currentBuild = int.fromEnvironment('FINANTE_BUILD');

/// Versiunea afișată (ex. „1.0.0.6”), pusă tot de GitHub Actions.
const currentVersion = String.fromEnvironment('FINANTE_VERSION', defaultValue: 'dev');

/// Fișierul din release potrivit pentru acest dispozitiv.
String get platformAssetName => Platform.isAndroid ? 'Finante.apk' : 'Finante-Setup.exe';

/// Versiunea din Microsoft Store se actualizează prin Store, nu din aplicație.
bool get isStorePackaged =>
    Platform.isWindows && Platform.resolvedExecutable.toLowerCase().contains(r'\windowsapps\');

bool get selfUpdateSupported => (Platform.isAndroid || Platform.isWindows) && !isStorePackaged;

class UpdateException implements Exception {
  final String message;
  UpdateException(this.message);
  @override
  String toString() => message;
}

class ReleaseInfo {
  final String tag;
  final int build;
  final int assetId;
  final String assetName;
  final int size;
  const ReleaseInfo(this.tag, this.build, this.assetId, this.assetName, this.size);

  /// „v1.0.0.9” → „1.0.0.9”.
  String get version => tag.startsWith('v') ? tag.substring(1) : tag;
}

/// Numărul build-ului din eticheta release-ului („v1.0.0.9” → 9).
int? buildOfTag(String tag) {
  final m = RegExp(r'^v?\d+\.\d+\.\d+\.(\d+)$').firstMatch(tag.trim());
  return m == null ? null : int.parse(m.group(1)!);
}

/// Citește răspunsul GitHub pentru `releases/latest`. Null dacă eticheta nu
/// are formatul obișnuit sau lipsește fișierul [assetName].
ReleaseInfo? parseRelease(Map<String, dynamic> j, String assetName) {
  final tag = j['tag_name'] as String? ?? '';
  final build = buildOfTag(tag);
  if (build == null || j['draft'] == true || j['prerelease'] == true) return null;
  for (final a in (j['assets'] as List? ?? const [])) {
    final m = a as Map<String, dynamic>;
    if (m['name'] == assetName) {
      return ReleaseInfo(tag, build, m['id'] as int, assetName, (m['size'] as num?)?.toInt() ?? 0);
    }
  }
  return null;
}

/// Verifică GitHub Releases, descarcă versiunea nouă și pornește instalarea.
///
/// Siguranță: descărcarea vine doar prin HTTPS de la GitHub, iar instalarea
/// se face doar dacă fișierul e semnat de același autor ca aplicația
/// instalată (Android: aceeași cheie, verificată și de sistem; Windows:
/// același certificat Authenticode).
class UpdateService {
  static const _tokenKey = 'github_token';
  static const _channel = MethodChannel('md.finante/update');

  final FlutterSecureStorage _storage;
  final http.Client _http;

  UpdateService({FlutterSecureStorage? storage, http.Client? client})
      : _storage = storage ?? const FlutterSecureStorage(),
        _http = client ?? http.Client();

  /// Token GitHub (doar pentru depozit privat), păstrat criptat pe dispozitiv.
  Future<String?> token() async {
    try {
      return await _storage.read(key: _tokenKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> setToken(String? t) => t == null || t.trim().isEmpty
      ? _storage.delete(key: _tokenKey)
      : _storage.write(key: _tokenKey, value: t.trim());

  static Map<String, String> _headers(String? token,
          {String accept = 'application/vnd.github+json'}) =>
      {
        'accept': accept,
        'x-github-api-version': '2022-11-28',
        'user-agent': 'finante-app',
        if (token != null && token.isNotEmpty) 'authorization': 'Bearer $token',
      };

  /// Ultima versiune publicată, cu fișierul pentru acest dispozitiv.
  Future<ReleaseInfo> latest({String? assetName}) async {
    final r = await _http
        .get(Uri.parse('https://api.github.com/repos/$githubRepo/releases/latest'),
            headers: _headers(await token()))
        .timeout(const Duration(seconds: 20));
    // Un depozit privat răspunde 404 fără token.
    if (r.statusCode == 404 || r.statusCode == 401 || r.statusCode == 403) {
      throw UpdateException(tr.updateErrNotFound);
    }
    if (r.statusCode != 200) throw UpdateException(tr.updateErr('HTTP ${r.statusCode}'));
    final info = parseRelease(
        jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>, assetName ?? platformAssetName);
    if (info == null) throw UpdateException(tr.updateErr('release'));
    return info;
  }

  /// Versiunea nouă, dacă există una mai nouă decât cea instalată.
  Future<ReleaseInfo?> check() async {
    if (!selfUpdateSupported || currentBuild == 0) return null;
    final r = await latest();
    return r.build > currentBuild ? r : null;
  }

  /// Descarcă fișierul release-ului în folderul temporar al aplicației.
  Future<File> download(ReleaseInfo r, {void Function(double)? onProgress}) async {
    final token = await this.token();
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'updates'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, r.assetName));
    final hc = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      var uri = Uri.parse('https://api.github.com/repos/$githubRepo/releases/assets/${r.assetId}');
      var sendToken = true;
      HttpClientResponse res;
      for (var hops = 0;; hops++) {
        final req = await hc.getUrl(uri);
        req.followRedirects = false;
        _headers(sendToken ? token : null, accept: 'application/octet-stream')
            .forEach(req.headers.set);
        res = await req.close();
        if (!res.isRedirect) break;
        final loc = res.headers.value(HttpHeaders.locationHeader);
        await res.drain<void>();
        if (loc == null || hops >= 5) throw UpdateException(tr.updateErr('redirect'));
        uri = uri.resolve(loc);
        if (uri.scheme != 'https') throw UpdateException(tr.updateErr('redirect'));
        // Fișierul vine de la un alt server (link semnat de GitHub): tokenul
        // nu pleacă mai departe de api.github.com.
        sendToken = false;
      }
      if (res.statusCode != 200) throw UpdateException(tr.updateErr('HTTP ${res.statusCode}'));
      final total = res.contentLength > 0 ? res.contentLength : r.size;
      final sink = file.openWrite();
      var got = 0;
      try {
        await for (final chunk in res) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0) onProgress?.call(got / total);
        }
      } finally {
        await sink.close();
      }
      if (r.size > 0 && got != r.size) throw UpdateException(tr.updateErr('size $got/${r.size}'));
      return file;
    } finally {
      hc.close(force: true);
    }
  }

  /// Pornește instalarea fișierului descărcat. Pe Windows, după ce întoarce,
  /// aplicația trebuie să se închidă (instalatorul o repornește).
  Future<void> install(File f) async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('installApk', {'path': f.path});
      } on PlatformException catch (e) {
        throw UpdateException(switch (e.message) {
          'allow-install' => tr.updateAllowInstall,
          'signature' => tr.updateErrSignature,
          _ => tr.updateErr(e.message ?? e.code),
        });
      }
    } else if (Platform.isWindows) {
      if (!await sameWindowsSigner(f.path, Platform.resolvedExecutable)) {
        throw UpdateException(tr.updateErrSignature);
      }
      await Process.start(f.path, ['/SILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/RELAUNCH=1'],
          mode: ProcessStartMode.detached);
    }
  }

  /// True dacă [newFile] e semnat cu același certificat Authenticode ca
  /// [currentExe] (aceeași amprentă). Un build nesemnat nu se actualizează.
  static Future<bool> sameWindowsSigner(String newFile, String currentExe) async {
    String q(String s) => "'${s.replaceAll("'", "''")}'";
    final script = '\$a = Get-AuthenticodeSignature -LiteralPath ${q(newFile)}; '
        '\$b = Get-AuthenticodeSignature -LiteralPath ${q(currentExe)}; '
        'if (\$a.SignerCertificate -and \$b.SignerCertificate -and '
        '\$a.SignerCertificate.Thumbprint -eq \$b.SignerCertificate.Thumbprint) { "same" } else { "different" }';
    final r = await Process.run(
        'powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', script]);
    return r.exitCode == 0 && '${r.stdout}'.trim() == 'same';
  }
}
