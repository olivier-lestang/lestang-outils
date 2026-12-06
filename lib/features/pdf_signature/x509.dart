/* The X.509 certificate reader of the signature verifier
   ( lot 241 ): the fields the chain walk needs, the subject, the
   issuer, the validity, the RSA public key and the signature of
   the certificate itself. Pure and tested.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:crypto/crypto.dart';

import 'der.dart';

/// The signature algorithms the verifier knows ( RSA PKCS#1 v1.5 ).
const oidSha256Rsa = '1.2.840.113549.1.1.11';
const oidSha384Rsa = '1.2.840.113549.1.1.12';
const oidSha512Rsa = '1.2.840.113549.1.1.13';
const oidRsaEncryption = '1.2.840.113549.1.1.1';

/// The digest OID of an RSA signature algorithm OID.
String digestOidOfRsa(String sigAlgOid) {
  switch (sigAlgOid) {
    case oidSha384Rsa:
      return '2.16.840.1.101.3.4.2.2';
    case oidSha512Rsa:
      return '2.16.840.1.101.3.4.2.3';
    default:
      return '2.16.840.1.101.3.4.2.1'; /* sha256 */
  }
}

const _oidLabels = <String, String>{
  '2.5.4.3': 'CN',
  '2.5.4.6': 'C',
  '2.5.4.7': 'L',
  '2.5.4.8': 'ST',
  '2.5.4.10': 'O',
  '2.5.4.11': 'OU',
  '1.2.840.113549.1.9.1': 'email',
};

/// One X.509 name ( the RDNSequence ) as "CN=..., O=...".
String x509NameOf(DerNode name) {
  final parts = <String>[];
  for (final set in name.children) {
    for (final atv in set.children) {
      final cs = atv.children;
      if (cs.length < 2) continue;
      final label = _oidLabels[cs[0].asOid] ?? cs[0].asOid;
      final v = cs[1].tag == 0x0c ? cs[1].asUtf8 : cs[1].asPrintable;
      parts.add('$label=$v');
    }
  }
  return parts.join(', ');
}

/// One UTCTime ( 0x17 ) or GeneralizedTime ( 0x18 ) node as a DateTime.
DateTime x509TimeOf(DerNode n) {
  final s = n.asPrintable;
  try {
    if (n.tag == 0x18) {
      return DateTime.utc(
          int.parse(s.substring(0, 4)),
          int.parse(s.substring(4, 6)),
          int.parse(s.substring(6, 8)),
          int.parse(s.substring(8, 10)),
          int.parse(s.substring(10, 12)),
          int.parse(s.substring(12, 14)));
    }
    var y = int.parse(s.substring(0, 2));
    y += y >= 50 ? 1900 : 2000;
    return DateTime.utc(
        y,
        int.parse(s.substring(2, 4)),
        int.parse(s.substring(4, 6)),
        int.parse(s.substring(6, 8)),
        int.parse(s.substring(8, 10)),
        int.parse(s.substring(10, 12)));
  } catch (_) {
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}

/// One certificate of a CMS bundle.
class X509Cert {
  final Uint8List der;
  final Uint8List tbsDer;
  final BigInt serial;
  final String sigAlgOid;
  final String issuer;
  final String subject;
  final DateTime notBefore;
  final DateTime notAfter;
  final Uint8List spkiDer;
  final Uint8List signature;
  const X509Cert({
    required this.der,
    required this.tbsDer,
    required this.serial,
    required this.sigAlgOid,
    required this.issuer,
    required this.subject,
    required this.notBefore,
    required this.notAfter,
    required this.spkiDer,
    required this.signature,
  });

  /// The sha256 fingerprint of the DER, hex: the identity the user
  /// trusts in the store of the app.
  String get sha256Fingerprint => hex.encode(sha256.convert(der).bytes);

  /// The digest OID of the signature algorithm of the certificate.
  String get digestOid => digestOidOfRsa(sigAlgOid);

  /// The RSA public key ( n, e ) of the SubjectPublicKeyInfo.
  (BigInt, BigInt)? get rsaKey {
    try {
      final spki = DerNode.readAll(spkiDer);
      if (spki.length != 1) return null;
      final bits = spki.first.children[1].asBitString;
      final key = DerNode.readAll(bits);
      if (key.length != 1) return null;
      final ks = key.first.children;
      if (ks.length < 2) return null;
      return (ks[0].asInt, ks[1].asInt);
    } catch (_) {
      return null;
    }
  }

  static X509Cert? parse(Uint8List der) {
    try {
      final top = DerNode.readAll(der);
      if (top.length != 1 || top[0].tag != 0x30) return null;
      final cs = top[0].children;
      if (cs.length != 3 || cs[0].tag != 0x30) return null;
      final tbs = cs[0].children;
      var i = 0;
      if (tbs.isNotEmpty && tbs[0].tag == 0xa0) i = 1; /* version */
      if (tbs.length < i + 6) return null;
      final validity = tbs[i + 3].children;
      if (validity.length < 2) return null;
      return X509Cert(
        der: der,
        tbsDer: cs[0].full,
        serial: tbs[i].asInt,
        sigAlgOid: cs[1].children.isNotEmpty
            ? cs[1].children[0].asOid
            : oidRsaEncryption,
        issuer: x509NameOf(tbs[i + 2]),
        subject: x509NameOf(tbs[i + 4]),
        notBefore: x509TimeOf(validity[0]),
        notAfter: x509TimeOf(validity[1]),
        spkiDer: tbs[i + 5].full,
        signature: cs[2].asBitString,
      );
    } catch (_) {
      return null;
    }
  }
}
