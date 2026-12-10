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
