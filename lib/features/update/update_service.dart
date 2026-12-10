import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Public GitHub repository whose latest release holds the installers.
/// The release workflow tags releases `v<version>.<build>`, where `<build>`
/// is the CI run number, also baked into the app as its build number.
const updateRepo = 'DiziDoc1/finante_app';
const apkAssetName = 'Finante.apk';
const setupAssetName = 'Finante-Setup.exe';

/// Updates are offered on Android and Windows (the platforms we ship).
bool get updatesSupported => Platform.isAndroid || Platform.isWindows;

class AppRelease {
  final String tag;
  final String version;
  final int build;
  final Uri? apkUrl;
  final Uri? setupUrl;
  const AppRelease(
      {required this.tag,
      required this.version,
      required this.build,
      this.apkUrl,
      this.setupUrl});

  /// Shown to the user, e.g. "1.2.0 (build 12)".
  String get label => '$version (build $build)';

  /// The installer for the running platform, or null if this release has none.
  Uri? get assetForPlatform => Platform.isAndroid ? apkUrl : setupUrl;
}

/// The build number at the end of a release tag: `v1.1.0.12` → 12.
int? buildFromTag(String tag) {
  final m = RegExp(r'\.(\d+)$').firstMatch(tag.trim());
  return m == null ? null : int.parse(m.group(1)!);
}

/// Parses GitHub's `releases/latest` JSON. Returns null for anything that is
/// not a published, tagged build.
AppRelease? parseRelease(Map<String, dynamic> json) {
  if (json['draft'] == true || json['prerelease'] == true) return null;
  final tag = json['tag_name'];
  if (tag is! String) return null;
  final build = buildFromTag(tag);
  if (build == null) return null;
  Uri? asset(String name) {
    for (final a in (json['assets'] as List? ?? const [])) {
      if (a is Map && a['name'] == name && a['browser_download_url'] is String) {
        return Uri.parse(a['browser_download_url'] as String);
      }
    }
    return null;
  }

  final version = tag.startsWith('v') ? tag.substring(1) : tag;
  return AppRelease(
      tag: tag,
      version: version.substring(0, version.lastIndexOf('.')),
      build: build,
      apkUrl: asset(apkAssetName),
      setupUrl: asset(setupAssetName));
}

class InstalledVersion {
  final String version;
  final int build;
  const InstalledVersion(this.version, this.build);
  @override
  String toString() => '$version (build $build)';
}

Future<InstalledVersion> installedVersion() async {
  final info = await PackageInfo.fromPlatform();
  return InstalledVersion(info.version, int.tryParse(info.buildNumber) ?? 0);
}

class UpdateService {
  final http.Client _http;
  UpdateService({http.Client? client}) : _http = client ?? http.Client();

  /// The latest published release, or null when there is none.
  Future<AppRelease?> latestRelease() async {
    final res = await _http.get(
      Uri.https('api.github.com', '/repos/$updateRepo/releases/latest'),
      headers: {'Accept': 'application/vnd.github+json'},
    ).timeout(const Duration(seconds: 20));
    if (res.statusCode == 404) return null;
    if (res.statusCode != 200) {
      throw HttpException('GitHub ${res.statusCode}');
    }
    return parseRelease(jsonDecode(res.body) as Map<String, dynamic>);
  }

  /// The latest release if it is newer than [installed] and has an installer
  /// for this platform.
  Future<AppRelease?> availableUpdate(InstalledVersion installed) async {
    final r = await latestRelease();
    if (r == null || r.build <= installed.build || r.assetForPlatform == null) {
      return null;
    }
    return r;
  }

  /// Downloads this platform's installer into the temporary folder.
  Future<File> download(AppRelease release, {void Function(double)? onProgress}) async {
    final url = release.assetForPlatform!;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'update-${release.build}-${p.basename(url.path)}'));
    final res = await _http.send(http.Request('GET', url));
    if (res.statusCode != 200) throw HttpException('Download ${res.statusCode}');
    final total = res.contentLength ?? 0;
    var received = 0;
    final sink = file.openWrite();
    try {
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress?.call(received / total);
      }
    } finally {
      await sink.close();
    }
    if (total > 0 && received != total) {
      throw const HttpException('Download incomplete');
    }
    return file;
  }
}

enum InstallStart { started, needsPermission }

/// The downloaded installer is not signed by the same author as this app.
class WrongSignerException implements Exception {
  @override
  String toString() => 'WrongSignerException';
}

const _channel = MethodChannel('md.finante/update');

/// Hands the downloaded installer to the system.
///
/// Android: the system installer asks the user to confirm; the first time it
/// may need "Install unknown apps" allowed for Finanțe ([InstallStart.needsPermission]
/// opens that setting). Windows: runs the installer silently, which closes this
/// app, updates it and starts it again.
Future<InstallStart> startInstall(File installer) async {
  if (Platform.isAndroid) {
    final r = await _channel.invokeMethod<String>('installApk', {'path': installer.path});
    if (r == 'wrongSigner') throw WrongSignerException();
    return r == 'needsPermission' ? InstallStart.needsPermission : InstallStart.started;
  }
  if (Platform.isWindows) {
    if (!await sameWindowsSigner(installer.path, Platform.resolvedExecutable)) {
      throw WrongSignerException();
    }
    await Process.start(
      installer.path,
      ['/SILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CLOSEAPPLICATIONS', '/relaunch=1'],
      mode: ProcessStartMode.detached,
    );
    // Leave the files free for the installer; it starts the new version.
    exit(0);
  }
  throw UnsupportedError('Updates are not supported on this platform');
}

/// True when [newFile] carries the same Authenticode certificate (thumbprint)
/// as [currentExe] and its signature is intact. An unsigned build never
/// updates itself.
Future<bool> sameWindowsSigner(String newFile, String currentExe) async {
  String q(String s) => "'${s.replaceAll("'", "''")}'";
  final script = '\$a = Get-AuthenticodeSignature -LiteralPath ${q(newFile)}; '
      '\$b = Get-AuthenticodeSignature -LiteralPath ${q(currentExe)}; '
      'if (\$a.SignerCertificate -and \$b.SignerCertificate -and '
      "\$a.Status -ne 'HashMismatch' -and \$a.Status -ne 'NotSigned' -and "
      '\$a.SignerCertificate.Thumbprint -eq \$b.SignerCertificate.Thumbprint) { "same" } else { "different" }';
  final r = await Process.run('powershell.exe', ['-NoProfile', '-NonInteractive', '-Command', script]);
  return r.exitCode == 0 && '${r.stdout}'.trim() == 'same';
}

/// Automatic checks only make sense for builds made by the release workflow.
bool get autoCheckEnabled => updatesSupported && kReleaseMode;
