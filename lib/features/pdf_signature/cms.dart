/* The PKCS#7 / CMS SignedData reader ( lot 241 ): the
   certificates and the signer infos of one /Sig dictionary.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'der.dart';
import 'x509.dart';

const oidPkcs7Data = '1.2.840.113549.1.7.1';
const oidPkcs7SignedData = '1.2.840.113549.1.7.2';
const oidAttrContentType = '1.2.840.113549.1.9.3';
const oidAttrMessageDigest = '1.2.840.113549.1.9.4';
const oidAttrSigningTime = '1.2.840.113549.1.9.5';

/// One SignerInfo: the identity of the signer, the digest
/// algorithm, the signed attributes ( when present ), the
/// signature algorithm and the signature itself.
class CmsSigner {
  final DerNode issuerName;
  final BigInt serial;
  final String digestOid;
  /* the [0] content of the signed attributes: re-tagged as a SET
     for the signature */
  final Uint8List? signedAttrs;
  final String sigAlgOid;
  final Uint8List signature;
  final Uint8List? messageDigest;
  final DateTime? signingTime;
  const CmsSigner({
    required this.issuerName,
    required this.serial,
    required this.digestOid,
    required this.signedAttrs,
    required this.sigAlgOid,
    required this.signature,
    required this.messageDigest,
    required this.signingTime,
  });

  /// The issuer name of the identifier as text.
  String get issuerNameText => x509NameOf(issuerName);

  static CmsSigner? of(DerNode si) {
    try {
      final cs = si.children;
      if (cs.length < 5) return null;
      final sid = cs[1].children; /* issuerAndSerialNumber */
      if (sid.length < 2) return null;
      Uint8List? attrs;
      Uint8List? md;
      DateTime? when;
      var sigAlg = oidRsaEncryption;
      var sig = Uint8List(0);
      for (var i = 3; i < cs.length; i++) {
        final n = cs[i];
        if (n.tag == 0xa0) {
          attrs = n.content;
          for (final a in n.children) {
            final ac = a.children;
            if (ac.length < 2) continue;
            final oid = ac[0].asOid;
            final val =
                ac[1].children.isNotEmpty ? ac[1].children[0] : null;
            if (oid == oidAttrMessageDigest && val != null) {
              md = val.content;
            } else if (oid == oidAttrSigningTime && val != null) {
              when = x509TimeOf(val);
            }
          }
        } else if (n.tag == 0x30) {
          sigAlg = n.children.isNotEmpty ? n.children[0].asOid : sigAlg;
        } else if (n.tag == 0x04) {
          sig = n.content;
        }
      }
      return CmsSigner(
        issuerName: sid[0],
        serial: sid[1].asInt,
        digestOid:
            cs[2].children.isNotEmpty ? cs[2].children[0].asOid : '',
        signedAttrs: attrs,
        sigAlgOid: sigAlg,
        signature: sig,
        messageDigest: md,
        signingTime: when,
      );
    } catch (_) {
      return null;
    }
  }
}

/// One parsed CMS SignedData.
class CmsBundle {
  final List<X509Cert> certificates;
  final List<CmsSigner> signers;
  const CmsBundle(this.certificates, this.signers);

  static CmsBundle? parse(Uint8List der) {
    try {
      final top = DerNode.readAll(der);
      if (top.length != 1 || top[0].tag != 0x30) return null;
      final ci = top[0].children;
      if (ci.length < 2 || ci[0].asOid != oidPkcs7SignedData) return null;
      if (ci[1].children.length != 1) return null;
      final sd = ci[1].children.first.children; /* the SignedData */
      var certs = <X509Cert>[];
      DerNode? signerInfos;
      for (final n in sd) {
        if (n.tag == 0xa0) {
          /* the certificates: an implicit SET OF, the content is
             the concatenated certificate TLVs */
          var i = 0;
          while (i < n.content.length) {
            final c = DerNode.readAt(n.content, i);
            final cert = X509Cert.parse(c.full);
            if (cert != null) certs.add(cert);
            i += c.full.length;
          }
        } else if (n.tag == 0x31) {
          /* the last SET wins: the signer infos close the SignedData */
          signerInfos = n;
        }
      }
      if (signerInfos == null) return null;
      final signers = <CmsSigner>[
        for (final si in signerInfos.children)
          if (CmsSigner.of(si) case final s?) s,
      ];
      if (signers.isEmpty) return null;
      return CmsBundle(certs, signers);
    } catch (_) {
      return null;
    }
  }
}
