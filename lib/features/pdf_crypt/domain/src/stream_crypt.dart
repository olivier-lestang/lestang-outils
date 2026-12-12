/* The stream decryption of the crypt panel ( lot 367 ): the
   per-object key of ISO 32000-2 7.6.2 ( algorithm 3.1 ) and the
   AES-CBC / RC4 decryption of one stream, plus the whole-file pass
   that writes a decrypted copy of a sandbox file. The known trap of
   the PXC v2 R5 ( Acrobat 9 ): its streams do NOT answer the
   standard object-key derivation, decryptStreamAuto then falls back
   on the raw file key ( pinned by a dedicated test ). All the
   arithmetic stays on bytes and small ints ( objNum < 2^24, genNum
   < 2^16 ), so it is exact on every target: native ints wrap at 2^63
   and the web doubles keep 53 bits, both far above what walks here.
   The 64-bit words of SHA-512 / algorithm 2.B live inside
   cryptPrimitives ( package:crypto on the web, the C++ core on the
   desktop ), never in an int of this file.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import '../../infrastructure/crypt_primitives.dart';
import '../pdf_crypt.dart';

/// The per-object key ( algorithm 3.1 ): AESV3 ( R5/R6 ) hashes
/// SHA-256 of the file key plus the object number ( 3 bytes LE ) and
/// the generation number ( 2 bytes LE ), the key is 32 bytes; AESV2
/// ( R4 ) and RC4 ( R2/R3 ) hash MD5 of the same input and keep
/// min( n + 5, 16 ) bytes.
Uint8List objectKeyOf(
    EncryptInfo e, Uint8List fileKey, int objNum, int genNum) {
  final tail = Uint8List(5)
    ..[0] = objNum & 0xFF
    ..[1] = (objNum >> 8) & 0xFF
    ..[2] = (objNum >> 16) & 0xFF
    ..[3] = genNum & 0xFF
    ..[4] = (genNum >> 8) & 0xFF;
  final input = Uint8List(fileKey.length + 5)
    ..setAll(0, fileKey)
    ..setAll(fileKey.length, tail);
  switch (e.scheme) {
    case CryptScheme.aes256R5:
    case CryptScheme.aes256R6:
      return Uint8List.fromList(cryptPrimitives.sha256(input).sublist(0, 32));
    case CryptScheme.aes128:
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
      final n = e.lengthBytes;
      final keep = n + 5 > 16 ? 16 : n + 5;
      return Uint8List.fromList(cryptPrimitives.md5(input).sublist(0, keep));
    default:
      return Uint8List.fromList(fileKey);
  }
}

/// True when [d] ends with a valid PKCS#7 padding ( the AES streams
/// of the PDF always carry one, even on a multiple of 16 ).
bool _hasValidPadding(Uint8List d) {
  if (d.isEmpty || d.length % 16 != 0) return false;
  final p = d[d.length - 1];
  if (p < 1 || p > 16) return false;
  for (var i = d.length - p; i < d.length; i++) {
    if (d[i] != p) return false;
  }
  return true;
}

Uint8List _unpad(Uint8List d) {
  final p = d[d.length - 1];
  return Uint8List.fromList(d.sublist(0, d.length - p));
}

/// Decrypts one stream with a given object key: AES ( V2/V3 ) reads
/// the 16-byte IV at the head of the stream and strips the PKCS#7
/// padding, RC4 walks the whole stream. Null when the bytes do not
/// fit ( too short, not a multiple of the block, invalid padding ).
Uint8List? decryptStreamWithKey(
    EncryptInfo e, Uint8List objKey, Uint8List raw) {
  switch (e.scheme) {
    case CryptScheme.aes256R5:
    case CryptScheme.aes256R6:
    case CryptScheme.aes128:
      if (raw.length < 32 || (raw.length - 16) % 16 != 0) return null;
      final iv = raw.sublist(0, 16);
      final d = cryptPrimitives.aesCbcDecrypt(objKey, iv, raw.sublist(16));
      if (!_hasValidPadding(d)) return null;
      return _unpad(d);
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
      return cryptPrimitives.rc4(objKey, raw);
    default:
      return null;
  }
}

/// The answer of [decryptStreamAuto]: the decrypted bytes and
/// whether the PXC fallback ( the raw file key instead of the
/// derived object key ) answered.
class DecryptedStream {
  const DecryptedStream(this.content, {required this.fallbackUsed});
  final Uint8List content;
  final bool fallbackUsed;
}

/// Decrypts one stream of [objNum]/[genNum]: the standard object
/// key first, and when the padding refuses ( the PXC v2 R5 trap )
/// the raw file key of an AESV3 file. Null when nothing answers.
DecryptedStream? decryptStreamAuto(
    EncryptInfo e, Uint8List fileKey, int objNum, int genNum, Uint8List raw) {
  final std = decryptStreamWithKey(
      e, objectKeyOf(e, fileKey, objNum, genNum), raw);
  if (std != null) return DecryptedStream(std, fallbackUsed: false);
  if (e.scheme == CryptScheme.aes256R5 || e.scheme == CryptScheme.aes256R6) {
    if (fileKey.length == 32) {
      final fb = decryptStreamWithKey(e, fileKey, raw);
      if (fb != null) return DecryptedStream(fb, fallbackUsed: true);
    }
  }
  return null;
}

bool _isPdfWs(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

bool _opensStream(String raw, int k) {
  if (k == 0) return true;
  final c = raw.codeUnitAt(k - 1);
  return _isPdfWs(c) || c == 62;
}

int _objectStart(String raw, int k) {
  /* the window must START on the digits of the last 'N G obj' before
     the keyword, the _objRefOf regex reads them from there */
  final from = k > 2048 ? k - 2048 : 0;
  final seg = raw.substring(from, k);
  RegExpMatch? last;
  for (final m in RegExp(r'\d+\s+\d+\s+obj').allMatches(seg)) {
    last = m;
  }
  if (last != null) return from + last.start;
  final objK = raw.lastIndexOf('obj', k);
  if (objK >= 0 && k - objK < 4096) return objK;
  return from;
}

/// The ( objNum, genNum ) of the object that owns the stream at [k]:
/// the LAST 'N G obj' of the window before the keyword.
(int, int) _objRefOf(String raw, int k) {
  final window = raw.substring(_objectStart(raw, k), k);
  RegExpMatch? last;
  for (final m in RegExp(r'(\d+)\s+(\d+)\s+obj').allMatches(window)) {
    last = m;
  }
  if (last == null) return (0, 0);
  return (int.parse(last.group(1)!), int.parse(last.group(2)!));
}

/// Writes a decrypted copy of [bytes]: every stream content walks
/// through [decryptStreamAuto] and its direct /Length is rewritten
/// ( same width, the front padded with spaces, so the xref offsets of
/// the file stay ), the /Encrypt entry of the trailer is blanked
/// ( same width too ). A stream nothing decrypts, or whose /Length
/// rides an indirect reference, stays as it lies.
Uint8List decryptPdfBytes(EncryptInfo e, Uint8List fileKey, Uint8List bytes) {
  final raw = latin1.decode(bytes);
  final out = StringBuffer();
  var pos = 0;
  while (true) {
    final k = raw.indexOf('stream', pos);
    if (k < 0) {
      out.write(raw.substring(pos));
      break;
    }
    if (!_opensStream(raw, k)) {
      out.write(raw.substring(pos, k + 6));
      pos = k + 6;
      continue;
    }
    var a = k + 6;
    if (a < raw.length && raw.codeUnitAt(a) == 13) a++;
    if (a < raw.length && raw.codeUnitAt(a) == 10) a++;
    final windowStart = _objectStart(raw, k);
    final window = raw.substring(windowStart, k);
    final lenMatch = RegExp(r'/Length\s+(\d+)').firstMatch(window);
    int contentEnd;
    if (lenMatch != null && a + int.parse(lenMatch.group(1)!) <= raw.length) {
      contentEnd = a + int.parse(lenMatch.group(1)!);
    } else {
      final word = raw.indexOf('endstream', a);
      if (word < 0) {
        out.write(raw.substring(pos));
        pos = raw.length;
        break;
      }
      contentEnd = word;
    }
    /* the header runs up to the CONTENT start ( a ), the EOL after
       the stream keyword belongs to the header, dropping it would
       glue the keyword to the decrypted bytes */
    var header = raw.substring(pos, a);
    final (objNum, genNum) = _objRefOf(raw, k);
    final dec = decryptStreamAuto(e, fileKey, objNum, genNum,
        Uint8List.fromList(bytes.sublist(a, contentEnd)));
    /* only a direct /Length can be rewritten: an indirect one keeps
       the stream as it lies, the file stays coherent */
    if (dec != null && lenMatch != null) {
      final oldLen = lenMatch.group(1)!;
      final newLen = '${dec.content.length}';
      final pad = oldLen.length - newLen.length;
      final repl =
          pad > 0 ? '/Length ${' ' * pad}$newLen' : '/Length $newLen';
      header = header.replaceFirst(RegExp(r'/Length\s+\d+'), repl);
    }
    out.write(header);
    if (dec != null && lenMatch != null) {
      out.write(latin1.decode(dec.content));
    } else {
      out.write(raw.substring(a, contentEnd));
    }
    pos = contentEnd;
  }
  /* blank the /Encrypt entry of the trailer, same width */
  var text = out.toString();
  text = text.replaceAllMapped(
      RegExp(r'/Encrypt\s+\d+\s+\d+\s+R'), (m) => ' ' * m[0]!.length);
  text = text.replaceAllMapped(
      RegExp(r'/Encrypt\s*<<.*?>>'), (m) => ' ' * m[0]!.length);
  return Uint8List.fromList(latin1.encode(text));
}
