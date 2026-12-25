/* lot 372, pitfall 11: the signatures of an ENCRYPTED file verify on
   the ORIGINAL ciphertext. The /ByteRange digest covers the
   ciphertext segments, only the /Contents string of each /Sig
   object is encrypted. This file routes those /Contents strings
   through the OPEN SESSION of the C++ core ( lot 612: the pure Dart
   string decryption left with the retirement of the Dart
   cryptography, the object key of algorithm 3.1 never crosses the
   boundary ): the caller hands the session, this file holds the
   clear strings and never a key. The /ByteRange entries are not
   modified, they exclude the /Contents hole by construction.
   Pure and tested.  */
import 'dart:typed_data';

import 'package:convert/convert.dart' show hex;

/// The raw signature list of an encrypted file with every /Contents
/// decrypted ( hex re-encoded ) through [viaCore], the session of the
/// C++ core. The /ByteRange entries are carried unchanged: pass the
/// ORIGINAL bytes to verifyPdfSignatures together with this list, it
/// digests the ciphertext segments and parses the CMS from the
/// decrypted strings.
List<Map<String, dynamic>> decryptSignatureContents(
    List<Map<String, dynamic>> rawSigs,
    {required Uint8List? Function(int objNum, int genNum, Uint8List raw)
        viaCore}) {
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
            final clear = viaCore(objNum, genNum, enc);
            return clear == null ? hexStr : hex.encode(clear);
          } catch (_) {
            return hexStr;
          }
        }(),
      }
  ];
}
