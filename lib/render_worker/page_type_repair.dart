/* PageTypeRepair ( lot 255, the walk of lot 303 widened ): the
   page types a producer writes as strings, repaired before the
   reads that matter. The bisect of the lot 254 named the first
   culprit: PDF-XChange 11 writes the /Type of an annotated page
   as a LITERAL STRING, (Page) instead of the /Page name, and
   pdfium then rejects the whole page dictionary ( the page
   answers the default size of 612x792 and no render, the other
   readers display everything ). The lot 303 named the second:
   our own save of the lot 302, the parser read every name as a
   String, wrote /Type (Page) in the MIDDLE of the rewritten
   dictionaries ( other keys follow, the repair of before asked
   the closing brace ) and the /ProcSet array in strings,
   [ (PDF) (Text) (ImageC) ]. The repair walks BEFORE the worker
   opens, BEFORE the assembler feeds pdfium and BEFORE the
   stamper parses: a page that reads right the first time needs
   no retry and no stale cache. The loose objects ride a
   same-length patch ( (Page) and /Page with its padding share
   their bytes, (PDF) and /PDF the same, no offset ever moves ),
   the page types hidden inside the compressed object streams
   ride an incremental update ( the stream inflates, the broken
   object lifts out whole, the string becomes the name and the
   object answers again, loose, at the end of the file ). The
   patch never touches a bare string: the grammar of the literal
   strings escapes the parens a string draws, the needle never
   matches a legal drawing. The walk rides a plain byte search:
   a healthy file never even decodes. The original of the user
   NEVER walks through here: the worker feeds the copy of the
   sandbox alone, the tasks feed their own copy.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io' show ZLibDecoder;
import 'dart:typed_data' show BytesBuilder, Uint8List;

/// The broken markers and the same-length replacements: the
/// string (Page) and the name /Page with the whitespace that
/// closes it share their bytes, (PDF) and /PDF the same, the
/// patch of the loose objects never moves an offset. The type
/// rides ANYWHERE its dictionary wears it ( the save of the lot
/// 302 wrote it in the middle, other keys follow ), the /ProcSet
/// array answers the grammar of the names again.
final RegExp _kBrokenType =
    RegExp(r'/Type \((Page|Pages|Annot|Catalog|XRef)\)');
final RegExp _kProcSetArray = RegExp(r'/ProcSet\s*\[[^\]]*\]');
final RegExp _kProcSetName =
    RegExp(r'\((PDF|Text|ImageB|ImageC|ImageI)\)');

/// The PDF whitespace: the six delimiters of the keyword grammar
/// ( the rules of the lot 217 ).
bool _isPdfWhitespace(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

/// Tells whether the word 'stream' at [k] opens a stream.
bool _opensStream(String raw, int k) {
  if (k == 0) return true;
  final c = raw.codeUnitAt(k - 1);
  return _isPdfWhitespace(c) || c == 62; /* '>' */
}

/// The start of the object that carries the stream at [k].
int _objectStart(String raw, int k) {
  final objK = raw.lastIndexOf('obj', k);
  if (objK >= 0 && k - objK < 4096) return objK + 3;
  return k > 2048 ? k - 2048 : 0;
}

/// The declared /Length of the dictionary [window] before a
/// stream, null when the length rides an indirect reference or
/// when the dictionary tells none.
int? _declaredLength(String window) {
  int? direct;
  for (final m in RegExp(r'/Length\s+(\d+)(\s+\d+\s+R)?')
      .allMatches(window)) {
    if (m.group(2) != null) return null; /* indirect reference */
    direct = int.tryParse(m.group(1)!);
  }
  return direct;
}

/// The last /Size, /Root and offset of the xref of [raw]: the
/// trailer of the update chains on them. A file without a
/// readable root answers null, the repair stays silent.
({int size, String root, int prev})? _lastXref(String raw) {
  int? off;
  for (final m in RegExp(r'startxref\s+(\d+)').allMatches(raw)) {
    off = int.parse(m.group(1)!);
  }
  if (off == null || off < 0 || off >= raw.length) return null;
  final window = raw.substring(off);
  final size = RegExp(r'/Size\s+(\d+)').firstMatch(window);
  final root = RegExp(r'/Root\s+(\d+\s+0\s+R)').firstMatch(window);
  if (size == null || root == null) return null;
  return (
    size: int.parse(size.group(1)!),
    root: root.group(1)!,
    prev: off,
  );
}

/// The [text] with every broken marker repaired: a string a
/// producer wrote where a name belongs becomes the name with its
/// padding, the /ProcSet arrays answer the grammar again, the
/// rest of the text stays byte for byte.
String _repairText(String text) {
  var out = text.replaceAllMapped(
      _kBrokenType, (m) => '/Type /${m[1]!} ');
  out = out.replaceAllMapped(_kProcSetArray,
      (m) => m[0]!.replaceAllMapped(_kProcSetName, (n) => '/${n[1]!} '));
  return out;
}

/// Tells whether [text] carries a broken marker.
bool _carriesBrokenType(String text) {
  if (_kBrokenType.hasMatch(text)) return true;
  for (final m in _kProcSetArray.allMatches(text)) {
    if (m[0]!.contains('(')) return true;
  }
  return false;
}

/// Answers null when [bytes] carries no broken page type, else
/// the bytes of the repaired file: the loose page types ride a
/// same-length patch, the ones inside the object streams answer
/// loose in an appended incremental update. Pure, the tests feed
/// strings.
Uint8List? repairPageTypeStrings(Uint8List bytes) {
  /* the fast road: the healthy file never decodes, the plain
     search of the needles answers for the old files and the
     ones a producer never broke. The lot 303 widened the
     needles: the /Type the save of the lot 302 strung never
     meets the closing brace, the /ProcSet arrays ride the same
     patch */
  final plainHit = _bytesCarry(bytes, '/Type (Page') ||
      _bytesCarry(bytes, '/Type (Pages') ||
      _bytesCarry(bytes, '/Type (Annot') ||
      _bytesCarry(bytes, '/Type (Catalog') ||
      _bytesCarry(bytes, '/Type (XRef') ||
      _bytesCarry(bytes, '/ProcSet [ (') ||
      _bytesCarry(bytes, '/ProcSet[(');
  final stmHit = _bytesCarry(bytes, '/ObjStm');
  if (!plainHit && !stmHit) return null;
  final raw = latin1.decode(bytes);
  var out = bytes;
  var changed = false;
  if (plainHit && _carriesBrokenType(raw)) {
    /* the loose objects: the patch keeps every byte count, no
       offset moves, no xref ever needs the change */
    out = Uint8List.fromList(latin1.encode(_repairText(raw)));
    changed = true;
  }
  if (stmHit) {
    /* the broken pages inside the object streams answer loose,
       in an update appended at the end of the file */
    final lifted = _repairInsideObjectStreams(raw, out);
    if (lifted != null) return lifted;
  }
  return changed ? out : null;
}

/// The bytes any task feeds a parser or the engine: a healthy
/// file answers its own bytes, a broken one answers the repair.
/// The assembler, the stamper and the compressor call it before
/// they read, the same walk the worker owns at its open.
Uint8List repairPageTypeBytes(Uint8List bytes) =>
    repairPageTypeStrings(bytes) ?? bytes;

/// Tells whether [bytes] carries the [needle] as raw latin1: the
/// byte search of the fast road, no string ever builds.
bool _bytesCarry(Uint8List bytes, String needle) {
  final n = latin1.encode(needle);
  var i = bytes.indexOf(n[0]);
  while (i >= 0 && i <= bytes.length - n.length) {
    var hit = true;
    for (var j = 1; j < n.length; j++) {
      if (bytes[i + j] != n[j]) {
        hit = false;
        break;
      }
    }
    if (hit) return true;
    i = bytes.indexOf(n[0], i + 1);
  }
  return false;
}

/// Walks the object streams of the file, lifts the broken page
/// types hidden inside them, appends the repaired objects LOOSE
/// as one incremental update: the y8 control of the bisect proved
/// the page an update answers loose renders WITH its annotations,
/// and the stream itself never changes a byte. Null when no
/// stream carries the marker.
Uint8List? _repairInsideObjectStreams(String raw, Uint8List bytes) {
  /* the object number of every repaired body, the body itself */
  final lifted = <int, String>{};
  var pos = 0;
  while (true) {
    final k = raw.indexOf('stream', pos);
    if (k < 0) break;
    if (!_opensStream(raw, k)) {
      pos = k + 6;
      continue;
    }
    var a = k + 6;
    if (a < raw.length && raw.codeUnitAt(a) == 13) a++;
    if (a < raw.length && raw.codeUnitAt(a) == 10) a++;
    final w0 = _objectStart(raw, k);
    final window = raw.substring(w0, k);
    final len = _declaredLength(window);
    int contentEnd;
    if (len != null && a + len <= raw.length) {
      contentEnd = a + len;
      pos = contentEnd;
    } else {
      final word = raw.indexOf('endstream', a);
      if (word < 0) break;
      contentEnd = word;
      pos = word + 9;
    }
    if (!window.contains('/ObjStm')) continue;
    final n = RegExp(r'/N\s+(\d+)').firstMatch(window);
    final first = RegExp(r'/First\s+(\d+)').firstMatch(window);
    if (n == null || first == null) continue;
    List<int> plain;
    try {
      plain = ZLibDecoder().convert(bytes.sublist(a, contentEnd));
    } catch (_) {
      continue; /* a broken stream walks as it lies, untouched */
    }
    final text = latin1.decode(plain);
    for (final e in _liftBrokenBodies(text,
        int.parse(n.group(1)!), int.parse(first.group(1)!))) {
      lifted[e.$1] = e.$2;
    }
  }
  if (lifted.isEmpty) return null;
  final xref = _lastXref(raw);
  if (xref == null) return null;
  final nums = lifted.keys.toList()..sort();
  final out = BytesBuilder()
    ..add(bytes)
    ..addByte(10); /* the update opens on a fresh line */
  final offsets = <int, int>{};
  for (final objNum in nums) {
    offsets[objNum] = out.length;
    out.add(latin1
        .encode('$objNum 0 obj\n${lifted[objNum]}\nendobj\n'));
  }
  final startxref = out.length;
  out.add(latin1.encode('xref\n'));
  for (final objNum in nums) {
    out.add(latin1.encode('$objNum 1\n'
        '${offsets[objNum]!.toString().padLeft(10, '0')} '
        '00000 n \n'));
  }
  out.add(latin1.encode(
      'trailer\n<< /Size ${xref.size} /Root ${xref.root} '
      '/Prev ${xref.prev} >>\nstartxref\n$startxref\n%%EOF'));
  return out.toBytes();
}

/// The repaired bodies of the objects of one inflated object
/// stream: the header table of the stream names every object by
/// number and offset, the bodies that carry the broken marker
/// answer whole, repaired. The table reads N pairs of integers
/// before the /First byte, an offset counts from there.
Iterable<(int, String)> _liftBrokenBodies(
    String text, int n, int first) {
  final pairs = <(int, int)>[];
  final pairRe = RegExp(r'(\d+)\s+(\d+)');
  for (final m in pairRe.allMatches(text)) {
    if (pairs.length >= n || m.start >= first) break;
    pairs.add((int.parse(m.group(1)!), int.parse(m.group(2)!)));
  }
  if (pairs.length != n) return const [];
  final out = <(int, String)>[];
  for (var i = 0; i < pairs.length; i++) {
    final start = first + pairs[i].$2;
    final end = i + 1 < pairs.length
        ? first + pairs[i + 1].$2
        : text.length;
    if (start < first || end < start || end > text.length) {
      continue;
    }
    final body = text.substring(start, end).trimRight();
    if (!_carriesBrokenType(body)) continue;
    out.add((pairs[i].$1, _repairText(body)));
  }
  return out;
}
