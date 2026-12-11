/* The domain of the trust panel of a PDF ( lot 187 ): the pure
   parsing of the raw text of a file ( its bytes read as latin1,
   the skeleton of the lot 217 since R2: the structural text
   alone, the content streams die at their boundary, the object
   streams ride inflated ) and the verdict the screen shows. The
   markers of the dangerous entries are searched as text: the
   encryption dictionary, the embedded JavaScript ( reported, never
   executed ), the open action, the signature. No engine, no IO:
   the sandbox worker reads the file and hands the skeleton over,
   the test suite feeds strings.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

import '../../pdf_crypt/pdf_crypt.dart';

/// The level of risk of one document, the panel shows the warnings
/// of the level and up.
enum DocRisk { none, low, high }

/// The information of one PDF as the panel shows it.
class DocInfo {
  const DocInfo({
    this.title = '',
    this.author = '',
    this.subject = '',
    this.keywords = '',
    this.creator = '',
    this.producer = '',
    this.creationDate = '',
    this.modDate = '',
    this.encrypted = false,
    this.javascript = false,
    this.openAction = false,
    this.openActionNavigation = false,
    this.signature = false,
    this.pageCount = 0,
    this.crypt,
  });

  final String title;
  final String author;
  final String subject;
  final String keywords;
  final String creator;
  final String producer;
  final String creationDate;
  final String modDate;

  /// The /Encrypt dictionary is present: the content is ciphered.
  final bool encrypted;

  /// Embedded JavaScript is present ( /JS or /JavaScript ): reported
  /// by the panel, never executed by the app.
  final bool javascript;

  /// An open action or an additional action is present
  /// ( /OpenAction, /AA ): it would run on open in a full reader.
  final bool openAction;

  /// The open action of the file is a plain page navigation
  /// ( lot 221 ): a bare destination array or a /GoTo, never a
  /// script or a launch. The panel answers a neutral note in grey,
  /// the warning keeps the honest cases alone.
  final bool openActionNavigation;

  /// A digital signature with its byte range is present.
  final bool signature;

  /// The number of pages, read by the worker through pdfium.
  final int pageCount;

  /// The crypt report of an encrypted file ( lot 367 ): the scheme,
  /// the revision, the declared and effective permissions, the
  /// open mode. Null when the file carries no readable /Encrypt.
  final Map<String, dynamic>? crypt;

  Map<String, dynamic> toMap() => {
        'title': title,
        'author': author,
        'subject': subject,
        'keywords': keywords,
        'creator': creator,
        'producer': producer,
        'creationDate': creationDate,
        'modDate': modDate,
        'encrypted': encrypted,
        'javascript': javascript,
        'openAction': openAction,
        'openActionNavigation': openActionNavigation,
        'signature': signature,
        'pageCount': pageCount,
        'crypt': crypt,
      };

  static DocInfo? fromMap(Map<String, dynamic> m) {
    String s(String k) => m[k] is String ? m[k] as String : '';
    final pages = m['pageCount'];
    return DocInfo(
      title: s('title'),
      author: s('author'),
      subject: s('subject'),
      keywords: s('keywords'),
      creator: s('creator'),
      producer: s('producer'),
      creationDate: s('creationDate'),
      modDate: s('modDate'),
      encrypted: m['encrypted'] == true,
      javascript: m['javascript'] == true,
      openAction: m['openAction'] == true,
      openActionNavigation: m['openActionNavigation'] == true,
      signature: m['signature'] == true,
      pageCount: pages is int ? pages : 0,
      crypt: m['crypt'] is Map
          ? Map<String, dynamic>.from(m['crypt'] as Map)
          : null,
    );
  }
}

/// The l10n keys of the warnings of one document, in the order the
/// panel shows them.
List<String> docWarningKeys(DocInfo i) => [
      if (i.encrypted) 'pdf-doc-warn-encrypted',
      if (i.javascript) 'pdf-doc-warn-js',
      if (i.openAction) 'pdf-doc-warn-action',
      if (i.signature) 'pdf-doc-signature',
    ];

/// The l10n keys of the neutral notes of one document ( lot 221 ):
/// an open action that only moves the view changes no behaviour,
/// the panel says it in grey instead of one more warning.
List<String> docNoteKeys(DocInfo i) => [
      if (i.openActionNavigation) 'pdf-doc-open-page',
    ];

/// The risk of one document: the encryption, the JavaScript and the
/// open actions are high ( they change what the file does ), the
/// signature alone is only a low note ( it certifies, it does not
/// threaten ).
/// lot 206vingtseptier: the HIGH risk keeps the encryption and the
/// JavaScript alone: a bare open action opens a view ( most of the
/// guides of the brands carry one ), it reads LOW with a signature,
/// the status bar stays silent for it ( the panel of the
/// informations keeps its note ).
DocRisk riskOf(DocInfo i) {
  if (i.encrypted || i.javascript) return DocRisk.high;
  if (i.openAction || i.signature) return DocRisk.low;
  return DocRisk.none;
}

/// Scans the raw text of a PDF ( lot 217, R2: the SKELETON of the
/// file, the structural text without the content of the streams,
/// the object streams ride inflated ): the Info dictionary fields
/// and the markers of the dangerous entries. The markers are read
/// in the true dictionaries alone, the binary noise of a content
/// stream never answers. [pageCount] comes from pdfium in the
/// worker.
DocInfo scanDocInfo(String raw, {int pageCount = 0}) {
  String field(String name) => _infoField(raw, name);
  /* lot 221: an open action that resolves to a plain destination
     ( a bare array, a /GoTo ) moves the view, it never runs a
     script: the warning walks away and a neutral note takes its
     place. A value that stays unreadable keeps the warning, the
     scan stays honest and conservative */
  final navigation = _openActionsAreDestinations(raw);
  return DocInfo(
    title: field('Title'),
    author: field('Author'),
    subject: field('Subject'),
    keywords: field('Keywords'),
    creator: field('Creator'),
    producer: field('Producer'),
    creationDate: field('CreationDate'),
    modDate: field('ModDate'),
    encrypted: raw.contains('/Encrypt'),
    javascript:
        raw.contains('/JS') || raw.contains('/JavaScript'),
    openAction: (raw.contains('/OpenAction') && !navigation) ||
        raw.contains('/AA'),
    openActionNavigation: navigation,
    signature:
        raw.contains('/ByteRange') && raw.contains('/Sig'),
    pageCount: pageCount,
    /* lot 367: the crypt panel, the /Encrypt dictionary of the
       skeleton parsed by the pure domain of pdf_crypt, no
       password here ( the open request of the worker recomputes
       the report with the password the user typed ) */
    crypt: cryptReportOf(raw),
  );
}

/* lot 221: the helpers below read the value that follows one
   /OpenAction marker. The catalogue of the common guides of the
   brands writes a reference ( `N G R` ), the object behind it
   lives in the plain text of the skeleton ( the object streams
   ride inflated, lot 217 ), its header is searched with a digit
   guard: the 12 of 112 never answers. */

/// Every /OpenAction of the skeleton resolves to a plain
/// destination. The answer is false the moment one value stays
/// unresolved or points at something else ( a /Launch, a /URI,
/// a script ): the conservative side keeps the warning.
bool _openActionsAreDestinations(String raw) {
  const marker = '/OpenAction';
  var seen = false;
  var i = raw.indexOf(marker);
  while (i >= 0) {
    seen = true;
    if (!_isDestinationValue(raw, i + marker.length)) return false;
    i = raw.indexOf(marker, i + 1);
  }
  return seen;
}

/// The value that follows one /OpenAction ( [start] points at the
/// first byte after the marker ) is a plain destination.
bool _isDestinationValue(String raw, int start) {
  var i = start;
  while (i < raw.length && _isPdfSpace(raw.codeUnitAt(i))) {
    i++;
  }
  if (i >= raw.length) return false;
  final c = raw.codeUnitAt(i);
  if (c == 91) return true; /* '[' a bare destination array */
  if (c == 60) {
    /* '<<' a dictionary, a bounded window reads its type */
    var end = raw.indexOf('>>', i);
    end = end >= 0 && end <= i + 512
        ? end + 2
        : (raw.length < i + 512 ? raw.length : i + 512);
    return raw.substring(i, end).contains('/GoTo');
  }
  final m = RegExp(r'(\d+)\s+(\d+)\s+R').matchAsPrefix(raw, i);
  if (m == null) return false;
  return _refIsDestination(raw, m.group(1)!, m.group(2)!);
}

/// The object behind `N G R`: the window that follows its header,
/// bounded at the endobj or 512 bytes, holds a /GoTo or a bare
/// array = a plain destination. A reference without a header (
/// a stream the skeleton never inflated ) answers false, the
/// scan stays conservative.
bool _refIsDestination(String raw, String n, String g) {
  final header = '$n $g obj';
  var i = raw.indexOf(header);
  while (i >= 0) {
    if (i == 0 || !_isDigit(raw.codeUnitAt(i - 1))) {
      final after = i + header.length;
      var end = raw.indexOf('endobj', after);
      end = end >= 0 && end <= after + 512
          ? end
          : (raw.length < after + 512 ? raw.length : after + 512);
      final win = raw.substring(after, end);
      return win.contains('/GoTo') || win.contains('[');
    }
    i = raw.indexOf(header, i + 1);
  }
  return false;
}

bool _isDigit(int c) => c >= 48 && c <= 57;

bool _isPdfSpace(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

/// One field of the Info dictionary: a literal string ( balanced
/// parentheses, backslash escapes, octal codes, line continuations )
/// or a hexadecimal string. Lot 219: both paths land their raw
/// bytes in [decodePdfTextBytes], the encodings mix ( UTF-16BE with
/// or without its mark, UTF-16LE, naive UTF-8, PDFDocEncoding )
/// and the answer walks sanitized.
String _infoField(String raw, String name) {
  /* lot 324: the saves stack their /Info dictionaries at the end
     of the file ( the incremental update of the stamper ), the
     NEWEST wins, the same rule the xref chain walks: a saved
     file reads the producer its save wrote, never the words of
     the producer it replaced */
  final matches = RegExp('/$name' r'\s*').allMatches(raw);
  if (matches.isEmpty) return '';
  final m = matches.last;
  var i = m.end;
  if (i < raw.length && raw.codeUnitAt(i) == 40) {
    /* '(' opens a literal string */
    i++;
    var depth = 1;
    final bytes = <int>[];
    while (i < raw.length && depth > 0) {
      final c = raw.codeUnitAt(i);
      if (c == 92) {
        /* backslash escape */
        if (i + 1 >= raw.length) break;
        final n = raw.codeUnitAt(i + 1);
        if (n >= 48 && n <= 55) {
          /* octal code, one to three digits */
          var code = n - 48;
          var k = i + 2;
          var digits = 1;
          while (k < raw.length && digits < 3) {
            final d = raw.codeUnitAt(k);
            if (d < 48 || d > 55) break;
            code = code * 8 + (d - 48);
            k++;
            digits++;
          }
          bytes.add(code & 0xFF);
          i = k;
          continue;
        }
        switch (n) {
          case 110:
            bytes.add(10);
            break;
          case 114:
            bytes.add(13);
            break;
          case 116:
            bytes.add(9);
            break;
          case 98:
            bytes.add(8);
            break;
          case 102:
            bytes.add(12);
            break;
          default:
            /* \( \) \\ and the line continuation \<EOL> */
            if (n == 10 || n == 13) {
              i += 2;
              if (i < raw.length &&
                  raw.codeUnitAt(i) == 10 &&
                  n == 13) {
                i++;
              }
              continue;
            }
            bytes.add(n);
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
      bytes.add(c);
      i++;
    }
    return decodePdfTextBytes(bytes);
  }
  if (i < raw.length && raw.codeUnitAt(i) == 60) {
    /* '<' opens a hexadecimal string */
    final e = raw.indexOf('>', i);
    if (e < 0) return '';
    final hex = raw
        .substring(i + 1, e)
        .replaceAll(RegExp(r'\s'), '');
    if (hex.isEmpty) return '';
    if (hex.length % 2 == 1) return '';
    final bytes = <int>[];
    for (var k = 0; k + 1 < hex.length; k += 2) {
      final b = int.tryParse(hex.substring(k, k + 2), radix: 16);
      if (b == null) return '';
      bytes.add(b);
    }
    /* lot 219: the bytes walk the shared decoder, the mark alone
       no longer decides between one read and a mojibake */
    return decodePdfTextBytes(bytes);
  }
  return '';
}

/* lot 219: the WinAnsi glyphs of the C1 slot ( 0x80-0x9F ):
   the producers of the Windows world write their bullet, their
   quotes and their em dash there, the latin1 read of the bytes
   answers the raw control codes and the panel shows one tofu box
   per character. The table maps the slot to its glyph, the
   unmapped codes stay controls and the sanitizer drops them. */
const Map<int, int> _kC1ToGlyph = {
  0x80: 0x20AC, 0x82: 0x201A, 0x83: 0x0192, 0x84: 0x201E,
  0x85: 0x2026, 0x86: 0x2020, 0x87: 0x2021, 0x88: 0x02C6,
  0x89: 0x2030, 0x8A: 0x0160, 0x8B: 0x2039, 0x8C: 0x0152,
  0x8E: 0x017D, 0x91: 0x2018, 0x92: 0x2019, 0x93: 0x201C,
  0x94: 0x201D, 0x95: 0x2022, 0x96: 0x2013, 0x97: 0x2014,
  0x98: 0x02DC, 0x99: 0x2122, 0x9A: 0x0161, 0x9B: 0x203A,
  0x9C: 0x0153, 0x9E: 0x017E, 0x9F: 0x0178,
};

/// Decodes the raw bytes of one PDF text string ( lot 219 ): the
/// producers mix encodings and the naive ones answer UTF-16BE
/// without its byte order mark ( every latin unit begins with a
/// zero byte, the latin1 read of the panel shows one tofu box per
/// letter ), UTF-16LE, naive UTF-8 bytes escaped octal by octal (
/// the latin1 read shows mojibake ) or the plain PDFDocEncoding of
/// always. The strict UTF-8 pass refuses a true latin1 string ( an
/// isolated 0xE9 walks to the latin1 floor, its WinAnsi glyphs ride
/// along ), the plausibility pass of the unmarked UTF-16 asks the
/// zero bytes of the latin units, and the sanitizer drops the
/// unprintable code points ( the C0 and C1 controls, the lone
/// surrogates ): the panel never shows a tofu box again. Lot 248
/// adds the script ranges: the unmarked UTF-16 of the CJK, Hangul
/// and Arabic producers decodes clean too.
String decodePdfTextBytes(List<int> bytes) {
  if (bytes.isEmpty) return '';
  if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
    return _sanitize(_utf16String(bytes, 2, bigEndian: true));
  }
  if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
    return _sanitize(_utf16String(bytes, 2, bigEndian: false));
  }
  if (_utf16Plausible(bytes, bigEndian: true)) {
    return _sanitize(_utf16String(bytes, 0, bigEndian: true));
  }
  if (_utf16Plausible(bytes, bigEndian: false)) {
    return _sanitize(_utf16String(bytes, 0, bigEndian: false));
  }
  /* lot 248: the non latin scripts ( CJK, Hangul, Arabic, Hebrew,
     Greek, Cyrillic, Thai ) carry no zero high byte, the latin
     plausibility never answers for them: a unit in a known script
     range counts as plausible too, the unmarked UTF-16BE of a
     Chinese producer decodes clean */
  if (_utf16ScriptPlausible(bytes, bigEndian: true)) {
    return _sanitize(_utf16String(bytes, 0, bigEndian: true));
  }
  if (_utf16ScriptPlausible(bytes, bigEndian: false)) {
    return _sanitize(_utf16String(bytes, 0, bigEndian: false));
  }
  try {
    return _sanitize(utf8.decode(bytes));
  } catch (_) {
    return _sanitize(latin1.decode(bytes));
  }
}

/// Reads the UTF-16 code units of [bytes] from [start]: the pairs
/// of the big endian walk or the little one, the surrogate pairs
/// ride as they come.
String _utf16String(List<int> bytes, int start,
    {required bool bigEndian}) {
  final units = <int>[];
  for (var k = start; k + 1 < bytes.length; k += 2) {
    units.add(bigEndian
        ? bytes[k] * 256 + bytes[k + 1]
        : bytes[k + 1] * 256 + bytes[k]);
  }
  return String.fromCharCodes(units);
}

/// Tells whether [bytes] reads as an unmarked UTF-16 text of the
/// [bigEndian] walk: the high byte of most latin units answers
/// zero and every unit stays printable ( the odd length, the
/// control units and the lone surrogates of a binary chunk refuse
/// the read ).
bool _utf16Plausible(List<int> bytes, {required bool bigEndian}) {
  if (bytes.length < 4 || bytes.length.isOdd) return false;
  final pairs = bytes.length ~/ 2;
  var zerosHigh = 0;
  for (var k = 0; k + 1 < bytes.length; k += 2) {
    final hi = bigEndian ? bytes[k] : bytes[k + 1];
    if (hi == 0) zerosHigh++;
  }
  /* latin text: at least two of three units read under 0x0100 */
  if (zerosHigh * 3 < pairs * 2) return false;
  for (var k = 0; k + 1 < bytes.length; k += 2) {
    final u = bigEndian
        ? bytes[k] * 256 + bytes[k + 1]
        : bytes[k + 1] * 256 + bytes[k];
    if (u == 0) return false;
    if (u < 0x20 && u != 9 && u != 10 && u != 13) return false;
    if (u >= 0x7F && u <= 0x9F) return false;
    if (u == 0xFFFE || u == 0xFFFF) return false;
    if (u >= 0xD800 && u <= 0xDFFF) {
      /* a surrogate pair walks, a lone one refuses */
      if (u >= 0xDC00) return false;
      if (k + 3 >= bytes.length) return false;
      final lo = bigEndian
          ? bytes[k + 2] * 256 + bytes[k + 3]
          : bytes[k + 3] * 256 + bytes[k + 2];
      if (lo < 0xDC00 || lo > 0xDFFF) return false;
      k += 2;
    }
  }
  return true;
}

/// True when [bytes] reads as an unmarked UTF-16 text of a non
/// latin script ( lot 248 ): every unit falls in a known script
/// range and stays printable. The CJK ideograph range collides
/// with the pairs of the printable ASCII ( "Erin" read little
/// endian answers two ideographs ): a stream of ideographs
/// without one high byte stays a latin text.
bool _utf16ScriptPlausible(List<int> bytes, {required bool bigEndian}) {
  if (bytes.length < 4 || bytes.length.isOdd) return false;
  var ideographs = false;
  for (var k = 0; k + 1 < bytes.length; k += 2) {
    final u = bigEndian
        ? bytes[k] * 256 + bytes[k + 1]
        : bytes[k + 1] * 256 + bytes[k];
    if (u == 0) return false;
    if (u < 0x20 && u != 9 && u != 10 && u != 13) return false;
    if (!_inScriptRange(u)) return false;
    if (u >= 0x4E00 && u <= 0x9FFF) ideographs = true;
  }
  /* the ideographs of a real CJK stream ride high bytes, a pure
     ASCII stream never does */
  if (!ideographs) return true;
  for (final b in bytes) {
    if (b >= 0x80) return true;
  }
  return false;
}

/// The known script ranges of the non latin texts ( lot 248,
/// lot 249 ): Greek, Cyrillic, Hebrew, Arabic, Devanagari,
/// Bengali, Thai, Myanmar, Hiragana, Katakana, the CJK
/// ideographs and the Hangul syllables. The 63 languages of the
/// web site read covered: the 41 latin ones walk the latin
/// heuristic of the lot 219, the 22 others these ranges.
bool _inScriptRange(int u) {
  return (u >= 0x0370 && u <= 0x03FF) || /* Greek */
      (u >= 0x0400 && u <= 0x04FF) || /* Cyrillic */
      (u >= 0x0590 && u <= 0x05FF) || /* Hebrew */
      (u >= 0x0600 && u <= 0x06FF) || /* Arabic */
      (u >= 0x0900 && u <= 0x097F) || /* Devanagari */
      (u >= 0x0980 && u <= 0x09FF) || /* Bengali ( lot 249 ) */
      (u >= 0x0E00 && u <= 0x0E7F) || /* Thai */
      (u >= 0x1000 && u <= 0x109F) || /* Myanmar ( lot 249 ) */
      (u >= 0x3040 && u <= 0x30FF) || /* kana */
      (u >= 0x4E00 && u <= 0x9FFF) || /* CJK ideographs */
      (u >= 0xAC00 && u <= 0xD7AF); /* Hangul syllables */
}

/// Drops the unprintable code points of [s] ( the C0 and C1
/// controls but the tab, the line feed and the carriage return ),
/// maps the WinAnsi glyphs of the C1 slot and keeps the surrogate
/// pairs whole ( a lone one tofu boxes the panel ): the fast path
/// answers the string itself, the rebuild walks once.
String _sanitize(String s) {
  var clean = true;
  var i = 0;
  while (i < s.length) {
    final c = s.codeUnitAt(i);
    if (_unitOkAt(s, i)) {
      i += _isHighSurrogate(c) ? 2 : 1;
      continue;
    }
    clean = false;
    break;
  }
  if (clean) return s;
  final out = StringBuffer();
  i = 0;
  while (i < s.length) {
    final c = s.codeUnitAt(i);
    if (_unitOkAt(s, i)) {
      out.writeCharCode(c);
      if (_isHighSurrogate(c)) {
        out.writeCharCode(s.codeUnitAt(i + 1));
        i += 2;
      } else {
        i++;
      }
      continue;
    }
    final g = _kC1ToGlyph[c];
    if (g != null) out.writeCharCode(g);
    i++;
  }
  return out.toString();
}

/// One code unit of [s] at [i] reads printable: the C1 slot rides
/// through its WinAnsi glyphs, a high surrogate asks its low
/// partner, a lone surrogate and the controls refuse.
bool _unitOkAt(String s, int i) {
  final c = s.codeUnitAt(i);
  if (_isHighSurrogate(c)) {
    return i + 1 < s.length && _isLowSurrogate(s.codeUnitAt(i + 1));
  }
  if (_isLowSurrogate(c)) return false;
  return _printableUnit(c);
}

bool _isHighSurrogate(int c) => c >= 0xD800 && c <= 0xDBFF;

bool _isLowSurrogate(int c) => c >= 0xDC00 && c <= 0xDFFF;

bool _printableUnit(int c) {
  if (c == 9 || c == 10 || c == 13) return true;
  if (c >= 0x20 && c < 0x7F) return true;
  /* the C1 slot ( 0x7F-0x9F ) answers the WinAnsi glyphs of the
     sanitizer, the plane above the A0 stays */
  if (c >= 0xA0 && c <= 0xFFFD) return true;
  return false;
}
