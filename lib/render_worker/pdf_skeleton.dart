/* PdfSkeleton ( lot 217, R2 ): the structural text of a PDF, the
   fix of the false positives of the trust panel. The lots before
   scanned the latin1 bytes of the whole file plus the inflated
   content streams, and the markers are searched as substrings:
   the base64 of an embedded file, the bytes of a font, the payload
   of an image answered the three letters of a false /JS, one file
   in four of the real corpus read an alert it never carried ( the
   trigramtes base64 of a manual of Shanghai lit the snackbar at
   every open ). The skeleton walks the structural text alone:
   every stream CONTENT dies at its boundary ( bounded by the
   declared /Length, the word endstream inside a content never
   truncates the walk ), the dictionaries stay, and the OBJECT
   STREAMS ride inflated ( the dictionaries of the modern files
   live inside them, the lot 219 keeps their titles ). The marker
   that survives walks in a true dictionary: no alert without a
   real key, a scan 2.3x faster and half the memory of the lots
   before ( no font, no image, no page content walks through the
   inflating anymore ). Pure Dart, the zlib stays in memory, the
   tests feed strings.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io' show ZLibDecoder;

/// The PDF whitespace: the six delimiters of the keyword grammar.
bool _isPdfWhitespace(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

/// Tells whether the word 'stream' at [k] opens a stream: the
/// keyword walks after a whitespace or the '>' that closes the
/// dictionary ( the producers of the Adobe world write '>>stream'
/// with no blank, the real corpus of the lot 217 proved it ), the
/// tail of another word ( the 'endstream' of a content, a name
/// like /BaseStream ) never opens one.
bool _opensStream(String raw, int k) {
  if (k == 0) return true;
  final c = raw.codeUnitAt(k - 1);
  return _isPdfWhitespace(c) || c == 62; /* '>' */
}

/// The start of the object that carries the stream at [k]: the
/// last object boundary before the keyword, a bounded walk back (
/// the word 'obj' inside the content of a previous stream never
/// drags the window far ).
int _objectStart(String raw, int k) {
  final objK = raw.lastIndexOf('obj', k);
  if (objK >= 0 && k - objK < 4096) return objK + 3;
  return k > 2048 ? k - 2048 : 0;
}

/// The declared /Length of the dictionary [window] before a
/// stream, null when the length rides an indirect reference ( the
/// number of the object would read as a byte count ) or when the
/// dictionary tells none. The /Length1 of a font walks by: its
/// digit follows the name without a whitespace, the grammar of
/// the pattern never sees it.
int? _declaredLength(String window) {
  int? direct;
  for (final m in RegExp(r'/Length\s+(\d+)(\s+\d+\s+R)?')
      .allMatches(window)) {
    if (m.group(2) != null) return null; /* indirect reference */
    direct = int.tryParse(m.group(1)!);
  }
  return direct;
}

/// The skeleton of a PDF ( lot 217, R2 ): [raw] is the latin1 text
/// of the file, [bytes] its bytes, the answer is the structural
/// text the trust panel scans. Every stream content dies at its
/// boundary, the object streams ride inflated ( a broken or an
/// uncompressed one walks as its raw text ), everything else
/// stays as it lies.
String pdfSkeleton(String raw, List<int> bytes) {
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
    out.write(raw.substring(pos, k + 6));
    final window = raw.substring(_objectStart(raw, k), k);
    final len = _declaredLength(window);
    int contentEnd;
    if (len != null && a + len <= raw.length) {
      /* the declared length bounds the content: the word
         'endstream' inside a payload never truncates the walk */
      contentEnd = a + len;
      pos = contentEnd;
    } else {
      final word = raw.indexOf('endstream', a);
      if (word < 0) {
        /* no end marker: the rest of the file is content */
        pos = raw.length;
        break;
      }
      contentEnd = word;
      pos = word + 9;
    }
    if (window.contains('/ObjStm')) {
      /* the dictionaries of the modern files ride inside the
         object streams: inflate, a broken flate walks as its raw
         text, the walk never dies */
      try {
        out.write(
            latin1.decode(ZLibDecoder().convert(bytes.sublist(a, contentEnd))));
      } catch (_) {
        try {
          out.write(raw.substring(a, contentEnd));
        } catch (_) {
          /* a window past the end never reaches the scanner */
        }
      }
    }
  }
  return out.toString();
}

/// The scan window of the trust panel ( lot 250, R7 ): the head
/// of the file and its tail answer the structural markers, the
/// middle walks only while the file stays small. The trailer at
/// the end of the file carries the /Encrypt dictionary, the tail
/// keeps its detection honest on the giant files.
const int kScanHeadBytes = 8 * 1024 * 1024;
const int kScanTailBytes = 64 * 1024;

/// The bytes the trust panel scans ( lot 250 ): the whole file
/// while it stays under head + tail, else the head plus the tail
/// ( the trailer rides in the tail, the /Encrypt detection of the
/// giant files stays ). The measured corpus of 682 real PDFs
/// answers the same verdicts capped and whole.
List<int> scanWindow(List<int> bytes,
    {int head = kScanHeadBytes, int tail = kScanTailBytes}) {
  if (bytes.length <= head + tail) return bytes;
  return [...bytes.sublist(0, head), ...bytes.sublist(bytes.length - tail)];
}

/* -------------------------------------------------------------- *
 *  lot 460: the window reaches the cross-reference section.       *
 * -------------------------------------------------------------- */

/// The ceiling a tail dragged to the cross-reference section may
/// reach: a damaged `startxref` never buys a window the size of
/// the file.
const int kScanXrefMaxBytes = 16 * 1024 * 1024;

/// The offset the last `startxref` of the file names, read on its
/// last two kilobytes. Null when the tail carries none ( a
/// truncated file ) or a number that points outside the file.
int? startxrefOf(List<int> bytes, {int window = 2048}) {
  if (bytes.isEmpty) return null;
  final from = bytes.length > window ? bytes.length - window : 0;
  final text = latin1.decode(bytes.sublist(from));
  String? last;
  for (final m in RegExp(r'startxref\s+(\d+)').allMatches(text)) {
    last = m.group(1);
  }
  if (last == null) return null;
  final n = int.tryParse(last);
  if (n == null || n < 0 || n >= bytes.length) return null;
  return n;
}

/// The bytes the trust panel scans, with the cross-reference
/// section kept ( lot 460 ). A giant file saved by Foxit carries an
/// xref STREAM, and the dictionary of that stream, the one that
/// names /Encrypt and /ID, sits BEFORE its compressed entries: on a
/// scan of 477 pages those entries alone outgrow the 64 KiB tail of
/// the lot 250. The file then read "not encrypted", no password
/// dialog opened, and pdfium, the only reader left, refused the
/// AES-GCM file while the four RestrictedOpen ones asked a password
/// nobody ever sent.
List<int> scanWindowToXref(List<int> bytes,
    {int head = kScanHeadBytes,
    int tail = kScanTailBytes,
    int maxTail = kScanXrefMaxBytes}) {
  final base = scanWindow(bytes, head: head, tail: tail);
  if (identical(base, bytes)) return bytes;
  final xref = startxrefOf(bytes);
  if (xref == null || xref < head) return base;
  var from = bytes.length - tail;
  if (xref < from) from = xref;
  if (bytes.length - from > maxTail) from = bytes.length - maxTail;
  if (from <= head) return bytes;
  return [...bytes.sublist(0, head), ...bytes.sublist(from)];
}

/// The skeleton of the /Encrypt object the trailer names, read at
/// its place ( lot 460 ). The dictionary above names `N G R`; the
/// object itself lies BEFORE the cross-reference section, where the
/// window stops. The search walks back from that section in slices
/// of four megabytes, so a huge file pays a few megabytes of
/// comparison and never a decode of the whole. Null when the
/// skeleton names no reference ( an inline dictionary needs no
/// second read ) or when no header answers.
String? encryptObjectSkeleton(List<int> bytes, String skeleton,
    {int slice = 4 * 1024 * 1024, int keep = 8192}) {
  final m = RegExp(r'/Encrypt\s+(\d+)\s+(\d+)\s+R')
      .firstMatch(skeleton);
  if (m == null) return null;
  final header = '${m.group(1)} ${m.group(2)} obj'.codeUnits;
  final xref = startxrefOf(bytes);
  var to = xref == null ? bytes.length : xref;
  while (true) {
    final from = to > slice ? to - slice : 0;
    var at = -1;
    for (var i = to - header.length; i >= from; i--) {
      var same = true;
      for (var k = 0; k < header.length; k++) {
        if (bytes[i + k] != header[k]) {
          same = false;
          break;
        }
      }
      if (same) {
        at = i;
        break;
      }
    }
    if (at >= 0) {
      final end = at + keep > bytes.length ? bytes.length : at + keep;
      final piece = bytes.sublist(at, end);
      return pdfSkeleton(latin1.decode(piece), piece);
    }
    if (from == 0) return null;
    to = from + header.length;
  }
}

/* -------------------------------------------------------------- *
 *  lot 461: the crypt reference, read from the end of the file.  *
 * -------------------------------------------------------------- */

/// The bytes of the name `/Encrypt` ( lot 461 ): the crypt
/// dictionary of the giant files of Foxit lives where their trailer
/// names it, and neither the head nor the bounded tail of the lots
/// 250 and 460 reached that place.
const List<int> kEncryptMarker = [
  0x2F,
  0x45,
  0x6E,
  0x63,
  0x72,
  0x79,
  0x70,
  0x74,
];

/// The number of crypt references a walk back tries before it stops
/// ( lot 461 ): the trailer of the file, then the few decoys a
/// summary or an annotation may carry.
const int kCryptMarkerTries = 4;

/// The ceiling of a walk back for a crypt reference ( lot 461 ),
/// counted from the end of the file: a normal file answers on its
/// first slice, a damaged one never buys a decode of the whole.
const int kCryptBudgetBytes = 64 * 1024 * 1024;

/// True when the grammar `N G R` follows [i] ( lot 461 ): the name
/// of a real crypt dictionary rides an indirect reference. The
/// `/EncryptMetadata` of the modern files carries none, and the six
/// letters of a sentence never answer two numbers and the R.
bool _cryptReferenceAt(List<int> bytes, int i) {
  var k = i;
  while (k < bytes.length && _isPdfWhitespace(bytes[k])) {
    k++;
  }
  final first = k;
  while (k < bytes.length && bytes[k] >= 0x30 && bytes[k] <= 0x39) {
    k++;
  }
  if (k == first) return false;
  while (k < bytes.length && _isPdfWhitespace(bytes[k])) {
    k++;
  }
  final second = k;
  while (k < bytes.length && bytes[k] >= 0x30 && bytes[k] <= 0x39) {
    k++;
  }
  if (k == second) return false;
  while (k < bytes.length && _isPdfWhitespace(bytes[k])) {
    k++;
  }
  return k < bytes.length && bytes[k] == 0x52;
}

/// The offset of the [nth] crypt reference counted from the end of
/// [bytes] ( lot 461 ), null when [budget] bytes carry none. The
/// walk climbs the file by slices from its last byte: a normal file
/// answers on the first slice, and the caller reads the few
/// kilobytes around the answer, never the whole file.
int? cryptMarkerOf(List<int> bytes,
    {int nth = 0,
    int budget = kCryptBudgetBytes,
    int slice = 4 * 1024 * 1024}) {
  final found = <int>[];
  var to = bytes.length;
  var spent = 0;
  while (to > 0 && spent < budget) {
    final from = to > slice ? to - slice : 0;
    var at = bytes.indexOf(kEncryptMarker[0], from);
    while (at >= 0 && at + kEncryptMarker.length <= to) {
      var same = true;
      for (var k = 1; k < kEncryptMarker.length; k++) {
        if (bytes[at + k] != kEncryptMarker[k]) {
          same = false;
          break;
        }
      }
      if (same && _cryptReferenceAt(bytes, at + kEncryptMarker.length)) {
        found.add(at);
      }
      at = bytes.indexOf(kEncryptMarker[0], at + 1);
    }
    if (found.length > nth) {
      found.sort();
      return found[found.length - 1 - nth];
    }
    spent += to - from;
    to = from + kEncryptMarker.length;
  }
  return null;
}

/// The bytes around the crypt reference at [at] ( lot 461 ): wide
/// enough for a trailer and the dictionary that follows it, small
/// enough for a file of 173 MiB.
List<int> fragmentAround(List<int> bytes, int at, {int around = 8192}) {
  final from = at > around ? at - around : 0;
  final to = at + around >= bytes.length ? bytes.length : at + around;
  return bytes.sublist(from, to);
}
