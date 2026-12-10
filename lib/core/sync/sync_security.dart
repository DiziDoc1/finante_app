import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:crypto/crypto.dart';

/// Identitatea TLS a serverului de pe PC: un certificat autosemnat, generat o
/// singură dată și păstrat în baza de date. Telefonul nu are încredere în el
/// prin autorități de certificare, ci după amprentă (vezi [pairingProof]).
class ServerIdentity {
  final String certPem;
  final String keyPem;
  const ServerIdentity(this.certPem, this.keyPem);

  /// Cheie EC P-256 și certificat valabil 10 ani. Rulează în câteva zeci de ms.
  static ServerIdentity generate() {
    final pair = CryptoUtils.generateEcKeyPair();
    final priv = pair.privateKey as ECPrivateKey;
    final pub = pair.publicKey as ECPublicKey;
    final csr = X509Utils.generateEccCsrPem({'CN': 'Finante PC'}, priv, pub);
    final serial = BigInt.parse(
        List.generate(16, (_) => Random.secure().nextInt(10)).join()) + BigInt.one;
    final cert = X509Utils.generateSelfSignedCertificate(priv, csr, 3650,
        serialNumber: serial.toString(),
        notBefore: DateTime.now().toUtc().subtract(const Duration(days: 1)));
    return ServerIdentity(cert, CryptoUtils.encodeEcPrivateKeyToPem(priv));
  }

  Uint8List get certDer => CryptoUtils.getBytesFromPEMString(certPem);

  String get fingerprint => certFingerprint(certDer);

  SecurityContext securityContext() => SecurityContext()
    ..useCertificateChainBytes(utf8.encode(certPem))
    ..usePrivateKeyBytes(utf8.encode(keyPem));
}

/// SHA-256 al certificatului (DER), în hex.
String certFingerprint(List<int> der) => sha256.convert(der).toString();

/// Dovada trimisă de PC la `/health`: HMAC(cod de asociere, amprenta
/// certificatului cu care răspunde). Telefonul o recalculează cu amprenta pe
/// care a văzut-o el în conexiunea TLS. Un intrus din rețea nu cunoaște codul,
/// deci nu poate produce dovada pentru propriul certificat; dacă doar
/// retransmite răspunsul PC-ului, amprentele nu se potrivesc.
String pairingProof(String token, String fingerprint) => Hmac(sha256, utf8.encode(token))
    .convert(utf8.encode('finante-sync-v2|$fingerprint'))
    .toString();

/// Comparație care nu se oprește la primul caracter diferit (nu lasă să se
/// ghicească codul după timpul de răspuns).
bool constantTimeEquals(String a, String b) {
  final x = utf8.encode(a);
  final y = utf8.encode(b);
  var diff = x.length ^ y.length;
  for (var i = 0; i < x.length && i < y.length; i++) {
    diff |= x[i] ^ y[i];
  }
  return diff == 0;
}

/// Adrese din rețeaua locală: loopback, link-local și intervalele private
/// (10/8, 172.16/12, 192.168/16). Serverul nu răspunde altor adrese, chiar
/// dacă PC-ul ar fi expus direct în internet.
bool isLocalNetworkAddress(InternetAddress a) {
  if (a.isLoopback || a.isLinkLocal) return true;
  if (a.type == InternetAddressType.IPv4) {
    final b = a.rawAddress;
    return b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168);
  }
  if (a.type == InternetAddressType.IPv6) {
    return (a.rawAddress[0] & 0xfe) == 0xfc; // fc00::/7 (ULA)
  }
  return false;
}

/// Cheia telefonului (EC P-256), generată o singură dată. PC-ul o primește la
/// asociere și, la fiecare sincronizare, cere o semnătură nouă cu ea: așa știe
/// că vorbește cu telefonul asociat, nu cu cineva care a aflat codul.
class DeviceKey {
  final String privatePem;
  final String publicPem;
  const DeviceKey(this.privatePem, this.publicPem);

  static DeviceKey generate() {
    final pair = CryptoUtils.generateEcKeyPair();
    return DeviceKey(CryptoUtils.encodeEcPrivateKeyToPem(pair.privateKey as ECPrivateKey),
        CryptoUtils.encodeEcPublicKeyToPem(pair.publicKey as ECPublicKey));
  }

  String get id => deviceIdOf(publicPem);

  /// Semnătură ECDSA (SHA-256), DER în base64.
  String sign(String message) => CryptoUtils.ecSignatureToBase64(CryptoUtils.ecSign(
      CryptoUtils.ecPrivateKeyFromPem(privatePem), utf8.encode(message),
      algorithmName: 'SHA-256/ECDSA'));
}

bool isDevicePublicKey(String pem) {
  try {
    CryptoUtils.ecPublicKeyFromPem(pem);
    return true;
  } catch (_) {
    return false;
  }
}

/// Identificatorul unui telefon: SHA-256 al cheii lui publice.
String deviceIdOf(String publicPem) =>
    certFingerprint(CryptoUtils.getBytesFromPEMString(publicPem));

bool verifyDeviceSignature(String publicPem, String message, String signature) {
  try {
    return CryptoUtils.ecVerify(CryptoUtils.ecPublicKeyFromPem(publicPem), utf8.encode(message),
        CryptoUtils.ecSignatureFromBase64(signature),
        algorithm: 'SHA-256/ECDSA');
  } catch (_) {
    return false;
  }
}

/// Ce semnează telefonul ca să deschidă o sesiune: provocarea nouă de la PC,
/// amprenta certificatului PC-ului văzută de telefon (o semnătură pentru alt
/// server nu e bună aici) și identificatorul telefonului.
String sessionMessage(
        {required String nonce, required String serverFingerprint, required String deviceId}) =>
    'finante-session-v3|$nonce|$serverFingerprint|$deviceId';

/// Șir aleator pentru coduri, provocări și sesiuni (base64url, fără „=”).
String randomToken([int bytes = 24]) {
  final r = Random.secure();
  return base64Url.encode(List<int>.generate(bytes, (_) => r.nextInt(256))).replaceAll('=', '');
}
