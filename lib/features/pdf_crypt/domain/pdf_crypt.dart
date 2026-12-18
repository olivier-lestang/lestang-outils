/* The crypt panel of a PDF ( lot 367 ): the pure parsing of the
   /Encrypt dictionary of the skeleton ( the structural text, the
   streams stay masked ), the scheme it declares, the validation of
   the user and owner passwords ( algorithm 2.A for R2-R4, the simple
   SHA-256 of the revision 5 of Acrobat 9, algorithm 2.B for R6 and
   R7 ) and the /Perms proof. The app reads the old schemes ( RC4,
   AES-128 ) in read-only mode, the panel says which scheme wears the
   file and which permissions the /Perms entry proves. No engine, no
   IO: the worker hands the skeleton over, the test suite feeds strings.
   The password never lands in a returned map or a log. The
   primitives ( MD5, SHA-256/384/512, RC4, AES-CBC ) come from
   infrastructure/crypt_primitives.dart: the C++ core of the runner
   when its symbols resolve, the pure Dart twins otherwise.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:convert/convert.dart';

import '../infrastructure/crypt_primitives.dart';
import '../infrastructure/crypt_primitives_native.dart';
import 'src/wipe_bytes.dart';

/// The scheme of one /Encrypt dictionary. The CODE is the ABI: the C++
/// core of the runner reads it ( lot 374 ), and since the lot 494 each
/// value carries its code explicitly, the one of the PDFC_SCHEME_* of
/// native/pdf_crypt/pdf_crypt_native.h, instead of leaning on the
/// position of the value. Inserting a value shifts nothing: the test of
/// the lot 494 compares the two tables. `index` stays the ordinal of the
/// Dart enum and is not the contract any more.
enum CryptScheme {
  none(0),
  rc4_40(1),
  rc4_128(2),
  aes128(3),
  aes256R5(4),
  aes256R6(5),
  pubSec(6),
  unknown(7),
  aesGcm(8);

  const CryptScheme(this.code);

  /// The code of the C ABI, explicit ( lot 494 ).
  final int code;
}

/// The l10n key of the label of one scheme ( the badge and the panel
/// translate it ).
String cryptLabelKeyOf(CryptScheme s) => switch (s) {
      CryptScheme.none => 'pdf-crypt-none',
      CryptScheme.rc4_40 => 'pdf-crypt-rc4-40',
      CryptScheme.rc4_128 => 'pdf-crypt-rc4-128',
      CryptScheme.aes128 => 'pdf-crypt-aes-128',
      CryptScheme.aes256R5 => 'pdf-crypt-aes-256-r5',
      CryptScheme.aes256R6 => 'pdf-crypt-aes-256-r6',
      CryptScheme.pubSec => 'pdf-crypt-pubsec',
      CryptScheme.unknown => 'pdf-crypt-unknown',
      CryptScheme.aesGcm => 'pdf-crypt-aes-gcm',
    };

/// The padding string of the standard security handler ( R2 to R5 ).
const List<int> kPdfPad = [
  0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E, 0x56,
  0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
  0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A,
];

/// The parsed /Encrypt dictionary of one file.
class EncryptInfo {
  const EncryptInfo({
    required this.filter,
    required this.v,
    required this.r,
    required this.p,
    required this.lengthBytes,
    required this.encryptMetadata,
    required this.cfm,
    required this.stmF,
    required this.strF,
    required this.u,
    required this.o,
    required this.ue,
    required this.oe,
    required this.perms,
    required this.id0,
    required this.scheme,
    this.dictResolved = true,
  });

  /// The /Filter name without the slash ( Standard, Adobe.PPKMS ).
  final String filter;

  /// /V and /R of the dictionary.
  final int v;
  final int r;

  /// /P, the permissions as a signed 32-bit integer.
  final int p;

  /// The file key length in bytes ( /Length is in bits at the top
  /// level, in bytes inside the crypt filter ).
  final int lengthBytes;

  /// /EncryptMetadata, true unless the dictionary says false.
  final bool encryptMetadata;

  /// The /CFM of the first crypt filter ( V2, AESV2, AESV3, None ).
  final String cfm;

  /// /StmF and /StrF ( the stream and string filters ).
  final String stmF;
  final String strF;

  /// The raw entries: /U and /O ( 32 bytes before R5, 48 from R5 ),
  /// /UE /OE ( 32 bytes ), /Perms ( 16 bytes ).
  final Uint8List u;
  final Uint8List o;
  final Uint8List ue;
  final Uint8List oe;
  final Uint8List perms;

  /// The first element of the /ID array of the trailer.
  final Uint8List id0;

  /// The detected scheme.
  final CryptScheme scheme;

  /// lot 372: false when the /Encrypt reference was found but its
  /// object lies outside the scan window ( a giant file ): the file
  /// IS encrypted, only the dictionary could not be read.
  final bool dictResolved;

  /// The byte length /U and /O must carry for [r]: 32 before R5, 48
  /// from R5 on ( the validation and key salts ride at offsets 32..48 ).
  int get requiredEntryLength => r >= 5 ? 48 : 32;

  /// The longest /U or /O either side reads ( lot 390 ): the derivation
  /// walks the entry it is handed and a malformed file may declare a
  /// gigabyte. 4096 bytes is one hundred times the 48 of the
  /// specification, so no real file pays for the bound.
  static const int maxEntryLength = 4096;

  /// True when /U and /O are long enough for [r] ( lot 377 ): the
  /// R5/R6 paths read them up to offset 48, and the C++ core refuses a
  /// short entry the same way ( uuLen <= uLen ) instead of reading out
  /// of bounds. lot 390: and short enough for the bound of the core (
  /// uLen or oLen past 4096 answers 0 there ).
  bool get hasWellFormedEntries =>
      u.length >= requiredEntryLength &&
      o.length >= requiredEntryLength &&
      u.length <= maxEntryLength &&
      o.length <= maxEntryLength;

  Map<String, dynamic> toMap() => {
        'filter': filter,
        'v': v,
        'r': r,
        'p': p,
        'lengthBytes': lengthBytes,
        'encryptMetadata': encryptMetadata,
        'cfm': cfm,
        'stmF': stmF,
        'strF': strF,
        'scheme': scheme.name,
        'labelKey': cryptLabelKeyOf(scheme),
        'u': hex.encode(u),
        'o': hex.encode(o),
        'ue': hex.encode(ue),
        'oe': hex.encode(oe),
        'perms': hex.encode(perms),
        'id0': hex.encode(id0),
        'dictResolved': dictResolved,
      };

  static EncryptInfo? fromMap(Map<String, dynamic> m) {
    try {
      Uint8List h(String k) =>
          Uint8List.fromList(hex.decode((m[k] ?? '') as String));
      return EncryptInfo(
        filter: '${m['filter'] ?? 'Standard'}',
        v: m['v'] is int ? m['v'] as int : 0,
        r: m['r'] is int ? m['r'] as int : 2,
        p: m['p'] is int ? m['p'] as int : 0,
        lengthBytes: m['lengthBytes'] is int ? m['lengthBytes'] as int : 32,
        encryptMetadata: m['encryptMetadata'] != false,
        cfm: '${m['cfm'] ?? ''}',
        stmF: '${m['stmF'] ?? 'Identity'}',
        strF: '${m['strF'] ?? 'Identity'}',
        u: h('u'),
        o: h('o'),
        ue: h('ue'),
        oe: h('oe'),
        perms: h('perms'),
        id0: h('id0'),
        scheme: CryptScheme.values.firstWhere(
            (s) => s.name == m['scheme'], orElse: () => CryptScheme.unknown),
        dictResolved: m['dictResolved'] != false,
      );
    } catch (_) {
      return null;
    }
  }
}

/// The first element of the /ID array of the skeleton, the salt of
/// the old algorithms. Empty when the trailer carries none.
Uint8List id0Of(String skeleton) {
  final m = RegExp(r'/ID\s*\[\s*<([0-9A-Fa-f\s]+)>').firstMatch(skeleton);
  if (m == null) return Uint8List(0);
  final clean = m.group(1)!.replaceAll(RegExp(r'\s'), '');
  if (clean.isEmpty) return Uint8List(0);
  final padded = clean.length.isOdd ? '${clean}0' : clean;
  try {
    return Uint8List.fromList(hex.decode(padded));
  } catch (_) {
    return Uint8List(0);
  }
}

/// Parses the /Encrypt dictionary of the skeleton: inline in the
/// trailer or behind a reference `N G R`. Null when the file carries
/// no readable /Encrypt.
EncryptInfo? parseEncrypt(String skeleton, [Uint8List? id0]) {
  id0 ??= id0Of(skeleton);
  var unresolvedRef = false;
  for (final m in RegExp(r'/Encrypt(?![A-Za-z])').allMatches(skeleton)) {
    var i = m.end;
    while (i < skeleton.length && _isWs(skeleton.codeUnitAt(i))) {
      i++;
    }
    if (i >= skeleton.length) continue;
    Map<String, dynamic>? dict;
    if (skeleton.codeUnitAt(i) == 60 &&
        i + 1 < skeleton.length &&
        skeleton.codeUnitAt(i + 1) == 60) {
      dict = _Parser(skeleton, i).parseDict();
    } else {
      final ref = RegExp(r'(\d+)\s+(\d+)\s+R').matchAsPrefix(skeleton, i);
      if (ref == null) continue;
      dict = _dictOfObject(skeleton, ref.group(1)!, ref.group(2)!);
      if (dict == null) unresolvedRef = true;
    }
    if (dict == null) continue;
    final e = _encryptInfoOf(dict, id0);
    if (e != null) return e;
  }
  /* lot 372: a reference whose object lies outside the scan window
     ( a giant file ) still proves the file is encrypted: answer an
     unresolved EncryptInfo instead of null, so the badge says
     'encrypted, scheme unknown' rather than nothing */
  if (unresolvedRef) {
    return EncryptInfo(
      filter: 'Standard',
      v: 0,
      r: 2,
      p: -1,
      lengthBytes: 5,
      encryptMetadata: true,
      cfm: '',
      stmF: 'Identity',
      strF: 'Identity',
      u: Uint8List(0),
      o: Uint8List(0),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: id0,
      scheme: CryptScheme.unknown,
      dictResolved: false,
    );
  }
  return null;
}

/// Clamps the file key length of a possibly malformed /Length to the
/// range the standard handler allows ( lot 376 ): V < 5 keys live in
/// 5..16 bytes, V5 is always 32. The C++ core clamps the same way.
int clampLengthBytes(int v, int lengthBytes) {
  if (v >= 5) return 32;
  if (lengthBytes < 5) return 5;
  if (lengthBytes > 16) return 16;
  return lengthBytes;
}

/// Parses one /Encrypt dictionary map into an [EncryptInfo], null
/// when the map is not a dictionary.
EncryptInfo? _encryptInfoOf(Map<String, dynamic> d, Uint8List id0) {
  int asInt(String k, [int def = 0]) => d[k] is int
      ? d[k] as int
      : (d[k] is String ? int.tryParse(d[k] as String) ?? def : def);
  String asName(String k, [String def = '']) =>
      d[k] is String ? d[k] as String : def;
  final v = asInt('V');
  final r = asInt('R', 2);
  final filter = asName('Filter', 'Standard');
  /* the crypt filter of V4/V5: the first entry of /CF holds /CFM */
  var cfm = '';
  var cfLength = 0;
  final cf = d['CF'];
  if (cf is Map<String, dynamic>) {
    for (final e in cf.values) {
      if (e is Map<String, dynamic>) {
        final c = e['CFM'];
        if (c is String) cfm = c;
        final l = e['Length'];
        if (l is int && l > 0) cfLength = l;
        break;
      }
    }
  }
  if (cfm.isEmpty) cfm = asName('CFM');
  final lengthBits = asInt('Length', v <= 2 ? 40 : 128);
  /* lot 376: a malformed /Length ( negative or huge ) is clamped here, exactly like the C++ core ( pdfc_check_password bounds n to 5..16 ) : without it the Dart twin threw a RangeError on sublist while the native side refused cleanly */
  final lengthBytes = clampLengthBytes(
      v, cfLength > 0 ? cfLength : (v >= 5 ? 32 : lengthBits ~/ 8));
  Uint8List bytes(String k) =>
      d[k] is Uint8List ? d[k] as Uint8List : Uint8List(0);
  final e = EncryptInfo(
    filter: filter,
    v: v,
    r: r,
    p: asInt('P', -1),
    lengthBytes: lengthBytes,
    encryptMetadata:
        d['EncryptMetadata'] is bool ? d['EncryptMetadata'] as bool : true,
    cfm: cfm,
    stmF: asName('StmF', 'Identity'),
    strF: asName('StrF', 'Identity'),
    u: bytes('U'),
    o: bytes('O'),
    ue: bytes('UE'),
    oe: bytes('OE'),
    perms: bytes('Perms'),
    id0: id0,
    scheme: CryptScheme.unknown,
  );
  return _withScheme(e);
}

/// The scheme of one parsed dictionary.
CryptScheme schemeOf({
  required String filter,
  required int v,
  required int r,
  required String cfm,
}) {
  final f = filter.toUpperCase();
  if (f.contains('PPK') || f.contains('PUBSEC')) return CryptScheme.pubSec;
  switch (v) {
    case 1:
      return CryptScheme.rc4_40;
    case 2:
      return CryptScheme.rc4_128;
    case 4:
      return switch (cfm.toUpperCase()) {
        'AESV2' => CryptScheme.aes128,
        'V2' => CryptScheme.rc4_128,
        _ => CryptScheme.unknown,
      };
    case 5:
      return r <= 5 ? CryptScheme.aes256R5 : CryptScheme.aes256R6;
    /* lot 382: /V 6 is R7 over the AES-GCM crypt filter ( /CFM /AESV4,
       ISO/TS 32003 ); every other combination stays unknown rather than
       guessing a cipher the file does not name */
    case 6:
      return cfm.toUpperCase() == 'AESV4'
          ? (r >= 7 ? CryptScheme.aesGcm : CryptScheme.unknown)
          : CryptScheme.unknown;
    default:
      return CryptScheme.unknown;
  }
}

/// The same entry with the detected [CryptScheme] filled in.
EncryptInfo _withScheme(EncryptInfo e) => EncryptInfo(
      filter: e.filter,
      v: e.v,
      r: e.r,
      p: e.p,
      lengthBytes: e.lengthBytes,
      encryptMetadata: e.encryptMetadata,
      cfm: e.cfm,
      stmF: e.stmF,
      strF: e.strF,
      u: e.u,
      o: e.o,
      ue: e.ue,
      oe: e.oe,
      perms: e.perms,
      id0: e.id0,
      scheme: schemeOf(filter: e.filter, v: e.v, r: e.r, cfm: e.cfm),
      dictResolved: e.dictResolved,
    );

/* ---------------------------------------------------------------- *
 *  The password validation ( ISO 32000-2 7.6.4.3 ).              *
 * ---------------------------------------------------------------- */

/// lot 372 pitfall: the old revisions ( R2 to R5 ) read the password
/// in PDFDocEncoding, NOT UTF-8: an accented password sent as UTF-8
/// never validated. ASCII passes, Latin-1 0xA1-0xFF passes as one
/// byte but 0xAD, the 0x80-0x9E range rides the table of Annex D,
/// anything else falls back to '?'.
/// lot 389: 0xA0 is the EURO in PDFDocEncoding, not the no-break space
/// of Latin-1, so U+00A0 has no byte at all; 0x9F and 0xAD are two of
/// the undefined codes, and the old table mapped U+0178 ( Ÿ ) on 0x9F.
const Map<int, int> _kPdfDocHigh = {
  0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84, 0x2026: 0x85,
  0x2020: 0x86, 0x2021: 0x87, 0x02C6: 0x88, 0x2030: 0x89, 0x0160: 0x8A,
  0x2039: 0x8B, 0x0152: 0x8C, 0x017D: 0x8E, 0x2018: 0x91, 0x2019: 0x92,
  0x201C: 0x93, 0x201D: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97,
  0x02DC: 0x98, 0x2122: 0x99, 0x0161: 0x9A, 0x203A: 0x9B, 0x0153: 0x9C,
  0x017E: 0x9E,
};

/// Encodes [s] in PDFDocEncoding ( ISO 32000-1 Annex D, the
/// encoding of the R2-R5 passwords ).
Uint8List pdfDocEncode(String s) {
  final out = <int>[];
  for (final ch in s.runes) {
    if (ch < 0x80) {
      out.add(ch);
    } else if (ch >= 0xA1 && ch <= 0xFF && ch != 0xAD) {
      /* lot 389: 0xA0 is the Euro ( Annex D, table D.2 ) and 0xAD is an
         undefined code: mapping U+00A0 and U+00AD on their Latin-1 byte
         wrote an euro and a reserved code where the password held a
         no-break space and a soft hyphen */
      out.add(ch);
    } else if (_kPdfDocHigh.containsKey(ch)) {
      out.add(_kPdfDocHigh[ch]!);
    } else {
      out.add(0x3F); /* '?' */
    }
  }
  return Uint8List.fromList(out);
}

/// lot 372 pitfall: R6 reads the password as UTF-8 after SASLprep
/// ( RFC 4013 ): a decomposed 'e + U+0301' sent as-is never
/// validated. The full Unicode tables of the RFC stay out of scope;
/// this light pass folds the composed Latin forms ( base + combining
/// mark ) to their precomposed code point and drops the ASCII
/// controls, which covers the real passwords of the corpus.
const Map<int, Map<int, int>> _kCombineLatin = {
  0x0300: {0x41: 0xC0, 0x61: 0xE0, 0x45: 0xC8, 0x65: 0xE8, 0x49: 0xCC,
      0x69: 0xEC, 0x4F: 0xD2, 0x6F: 0xF2, 0x55: 0xD9, 0x75: 0xF9,
      0x57: 0x1E80, 0x77: 0x1E81, 0x59: 0x1EF2, 0x79: 0x1EF3},
  0x0301: {0x41: 0xC1, 0x61: 0xE1, 0x45: 0xC9, 0x65: 0xE9, 0x49: 0xCD,
      0x69: 0xED, 0x4F: 0xD3, 0x6F: 0xF3, 0x55: 0xDA, 0x75: 0xFA,
      0x59: 0xDD, 0x79: 0xFD, 0x63: 0x107, 0x43: 0x106, 0x73: 0x15B,
      0x53: 0x15A, 0x7A: 0x017A, 0x5A: 0x179, 0x6E: 0x144, 0x4E: 0x143},
  0x0302: {0x41: 0xC2, 0x61: 0xE2, 0x45: 0xCA, 0x65: 0xEA, 0x49: 0xCE,
      0x69: 0xEE, 0x4F: 0xD4, 0x6F: 0xF4, 0x55: 0xDB, 0x75: 0xFB,
      0x57: 0x174, 0x77: 0x175, 0x59: 0x176, 0x79: 0x177},
  0x0303: {0x41: 0xC3, 0x61: 0xE3, 0x4E: 0xD1, 0x6E: 0xF1, 0x4F: 0xD5,
      0x6F: 0xF5, 0x55: 0x168, 0x75: 0x169},
  0x0308: {0x41: 0xC4, 0x61: 0xE4, 0x45: 0xCB, 0x65: 0xEB, 0x49: 0xCF,
      0x69: 0xEF, 0x4F: 0xD6, 0x6F: 0xF6, 0x55: 0xDC, 0x75: 0xFC,
      0x79: 0xFF, 0x57: 0x1E84, 0x77: 0x1E85},
  0x030A: {0x41: 0xC5, 0x61: 0xE5},
  0x0327: {0x43: 0xC7, 0x63: 0xE7},
  0x030C: {0x63: 0x10D, 0x43: 0x10C, 0x65: 0x11B, 0x45: 0x11A,
      0x72: 0x159, 0x52: 0x158, 0x73: 0x161, 0x53: 0x160},
};

/// A light SASLprep for the R6 passwords: folds the composed Latin
/// forms, drops the ASCII controls.
String saslprepLight(String s) {
  final runes = s.runes.toList();
  final out = <int>[];
  for (var i = 0; i < runes.length; i++) {
    final r = runes[i];
    if (r < 0x20 && r != 0x09) continue; /* ASCII controls drop */
    if (i + 1 < runes.length && _kCombineLatin.containsKey(runes[i + 1])) {
      final c = _kCombineLatin[runes[i + 1]]![r];
      if (c != null) {
        out.add(c);
        i++;
        continue;
      }
    }
    out.add(r);
  }
  return String.fromCharCodes(out);
}

/// True when every code point of [s] has a PDFDocEncoding byte
/// ( ISO 32000-1 Annex D ): ASCII, Latin-1 0xA1-0xFF but 0xAD, and the
/// 0x80-0x9E table. False for everything else, a Cyrillic, Greek,
/// Arabic or CJK password included, those have no PDFDocEncoding form
/// at all ( lot 389: U+00A0, U+00AD and U+0178 lost their byte, 0xA0 is
/// the Euro and 0x9F and 0xAD are undefined ).
bool isPdfDocEncodable(String s) {
  for (final ch in s.runes) {
    if (ch < 0x80) continue;
    if (ch >= 0xA1 && ch <= 0xFF && ch != 0xAD) continue;
    if (_kPdfDocHigh.containsKey(ch)) continue;
    return false;
  }
  return true;
}

/// The password bytes of the old revisions ( R2 to R5 ): the
/// PDFDocEncoding of the string padded or truncated to 32 bytes with
/// the padding string ( lot 372: UTF-8 was wrong here ).
/// lot 380: a password the encoding cannot carry ( Cyrillic, Greek,
/// Hebrew, Arabic, the CJK ranges, a currency sign outside Annex D )
/// has no PDFDocEncoding form. Such a file was written by a tool that
/// stored the UTF-8 bytes, so the UTF-8 rides here: a row of '?' would
/// match no producer at all.
/// Algorithm 3.2 step (a): the padding string is appended FROM ITS
/// FIRST BYTE. lot 380: the old line read kPdfPad[i], so every password
/// shorter than 32 bytes mixed the pad with its own offset and derived
/// a key no producer writes ( the vectors of the lots 367-379 had been
/// regenerated from this code, so the suite never saw it ).
Uint8List _padPw(String pw) {
  final raw = isPdfDocEncodable(pw) ? pdfDocEncode(pw) : utf8.encode(pw);
  final len = raw.length > 32 ? 32 : raw.length;
  final out = Uint8List(32);
  for (var i = 0; i < 32; i++) {
    out[i] = i < len ? raw[i] : kPdfPad[i - len];
  }
  return out;
}

/// The password bytes of R5/R6: the UTF-8 of the SASLprep form,
/// truncated to 127 bytes, never padded ( lot 380: a non-Latin string
/// carries no combining mark the light pass folds, it rides as its own
/// UTF-8, a Latin letter with an accent included ).
Uint8List _rawPw(String pw) {
  final raw = utf8.encode(saslprepLight(pw));
  return Uint8List.fromList(raw.length > 127 ? raw.sublist(0, 127) : raw);
}

/// The password bytes of [e] ( lot 380 ): the ONE encoding of the
/// revision, read by the C++ core and by the pure Dart twin alike, so
/// the two can never hash a different password. R2-R4 answer the 32
/// padded bytes of [_padPw], R5/R6 the SASLprep UTF-8 of [_rawPw].
/// Before this the FFI call handed `utf8.encode(pw)` while
/// the twin read PDFDocEncoding: an accented password validated on the
/// Dart side only, the desktop answered 'invalid' on a file it opens.
Uint8List passwordBytesFor(EncryptInfo e, String pw) {
  final b = e.r >= 5 ? _rawPw(pw) : _padPw(pw);
  /* lot 390: a buffer asked for INSIDE a check is kept until that check
     ends, then zeroed. One asked for by anybody else belongs to its
     caller: the test of the lot 380 builds an /U from such a buffer and
     reads it after a check, the automatic wipe of the first draft zeroed
     it under its own feet. */
  if (_pwScope > 0) _pwScratch.add(b);
  return b;
}

/// The password buffers the RUNNING entry point asked for ( lot 390 ).
final List<Uint8List> _pwScratch = <Uint8List>[];

/// How many password entry points run right now ( lot 390 ): a check
/// that calls another check never wipes the buffers of its caller.
int _pwScope = 0;

/// Runs [body] as one password entry point: the buffers
/// [passwordBytesFor] answers inside it are zeroed on the way out,
/// whatever the body answers and an exception included ( lot 390 ).
/// The buffer of a caller that stands outside stays its own.
T withPasswordScope<T>(T Function() body) {
  _pwScope++;
  try {
    return body();
  } finally {
    _pwScope--;
    if (_pwScope == 0) wipePasswordScratch();
  }
}

/// Wipes every password buffer the running entry point asked for and
/// forgets them ( lot 390 ). Idempotent, and called by
/// [withPasswordScope] alone.
void wipePasswordScratch() {
  for (final b in _pwScratch) {
    wipeBytes(b);
  }
  _pwScratch.clear();
}

/// The 4 little-endian bytes of the 32-bit [p] ( /P rides in the key
/// derivation ).
List<int> _int32LE(int p) {
  final v = p & 0xFFFFFFFF;
  return [v & 0xFF, (v >> 8) & 0xFF, (v >> 16) & 0xFF, (v >> 24) & 0xFF];
}

/// Algorithm 3.2 ( R2-R4 ): the encryption key from the padded
/// password, /O, /P, /ID and the metadata flag.
Uint8List _key2A(
    Uint8List pw32, Uint8List o, int p, Uint8List id0, int r, int n,
    bool encryptMetadata) {
  /* lot 380: /O, /P and /ID ride in the hash of EVERY revision, R2
     included ( algorithm 3.2 step b: the old r >= 3 guard hashed the
     password alone on R2 and answered a key no file carries ). Only the
     50 rounds and the FF FF FF FF of a clear metadata are R3/R4. */
  final input = BytesBuilder(copy: false)
    ..add(pw32)
    ..add(o.length > 32 ? o.sublist(0, 32) : o)
    ..add(_int32LE(p))
    ..add(id0);
  if (r >= 4 && !encryptMetadata) input.add([0xFF, 0xFF, 0xFF, 0xFF]);
  var d = cryptPrimitives.md5(input.toBytes());
  if (r >= 3) {
    for (var i = 0; i < 50; i++) {
      d = cryptPrimitives.md5(d.sublist(0, n));
    }
  }
  return Uint8List.fromList(d.sublist(0, n));
}

/// Algorithm 3.4/3.5: the /U entry of R2-R4 from the padded password.
Uint8List _u2A(Uint8List pw32, Uint8List id0, Uint8List key, int r) {
  if (r == 2) return cryptPrimitives.rc4(key, kPdfPad);
  var x = cryptPrimitives.md5([...kPdfPad, ...id0]);
  for (var i = 0; i < 20; i++) {
    x = cryptPrimitives.rc4([for (final b in key) b ^ i], x);
  }
  return Uint8List.fromList(x);
}

/// Algorithm 3.3: the owner key from the padded owner password.
Uint8List _ownerKey2A(Uint8List pw32, int r, int n) {
  var d = cryptPrimitives.md5(pw32);
  if (r >= 3) {
    for (var i = 0; i < 50; i++) {
      d = cryptPrimitives.md5(d.sublist(0, n));
    }
  }
  return Uint8List.fromList(d.sublist(0, n));
}

/// Decrypts /O with the owner key: the padded user password.
Uint8List _decryptO(Uint8List ok, Uint8List o, int r) {
  if (r == 2) return cryptPrimitives.rc4(ok, o);
  var d = o;
  for (var i = 19; i >= 0; i--) {
    d = cryptPrimitives.rc4([for (final b in ok) b ^ i], d);
  }
  return Uint8List.fromList(d);
}

/// The hash of algorithm 2.B ( R6 ): SHA-256 of the password, the
/// 8-byte salt and the auxiliary data ( the 48 bytes of /U when
/// hashing the owner password, empty otherwise ), then the loop of
/// at least 64 rounds: K1 = ( password || K || udata ) repeated 64
/// times, E = AES-128-CBC( key = K[0:16], iv = K[16:32], K1 ), the
/// first 16 bytes of E mod 3 picks the next hash ( SHA-256/384/512
/// of E alone ), the loop stops once 64 rounds are done and the last
/// byte of E is at most roundsDone - 32.
Uint8List hash2B(List<int> pw, List<int> salt, List<int> udata) {
  /* lot 379: the spec truncates the password to 127 bytes, like the
     C++ core; every caller agrees on the same head */
  final p = pw.length > 127 ? pw.sublist(0, 127) : pw;
  var k = cryptPrimitives.sha256([...p, ...salt, ...udata]);
  var rounds = 0;
  while (true) {
    final unit = [...p, ...k, ...udata];
    final k1 = BytesBuilder(copy: false);
    for (var i = 0; i < 64; i++) {
      k1.add(unit);
    }
    final e = cryptPrimitives.aesCbcEncrypt(
        k.sublist(0, 16), k.sublist(16, 32), k1.toBytes());
    var sum = 0;
    for (var i = 0; i < 16; i++) {
      sum += e[i];
    }
    k = switch (sum % 3) {
      0 => cryptPrimitives.sha256(e),
      1 => cryptPrimitives.sha384(e),
      _ => cryptPrimitives.sha512(e),
    };
    rounds++;
    if (rounds >= 64 && e[e.length - 1] <= rounds - 32) {
      return Uint8List.fromList(k.sublist(0, 32));
    }
  }
}

/// Validates the user password against /U ( algorithm 2.A for R2-R4,
/// the simple SHA-256 of R5, algorithm 2.B for R6 ). A /U or /O too
/// short for the revision refuses here ( lot 377 ), exactly like the
/// C++ core, instead of throwing a RangeError on the salt reads.
bool validateUserPasswordDart(EncryptInfo e, String pw) =>
    /* lot 390: the password bytes are zeroed however the check ends */
    withPasswordScope(() => _validateUser(e, pw));

bool _validateUser(EncryptInfo e, String pw) {
  if (!e.hasWellFormedEntries) return false;
  switch (e.scheme) {
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
    case CryptScheme.aes128:
      final pw32 = passwordBytesFor(e, pw);
      final key =
          _key2A(pw32, e.o, e.p, e.id0, e.r, e.lengthBytes, e.encryptMetadata);
      final u = _u2A(pw32, e.id0, key, e.r);
      /* R2 answers 32 bytes, R3/R4 only the first 16 ( the rest of
         /U is arbitrary ): compare on the computed length */
      return _eq(u, e.u.sublist(0, u.length));
    case CryptScheme.aes256R5:
      final h = cryptPrimitives
          .sha256([...passwordBytesFor(e, pw), ...e.u.sublist(32, 40)]);
      return _eq(h, e.u.sublist(0, 32));
    /* lot 382: R7 ( AES-GCM ) validates with the very algorithms of R6,
       2.B on the validation salt u[32:40] */
    case CryptScheme.aes256R6:
    case CryptScheme.aesGcm:
      final h = hash2B(passwordBytesFor(e, pw), e.u.sublist(32, 40), const []);
      return _eq(h, e.u.sublist(0, 32));
    default:
      return false;
  }
}

/// Validates the owner password against /O ( the /U entry rides
/// along as auxiliary data from R5 ). A /U or /O too short for the
/// revision refuses here ( lot 377 ), like the C++ core, instead of
/// throwing a RangeError on the salt reads.
bool validateOwnerPasswordDart(EncryptInfo e, String pw) =>
    /* lot 390: the same wipe as the user side */
    withPasswordScope(() => _validateOwner(e, pw));

bool _validateOwner(EncryptInfo e, String pw) {
  if (!e.hasWellFormedEntries) return false;
  switch (e.scheme) {
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
    case CryptScheme.aes128:
      final pw32 = passwordBytesFor(e, pw);
      final ok = _ownerKey2A(pw32, e.r, e.lengthBytes);
      final user32 = _decryptO(ok, e.o, e.r);
      final key = _key2A(
          user32, e.o, e.p, e.id0, e.r, e.lengthBytes, e.encryptMetadata);
      final u = _u2A(user32, e.id0, key, e.r);
      return _eq(u, e.u.sublist(0, u.length));
    case CryptScheme.aes256R5:
      final h = cryptPrimitives.sha256([
        ...passwordBytesFor(e, pw),
        ...e.o.sublist(32, 40),
        ...e.u.sublist(0, 48)
      ]);
      return _eq(h, e.o.sublist(0, 32));
    case CryptScheme.aes256R6:
    case CryptScheme.aesGcm:
      final h = hash2B(
          passwordBytesFor(e, pw), e.o.sublist(32, 40), e.u.sublist(0, 48));
      return _eq(h, e.o.sublist(0, 32));
    default:
      return false;
  }
}

/// The file key of an opened file ( the user side when [userOk], the
/// owner side otherwise ): pure Dart twin, the wrapper routes on the
/// C++ core when its symbols resolve. A /U or /O too short for the
/// revision answers null here ( lot 377 ), like the C++ core does.
Uint8List? _fileKeyOfOpened(EncryptInfo e, String pw, bool userOk) {
  if (!e.hasWellFormedEntries) return null;
  switch (e.scheme) {
    case CryptScheme.rc4_40:
    case CryptScheme.rc4_128:
    case CryptScheme.aes128:
      if (userOk) {
        return _key2A(passwordBytesFor(e, pw), e.o, e.p, e.id0, e.r,
            e.lengthBytes, e.encryptMetadata);
      }
      final ok = _ownerKey2A(passwordBytesFor(e, pw), e.r, e.lengthBytes);
      final user32 = _decryptO(ok, e.o, e.r);
      /* algorithm 3.2 again from the decrypted /O: the file key is
         MD5( user32 || /O || P || /ID [|| FF] ), 50 rounds of R3/R4 */
      return _key2A(
          user32, e.o, e.p, e.id0, e.r, e.lengthBytes, e.encryptMetadata);
    case CryptScheme.aes256R5:
      if (userOk && e.ue.length >= 32) {
        final k = cryptPrimitives
            .sha256([...passwordBytesFor(e, pw), ...e.u.sublist(40, 48)]);
        return cryptPrimitives.aesCbcDecrypt(
            k, List.filled(16, 0), e.ue.sublist(0, 32));
      }
      if (!userOk && e.oe.length >= 32) {
        /* lot 380: the /OE key hashes the O KEY salt o[40:48], not the
           validation salt o[32:40] ( algorithm 3.9 step 2 ): the lot
           369 line pinned the validation salt on a vector regenerated
           from the same code, so every real R5 file opened with the
           owner password answered a wrong file key */
        final k = cryptPrimitives.sha256([
          ...passwordBytesFor(e, pw),
          ...e.o.sublist(40, 48),
          ...e.u.sublist(0, 48)
        ]);
        return cryptPrimitives.aesCbcDecrypt(
            k, List.filled(16, 0), e.oe.sublist(0, 32));
      }
      return null;
    /* lot 382: R7 unwraps /UE and /OE with the 2.B keys of R6 */
    case CryptScheme.aes256R6:
    case CryptScheme.aesGcm:
      if (userOk && e.ue.length >= 32) {
        /* lot 380: the /UE key hashes the U KEY salt alone, the 48 byte
           /U rides only in the /OE derivation ( algorithm 3.8 step 2,
           the qpdf formula ): hashing it here answered a wrong file key
           on every R6 file, the copy fell back on the reader and the
           /Perms proof failed */
        final k =
            hash2B(passwordBytesFor(e, pw), e.u.sublist(40, 48), const []);
        return cryptPrimitives.aesCbcDecrypt(
            k, List.filled(16, 0), e.ue.sublist(0, 32));
      }
      if (!userOk && e.oe.length >= 32) {
        final k = hash2B(
            passwordBytesFor(e, pw), e.o.sublist(40, 48), e.u.sublist(0, 48));
        return cryptPrimitives.aesCbcDecrypt(
            k, List.filled(16, 0), e.oe.sublist(0, 32));
      }
      return null;
    default:
      return null;
  }
}

/// The answer of one password check: which side the password opens and
/// the file key when it does. The password never rides in it.
typedef PasswordCheck = ({bool userOk, bool ownerOk, Uint8List? fileKey});

/// One password check: the C++ core of the runner first when its
/// symbols resolve ( the desktop path Olivier mandates ), the pure
/// Dart twin otherwise. Both answer the same bytes, pinned by the test
/// suite on the R4/R5/R6 vectors.
PasswordCheck checkPasswordOf(EncryptInfo e, String pw) =>
    /* lot 390: the password bytes and the keys derived from them are
       zeroed however the check ends, an exception included ( a thrown
       binding used to leave the padded password in a malloc'd block ) */
    withPasswordScope(() => _checkPasswordOf(e, pw));

PasswordCheck _checkPasswordOf(EncryptInfo e, String pw) {
  final native = nativeCheckPassword();
  if (native != null) {
    try {
      /* lot 380: the same bytes as the twin, never the raw UTF-8 of the
         string ( an accented password read PDFDocEncoding on one side
         and UTF-8 on the other, so the desktop refused a file the twin
         opened ) */
      final r = native(e.scheme.code, e.r, e.lengthBytes, e.p,
          e.encryptMetadata, e.u, e.o, e.ue, e.oe, e.id0,
          passwordBytesFor(e, pw));
      if (r != null) {
        return (userOk: r.userOk, ownerOk: r.ownerOk, fileKey: r.fileKey);
      }
    } catch (_) {
      /* lot 390: a binding that throws falls back on the twin, the
         audit of the lot found no guard around these closures at all */
    }
  }
  return checkPasswordOfDart(e, pw);
}

/// The pure Dart twin of [checkPasswordOf].
PasswordCheck checkPasswordOfDart(EncryptInfo e, String pw) =>
    withPasswordScope(() => _checkPasswordDart(e, pw));

PasswordCheck _checkPasswordDart(EncryptInfo e, String pw) {
  final userOk = validateUserPasswordDart(e, pw);
  final ownerOk = userOk ? false : validateOwnerPasswordDart(e, pw);
  if (!userOk && !ownerOk) {
    return (userOk: false, ownerOk: false, fileKey: null);
  }
  return (
    userOk: userOk,
    ownerOk: ownerOk,
    fileKey: _fileKeyOfOpened(e, pw, userOk),
  );
}

/// True when [pw] is the user password of [e] ( native ?? Dart ).
bool validateUserPassword(EncryptInfo e, String pw) =>
    checkPasswordOf(e, pw).userOk;

/// True when [pw] is the owner password of [e] ( native ?? Dart ).
bool validateOwnerPassword(EncryptInfo e, String pw) =>
    checkPasswordOf(e, pw).ownerOk;

/// The file key when [pw] opens [e] ( user or owner side ), null
/// otherwise ( native ?? Dart ). Never returns the password.
Uint8List? fileKeyOf(EncryptInfo e, String pw) =>
    checkPasswordOf(e, pw).fileKey;

/* ---------------------------------------------------------------- *
 *  The permissions ( /P and the /Perms proof ).                    *
 * ---------------------------------------------------------------- */

/// The bits 3 to 12 of /P ( the bits 1, 2 and 13+ are reserved ) with
/// their l10n keys, in the order the panel lists them.
const List<(int, String)> kPermissionBits = [
  (3, 'pdf-crypt-p-print'),
  (4, 'pdf-crypt-p-modify'),
  (5, 'pdf-crypt-p-copy'),
  (6, 'pdf-crypt-p-annot'),
  (9, 'pdf-crypt-p-fill'),
  (10, 'pdf-crypt-p-extract'),
  (11, 'pdf-crypt-p-assemble'),
  (12, 'pdf-crypt-p-hqprint'),
];

/// The l10n keys of the permissions /P grants.
List<String> grantedPermissionKeys(int p) => [
      for (final (bit, key) in kPermissionBits)
        if (p & (1 << (bit - 1)) != 0) key,
    ];

/// The l10n keys of the permissions /P denies.
List<String> deniedPermissionKeys(int p) => [
      for (final (bit, key) in kPermissionBits)
        if (p & (1 << (bit - 1)) == 0) key,
    ];

/// The /Perms entry decrypted with the file key: the effective /P
/// ( the first 4 bytes little-endian ), the metadata flag ( byte 8,
/// 'T' or 'F' ) and the 'adb' mark ( bytes 9-11 ). Null when the
/// entry is absent or does not carry the mark ( a producer that
/// wrote it wrong ): the declared /P then answers alone.
({int p, bool encryptMetadata})? permsOfDart(EncryptInfo e, Uint8List fileKey) {
  if (e.perms.length < 16) return null;
  final d = cryptPrimitives.aesCbcDecrypt(
      fileKey, List.filled(16, 0), e.perms.sublist(0, 16));
  /* the 'adb' mark rides at 8-10 or 9-11 depending on the producer,
     only P ( the first 4 bytes ) proves the key */
  var hasAdb = false;
  for (var i = 8; i + 3 <= d.length; i++) {
    if (d[i] == 0x61 && d[i + 1] == 0x64 && d[i + 2] == 0x62) {
      hasAdb = true;
      break;
    }
  }
  if (!hasAdb) return null;
  var p = d[0] | (d[1] << 8) | (d[2] << 16) | (d[3] << 24);
  /* Dart ints are 64-bit: the top bit stays positive, bring P back to
     its signed 32-bit value ( -3392, not 4294963904 ) */
  if (p >= 0x80000000) p -= 0x100000000;
  return (p: p, encryptMetadata: d[8] == 0x54);
}
/// The /Perms proof: the C++ core first when its symbols resolve,
/// the pure Dart twin otherwise.
({int p, bool encryptMetadata})? permsOf(EncryptInfo e, Uint8List fileKey) {
  if (e.perms.length < 16) return null;
  final native = nativeDecryptPerms();
  if (native != null) {
    final r = native(fileKey, e.perms);
    if (r != null) return (p: r.p, encryptMetadata: r.encryptMetadata);
  }
  return permsOfDart(e, fileKey);
}


/* ---------------------------------------------------------------- *
 *  The report the worker answers ( never the password ).            *
 * ---------------------------------------------------------------- */

/// The report of one encrypted file for the badge and the panel:
/// the scheme, the revision, the declared and effective permissions,
/// the open mode ( free when the empty user password validates ).
/// [password] validates the entries, it never appears in the map.
/// [check] is the check of [password] a caller already ran ( lot 413 ):
/// the worker of the render hands its own here and never pays the same
/// algorithm 2.B twice. Null, the report runs it itself.
Map<String, dynamic> cryptReport(EncryptInfo e,
    [String? password, PasswordCheck? check]) {
  /* lot 372: an unresolved /Encrypt reference ( giant file ) proves
     the encryption but carries no dictionary to validate against */
  if (!e.dictResolved) {
    return <String, dynamic>{
      'scheme': CryptScheme.unknown.name,
      'labelKey': cryptLabelKeyOf(CryptScheme.unknown),
      'v': e.v,
      'r': e.r,
      'p': e.p,
      'lengthBits': e.lengthBytes * 8,
      'encryptMetadata': e.encryptMetadata,
      'cfm': e.cfm,
      'filter': e.filter,
      'certificateLocked': e.filter != 'Standard',
      'dictResolved': false,
      'userEmpty': false,
      'userValid': false,
      'ownerValid': false,
      'permsGranted': const <String>[],
      'permsDenied': const <String>[],
    };
  }
  final pw = password ?? '';
  /* lot 413: ONE check, where the lots 372-412 ran four of them ( the
     user entry twice, the owner entry, then the file key again ), and
     each of those is a whole algorithm 2.B on an R6 or an AES-GCM
     file: a second of AES at every open, for a report the refusal
     that followed threw away. The empty password still rides when a
     password does, the free mode of the panel is not the empty
     string of a retry. */
  final own = check ?? checkPasswordOf(e, pw);
  final userEmpty = pw.isEmpty ? own.userOk : validateUserPassword(e, '');
  final userValid = userEmpty || own.userOk;
  final ownerValid = own.ownerOk;
  final report = <String, dynamic>{
    'scheme': e.scheme.name,
    'labelKey': cryptLabelKeyOf(e.scheme),
    'v': e.v,
    'r': e.r,
    'p': e.p,
    'lengthBits': e.lengthBytes * 8,
    'encryptMetadata': e.encryptMetadata,
    'cfm': e.cfm,
    'filter': e.filter,
    /* lot 368: a certificate lock ( Adobe.PubSec / Adobe.PPKLite ) is
       not a password lock: the panel says so instead of asking one */
    'certificateLocked': e.filter != 'Standard',
    'userEmpty': userEmpty,
    'userValid': userValid,
    'ownerValid': ownerValid,
  };
  final fk = own.fileKey;
  final pr = fk == null ? null : permsOf(e, fk);
  /* the effective /P rides when the /Perms entry decodes, the
     declared /P answers alone otherwise ( R2-R4, or a password
     that does not validate ): the panel always lists the
     permissions of the file */
  final effP = pr?.p ?? e.p;
  if (pr != null) {
    report['permsEffective'] = pr.p;
    report['permsMetadata'] = pr.encryptMetadata;
  }
  report['permsGranted'] = grantedPermissionKeys(effP);
  report['permsDenied'] = deniedPermissionKeys(effP);
  return report;
}

/// Parses the /Encrypt of one skeleton and answers its report.
Map<String, dynamic>? cryptReportOf(String skeleton, [String? password]) {
  final e = parseEncrypt(skeleton);
  if (e == null) return null;
  final report = cryptReport(e, password);
  /* lot 368: a signed file answers it; the signature covers the
     encrypted original, not a decrypted copy */
  report['signed'] = skeleton.contains('/ByteRange');
  return report;
}

/* ---------------------------------------------------------------- *
 *  The small dictionary parser of the skeleton.                   *
 * ---------------------------------------------------------------- */

/// True for a PDF whitespace byte.
bool _isWs(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

/// The dictionary of the object `n g obj`.
Map<String, dynamic>? _dictOfObject(String s, String n, String g) {
  final header = '$n $g obj';
  var i = s.indexOf(header);
  while (i >= 0) {
    if (i == 0 || !_isDigit(s.codeUnitAt(i - 1))) {
      var j = i + header.length;
      while (j < s.length && _isWs(s.codeUnitAt(j))) {
        j++;
      }
      if (j + 1 < s.length && s.codeUnitAt(j) == 60 && s.codeUnitAt(j + 1) == 60) {
        return _Parser(s, j).parseDict();
      }
      return null;
    }
    i = s.indexOf(header, i + 1);
  }
  return null;
}

/// True for an ASCII digit.
bool _isDigit(int c) => c >= 48 && c <= 57;

/// A bounded recursive descent over the skeleton: dictionaries,
/// arrays, names, numbers, references, literal and hex strings.
class _Parser {
  _Parser(this.s, this.i);

  final String s;
  int i;

  void _ws() {
    while (i < s.length && _isWs(s.codeUnitAt(i))) {
      i++;
    }
  }

  Map<String, dynamic>? parseDict() {
    _ws();
    if (i + 1 >= s.length ||
        s.codeUnitAt(i) != 60 ||
        s.codeUnitAt(i + 1) != 60) {
      return null;
    }
    i += 2;
    final out = <String, dynamic>{};
    var guard = 0;
    while (guard++ < 4096) {
      _ws();
      if (i + 1 >= s.length) return null;
      if (s.codeUnitAt(i) == 62 && s.codeUnitAt(i + 1) == 62) {
        i += 2;
        return out;
      }
      if (s.codeUnitAt(i) != 47) {
        /* not a name: skip one token to stay bounded */
        i++;
        continue;
      }
      i++;
      final nameStart = i;
      while (i < s.length && !_isDelim(s.codeUnitAt(i))) {
        i++;
      }
      final name = s.substring(nameStart, i);
      final value = parseValue();
      if (value != null) out[name] = value;
    }
    return null;
  }

  List<dynamic>? parseArray() {
    _ws();
    if (i >= s.length || s.codeUnitAt(i) != 91) return null;
    i++;
    final out = <dynamic>[];
    var guard = 0;
    while (guard++ < 4096) {
      _ws();
      if (i >= s.length) return null;
      if (s.codeUnitAt(i) == 93) {
        i++;
        return out;
      }
      final v = parseValue();
      if (v != null) out.add(v);
    }
    return null;
  }

  dynamic parseValue() {
    _ws();
    if (i >= s.length) return null;
    final c = s.codeUnitAt(i);
    if (c == 60 && i + 1 < s.length && s.codeUnitAt(i + 1) == 60) {
      return parseDict();
    }
    if (c == 91) return parseArray();
    if (c == 60) return _hexString();
    if (c == 40) return _literalString();
    if (c == 47) {
      i++;
      final start = i;
      while (i < s.length && !_isDelim(s.codeUnitAt(i))) {
        i++;
      }
      return s.substring(start, i);
    }
    if (_isDigit(c) || c == 45 || c == 43) {
      final start = i;
      if (c == 45 || c == 43) i++;
      while (i < s.length && _isDigit(s.codeUnitAt(i))) {
        i++;
      }
      if (i < s.length && s.codeUnitAt(i) == 46) {
        i++;
        while (i < s.length && _isDigit(s.codeUnitAt(i))) {
          i++;
        }
        return double.tryParse(s.substring(start, i));
      }
      final num = int.tryParse(s.substring(start, i));
      /* a reference: `N G R` */
      final save = i;
      _ws();
      final start2 = i;
      if (i < s.length && _isDigit(s.codeUnitAt(i))) {
        while (i < s.length && _isDigit(s.codeUnitAt(i))) {
          i++;
        }
        _ws();
        if (i < s.length && s.codeUnitAt(i) == 82 && i - start2 > 0) {
          i++;
          return [num, int.tryParse(s.substring(start2, i - 1))];
        }
        i = save;
      }
      return num;
    }
    if (s.startsWith('true', i)) {
      i += 4;
      return true;
    }
    if (s.startsWith('false', i)) {
      i += 5;
      return false;
    }
    if (s.startsWith('null', i)) {
      i += 4;
      return null;
    }
    i++;
    return null;
  }

  Uint8List _hexString() {
    i++; /* '<' */
    final buf = StringBuffer();
    while (i < s.length && s.codeUnitAt(i) != 62) {
      final c = s.codeUnitAt(i);
      if (c != 32 && c != 9 && c != 10 && c != 13 && c != 12 && c != 0) {
        buf.writeCharCode(c);
      }
      i++;
    }
    if (i < s.length) i++; /* '>' */
    var h = buf.toString();
    if (h.length.isOdd) h = '${h}0';
    try {
      return Uint8List.fromList(hex.decode(h));
    } catch (_) {
      return Uint8List(0);
    }
  }

  Uint8List _literalString() {
    i++; /* '(' */
    final out = <int>[];
    var depth = 1;
    while (i < s.length && depth > 0) {
      final c = s.codeUnitAt(i);
      if (c == 92) {
        if (i + 1 >= s.length) break;
        final n = s.codeUnitAt(i + 1);
        if (n >= 48 && n <= 55) {
          var code = n - 48;
          var k = i + 2;
          var digits = 1;
          while (k < s.length && digits < 3) {
            final d = s.codeUnitAt(k);
            if (d < 48 || d > 55) break;
            code = code * 8 + (d - 48);
            k++;
            digits++;
          }
          out.add(code & 0xFF);
          i = k;
          continue;
        }
        switch (n) {
          case 110:
            out.add(10);
            break;
          case 114:
            out.add(13);
            break;
          case 116:
            out.add(9);
            break;
          case 98:
            out.add(8);
            break;
          case 102:
            out.add(12);
            break;
          default:
            if (n == 10 || n == 13) {
              i += 2;
              if (i < s.length && s.codeUnitAt(i) == 10 && n == 13) i++;
              continue;
            }
            out.add(n);
        }
        i += 2;
        continue;
      }
      if (c == 40) {
        depth++;
      } else if (c == 41) {
        depth--;
        if (depth == 0) {
          i++;
          break;
        }
      }
      out.add(c);
      i++;
    }
    return Uint8List.fromList(out);
  }
}

/// True for a PDF delimiter byte.
bool _isDelim(int c) =>
    _isWs(c) ||
    c == 40 ||
    c == 41 ||
    c == 60 ||
    c == 62 ||
    c == 91 ||
    c == 93 ||
    c == 47 ||
    c == 37;

/// Equality of two byte lists, length included ( the password compare ).
/// Constant-time equality ( lot 379 ): no early exit, the timing of a
/// password check never depends on the first byte that differs.
bool _eq(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var acc = 0;
  for (var i = 0; i < a.length; i++) {
    acc |= a[i] ^ b[i];
  }
  return acc == 0;
}
