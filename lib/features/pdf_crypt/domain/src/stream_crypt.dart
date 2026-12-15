/* The stream decryption of the crypt panel ( lot 367 ): the
   per-object key of ISO 32000-2 7.6.2 ( algorithm 3.1 ) and the
   AES-CBC / RC4 decryption of one stream, plus the whole-file pass
   that writes a decrypted copy of a sandbox file. lot 381: the per
   object key of algorithm 3.1 is the one the standard writes, the FILE
   KEY untouched for AESV3 ( R5/R6 ) and for AES-GCM ( V6/R7, lot 382 )
   and MD5( fk || obj || gen || 'sAlT' ) for AESV2 ; the 'PXC v2 R5'
   stream that the lots 367-380 believed out of reach of the standard
   derivation was this very bug, there is no fallback left. All the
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
import '../../infrastructure/crypt_primitives_native.dart';
import '../pdf_crypt.dart';
import 'gcm.dart';

/// The largest 64-bit signed int: the clamp of the C++ `atol` on an
/// overflowing run of digits ( lot 377 ).
const int _int64Max = 0x7FFFFFFFFFFFFFFF;

/// Parses a run of decimal digits the way the C++ core's `atol` does
/// ( lot 377 ): a value too large for a 64-bit int clamps to [_int64Max]
/// instead of throwing a FormatException, a missing group reads as 0.
/// The walk then answers exactly like the native side on malformed
/// numbers ( a giant /Length, object number or startxref ).
int _digitsToInt(String? digits) {
  if (digits == null || digits.isEmpty) return 0;
  return int.tryParse(digits) ?? _int64Max;
}

/// The per-object key ( algorithm 3.1 ): an AESV3 ( R5/R6 ) or AES-GCM
/// ( V6/R7 ) file answers its FILE KEY untouched ( 32 bytes ), AESV2
/// ( R4 ) hashes MD5 of the file key, the object number ( 3 bytes LE ),
/// the generation number ( 2 bytes LE ) and the four byte salt 'sAlT',
/// the RC4 filters hash the same input without the salt, both keeping
/// min( n + 5, 16 ) bytes ( lot 381 ).
Uint8List objectKeyOf(
    EncryptInfo e, Uint8List fileKey, int objNum, int genNum) {
  final native = nativeObjectKey();
  if (native != null) {
    final k = native(e.scheme.index, e.lengthBytes, fileKey, objNum, genNum);
    if (k != null) return k;
  }
  return objectKeyOfDart(e, fileKey, objNum, genNum);
}

/// The pure Dart twin of [objectKeyOf].
Uint8List objectKeyOfDart(
    EncryptInfo e, Uint8List fileKey, int objNum, int genNum) {
  switch (e.scheme) {
    case CryptScheme.aes256R5:
    case CryptScheme.aes256R6:
    /* lot 382: the AES-GCM crypt filter ( V6/R7 ) derives no per-object
       key either, the FILE KEY decrypts the stream */
    case CryptScheme.aesGcm:
      /* lot 381: algorithm 3.1 lets an AESV3 file use the FILE KEY as
         the object key, no derivation ( the SHA-256 of the lots 367-380
         wrote a key no producer writes, every R5/R6 stream refused and
         the reader fell back on the raw key, which was this very key ) */
      return Uint8List.fromList(fileKey);
    case CryptScheme.aes128:
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
      final n = e.lengthBytes;
      final tail = Uint8List(5)
        ..[0] = objNum & 0xFF
        ..[1] = (objNum >> 8) & 0xFF
        ..[2] = (objNum >> 16) & 0xFF
        ..[3] = genNum & 0xFF
        ..[4] = (genNum >> 8) & 0xFF;
      /* lot 381: only the AESV2 crypt filter salts the hash with the
         four bytes 'sAlT' ( 73 41 6C 54 ), the RC4 filters never did */
      final salt = e.scheme == CryptScheme.aes128 ? 4 : 0;
      final input = Uint8List(fileKey.length + 5 + salt)
        ..setAll(0, fileKey)
        ..setAll(fileKey.length, tail);
      if (salt == 4) input.setAll(fileKey.length + 5, _kSalt);
      /* lot 376: clamp keep to 1..16 like pdfcObjectKey ( C++ ) */
      var keep = n + 5;
      if (keep > 16) keep = 16;
      if (keep < 1) keep = 1;
      return Uint8List.fromList(cryptPrimitives.md5(input).sublist(0, keep));
    default:
      return Uint8List.fromList(fileKey);
  }
}

/// The four bytes algorithm 3.1 appends to the hash of an AESV2 crypt
/// filter, 'sAlT' ( lot 381 ).
const List<int> _kSalt = [0x73, 0x41, 0x6C, 0x54];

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

/// Removes the PKCS#7 padding of [d], vetted by [_hasValidPadding].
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
    case CryptScheme.aesGcm:
      /* lot 382: IV 12 || ciphertext || tag 16, no padding, and the tag
         is the only proof the key is the right one ( a wrong file key
         answers null here instead of a silently wrong clear text ) */
      if (objKey.length != 32) return null;
      if (raw.length < 28) return null;
      return aesGcmDecrypt(objKey, raw.sublist(0, 12),
          raw.sublist(12, raw.length - 16), raw.sublist(raw.length - 16));
    case CryptScheme.aes256R5:
    case CryptScheme.aes256R6:
    case CryptScheme.aes128:
      /* lot 376: an object key of a malformed length refuses like aesExpand ( C++ ) instead of throwing in the Aes constructor */
      if (objKey.length != 16 && objKey.length != 24 && objKey.length != 32) {
        return null;
      }
      if (raw.length < 32 || (raw.length - 16) % 16 != 0) return null;
      final iv = raw.sublist(0, 16);
      final d = cryptPrimitives.aesCbcDecrypt(objKey, iv, raw.sublist(16));
      if (!_hasValidPadding(d)) return null;
      return _unpad(d);
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
      /* lot 375: an empty object key refuses ( the C++ twin answers 0 ).
         lot 390: so does a key of 1..4 bytes or of more than 16: the
         native core answers 1 on that call, this twin ran the KSA with
         whatever length it was handed, so the two sides disagreed on a
         file whose object key came out short ( lot 389 made pdfc_rc4
         refuse the same keys, this is the other half ) */
      if (objKey.length < 5 || objKey.length > 16) return null;
      return cryptPrimitives.rc4(objKey, raw);
    default:
      return null;
  }
}

/// The answer of [decryptStreamAuto]: the decrypted bytes and a flag
/// kept for the ABI of the C++ export and for the history ( lot 381:
/// the PXC 'raw file key' fallback is gone, the object key of an AESV3
/// file IS the file key, so [fallbackUsed] can no longer be true ).
class DecryptedStream {
  const DecryptedStream(this.content, {required this.fallbackUsed});
  final Uint8List content;
  final bool fallbackUsed;
}

/// Decrypts one stream of [objNum]/[genNum] with the object key of
/// algorithm 3.1. Null when the bytes do not fit that key.
DecryptedStream? decryptStreamAuto(
    EncryptInfo e, Uint8List fileKey, int objNum, int genNum, Uint8List raw) {
  final native = nativeDecryptStreamAuto();
  if (native != null) {
    /* lot 390: a binding that throws never takes the stream down with
       it: the twin below answers the same bytes, exactly like the
       whole-file pass already did ( decryptPdfBytes ) */
    try {
      final r = native(
          e.scheme.index, e.lengthBytes, fileKey, objNum, genNum, raw);
      if (r != null) {
        return DecryptedStream(r.content, fallbackUsed: r.fallbackUsed);
      }
    } catch (_) {
      /* a native failure never masks the bytes: the twin walks */
    }
  }
  return decryptStreamAutoDart(e, fileKey, objNum, genNum, raw);
}

/// The pure Dart twin of [decryptStreamAuto]: the object key of
/// algorithm 3.1, nothing else. lot 381: the raw file key fallback of
/// the lots 367-380 decrypted an AESV3 stream with its own object key
/// ( the two are one ), so it is gone and [DecryptedStream.fallbackUsed]
/// can no longer be true.
DecryptedStream? decryptStreamAutoDart(
    EncryptInfo e, Uint8List fileKey, int objNum, int genNum, Uint8List raw) {
  final std = decryptStreamWithKey(
      e, objectKeyOfDart(e, fileKey, objNum, genNum), raw);
  if (std == null) return null;
  return DecryptedStream(std, fallbackUsed: false);
}

/// True for a PDF whitespace byte.
bool _isPdfWs(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

/// True for a decimal digit ( '0'..'9' ), the only byte an object number
/// or a generation number is made of ( lot 390: the \d of a RegExp also
/// reads a Unicode digit of a Latin-1 string, the native core never
/// does ).
bool _isPdfDigit(int c) => c >= 48 && c <= 57;

/// True when the byte [c] may follow the 'obj' keyword: whitespace or
/// one of < [ / ( % >, the delimiters pdfcMatchObjHeader accepts.
bool _objEndsToken(int c) =>
    _isPdfWs(c) ||
    c == 60 ||
    c == 91 ||
    c == 47 ||
    c == 40 ||
    c == 37 ||
    c == 62;

/// True when the object number may start after the byte [c]: whitespace
/// or one of > ] ) } /. A letter or a digit on its left means the run
/// belongs to a longer token ( '/Producer (12 0 obj)' ), never to a
/// header.
bool _objStartsToken(int c) =>
    _isPdfWs(c) || c == 62 || c == 93 || c == 41 || c == 125 || c == 47;

/// True when the 'stream' keyword at [k] opens a real stream ( an EOL
/// follows it, a fake inside a plain string does not ).
bool _opensStream(String raw, int k) {
  if (k == 0) return true;
  final c = raw.codeUnitAt(k - 1);
  return _isPdfWs(c) || c == 62;
}

/// The header 'N G obj' whose keyword ends at [i] ( its 'o' ), read
/// backwards from there: null when no header token ends at [i]. lot
/// 390: the twin of pdfcMatchObjHeader. It replaces the
/// \d+\s+\d+\s+obj\b regex, which read a header glued to the letter
/// on its left, or written inside a string: a '/Producer (12 0 obj)'
/// made object 12 the owner of the stream, the object key came out of
/// the wrong object and an RC4 stream decoded to silent garbage ( no
/// padding test can catch it, RC4 carries no integrity check ).
({int num, int gen, int start})? _objHeaderAt(String raw, int i, int end) {
  if (i + 3 > end || !raw.startsWith('obj', i)) return null;
  var q = i;
  while (q > 0 && _isPdfWs(raw.codeUnitAt(q - 1))) {
    q--;
  }
  final genEnd = q;
  while (q > 0 && _isPdfDigit(raw.codeUnitAt(q - 1))) {
    q--;
  }
  if (q == genEnd) return null;
  final gen = _digitsToInt(raw.substring(q, genEnd));
  var w = q;
  while (w > 0 && _isPdfWs(raw.codeUnitAt(w - 1))) {
    w--;
  }
  final numEnd = w;
  while (w > 0 && _isPdfDigit(raw.codeUnitAt(w - 1))) {
    w--;
  }
  if (w == numEnd) return null;
  final num = _digitsToInt(raw.substring(w, numEnd));
  if (i + 3 < end && !_objEndsToken(raw.codeUnitAt(i + 3))) return null;
  if (w > 0 && !_objStartsToken(raw.codeUnitAt(w - 1))) return null;
  return (num: num, gen: gen, start: w);
}

/// The offset of the "N G obj" header owning the keyword at [k].
int _objectStart(String raw, int k) {
  /* the window must START on the digits of the last 'N G obj' before
     the keyword, the header scan reads them from there.
     lot 382: 8 KiB, like the C++ core: a long dictionary ( an
     annotation, a form XObject ) pushed its own header out of the
     window and the object read as 0 0.
     lot 390: the occurrences of the keyword, from the last one back,
     and the token rules of the core on each ( a plain regex over the
     whole window cost a scan of 8 KiB per stream ) */
  final from = k > 8192 ? k - 8192 : 0;
  var o = k >= 3 ? k - 3 : 0;
  while (true) {
    if (o < from) break;
    final i = raw.lastIndexOf('obj', o);
    if (i < 0) break;
    final h = _objHeaderAt(raw, i, k);
    if (h != null) return h.start;
    if (i == 0) break;
    o = i - 1;
  }
  final objK = k > 0 ? raw.lastIndexOf('obj', k - 1) : -1;
  /* lot 390: the same 8 KiB window as the search above ( the two cores
     used to disagree on this fallback, 4 KiB in the C++ core ) */
  if (objK >= 0 && k - objK < 8192) return objK;
  return from;
}

/// The ( objNum, genNum ) of the object that owns the stream at [k]:
/// the LAST 'N G obj' of the window before the keyword.
(int, int) _objRefOf(String raw, int k) {
  final start = _objectStart(raw, k);
  var o = k >= 3 ? k - 3 : 0;
  while (o >= 0) {
    final i = raw.lastIndexOf('obj', o);
    if (i < 0 || i < start) break;
    final h = _objHeaderAt(raw, i, k);
    if (h != null) return (h.num, h.gen);
    if (i == 0) break;
    o = i - 1;
  }
  return (0, 0);
}

/// The answer of [decryptPdfBytes]: the decrypted bytes and whether
/// every stream was cleared. When one stream resists, the ORIGINAL
/// bytes come back untouched with allStreamsClear false: /Encrypt
/// stays and the caller lets pdfium retry with the password.
class DecryptedPdf {
  const DecryptedPdf(this.bytes,
      {required this.allStreamsClear, this.engine = 'dart'});
  final Uint8List bytes;
  final bool allStreamsClear;

  /// lot 391: which pass wrote [bytes]. 'native' ( the C++ core answered a
  /// clear copy ), 'dart' ( the twin alone: the CI runner, the web target,
  /// or a core that threw ), 'native+dart' ( the core refused AND the twin
  /// refused too: the two agree, the file really resists ) and
  /// 'dart-after-native-veto' ( the core refused, the twin cleared: a
  /// NATIVE bug, which the old path could not see at all, the refusal left
  /// no trace and the reader simply retried with the password ).
  final String engine;

  @override
  String toString() => 'DecryptedPdf($engine, clear: $allStreamsClear, '
      '${bytes.length} bytes)';
}

/// True when skipping the PDF whitespace from [j] lands on the
/// endstream keyword.
bool _atEndstream(String raw, int j) {
  while (j < raw.length && _isPdfWs(raw.codeUnitAt(j))) {
    j++;
  }
  return raw.startsWith('endstream', j);
}

/// The shortest serialized stream of one scheme: an AES-CBC stream
/// needs its 16 byte IV and one full padding block ( 32 bytes ), an
/// AES-GCM stream its 12 byte IV and its 16 byte tag ( 28 bytes, the
/// tag authenticates even an empty content ), an RC4 stream nothing.
int _minStreamBytes(CryptScheme s) {
  switch (s) {
    case CryptScheme.aes128:
    case CryptScheme.aes256R5:
    case CryptScheme.aes256R6:
      return 32;
    case CryptScheme.aesGcm:
      return 28;
    default:
      return 1;
  }
}

/// Blanks the /Encrypt entries of one NON-STREAM segment ( same
/// width ): the trailer carries them, a decrypted stream content is
/// never touched even when it spells '/Encrypt 9 0 R'. lot 372: an
/// inline dictionary balances its angle brackets ( /CF << /StdCF
/// << ... >> ... >> ), the first '>>' would truncate the blanking
/// and leave a fragment of the dictionary alive in the trailer.
String _blankEncryptSeg(String s) {
  final t = s.replaceAllMapped(RegExp(r'/Encrypt\s+\d+\s+\d+\s+R'),
      (m) => ' ' * m[0]!.length);
  final out = StringBuffer();
  var pos = 0;
  while (true) {
    final k = t.indexOf('/Encrypt', pos);
    if (k < 0) {
      out.write(t.substring(pos));
      break;
    }
    var r = k + 8;
    while (r < t.length && _isPdfWs(t.codeUnitAt(r))) {
      r++;
    }
    if (r + 1 < t.length &&
        t.codeUnitAt(r) == 60 &&
        t.codeUnitAt(r + 1) == 60) {
      var depth = 0;
      var j = r;
      var closed = false;
      while (j + 1 < t.length) {
        final c0 = t.codeUnitAt(j);
        final c1 = t.codeUnitAt(j + 1);
        if (c0 == 60 && c1 == 60) {
          depth++;
          j += 2;
        } else if (c0 == 62 && c1 == 62) {
          depth--;
          j += 2;
          if (depth == 0) {
            closed = true;
            break;
          }
        } else {
          j++;
        }
      }
      if (closed) {
        out.write(t.substring(pos, k));
        out.write(' ' * (j - k));
        pos = j;
        continue;
      }
    }
    out.write(t.substring(pos, k + 8));
    pos = k + 8;
  }
  return out.toString();
}

/// The balanced `<< ... >>` dictionary starting at or after [from]
/// ( angle brackets nest, a regex would stop at the first `>>` ).
String? _dictAt(String s, int from) {
  if (from < 0) return null;
  var q = from;
  while (q < s.length && _isPdfWs(s.codeUnitAt(q))) {
    q++;
  }
  if (q + 1 >= s.length || s.codeUnitAt(q) != 60 || s.codeUnitAt(q + 1) != 60) {
    return null;
  }
  var depth = 0;
  for (var i = q; i + 1 < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c == 60 && s.codeUnitAt(i + 1) == 60) {
      depth++;
      i++;
    } else if (c == 62 && s.codeUnitAt(i + 1) == 62) {
      depth--;
      i++;
      if (depth == 0) return s.substring(q, i + 1);
    }
  }
  return null;
}

/// The balanced dictionary that follows the PDF name [key] in [s]
/// ( the key must end at a name boundary: /CF must not match /CFM,
/// /Encrypt must not match /EncryptMetadata ).
String? _dictAfterKey(String s, String key) {
  final m = RegExp(RegExp.escape(key) + r'\b').firstMatch(s);
  if (m == null) return null;
  return _dictAt(s, m.end);
}

/// lot 372: the [from, to[ regions of the stream CONTENTS of [raw]
/// ( the same detection the walk runs ). The structural scans must
/// skip them: a binary stream can spell '/ObjStm' or '/Encrypt' by
/// chance.
List<(int, int)> _streamRegions(String raw) {
  final regs = <(int, int)>[];
  var pos = 0;
  while (true) {
    final k = raw.indexOf('stream', pos);
    if (k < 0) break;
    if (!_opensStream(raw, k)) {
      pos = k + 6;
      continue;
    }
    var a = k + 6;
    var hadEol = false;
    if (a < raw.length && raw.codeUnitAt(a) == 13) {
      a++;
      hadEol = true;
    }
    if (a < raw.length && raw.codeUnitAt(a) == 10) {
      a++;
      hadEol = true;
    }
    if (!hadEol) {
      pos = k + 6;
      continue;
    }
    final window = raw.substring(_objectStart(raw, k), k);
    RegExpMatch? lenMatch;
    for (final m in RegExp(r'/Length\s+(\d+)\b(?!\s+\d+\s+R)')
        .allMatches(window)) {
      lenMatch = m;
    }
    /* lot 407: an indirect /Length is resolved here too ( the value of
       the object it names ), a binary stream must not make the region
       scan read its own 'endstream' bytes */
    var lenValue = lenMatch != null ? _digitsToInt(lenMatch.group(1)) : -1;
    if (lenMatch == null) {
      RegExpMatch? ref;
      for (final m
          in RegExp(r'/Length\s+(\d+)\s+(\d+)\s+R').allMatches(window)) {
        ref = m;
      }
      if (ref != null) {
        final v = _indirectLengthValue(
            raw, _digitsToInt(ref.group(1)!), _digitsToInt(ref.group(2)!));
        if (v != null && v <= raw.length - a) lenValue = v;
      }
    }
    int contentEnd;
    if (lenValue >= 0) {
      final cand = a + lenValue;
      /* cand >= a rejects the 64-bit wrap of a giant /Length */
      if (cand >= a && cand <= raw.length && _atEndstream(raw, cand)) {
        contentEnd = cand;
      } else {
        final w = raw.indexOf('endstream', a);
        if (w < 0) {
          /* lot 389: without its endstream the stream runs to the end of
             the file; registering it keeps the structural scans out of
             the binary that follows instead of leaving them free */
          regs.add((a, raw.length));
          break;
        }
        contentEnd = w;
      }
    } else {
      final w = raw.indexOf('endstream', a);
      if (w < 0) {
        regs.add((a, raw.length));
        break;
      }
      contentEnd = w;
    }
    regs.add((a, contentEnd));
    pos = contentEnd;
  }
  return regs;
}

/// lot 404: is [i] inside one of the stream content regions? The regions
/// come out of [_streamRegions] sorted and disjoint, so a bisection
/// answers where `regs.any(...)` compared every region of the file, once
/// per occurrence of a structural token and once per object header of the
/// fresh table ( billions of comparisons on a 100 000 object file ).
bool _inRegions(int i, List<(int, int)> regs) {
  var lo = 0;
  var hi = regs.length;
  while (lo < hi) {
    final mid = lo + ((hi - lo) >> 1);
    if (regs[mid].$2 <= i) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo < regs.length && i >= regs[lo].$1;
}

/// The next [needle] at or after [from] that lies OUTSIDE the stream
/// regions ( lot 372, bisection since the lot 404 ).
int _findOutside(String raw, String needle, int from, List<(int, int)> regs) {
  var p = from;
  while (true) {
    final k = raw.indexOf(needle, p);
    if (k < 0) return k;
    if (_inRegions(k, regs)) {
      p = k + needle.length;
      continue;
    }
    return k;
  }
}

/// lot 372: the end of the literal string opening at [q] ( a '(' ):
/// a backslash escapes the next char, parentheses nest.
int _litStringEnd(String s, int q) {
  var depth = 1;
  var i = q + 1;
  while (i < s.length) {
    final c = s.codeUnitAt(i);
    if (c == 92) {
      i += 2;
      continue;
    }
    if (c == 40) {
      depth++;
    } else if (c == 41) {
      depth--;
      if (depth == 0) return i;
    }
    i++;
  }
  return -1;
}

/// True when the /Encrypt dictionary routes the streams through a
/// crypt filter whose /CFM is /None or /Identity ( or a /StmF
/// /Identity ): the streams are then PLAIN in an encrypted file
/// ( lot 368 pitfall: decrypting them would corrupt them ). lot 372:
/// the scan skips the stream contents, a binary stream must not be
/// read as a dictionary.
bool _streamsPlain(String raw, [List<(int, int)>? regions]) {
  final regs = regions ?? _streamRegions(raw);
  String? encDict;
  int? refObj;
  var p = 0;
  while (true) {
    final k = _findOutside(raw, '/Encrypt', p, regs);
    if (k < 0) break;
    final m = RegExp(r'/Encrypt\s+(\d+)\s+\d+\s+R').matchAsPrefix(raw, k);
    if (m != null) refObj = _digitsToInt(m.group(1));
    p = k + 8;
  }
  if (refObj != null) {
    final head = '$refObj 0 obj';
    var hp = _findOutside(raw, head, 0, regs);
    int? lastH;
    while (hp >= 0) {
      lastH = hp;
      hp = _findOutside(raw, head, hp + head.length, regs);
    }
    if (lastH != null) encDict = _dictAt(raw, lastH + head.length);
  } else {
    /* lot 380: the LAST inline dictionary wins, like the C++ core ( an
       incrementally saved file carries a superseded /Encrypt first, and
       reading it judged the plain streams of the new revision
       encrypted ) */
    var k = 0;
    var lastP = -1;
    while (true) {
      final p = _findOutside(raw, '/Encrypt', k, regs);
      if (p < 0) break;
      var q = p + 8;
      while (q < raw.length && _isPdfWs(raw.codeUnitAt(q))) {
        q++;
      }
      if (q < raw.length && raw.codeUnitAt(q) == 0x3C) lastP = p;
      k = p + 8;
    }
    if (lastP >= 0) encDict = _dictAt(raw, lastP + 8);
  }
  if (encDict == null) return false;
  final stmF =
      RegExp(r'/StmF\s*/(\w+)').firstMatch(encDict)?.group(1) ?? 'StdCF';
  if (stmF == 'Identity' || stmF == 'None') return true;
  final cf = _dictAfterKey(encDict, '/CF');
  if (cf == null) return false;
  final entry = _dictAfterKey(cf, '/$stmF');
  if (entry == null) return false;
  final cfm = RegExp(r'/CFM\s*/(\w+)').firstMatch(entry)?.group(1);
  return cfm == 'None' || cfm == 'Identity';
}

/// Writes a decrypted copy of [bytes]. On the desktop the C++ core
/// answers ( pdfc_decrypt_pdf, the mandate of Olivier: all the
/// cryptography in C++ ); the Dart twin [decryptPdfBytesDart] walks on
/// the CI runner and the web target where no native symbol resolves.
DecryptedPdf decryptPdfBytes(
    EncryptInfo e, Uint8List fileKey, Uint8List bytes) {
  final native = nativeDecryptPdf();
  if (native == null) return decryptPdfBytesDart(e, fileKey, bytes);
  return decryptPdfBytesWith(
      (EncryptInfo en, Uint8List fk, Uint8List b) => native(
          en.scheme.index, en.lengthBytes, en.encryptMetadata, fk, b),
      e,
      fileKey,
      bytes);
}

/// lot 406: is the C++ core of the runner resolved in THIS process? The
/// whole crypt panel answers `native ?? Dart`, so a symbol that never
/// resolved ( the core not linked, an export renamed ) costs the pass its
/// whole speed budget and nothing says so: the app looks slow, not broken.
/// The render worker logs this once at start, next to `pdfium ready`.
bool nativeCryptResolved() => nativeDecryptPdf() != null;

/// lot 405: the whole-file pass FILE TO FILE, when the native export of the
/// core resolves ( the desktop runner ). The caller hands the path of the
/// ciphertext and the path of the copy it wants: nothing crosses the
/// boundary but the key and the two paths, so a 500 MB scan never sits in
/// the Dart heap and the peak of the pass is two buffers in the core ( the
/// file, the copy ) where [decryptPdfBytes] held four.
/// Null when the symbol is absent ( the CI runner, the web target, a runner
/// built by the lots before ): the caller keeps the bytes pass.
({bool wrote, bool allClear})? Function(
        EncryptInfo e, Uint8List fileKey, String inPath, String outPath)?
    nativePdfFilePass() {
  final f = nativeDecryptPdfFile();
  if (f == null) return null;
  return (EncryptInfo e, Uint8List fileKey, String inPath, String outPath) =>
      f(e.scheme.index, e.lengthBytes, e.encryptMetadata, fileKey, inPath,
          outPath);
}

/// One whole-file pass of the native core, seen from this file: the record
/// the C++ export answers, or null when it refused to walk.
typedef NativePdfPass = ({Uint8List bytes, bool allClear})? Function(
    EncryptInfo e, Uint8List fileKey, Uint8List bytes);

/// The largest document the pass walks TWICE ( the native attempt, then the
/// Dart twin that checks the verdict ): past this ceiling the refusal is
/// taken as it comes, two passes at once would cost more memory than the
/// pass saves.
const int _kCrossCheckMax = 64 * 1024 * 1024;

/// lot 404: confront the two passes when the native core answers a CLEAR
/// copy, not only when it refuses. The lot 391 compared the REFUSALS
/// alone, so a core that cleared a file the twin would have walked
/// differently ( a row of the fresh table pointing elsewhere, a stream the
/// core skipped as metadata ) went out unseen: the copy opens on the
/// desktop and the twin's test suite never sees it. A debug build turns
/// this on ( `cryptDebugCompare = kDebugMode` in the render worker ), a
/// release build pays nothing: a second pass and a comparison under
/// [_kCrossCheckMax].
bool cryptDebugCompare = false;

/// Where the divergences of [cryptDebugCompare] go ( the log of the render
/// worker, a test list ). Null when nobody listens: the comparison is then
/// skipped entirely, an unflagged debug build pays no second pass.
void Function(String message)? cryptDebugLog;

/// The whole-file pass with its native attempt injected: [decryptPdfBytes]
/// hands the C++ export, the tests hand a fake core. lot 391: a native
/// refusal is now CHECKED against the Dart twin, the reference of the
/// desktop ( the twin ran alone before the lot 367 and the CI runs it on
/// every test ). A core that refuses a file the twin clears is a native
/// bug, and the answer that clears wins: the reader gets its document and
/// the log of the worker names the divergence.
DecryptedPdf decryptPdfBytesWith(
    NativePdfPass? pass, EncryptInfo e, Uint8List fileKey, Uint8List bytes) {
  if (pass != null) {
    ({Uint8List bytes, bool allClear})? r;
    try {
      r = pass(e, fileKey, bytes);
    } catch (_) {
      /* a native failure never masks the file: the Dart twin walks */
      r = null;
    }
    if (r != null) {
      if (r.allClear) {
        /* lot 404: the debug confrontation of the two CLEAR copies */
        if (cryptDebugCompare && bytes.length <= _kCrossCheckMax) {
          _confrontPasses(e, fileKey, bytes, r.bytes);
        }
        return DecryptedPdf(r.bytes, allStreamsClear: true, engine: 'native');
      }
      if (bytes.length <= _kCrossCheckMax) {
        final d = decryptPdfBytesDart(e, fileKey, bytes);
        if (d.allStreamsClear) {
          return DecryptedPdf(d.bytes,
              allStreamsClear: true, engine: 'dart-after-native-veto');
        }
        /* the two passes agree on the refusal: the caller's own bytes go
           back, the copy the core made leaves at once */
        return DecryptedPdf(bytes,
            allStreamsClear: false, engine: 'native+dart');
      }
      return DecryptedPdf(bytes, allStreamsClear: false, engine: 'native');
    }
  }
  return decryptPdfBytesDart(e, fileKey, bytes);
}

/// lot 404: the debug confrontation itself. The twin walks the file a
/// second time and its bytes meet the copy of the core: the FIRST offset
/// that differs is logged, because a digest would only say that the two
/// diverge while the offset says where, and that is the half of the answer
/// an audit needs. A twin that refuses a file the core cleared is logged
/// too ( the same all-or-nothing rule, read the other way ).
void _confrontPasses(
    EncryptInfo e, Uint8List fileKey, Uint8List bytes, Uint8List native) {
  final log = cryptDebugLog;
  if (log == null) return;
  final twin = decryptPdfBytesDart(e, fileKey, bytes);
  if (!twin.allStreamsClear) {
    log('crypt: the core cleared ${bytes.length} bytes, the twin refused them');
    return;
  }
  final d = twin.bytes;
  final n = d.length < native.length ? d.length : native.length;
  var i = 0;
  while (i < n && d[i] == native[i]) {
    i++;
  }
  if (i == n && d.length == native.length) return;
  log('crypt: the two passes diverge at $i '
      '(twin ${d.length} bytes, core ${native.length} bytes)');
}

/// lot 404: does the object header [window] name the pair /Type
/// /Metadata? A bare `contains('/Metadata')` also matched the text of a
/// plain string, and the walk then skipped a stream that WAS encrypted.
/// The same rule as the C++ pdfcHeaderIsMetadata: the name must end on a
/// delimiter or the end of the window.
bool _headerIsMetadata(String window) => _kTypeMetadata.hasMatch(window);

/// The name pair of the rule above, built once ( the walk asks it for
/// every stream of the file ).
final RegExp _kTypeMetadata = RegExp(r'/Type\s*/Metadata\b');

/// lot 407: the integer of the object a '/Length 12 0 R' names. The
/// header rule is [_objHeaderAt]'s, not a regex of its own: the two cores
/// pick the same 'N G obj' ( lot 404 ), the value read is the same. The
/// LAST header wins, like the fresh table ( an incremental update may
/// override the length ).
int? _indirectLengthValue(String raw, int wantNum, int wantGen) {
  var p = 0;
  int? value;
  while (true) {
    final i = raw.indexOf('obj', p);
    if (i < 0) break;
    p = i + 3;
    final h = _objHeaderAt(raw, i, raw.length);
    if (h == null || h.num != wantNum || h.gen != wantGen) continue;
    final m = RegExp(r'\s*(\d+)').matchAsPrefix(raw, i + 3);
    if (m == null) continue;
    value = _digitsToInt(m.group(1)!);
  }
  return value;
}

/// The Dart twin of the whole-file pass ( the fallback of the CI
/// runner and the web target, and the reference the native core is
/// compared against on the desktop ). The rules of the walk: a
/// 'stream' not followed by an EOL is a fake inside a plain string,
/// the scan resumes just after it and nothing is written from it; a
/// real keyword whose /Length does not land on endstream falls back
/// on the endstream search; an indirect /Length ( N G R, excluded by
/// the lookahead ) keeps the stream as it lies and vetoes the whole
/// pass. An empty stream ( or one too short for AES ) is plain: it is
/// copied verbatim and never vetoes. All or nothing: if any stream
/// stays encrypted the original bytes come back and /Encrypt is left
/// alone. The /Encrypt entries are blanked ( same width ) only OUTSIDE
/// the streams. An AES stream shrinks ( IV 16 bytes + padding ), so
/// the objects after it move: when anything shrank, a fresh xref
/// table + trailer are appended ( an incremental update ) with the
/// recalculated offsets, the copy stays a valid PDF instead of relying
/// on the xref rebuild of the reader. lot 380: the rewritten /Length
/// keeps the exact width of the old token ( the digits pad with spaces
/// after the separator ), the offsets are 64-bit and an offset the ten
/// digits cannot hold vetoes the pass instead of writing a 21 byte row,
/// and the generation of the entry is clamped to 0..65535. EncryptMetadata false: the
/// /Type /Metadata stream is already clear, it is copied verbatim and
/// never decrypted.
DecryptedPdf decryptPdfBytesDart(
    EncryptInfo e, Uint8List fileKey, Uint8List bytes) {
  final raw = latin1.decode(bytes);
  /* lot 372: the stream regions first, every structural scan skips
     them ( a binary stream can spell '/ObjStm' by chance ) */
  final regions = _streamRegions(raw);
  /* lot 368: an object stream ( /Type /ObjStm ) carries its objects
     with internal offsets that refer to the CIPHERTEXT layout; a
     whole-file copy would be inconsistent, the reader decrypts such
     files itself with the password */
  if (_findOutside(raw, '/ObjStm', 0, regions) >= 0) {
    return DecryptedPdf(bytes, allStreamsClear: false);
  }
  final streamsArePlain = _streamsPlain(raw, regions);
  /* lot 391: the copy is built as BYTES, one buffer for the whole pass.
     The old walk wrote segments into a StringBuffer, stringified it and
     encoded the whole document again, and every segment went through a
     substring plus a blanking copy: five copies of a document at the peak
     ( the input, the String, the buffer, the string of the buffer, the
     encoded bytes ). Now: the untouched segments are the INPUT bytes
     themselves, the decrypted streams are the vectors the twin already
     returned, and takeBytes() hands the one buffer over. */
  final out = BytesBuilder(copy: false);
  /* the next '/Encrypt' of the file, advanced as the segments go by: one
     indexOf PER SEGMENT would walk the rest of the document every time ( a
     five thousand stream file rescanned itself five thousand times ) */
  var encNext = raw.indexOf('/Encrypt');
  /* Writes the NON-STREAM segment [from,to[ of [raw]: verbatim when it
     holds no /Encrypt at all ( the common case ), blanked copy otherwise */
  void writeSeg(int from, int to) {
    if (from >= to) return;
    while (encNext >= 0 && encNext < from) {
      encNext = raw.indexOf('/Encrypt', encNext + 8);
    }
    if (encNext < 0 || encNext >= to) {
      out.add(Uint8List.sublistView(bytes, from, to));
      return;
    }
    out.add(latin1.encode(_blankEncryptSeg(raw.substring(from, to))));
  }
  /* ( content start, content end, delta ) of each replaced stream */
  final replacements = <(int, int, int)>[];
  var allClear = true;
  var pos = 0;
  while (true) {
    final k = raw.indexOf('stream', pos);
    if (k < 0) {
      writeSeg(pos, raw.length);
      break;
    }
    if (!_opensStream(raw, k)) {
      writeSeg(pos, k + 6);
      pos = k + 6;
      continue;
    }
    var a = k + 6;
    var hadEol = false;
    if (a < raw.length && raw.codeUnitAt(a) == 13) {
      a++;
      hadEol = true;
    }
    if (a < raw.length && raw.codeUnitAt(a) == 10) {
      a++;
      hadEol = true;
    }
    final windowStart = _objectStart(raw, k);
    final window = raw.substring(windowStart, k);
    /* the last direct /Length of the window is the one of this
       object; an indirect /Length ( N G R ) is excluded */
    RegExpMatch? lenMatch;
    for (final m in RegExp(
            r'/Length\s+(\d+)\b(?!\s+\d+\s+R)')
        .allMatches(window)) {
      lenMatch = m;
    }
    /* lot 407: an INDIRECT /Length ( '/Length 12 0 R' ) is legal, and the
       walk vetoed the WHOLE file on it. The value is resolved here ( the
       integer object it names ) and the reference token becomes a direct
       number of the SAME width after the decryption, so no offset moves. */
    RegExpMatch? lenRef;
    var indirectLen = false;
    var indirectValue = 0;
    if (lenMatch == null) {
      for (final m
          in RegExp(r'/Length\s+(\d+)\s+(\d+)\s+R').allMatches(window)) {
        lenRef = m;
      }
      if (lenRef != null && a <= raw.length) {
        final v = _indirectLengthValue(
            raw, _digitsToInt(lenRef.group(1)!), _digitsToInt(lenRef.group(2)!));
        if (v != null && v <= raw.length - a) {
          indirectLen = true;
          indirectValue = v;
        }
      }
    }
    /* lot 404: /Metadata is a NAME PAIR (/Type /Metadata), never a
       word: '/Producer (/Metadata de test)' used to make this walk copy
       an ENCRYPTED stream verbatim and answer a clear pass, the reader
       opened the copy and drew garbage */
    final isMetadata = !e.encryptMetadata && _headerIsMetadata(window);
    int contentEnd;
    var lenUsable = false;
    if ((lenMatch != null || indirectLen) && hadEol) {
      lenUsable = true;
      final cand =
          a + (lenMatch != null ? _digitsToInt(lenMatch.group(1)) : indirectValue);
      /* cand >= a rejects the 64-bit wrap of a giant /Length */
      if (cand >= a && cand <= raw.length && _atEndstream(raw, cand)) {
        contentEnd = cand;
      } else {
        /* a real keyword whose /Length lies: fall back on endstream */
        final word = raw.indexOf('endstream', a);
        if (word < 0) {
          /* lot 389: the rest of the file still holds this stream's
             CIPHERTEXT; copying it and answering a clear pass handed
             the reader a file full of garbage */
          allClear = false;
          writeSeg(pos, raw.length);
          pos = raw.length;
          break;
        }
        contentEnd = word;
      }
    } else if (lenMatch == null && hadEol) {
      /* a real stream whose /Length is indirect: kept as it lies */
      final word = raw.indexOf('endstream', a);
      if (word < 0) {
        /* lot 389: the same ciphertext left behind as above */
        allClear = false;
        writeSeg(pos, raw.length);
        pos = raw.length;
        break;
      }
      contentEnd = word;
      allClear = false;
    } else {
      /* a fake 'stream' inside a plain string: not a keyword */
      writeSeg(pos, k + 6);
      pos = k + 6;
      continue;
    }
    if (isMetadata) {
      writeSeg(pos, contentEnd);
      pos = contentEnd;
      continue;
    }
    var contentLen = contentEnd - a;
    /* lot 368: a /CFM /None ( or /StmF /Identity ) routes the
       streams through a PLAIN crypt filter: like an empty stream,
       copied verbatim, never a veto */
    if (streamsArePlain ||
        contentLen == 0 ||
        contentLen < _minStreamBytes(e.scheme)) {
      writeSeg(pos, contentEnd);
      pos = contentEnd;
      continue;
    }
    var header = raw.substring(pos, a);
    final (objNum, genNum) = _objRefOf(raw, k);
    var dec = decryptStreamAuto(e, fileKey, objNum, genNum,
        Uint8List.fromList(bytes.sublist(a, contentEnd)));
    var end = contentEnd;
    /* lot 368: some producers count the EOL before endstream in the
       /Length: when the decryption refuses, retry without the one or
       two trailing EOL bytes */
    if (dec == null && lenUsable) {
      for (final trim in [1, 2]) {
        final ce = contentEnd - trim;
        if (ce <= a) break;
        final cu = raw.codeUnitAt(ce);
        if (cu != 10 && cu != 13) break;
        final d2 = decryptStreamAuto(e, fileKey, objNum, genNum,
            Uint8List.fromList(bytes.sublist(a, ce)));
        if (d2 != null) {
          dec = d2;
          end = ce;
          break;
        }
      }
    }
    contentLen = end - a;
    if (dec != null && lenUsable) {
      final newLen = dec.content.length.toString();
      var headerDelta = 0;
      if (lenMatch == null && lenRef != null && indirectLen) {
        /* lot 407: the reference becomes a DIRECT number padded with
           spaces to the exact width of the token ( '12 0 R' -> '64    ' ),
           so the header keeps its size and the offsets after it stay what
           the content moved. A value with more digits than the token had
           room for cannot be written without moving everything: the pass
           vetoes itself, all or nothing. */
        final t = lenRef.group(0)!;
        var i = 7;
        while (i < t.length && _isPdfWs(t.codeUnitAt(i))) {
          i++;
        }
        final tokenLen = t.length - i;
        final at = windowStart + lenRef.start + i - pos;
        if (at >= 0 && at + tokenLen <= header.length) {
          if (newLen.length <= tokenLen) {
            header = header.replaceRange(
                at, at + tokenLen, newLen.padRight(tokenLen, ' '));
          } else {
            allClear = false;
          }
        }
      }
      if (lenMatch != null) {
        final oldLen = lenMatch.group(1)!;
        /* lot 372: rewrite the LAST direct /Length of the header ( the
           one the value was computed from ), at its own position,
           not the first match of the segment.
           lot 380: the separator of the token is kept as it lies and the
           digits keep their exact width ( '/Length  976' for
           '/Length 1008' ), so the token never changes length. The lot
           372 line interpolated nothing ( '${' ' * pad}' written between
           two literals ) and wrote the literal '/Length @@{ 976', nine
           bytes too long on a /Length of 1000..1016, with a fresh xref
           pointing nine bytes past every object after it. */
        final absLen = windowStart + lenMatch.start;
        final inHeader = absLen - pos;
        final m2 = RegExp(r'/Length\s+\d+').matchAsPrefix(header, inHeader);
        if (m2 != null) {
          final tok = header.substring(inHeader, m2.end);
          final head = tok.substring(0, tok.length - oldLen.length);
          final digits = newLen.length < oldLen.length
              ? newLen.padLeft(oldLen.length, ' ')
              : newLen;
          final repl = '$head$digits';
          headerDelta = repl.length - tok.length;
          header = header.replaceRange(inHeader, m2.end, repl);
        }
      }
      replacements.add(
          (a, end, headerDelta + dec.content.length - contentLen));
      out.add(latin1.encode(_blankEncryptSeg(header)));
      out.add(dec.content);
    } else {
      if (lenUsable) allClear = false;
      writeSeg(pos, contentEnd);
    }
    pos = end;
  }
  if (!allClear) {
    return DecryptedPdf(bytes, allStreamsClear: false);
  }
  /* lot 389: the criterion is 'an object moved', not 'the deltas do not
     cancel'. The sum is the wrong question: a copy whose tokens grew
     while its contents shrank by the same amount adds to 0, every offset
     past the first replacement then points elsewhere, and the copy goes
     out without a table. */
  final moved = replacements.any((r) => r.$3 != 0);
  if (moved) {
    /* lot 372: false = absurd /Size ( or an offset the ten digits cannot
       hold ), the pass vetoes itself and nothing was written */
    if (!_appendFreshXref(raw, out, replacements, regions)) {
      return DecryptedPdf(bytes, allStreamsClear: false);
    }
  }
  return DecryptedPdf(out.takeBytes(), allStreamsClear: true);
}

/// Appends an incremental update: a new classic xref table covering
/// 0..Size-1 with the recalculated object offsets ( and the real
/// generation of each object ), a trailer without /Encrypt but WITH
/// the /Info of the last revision, a new startxref and %%EOF.
/// lot 372: every structural scan skips the stream contents [regions];
/// returns false when the /Size is absurd ( 20 bytes per entry past
/// 2M entries ) or an offset the ten digits cannot hold: the caller vetoes
/// the pass and the reader retries with the password. Returns true and
/// appends NOTHING when the /Root or /Size of the last revision cannot be
/// found ( the reader then rebuilds the xref itself ).
/// lot 391: the table is appended to the builder of the walk, the document
/// is never stringified a second time, and nothing is appended before the
/// last veto point.
bool _appendFreshXref(String raw, BytesBuilder out,
    List<(int, int, int)> replacements, List<(int, int)> regions) {
  /* lot 372: the last match OUTSIDE the stream regions */
  String? lastGroupOutside(String start, RegExp re) {
    Match? last;
    var p = 0;
    while (true) {
      final k = _findOutside(raw, start, p, regions);
      if (k < 0) break;
      final m = re.matchAsPrefix(raw, k);
      if (m != null) {
        last = m;
        p = m.end;
      } else {
        p = k + start.length;
      }
    }
    return last?.group(1);
  }
  final root = lastGroupOutside('/Root', RegExp(r'/Root\s+(\d+\s+\d+\s+R)'));
  final sizeS = lastGroupOutside('/Size', RegExp(r'/Size\s+(\d+)'));
  final info = lastGroupOutside('/Info', RegExp(r'/Info\s+(\d+\s+\d+\s+R)'));
  if (root == null || sizeS == null) return true;
  final size = int.tryParse(sizeS) ?? -1;
  /* lot 372: an absurd /Size would write 20 bytes per entry. lot 375: a /Size of 0 ( or an overflowed parse ) would append a degenerate xref, veto it too */
  if (size < 1 || size > 2000000) return false;
  /* lot 368: the /ID rides as hex strings [<..> <..>] or as literal
     strings (..)(..); lot 372: a literal string parses its escapes
     and nesting, a bare [^)]* truncated an escaped '\)' */
  String? id;
  {
    var p = 0;
    while (true) {
      final k = _findOutside(raw, '/ID', p, regions);
      if (k < 0) break;
      var q = k + 3;
      while (q < raw.length && _isPdfWs(raw.codeUnitAt(q))) {
        q++;
      }
      if (q < raw.length && (raw.codeUnitAt(q) == 91 || raw.codeUnitAt(q) == 40)) {
        final open = raw.codeUnitAt(q);
        final c1 = open == 91
            ? raw.indexOf(']', q + 1)
            : _litStringEnd(raw, q);
        if (c1 >= 0) {
          var r = c1 + 1;
          while (r < raw.length && _isPdfWs(raw.codeUnitAt(r))) {
            r++;
          }
          if (r < raw.length && raw.codeUnitAt(r) == open) {
            final c2 = open == 91
                ? raw.indexOf(']', r + 1)
                : _litStringEnd(raw, r);
            if (c2 >= 0) id = raw.substring(q, c2 + 1);
          }
        }
      }
      p = k + 3;
    }
  }
  final prev = lastGroupOutside('startxref', RegExp(r'startxref\s+(\d+)'));
  final xrefStmS =
      lastGroupOutside('/XRefStm', RegExp(r'/XRefStm\s+(\d+)'));
  /* the old offsets of the objects: the LAST 'N G obj' of the file
     wins ( an incrementally saved file carries superseded headers ),
     and a match inside a stream content is skipped */
  final objOld = <int, (int, int)>{};
  /* lot 404: the table is filled by the SAME reader as the walk
     ( _objHeaderAt, the twin of the C++ pdfcMatchObjHeader ) instead of
     the \d+\s+\d+\s+obj(?!\w) regex of the lot 390. The regex accepted
     a header the RIGHT boundary of the core rejects: a '/Producer (see)
     12 0 obj#' later in the file won the row of object 12, and the fresh
     table pointed object 12 at the middle of a dictionary, while the C++
     core kept the real header. Two copies of one document, two tables.
     lot 372: the generation rides too ( 00000 was wrong for a gen > 0
     object ); the last header of a number wins. */
  var oi = raw.indexOf('obj');
  while (oi >= 0) {
    final h = _objHeaderAt(raw, oi, raw.length);
    if (h != null && !_inRegions(h.start, regions)) {
      objOld[h.num] = (h.start, h.gen); /* the last one wins */
    }
    oi = raw.indexOf('obj', oi + 3);
  }
  /* lot 390: a row of the fresh table covers every object the scan did
     NOT find with a FREE entry, and the new section wins over /Prev:
     the objects the scan missed are deleted from the copy. The veto of
     the first draft compared the /Size declared and the objects found,
     and it refused every file whose /Size overstates the objects, which
     is the common case ( the fixtures of this suite declare twelve
     objects for two ). A ratio cannot tell a missed object from a
     number that is legitimately free, so the pass only refuses when the
     scan found nothing at all; the limit stays: a file whose headers all
     escape the token rules answers a copy with free rows. */
  var found = 0;
  for (final num in objOld.keys) {
    if (num >= 1 && num < size) found++;
  }
  if (found == 0) return false;
  /* lot 391: the cumulative deltas, computed ONCE. The old probe walked
     every replacement for every object of the table ( a 100 000 object file
     with 50 000 streams spent five billion steps in it ). The walk appends
     its replacements in increasing start, so a binary search answers the
     sum of the deltas of the streams that begin before [x]. */
  final repStarts = <int>[];
  final repCum = <int>[0];
  for (final r in replacements) {
    repStarts.add(r.$1);
    repCum.add(repCum.last + r.$3);
  }
  int deltaBefore(int x) {
    var lo = 0;
    var hi = repStarts.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (repStarts[mid] < x) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return repCum[lo];
  }
  /* when the previous revision is an xref STREAM ( not a classic
     table ), the new trailer carries /XRefStm so the hybrid readers
     keep the compressed objects; an original /XRefStm of a hybrid
     trailer is copied too */
  var xrefStmPart = '';
  if (prev != null) {
    var p = _digitsToInt(prev);
    while (p < raw.length && _isPdfWs(raw.codeUnitAt(p))) {
      p++;
    }
    if (p < raw.length && !raw.startsWith('xref', p)) xrefStmPart = ' /XRefStm $prev';
  }
  if (xrefStmPart.isEmpty && xrefStmS != null) {
    xrefStmPart = ' /XRefStm $xrefStmS';
  }
  final buf = StringBuffer();
  final xrefPos = out.length;
  buf.write('xref\n0 $size\n');
  buf.write('0000000000 65535 f \n');
  for (var i = 1; i < size; i++) {
    final old = objOld[i];
    if (old == null) {
      buf.write('0000000000 65535 f \n');
    } else {
      final off = old.$1 + deltaBefore(old.$1);
      /* lot 380: an offset the ten digits cannot hold vetoes the pass,
         like the C++ core does, instead of writing a 21 byte row no
         reader parses */
      if (off < 0 || off > 9999999999) return false;
      /* lot 372: the real generation rides in the entry. lot 380: the
         field carries 0..65535, a malformed header clamped here */
      final gen = old.$2 < 0 ? 0 : (old.$2 > 65535 ? 65535 : old.$2);
      buf.write('${off.toString().padLeft(10, '0')} '
          '${gen.toString().padLeft(5, '0')} n \n');
    }
  }
  buf.write('trailer\n<< /Size $size /Root $root'
      /* lot 372: the /Info of the last revision rides too */
      '${info != null ? ' /Info $info' : ''}'
      '${id != null ? ' /ID $id' : ''}'
      '${prev != null ? ' /Prev $prev' : ''}'
      '$xrefStmPart >>\n');
  buf.write('startxref\n$xrefPos\n%%EOF\n');
  final tail = buf.toString();
  out.add(latin1.encode(tail));
  return true;
}
