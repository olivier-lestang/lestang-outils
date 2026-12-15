/* lot 372, pitfall 11: the signatures of an ENCRYPTED file verify on
   the ORIGINAL ciphertext. The /ByteRange digest covers the
   ciphertext segments, only the /Contents string of each /Sig
   object is encrypted ( with the object key of that object,
   algorithm 3.1; AES-CBC with a ZERO IV for AESV2/V3, RC4 for the
   old revisions, AES-GCM with its 12 byte IV and its 16 byte tag for
   the /AESV4 filter of R7, lot 382 ). This file decrypts those
   /Contents strings so verifyPdfSignatures reads a parseable CMS
   while still digesting the untouched original bytes: the /ByteRange
   entries are not modified, they exclude the /Contents hole by
   construction.
   Pure and tested. SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:convert/convert.dart' show hex;

import 'package:lestang_outils/features/pdf_crypt/domain/pdf_crypt.dart'
    show CryptScheme, EncryptInfo;
import 'package:lestang_outils/features/pdf_crypt/domain/src/aes.dart'
    show Aes;
import 'package:lestang_outils/features/pdf_crypt/domain/src/gcm.dart'
    show aesGcmDecrypt;
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart'
    show rc4;
import 'package:lestang_outils/features/pdf_crypt/domain/src/stream_crypt.dart'
    show objectKeyOf;

Uint8List? _unpadPkcs7(Uint8List d) {
  if (d.isEmpty || d.length % 16 != 0) return null;
  final p = d[d.length - 1];
  if (p < 1 || p > 16) return null;
  for (var i = d.length - p; i < d.length; i++) {
    if (d[i] != p) return null;
  }
  return Uint8List.fromList(d.sublist(0, d.length - p));
}

/// Decrypts the /Contents string of the signature object
/// [objNum]/[genNum]: the object key of algorithm 3.1, then RC4
/// directly or AES-CBC with a zero IV plus the PKCS#7 unpad.
Uint8List? decryptSignatureString(EncryptInfo e, Uint8List fileKey,
    int objNum, int genNum, Uint8List raw) {
  final key = objectKeyOf(e, fileKey, objNum, genNum);
  switch (e.scheme) {
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
      return rc4(key, raw);
    case CryptScheme.aes128:
    case CryptScheme.aes256R5:
    case CryptScheme.aes256R6:
      if (raw.isEmpty || raw.length % 16 != 0) return null;
      final d = Aes.cbcDecrypt(key, List.filled(16, 0), raw);
      return _unpadPkcs7(d);
    case CryptScheme.aesGcm:
      /* lot 382: the /AESV4 string filter is IV 12 || ciphertext ||
         tag 16, and the tag is the only proof the key is right */
      if (raw.length < 28) return null;
      return aesGcmDecrypt(fileKey, raw.sublist(0, 12),
          raw.sublist(12, raw.length - 16), raw.sublist(raw.length - 16));
    case CryptScheme.none:
    case CryptScheme.pubSec:
    case CryptScheme.unknown:
      return null;
  }
}

/// The raw signature list of an encrypted file with every /Contents
/// decrypted ( hex re-encoded ). The /ByteRange entries are carried
/// unchanged: pass the ORIGINAL bytes to verifyPdfSignatures together
/// with this list, it digests the ciphertext segments and parses
/// the CMS from the decrypted strings.
///
/// lot 411: [fileKey] is null when the key lives in the core ( the session
/// of the render worker ), and [viaCore] then answers the string: the
/// object key of algorithm 3.1 never crosses the boundary, so this file
/// never sees a key it does not need. A caller that holds the key keeps
/// handing it and keeps the twin below.
List<Map<String, dynamic>> decryptSignatureContents(
    List<Map<String, dynamic>> rawSigs, EncryptInfo e, Uint8List? fileKey,
    {Uint8List? Function(int objNum, int genNum, Uint8List raw)? viaCore}) {
  return [
    for (final s in rawSigs)
      {
        ...s,
        'contents': () {
          final hexStr = s['contents'];
          if (hexStr is! String) return hexStr;
          try {
            final enc = Uint8List.fromList(hex.decode(hexStr));
            final num = s['num'];
            final gen = s['gen'];
            final objNum = num is int ? num : 0;
            final genNum = gen is int ? gen : 0;
            final key = fileKey;
            final clear = viaCore != null
                ? viaCore(objNum, genNum, enc)
                : (key == null
                    ? null
                    : decryptSignatureString(e, key, objNum, genNum, enc));
            return clear == null ? hexStr : hex.encode(clear);
          } catch (_) {
            return hexStr;
          }
        }(),
      }
  ];
}
