/* The verifier of the PDF signatures ( lot 241 ). For every /Sig
   dictionary of the file: the digest of the ByteRange ranges, the
   RSA PKCS#1 v1.5 signature of the CMS ( over the signed
   attributes when present, over the content otherwise ), the
   messageDigest attribute, the chain of the certificates inside
   the bundle and their dates. No OCSP and no CRL: the app works
   offline and never phones home, the user trusts a certificate by
   its sha256 fingerprint instead. Pure and tested ( the test
   builds its own RSA key and its own CMS ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'cms.dart';
import 'der.dart';
import 'x509.dart';

/// One signature of the document, verified.
class PdfSignatureInfo {
  final bool valid;
  final String reason;
  final String signer;
  final String issuer;
  final String notBefore;
  final String notAfter;
  final String signedAt;
  final String certFingerprint;
  final bool trusted;
  const PdfSignatureInfo({
    required this.valid,
    required this.reason,
    required this.signer,
    required this.issuer,
    required this.notBefore,
    required this.notAfter,
    required this.signedAt,
    required this.certFingerprint,
    required this.trusted,
  });

  Map<String, dynamic> toMap() => {
        'valid': valid,
        'reason': reason,
        'signer': signer,
        'issuer': issuer,
        'notBefore': notBefore,
        'notAfter': notAfter,
        'signedAt': signedAt,
        'certFingerprint': certFingerprint,
        'trusted': trusted,
      };

  static PdfSignatureInfo? fromMap(Map<String, dynamic> m) {
    try {
      return PdfSignatureInfo(
        valid: m['valid'] == true,
        reason: '${m['reason'] ?? ''}',
        signer: '${m['signer'] ?? ''}',
        issuer: '${m['issuer'] ?? ''}',
        notBefore: '${m['notBefore'] ?? ''}',
        notAfter: '${m['notAfter'] ?? ''}',
        signedAt: '${m['signedAt'] ?? ''}',
        certFingerprint: '${m['certFingerprint'] ?? ''}',
        trusted: m['trusted'] == true,
      );
    } catch (_) {
      return null;
    }
  }
}

const _digestInfoPrefix = <String, String>{
  '2.16.840.1.101.3.4.2.1':
      '3031300d060960864801650304020105000420', /* sha256 */
  '2.16.840.1.101.3.4.2.2':
      '3041300d060960864801650304020205000430', /* sha384 */
  '2.16.840.1.101.3.4.2.3':
      '3051300d060960864801650304020305000440', /* sha512 */
};

Digest _digestOf(String oid, List<int> data) {
  switch (oid) {
    case '2.16.840.1.101.3.4.2.2':
      return sha384.convert(data);
    case '2.16.840.1.101.3.4.2.3':
      return sha512.convert(data);
    default:
      return sha256.convert(data);
  }
}

/// The DER encoding of [content] under a new tag.
Uint8List derWithTag(int tag, Uint8List content) {
  final l = content.length;
  final lenBytes = <int>[];
  if (l < 128) {
    lenBytes.add(l);
  } else {
    var v = l;
    final tmp = <int>[];
    while (v > 0) {
      tmp.insert(0, v & 0xff);
      v >>= 8;
    }
    lenBytes.add(0x80 | tmp.length);
    lenBytes.addAll(tmp);
  }
  return Uint8List.fromList([tag, ...lenBytes, ...content]);
}

/// RSA PKCS#1 v1.5: sig^e mod n must equal the EMSA encoding of the
/// digest of the message.
bool rsaVerify(BigInt n, BigInt e, Uint8List sig, String digestOid,
    List<int> digest) {
  final prefix = hex.decode(_digestInfoPrefix[digestOid] ?? '');
  if (prefix.isEmpty) return false;
  final k = (n.bitLength + 7) ~/ 8;
  if (sig.length != k) return false;
  var s = BigInt.zero;
  for (final b in sig) {
    s = (s << 8) | BigInt.from(b);
  }
  var m = s.modPow(e, n);
  final em = <int>[];
  while (m > BigInt.zero) {
    em.insert(0, (m & BigInt.from(0xff)).toInt());
    m >>= 8;
  }
  final psLen = k - prefix.length - digest.length - 3;
  if (psLen < 8) return false;
  final expected = <int>[
    0x00, 0x01,
    ...List.filled(psLen, 0xff),
    0x00, ...prefix, ...digest,
  ];
  if (em.length > k) return false;
  final padded = [...List.filled(k - em.length, 0x00), ...em];
  if (padded.length != expected.length) return false;
  for (var i = 0; i < k; i++) {
    if (padded[i] != expected[i]) return false;
  }
  return true;
}

/// The bytes the ByteRange [a, b, c, d] covers: [a, a+b) then
/// [c, c+d), the /Contents hex placeholder excluded.
Uint8List byteRangeBytes(Uint8List pdf, List<int> br) {
  final out = BytesBuilder(copy: false);
  out.add(pdf.sublist(br[0], br[0] + br[1]));
  out.add(pdf.sublist(br[2], br[2] + br[3]));
  return out.toBytes();
}

bool _bytesEqual(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Verifies every raw signature of the file.
List<PdfSignatureInfo> verifyPdfSignatures(
    Uint8List pdf, List<Map<String, dynamic>> rawSigs,
    {Set<String> trusted = const {}, DateTime? now}) {
  final at = now ?? DateTime.now();
  return [
    for (final raw in rawSigs)
      verifyOne(pdf, raw, trusted: trusted, now: at),
  ];
}

/// Verifies one /Sig dictionary.
PdfSignatureInfo verifyOne(Uint8List pdf, Map<String, dynamic> raw,
    {Set<String> trusted = const {}, DateTime? now}) {
  final at = now ?? DateTime.now();
  PdfSignatureInfo fail(String reason) => PdfSignatureInfo(
        valid: false, reason: reason, signer: '', issuer: '',
        notBefore: '', notAfter: '', signedAt: '',
        certFingerprint: '', trusted: false);
  try {
    final rawBr = raw['byteRange'];
    final rawHex = raw['contents'];
    if (rawBr is! List || rawBr.length != 4 || rawHex is! String) {
      return fail('bad-sig-dict');
    }
    final br = [for (final x in rawBr) (x as num).toInt()];
    final cms = Uint8List.fromList(hex.decode(rawHex));
    final bundle = CmsBundle.parse(cms);
    if (bundle == null) return fail('bad-cms');
    final signer = bundle.signers.first;
    X509Cert? cert;
    for (final c in bundle.certificates) {
      if (c.serial == signer.serial &&
          c.subject == signer.issuerNameText) {
        cert = c;
        break;
      }
    }
    if (cert == null && bundle.certificates.isNotEmpty) {
      cert = bundle.certificates.first;
    }
    if (cert == null) return fail('no-cert');
    final content = byteRangeBytes(pdf, br);
    final contentDigest = _digestOf(signer.digestOid, content);
    final key = cert.rsaKey;
    if (key == null) return fail('no-rsa-key');
    final digestOid = digestOidOfRsa(signer.sigAlgOid);
    var sigOk = false;
    var mdOk = true;
    if (signer.signedAttrs != null) {
      /* the signature runs over the signed attributes re-tagged
         as a SET */
      final attrsDer = derWithTag(0x31, signer.signedAttrs!);
      final attrDigest = _digestOf(digestOid, attrsDer);
      sigOk = rsaVerify(
          key.$1, key.$2, signer.signature, digestOid, attrDigest.bytes);
      if (signer.messageDigest != null) {
        mdOk = _bytesEqual(signer.messageDigest!, contentDigest.bytes);
      }
    } else {
      sigOk = rsaVerify(
          key.$1, key.$2, signer.signature, digestOid, contentDigest.bytes);
    }
    /* the chain: every certificate of the bundle verifies against
       its issuer inside the bundle ( or against itself when it is
       the root ) */
    var chainOk = true;
    for (final c in bundle.certificates) {
      X509Cert? issuerCert;
      for (final o in bundle.certificates) {
        if (o.subject == c.issuer) {
          issuerCert = o;
          break;
        }
      }
      issuerCert ??= c; /* the self-signed root */
      final ik = issuerCert.rsaKey;
      if (ik == null) {
        chainOk = false;
        break;
      }
      final d = _digestOf(c.digestOid, c.tbsDer);
      if (!rsaVerify(ik.$1, ik.$2, c.signature, c.digestOid, d.bytes)) {
        chainOk = false;
        break;
      }
    }
    final datesOk =
        !at.isBefore(cert.notBefore) && !at.isAfter(cert.notAfter);
    final valid = sigOk && mdOk && chainOk && datesOk;
    final reason = !sigOk
        ? 'signature'
        : !mdOk
            ? 'digest'
            : !chainOk
                ? 'chain'
                : !datesOk ? 'expired' : 'ok';
    return PdfSignatureInfo(
      valid: valid,
      reason: reason,
      signer: cert.subject,
      issuer: cert.issuer,
      notBefore: cert.notBefore.toIso8601String(),
      notAfter: cert.notAfter.toIso8601String(),
      signedAt: signer.signingTime?.toIso8601String() ?? '',
      certFingerprint: cert.sha256Fingerprint,
      trusted: trusted.contains(cert.sha256Fingerprint),
    );
  } catch (_) {
    return fail('error');
  }
}
