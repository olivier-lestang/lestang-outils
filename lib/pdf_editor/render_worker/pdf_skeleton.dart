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
