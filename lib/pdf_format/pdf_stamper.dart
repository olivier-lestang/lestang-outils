/* The stamper of PDF files ( lot 172 ), shared by the render worker
   and the editor: the annotations of
   the organiser write INSIDE the file, as a true PDF, visible in
   every reader ( Acrobat, the browsers, the printers ). The
   engine of pdfium reads the pages but never writes them, so the
   stamper speaks the file format itself: it parses the cross
   reference chain ( the classic tables of the old files, the
   compressed streams of the modern ones ), reads the page tree,
   then APPENDS its own objects at the end of the file ( the
   incremental update of the ISO 32000: the original bytes never
   move, a reader that ignores the update still opens the
   original ). Every stamped page grows its /Contents into an
   array ( the original stream first, the stream of the marks
   under it ), its /Resources gains the base font of the texts
   ( LsF, a standard Helvetica no reader needs embedded ) and the
   soft state of the highlight ( LsGs, the multiply blend ). The
   stamper writes plain Dart: no plugin, no widget, the tests
   drive it from byte arrays. The lot 173 adds the fonts of the
   languages of the site: every embedded TrueType subset lands in
   the update as a Type0 font ( the glyphs read by their ids, the
   widths in the /W array, the file of the outlines in the
   FontFile2 stream ), the resources of the pages reference them
   beside the Helvetica. All under an MIT or related Apache
   license.
   The lot 236 adds the native annotations: readAnnots walks the
   /Annots arrays of the pages back into the model of pdf_annots,
   stampAnnots appends the new annotations as objects of the arrays
   ( each with its appearance stream, /AP /N ) through the same
   incremental update, and the removals rewrite the arrays without
   the dropped seats.
   Standard(s): ISO 32000 (incremental update, xref table).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:convert/convert.dart';

import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_fonts.dart';

/* one stamp: the page of the document ( 1-based, in the order of
   the pages of the file ) and the content stream to add under the
   original one */
class PdfStamp {
  final int page;
  final String content;
  const PdfStamp(this.page, this.content);
}

/* the stamper refuses the encrypted files: the organiser decrypts
   them first ( the pipeline of the export re-encodes the pages
   through pdfium before the stamp runs ) */
class PdfStampException implements Exception {
  final String message;
  const PdfStampException(this.message);
  @override
  String toString() => message;
}

/* an indirect reference of the file: the number and the generation
   of the object */
class PdfStampRef {
  final int num, gen;
  const PdfStampRef(this.num, this.gen);
  @override
  bool operator ==(Object other) =>
      other is PdfStampRef && other.num == num && other.gen == gen;
  @override
  int get hashCode => Object.hash(num, gen);
}

/* the info of one parsed file: the tests read it back to check a
   stamp, the organiser reads it never ( pdfium stays the reader
   of the app ) */
class PdfStampInfo {
  final bool encrypted;
  final int size;
  /* the object number of every page in the order of the tree, and
     the object numbers of the content streams of the LAST version
     of every page */
  final List<int> pageObjects;
  final Map<int, List<int>> contentObjects;
  const PdfStampInfo(this.encrypted, this.size, this.pageObjects,
      this.contentObjects);
}

/* the entry of the cross reference: the offset of a normal object
   ( type 1 ) or the seat of the object inside its stream ( type 2,
   the pair of the number of the object stream and the index of the
   object inside it ); the free entries never live here, the
   stamper never redefines a hole */
class _XRefEntry {
  final int offset, gen, objstmNum, index;
  const _XRefEntry(this.offset, this.gen, this.objstmNum, this.index);
}

/* one parsed stream object: the dictionary and the raw bytes of
   the data ( the flate decode inflates them when the reader asks
   for the content, the raw bytes stay for the offsets ) */
class _StreamObject {
  final Map<String, dynamic> dict;
  final Uint8List data;
  const _StreamObject(this.dict, this.data);
}

/* Reads one file: the cross reference chain of every update ( the
   last one first, the /Prev links back to the elders ), the
   trailer, the page tree. The reader accepts the classic tables
   ( "xref" ) and the compressed sections of the modern files
   ( /Type /XRef, the entries cut from the /W widths of the
   stream ), the object streams included. */
class _Pdf {
  final Uint8List b;
  final Map<int, _XRefEntry> xref = {};
  Map<String, dynamic> trailer = {};
  int size = 0;
  int lastXrefOffset = 0;
  bool encrypted = false;

  _Pdf(this.b);

  /* the object streams read once: the number of the stream to the
     objects parsed out of it */
  final Map<int, Map<int, dynamic>> _objstmCache = {};

  static _Pdf parse(Uint8List bytes) {
    final p = _Pdf(bytes);
    final start = _lastStartXref(bytes);
    if (start < 0) {
      throw const PdfStampException('startxref missing');
    }
    p.lastXrefOffset = start;
    var at = start;
    var guard = 0;
    while (at > 0 && guard++ < 64) {
      at = p._readXrefSection(at);
    }
    if (p.size == 0) {
      throw const PdfStampException('trailer missing');
    }
    p.encrypted = p.trailer.containsKey('Encrypt');
    return p;
  }

  /* the offset of the last startxref of the file: the updates
     chain their sections behind it */
  static int _lastStartXref(Uint8List b) {
    final from = b.length > 4096 ? b.length - 4096 : 0;
    for (var i = b.length - 9; i >= from; i--) {
      if (b[i] == 0x73 /* s */ &&
          String.fromCharCodes(b, i, i + 9) == 'startxref') {
        return _readIntAt(b, i + 9);
      }
    }
    return -1;
  }

  /* one integer written after the keyword, the blanks and the
     comments of the tail never count */
  static int _readIntAt(Uint8List b, int from) {
    var i = from;
    while (i < b.length && (b[i] == 0x20 || b[i] == 0x0a || b[i] == 0x0d ||
        b[i] == 0x09)) {
      i++;
    }
    var n = 0;
    var digits = 0;
    while (i < b.length && b[i] >= 0x30 && b[i] <= 0x39) {
      n = n * 10 + (b[i] - 0x30);
      i++;
      digits++;
    }
    return digits > 0 ? n : -1;
  }

  /* One section of the chain: the classic table answers "xref",
     the modern one opens a /Type /XRef object. The section returns
     the offset of the PREVIOUS one ( the /Prev of the trailer, or
     the /XRefStm of the hybrid files ), the last section keeps
     the trailer of the file. */
  int _readXrefSection(int at) {
    final t = _Tokenizer(b, at);
    t.skipBlanks();
    if (t.keywordIs('xref')) {
      /* the classic table: the subsections walk the entries as
         plain twenty byte lines */
      while (true) {
        t.skipBlanks();
        final first = t.readInt();
        final count = t.readInt();
        if (first < 0 || count < 0) break;
        t.skipBlanksAndEndOfLine();
        for (var i = 0; i < count; i++) {
          final off = t.readInt();
          final gen = t.readInt();
          final type = t.readByte();
          t.skipEndOfLine();
          if (type == 0x6e /* n */ && off > 0) {
            /* the newest section wins: the chain walks from the
               last update back to the elders, an older entry never
               overrides a younger one */
            xref.putIfAbsent(
                first + i, () => _XRefEntry(off, gen, 0, 0));
          }
        }
      }
      t.skipBlanks();
      if (!t.keywordIs('trailer')) {
        throw const PdfStampException('trailer missing');
      }
      final dict = t.parseValue();
      if (dict is! Map<String, dynamic>) {
        throw const PdfStampException('trailer broken');
      }
      _takeTrailer(dict);
      final prev = dict['Prev'];
      final hybrid = dict['XRefStm'];
      if (hybrid is int && hybrid > 0) {
        /* the hybrid files keep a second section in a stream: the
           entries of the object streams live there */
        _readXrefSection(hybrid);
      }
      return prev is int ? prev : 0;
    }

    /* the modern section: a stream object, its dictionary carries
       /W, /Index and /Prev, its data cuts the entries */
    final obj = _objectAt(at);
    if (obj is! _StreamObject) {
      throw const PdfStampException('xref broken');
    }
    final dict = obj.dict;
    final w = dict['W'];
    if (w is! List || w.length < 3) {
      throw const PdfStampException('xref widths broken');
    }
    final widths = [for (final x in w) x is int ? x : 0];
    final index = dict['Index'] is List
        ? [for (final x in dict['Index'] as List) x is int ? x : 0]
        : [0, sizeOf(dict)];
    final data = obj.data;
    var pos = 0;
    for (var pair = 0; pair + 1 < index.length; pair += 2) {
      final first = index[pair];
      final count = index[pair + 1];
      for (var i = 0; i < count; i++) {
        final type = _cutInt(data, pos, widths[0]);
        pos += widths[0];
        final f2 = _cutInt(data, pos, widths[1]);
        pos += widths[1];
        final f3 = _cutInt(data, pos, widths[2]);
        pos += widths[2];
        /* the newest section wins: the chain walks from the last
           update back to the elders, an older entry never
           overrides a younger one ( the classic table reads the
           same ) */
        if (type == 1) {
          xref.putIfAbsent(first + i, () => _XRefEntry(f2, f3, 0, 0));
        } else if (type == 2) {
          xref.putIfAbsent(first + i, () => _XRefEntry(0, 0, f2, f3));
        }
      }
    }
    _takeTrailer(dict);
    final prev = dict['Prev'];
    return prev is int ? prev : 0;
  }

  /* the trailer of the LAST section wins, the /Size keeps its
     highest value ( the updates only grow the file ) */
  void _takeTrailer(Map<String, dynamic> dict) {
    if (size == 0) {
      trailer = dict;
      final s = dict['Size'];
      if (s is int && s > size) size = s;
    }
    final s = dict['Size'];
    if (s is int && s > size) size = s;
  }

  static int sizeOf(Map<String, dynamic> dict) {
    final s = dict['Size'];
    return s is int ? s : 0;
  }

  /* one integer cut from the stream of a modern section, the
     widths of /W read big endian */
  static int _cutInt(Uint8List d, int pos, int width) {
    var n = 0;
    for (var i = 0; i < width; i++) {
      n = (n << 8) | d[pos + i];
    }
    return n;
  }

  /* One object of the file: the normal entries parse at their
     offset, the entries of the object streams read out of their
     parent ( read once, cached ). The generation never matters
     for the update, the stamper always writes generation 0. */
  dynamic _objectAt(int offset) {
    final t = _Tokenizer(b, offset);
    t.skipBlanks();
    final num = t.readInt();
    final gen = t.readInt();
    if (num < 0 || gen < 0 || !t.keywordIs('obj')) {
      throw const PdfStampException('object header broken');
    }
    t.skipBlanks();
    return _parseStreamOrValue(t);
  }

  dynamic object(int num) {
    final e = xref[num];
    if (e == null) return null;
    if (e.objstmNum > 0) {
      final objs = _objectStream(e.objstmNum);
      return objs[num];
    }
    return _objectAt(e.offset);
  }

  /* the objects of one object stream: the header counts the pairs
     ( number, offset ), the bodies start at /First */
  Map<int, dynamic> _objectStream(int num) {
    final cached = _objstmCache[num];
    if (cached != null) return cached;
    final obj = object(num);
    if (obj is! _StreamObject) {
      throw const PdfStampException('object stream broken');
    }
    final n = obj.dict['N'] is int ? obj.dict['N'] as int : 0;
    final first = obj.dict['First'] is int ? obj.dict['First'] as int : 0;
    final raw = obj.data;
    final t = _Tokenizer(raw, 0);
    final map = <int, dynamic>{};
    for (var i = 0; i < n; i++) {
      t.skipBlanks();
      final onum = t.readInt();
      final off = t.readInt();
      if (onum < 0 || off < 0) break;
      final bt = _Tokenizer(raw, first + off);
      map[onum] = _parseStreamOrValue(bt);
    }
    _objstmCache[num] = map;
    return map;
  }

  /* the body of one object: a dictionary follows into its stream
     when the keyword arrives, the plain values answer alone */
  dynamic _parseStreamOrValue(_Tokenizer t) {
    final v = t.parseValue();
    t.skipBlanks();
    if (v is Map<String, dynamic> && t.keywordIs('stream')) {
      t.skipEndOfLine();
      final start = t.at;
      var length = 0;
      final l = v['Length'];
      if (l is int) {
        length = l;
      } else if (l is PdfStampRef) {
        final lo = object(l.num);
        length = lo is int ? lo : 0;
      }
      late Uint8List data;
      var usedScan = false;
      if (length > 0 && start + length <= b.length) {
        data = Uint8List.sublistView(b, start, start + length);
        /* the /Length lies sometimes: the endstream keyword must
           sit right behind the data ( a blank or an end of line
           between them ), the scan takes over when it does not */
        var k = start + length;
        while (k < b.length &&
            (b[k] == 0x20 || b[k] == 0x0a || b[k] == 0x0d ||
                b[k] == 0x09)) {
          k++;
        }
        if (String.fromCharCodes(b, k, k + 9) != 'endstream') {
          usedScan = true;
        }
      } else {
        usedScan = true;
      }
      if (usedScan) {
        /* the fallback scans the keyword: the streams of the
           stamps never need it, the streams of the wild files
           sometimes do */
        final tail = String.fromCharCodes(b, start,
            b.length > start + 1 << 24 ? start + (1 << 24) : b.length);
        final end = tail.indexOf('endstream');
        if (end < 0) {
          throw const PdfStampException('stream end missing');
        }
        data = Uint8List.sublistView(b, start, start + end);
      }
      /* the flate decode inflates the data when the dictionary
         asks for it, the plain streams answer as they are */
      final filter = v['Filter'];
      if (filter == 'FlateDecode') {
        data = Uint8List.fromList(ZLibCodec().decode(data));
      } else if (filter is List && filter.contains('FlateDecode')) {
        data = Uint8List.fromList(ZLibCodec().decode(data));
      }
      return _StreamObject(v, data);
    }
    return v;
  }

  /* the pages of the tree, in order: the /Pages nodes walk their
     /Kids, the /Page leaves answer alone */
  List<int> _pageNumbers() {
    final root = trailer['Root'];
    if (root is! PdfStampRef) {
      throw const PdfStampException('root missing');
    }
    final rootDict = object(root.num);
    if (rootDict is! Map<String, dynamic>) {
      throw const PdfStampException('root broken');
    }
    final pagesRef = rootDict['Pages'];
    if (pagesRef is! PdfStampRef) {
      throw const PdfStampException('page tree missing');
    }
    final out = <int>[];
    _walkPages(pagesRef, out, 0);
    return out;
  }

  void _walkPages(PdfStampRef ref, List<int> out, int depth) {
    if (depth > 32) {
      throw const PdfStampException('page tree loops');
    }
    final node = object(ref.num);
    if (node is! Map<String, dynamic>) return;
    final kids = node['Kids'];
    if (kids is List) {
      for (final kid in kids) {
        if (kid is PdfStampRef) _walkPages(kid, out, depth + 1);
      }
    } else {
      out.add(ref.num);
    }
  }

  /* the dictionary of one page, read through the last version of
     the object chain ( the update of the stamper wins ) */
  Map<String, dynamic> pageDict(int pageNum) {
    final nums = _pageNumbers();
    if (pageNum < 1 || pageNum > nums.length) {
      throw const PdfStampException('page out of range');
    }
    final d = object(nums[pageNum - 1]);
    if (d is! Map<String, dynamic>) {
      throw const PdfStampException('page broken');
    }
    return d;
  }
}

/* the tokenizer of the file format: it walks the bytes, reads the
   names, the numbers, the strings, the dictionaries and the
   arrays, and answers the keywords of the structure */
class _Tokenizer {
  final Uint8List b;
  int at;
  _Tokenizer(this.b, this.at);

  bool get _blank =>
      at < b.length &&
      (b[at] == 0x20 || b[at] == 0x09 || b[at] == 0x0a ||
          b[at] == 0x0d || b[at] == 0x0c || b[at] == 0x00);

  void skipBlanks() {
    while (at < b.length) {
      if (_blank) {
        at++;
      } else if (b[at] == 0x25 /* % */) {
        while (at < b.length && b[at] != 0x0a && b[at] != 0x0d) {
          at++;
        }
      } else {
        break;
      }
    }
  }

  /* the entries of the classic tables end with an end of line, the
     two byte terminator never enters the numbers */
  void skipBlanksAndEndOfLine() {
    skipBlanks();
    if (at < b.length && (b[at] == 0x0d || b[at] == 0x0a)) {
      at++;
      if (at < b.length && b[at] == 0x0a && b[at - 1] == 0x0d) at++;
    }
  }

  void skipEndOfLine() {
    if (at < b.length && b[at] == 0x0d) at++;
    if (at < b.length && b[at] == 0x0a) at++;
  }

  /* one keyword: the letters match in place, the reader moves past
     them, a mismatch never moves ( the caller decides ) */
  bool keywordIs(String word) {
    skipBlanks();
    for (var i = 0; i < word.length; i++) {
      if (at + i >= b.length || b[at + i] != word.codeUnitAt(i)) {
        return false;
      }
    }
    at += word.length;
    return true;
  }

  int readByte() {
    skipBlanks();
    if (at >= b.length) return -1;
    return b[at++];
  }

  int readInt() {
    skipBlanks();
    var sign = 1;
    if (at < b.length && (b[at] == 0x2b || b[at] == 0x2d)) {
      if (b[at] == 0x2d) sign = -1;
      at++;
    }
    var n = 0;
    var digits = 0;
    while (at < b.length && b[at] >= 0x30 && b[at] <= 0x39) {
      n = n * 10 + (b[at] - 0x30);
      at++;
      digits++;
    }
    return digits > 0 ? sign * n : -1;
  }

  /* one value of the file: the dictionaries, the arrays, the
     names, the strings, the numbers and the references ( the
     "num gen R" triple reads as one reference ) */
  dynamic parseValue() {
    skipBlanks();
    if (at >= b.length) return null;
    final c = b[at];
    if (c == 0x3c /* < */) {
      if (at + 1 < b.length && b[at + 1] == 0x3c) return _readDict();
      return _readHexString();
    }
    if (c == 0x5b /* [ */) return _readArray();
    if (c == 0x2f /* / */) return _readName();
    if (c == 0x28 /* ( */) return _readString();
    if (c == 0x74 /* t */ &&
        String.fromCharCodes(b, at, at + 4) == 'true') {
      at += 4;
      return true;
    }
    if (c == 0x66 /* f */ &&
        String.fromCharCodes(b, at, at + 5) == 'false') {
      at += 5;
      return false;
    }
    if (c == 0x6e /* n */ &&
        String.fromCharCodes(b, at, at + 4) == 'null') {
      at += 4;
      return null;
    }
    /* the numbers read alone or as the first two words of a
       reference: the peek of the "R" keyword decides */
    final save = at;
    final first = _readNumber();
    if (first is int) {
      final peekGen = at;
      final gen = _readNumber();
      if (gen is int) {
        skipBlanks();
        if (at < b.length && b[at] == 0x52 /* R */) {
          at++;
          return PdfStampRef(first, gen);
        }
      }
      at = peekGen;
    }
    at = save;
    return _readNumber();
  }

  dynamic _readNumber() {
    skipBlanks();
    final start = at;
    while (at < b.length &&
        ((b[at] >= 0x30 && b[at] <= 0x39) ||
            b[at] == 0x2b || b[at] == 0x2d || b[at] == 0x2e)) {
      at++;
    }
    if (at == start) return -1;
    final s = String.fromCharCodes(b, start, at);
    if (s.contains('.')) return double.parse(s);
    return int.parse(s);
  }

  String _readName() {
    at++; /* the slash */
    final out = StringBuffer();
    while (at < b.length) {
      final c = b[at];
      if (c == 0x23 /* # */) {
        final hex = String.fromCharCodes(b, at + 1, at + 3);
        out.writeCharCode(int.parse(hex, radix: 16));
        at += 3;
      } else if (_blank || c == 0x2f || c == 0x3c || c == 0x3e ||
          c == 0x5b || c == 0x5d || c == 0x28 || c == 0x29) {
        break;
      } else {
        out.writeCharCode(c);
        at++;
      }
    }
    return out.toString();
  }

  String _readString() {
    at++; /* the opening parenthesis */
    final out = StringBuffer();
    var depth = 1;
    while (at < b.length) {
      final c = b[at];
      if (c == 0x5c /* \ */) {
        at++;
        if (at >= b.length) break;
        final e = b[at];
        if (e == 0x6e) {
          out.write('\n');
        } else if (e == 0x72) {
          out.write('\r');
        } else if (e == 0x74) {
          out.write('\t');
        } else if (e == 0x62) {
          out.writeCharCode(8);
        } else if (e == 0x66) {
          out.writeCharCode(12);
        } else if (e >= 0x30 && e <= 0x37) {
          /* the octal escape reads up to three digits */
          var o = 0;
          var digits = 0;
          while (at < b.length &&
              b[at] >= 0x30 &&
              b[at] <= 0x37 &&
              digits < 3) {
            o = o * 8 + (b[at] - 0x30);
            at++;
            digits++;
          }
          out.writeCharCode(o);
          continue;
        } else if (e == 0x0d || e == 0x0a) {
          /* the line continuation drops the end of line */
          at++;
          if (at < b.length && (b[at] == 0x0d || b[at] == 0x0a) &&
              b[at] != b[at - 1]) {
            at++;
          }
          continue;
        } else {
          out.writeCharCode(e);
        }
        at++;
      } else if (c == 0x28 /* ( */) {
        depth++;
        out.writeCharCode(c);
        at++;
      } else if (c == 0x29 /* ) */) {
        depth--;
        if (depth == 0) {
          at++;
          break;
        }
        out.writeCharCode(c);
        at++;
      } else {
        out.writeCharCode(c);
        at++;
      }
    }
    return out.toString();
  }

  String _readHexString() {
    at++; /* the opening bracket */
    final hex = StringBuffer();
    while (at < b.length && b[at] != 0x3e /* > */) {
      if ((b[at] >= 0x30 && b[at] <= 0x39) ||
          (b[at] >= 0x61 && b[at] <= 0x66) ||
          (b[at] >= 0x41 && b[at] <= 0x46)) {
        hex.writeCharCode(b[at]);
      }
      at++;
    }
    if (at < b.length) at++;
    final s = hex.toString();
    if (s.length.isOdd) return '0$s';
    return String.fromCharCodes([
      for (var i = 0; i + 1 < s.length; i += 2)
        int.parse(s.substring(i, i + 2), radix: 16)
    ]);
  }

  Map<String, dynamic> _readDict() {
    at += 2; /* the two opening brackets */
    final map = <String, dynamic>{};
    while (true) {
      skipBlanks();
      if (at + 1 < b.length && b[at] == 0x3e && b[at + 1] == 0x3e) {
        at += 2;
        return map;
      }
      if (at >= b.length) return map;
      if (b[at] != 0x2f /* / */) {
        /* the dictionaries hold names as keys, anything else breaks
           the read: the value parser stays honest */
        at++;
        continue;
      }
      final key = _readName();
      final before = at;
      map[key] = parseValue();
      if (at == before) at++;
    }
  }

  List<dynamic> _readArray() {
    at++; /* the opening bracket */
    final list = <dynamic>[];
    while (true) {
      skipBlanks();
      if (at < b.length && b[at] == 0x5d /* ] */) {
        at++;
        return list;
      }
      if (at >= b.length) return list;
      final before = at;
      list.add(parseValue());
      /* a stray byte never stalls the reader: the unknown moves
         on, the next token answers */
      if (at == before) at++;
    }
  }
}

/* Writes the incremental update of one file: the stamps arrive as
   ( page, content ), the pages count from 1 in the order of the
   page tree. The writer appends the stream objects, redefines the
   dictionaries of the stamped pages ( the same object numbers, the
   new offsets in the new section ), then closes with its own cross
   reference subsection and its trailer chained to the previous
   section through /Prev. The bytes of the original never move. */
Uint8List stampPdf(Uint8List src, List<PdfStamp> stamps,
    {List<PdfFontEmbed> embeds = const []}) {
  if (stamps.isEmpty) return src;
  final pdf = _Pdf.parse(src);
  if (pdf.encrypted) {
    throw const PdfStampException('encrypted pdf');
  }

  /* the pages of the tree, the stamps group by position */
  final pages = pdf._pageNumbers();
  final byPage = <int, String>{};
  for (final s in stamps) {
    if (s.page < 1 || s.page > pages.length) {
      throw const PdfStampException('page out of range');
    }
    byPage[s.page] = s.content;
  }

  /* the numbers of the new objects: the file grows after its
     highest number */
  var next = pdf.size;
  for (final e in pdf.xref.keys) {
    if (e >= next) next = e + 1;
  }
  final fontNum = next++;
  final gsNum = next++;
  final fontRef = PdfStampRef(fontNum, 0);
  final gsRef = PdfStampRef(gsNum, 0);

  /* the objects of every embedded font: the parent font of the
     Type0, its descendant, the descriptor, the stream of the
     outlines */
  final fontRefs = <String, PdfStampRef>{};
  final fontObjs = <_FontObjects>[];
  for (final embed in embeds) {
    final type0Num = next++;
    final cidNum = next++;
    final descNum = next++;
    final fileNum = next++;
    fontRefs[embed.key] = PdfStampRef(type0Num, 0);
    fontObjs.add(_FontObjects(embed, type0Num, cidNum, descNum,
        fileNum));
  }

  /* the work of every page: the redefined dictionary and the new
     stream object */
  final redefs = <int, Map<String, dynamic>>{};
  final newStreams = <int, String>{};
  for (final entry in byPage.entries) {
    final dict = Map<String, dynamic>.from(pdf.pageDict(entry.key));

    /* the contents of the page: the old streams keep their seat
       at the head of the array, the stream of the marks closes it */
    final old = dict['Contents'];
    final contents = <dynamic>[];
    if (old is PdfStampRef) {
      contents.add(old);
    } else if (old is List) {
      contents.addAll(old);
    }
    final contentNum = next++;
    contents.add(PdfStampRef(contentNum, 0));
    dict['Contents'] = contents;

    /* the resources of the page: the inheritance walks the
       parents ( the pages of the flat trees often keep none ),
       the font and the soft state join the existing dictionaries
       without touching the rest */
    var res = dict['Resources'];
    var resDict = <String, dynamic>{};
    if (res is Map<String, dynamic>) {
      resDict = Map<String, dynamic>.from(res);
    } else if (res is PdfStampRef) {
      final r = pdf.object(res.num);
      if (r is Map<String, dynamic>) resDict = Map<String, dynamic>.from(r);
    } else {
      /* the inheritance: the /Resources of the parent node feeds
         the pages that keep none */
      var parent = dict['Parent'];
      var guard = 0;
      while (parent is PdfStampRef && guard++ < 32) {
        final p = pdf.object(parent.num);
        if (p is! Map<String, dynamic>) break;
        final pr = p['Resources'];
        if (pr is Map<String, dynamic>) {
          resDict = Map<String, dynamic>.from(pr);
          break;
        } else if (pr is PdfStampRef) {
          final r = pdf.object(pr.num);
          if (r is Map<String, dynamic>) {
            resDict = Map<String, dynamic>.from(r);
            break;
          }
        }
        parent = p['Parent'];
      }
    }
    var fonts = resDict['Font'];
    var fontsDict = <String, dynamic>{};
    if (fonts is Map<String, dynamic>) {
      fontsDict = Map<String, dynamic>.from(fonts);
    } else if (fonts is PdfStampRef) {
      final f = pdf.object(fonts.num);
      if (f is Map<String, dynamic>) fontsDict = Map<String, dynamic>.from(f);
    }
    fontsDict['LsF'] = fontRef;
    for (final embed in embeds) {
      fontsDict[pdfFontResourceName(embed.key)] =
          fontRefs[embed.key];
    }
    resDict['Font'] = fontsDict;
    var extg = resDict['ExtGState'];
    var extgDict = <String, dynamic>{};
    if (extg is Map<String, dynamic>) {
      extgDict = Map<String, dynamic>.from(extg);
    } else if (extg is PdfStampRef) {
      final g = pdf.object(extg.num);
      if (g is Map<String, dynamic>) {
        extgDict = Map<String, dynamic>.from(g);
      }
    }
    extgDict['LsGs'] = gsRef;
    resDict['ExtGState'] = extgDict;
    dict['Resources'] = resDict;

    redefs[pages[entry.key - 1]] = dict;
    newStreams[contentNum] = entry.value;
  }

  /* the update writes itself: the objects first, the offsets of
     the section follow, the trailer closes the chain */
  final out = BytesBuilder(copy: false);
  out.add(src);
  final offsets = <int, int>{};
  void objectOut(int num, String body) {
    offsets[num] = out.length;
    out.add(utf8.encode('$num 0 obj\n$body\nendobj\n'));
  }

  /* the font of the texts: a base font, no embedding, the readers
     hold it since the first release of the format */
  objectOut(
      fontNum,
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica '
      '/Encoding /WinAnsiEncoding >>');

  /* the soft state of the highlight: the multiply blend washes the
     text under the colour, the alpha keeps it readable */
  objectOut(gsNum, '<< /Type /ExtGState /BM /Multiply /ca 0.4 >>');

  /* the embedded fonts: the Type0 reads the glyphs by their ids,
     the descendant carries the widths, the descriptor shows the
     metrics, the FontFile2 holds the subset of the outlines */
  for (final f in fontObjs) {
    final baseName = 'LsUB-${pdfFontResourceName(f.embed.key)}';
    final widths = StringBuffer('[');
    final gids = [...f.embed.gids]..sort();
    for (final gid in gids) {
      final w = f.embed.width1000[gid] ?? 0;
      widths.write('$gid $w ');
    }
    widths.write(']');
    final fileData =
        Uint8List.fromList(ZLibCodec(level: 9).encode(f.embed.ttf));
    final head =
        '<< /Length ${fileData.length} /Filter /FlateDecode '
        '/Length1 ${f.embed.ttf.length} >>\nstream\n';
    offsets[f.fileNum] = out.length;
    out.add(utf8.encode('${f.fileNum} 0 obj\n'));
    out.add(utf8.encode(head));
    out.add(fileData);
    out.add(utf8.encode('\nendstream\nendobj\n'));
    objectOut(
        f.descNum,
        '<< /Type /FontDescriptor /FontName /$baseName '
        '/Flags 4 /FontBBox [${f.embed.bbox1000.join(' ')}] '
        '/ItalicAngle 0 /Ascent ${f.embed.ascent1000} '
        '/Descent ${f.embed.descent1000} /CapHeight '
        '${f.embed.ascent1000} /StemV 80 /FontFile2 '
        '${f.fileNum} 0 R >>');
    objectOut(
        f.cidNum,
        '<< /Type /Font /Subtype /CIDFontType2 /BaseFont /$baseName '
        '/CIDSystemInfo << /Registry (Adobe) /Ordering (Identity) '
        '/Supplement 0 >> /FontDescriptor ${f.descNum} 0 R '
        '/CIDToGIDMap /Identity /DW 1000 /W $widths >>');
    objectOut(
        f.type0Num,
        '<< /Type /Font /Subtype /Type0 /BaseFont /$baseName '
        '/Encoding /Identity-H '
        '/DescendantFonts [${f.cidNum} 0 R] >>');
  }

  for (final e in newStreams.entries) {
    final data = utf8.encode(e.value);
    offsets[e.key] = out.length;
    final head = '<< /Length ${data.length} >>\nstream\n';
    out.add(utf8.encode('${e.key} 0 obj\n'));
    out.add(utf8.encode(head));
    out.add(data);
    out.add(utf8.encode('\nendstream\nendobj\n'));
  }

  for (final e in redefs.entries) {
    objectOut(e.key, _writeDict(e.value));
  }

  /* the cross reference subsections of the update: the redefined
     objects keep their number ( their old offsets die ), the new
     objects follow them, the entries rise in order */
  final xrefAt = out.length;
  final nums = [...redefs.keys, ...newStreams.keys, fontNum, gsNum,
    ...[for (final f in fontObjs) f.type0Num],
    ...[for (final f in fontObjs) f.cidNum],
    ...[for (final f in fontObjs) f.descNum],
    ...[for (final f in fontObjs) f.fileNum],
  ]..sort();
  final sections = <List<int>>[];
  var start = -2;
  var count = 0;
  for (final n in nums) {
    if (n != start + count) {
      if (count > 0) sections.add([start, count]);
      start = n;
      count = 0;
    }
    count++;
  }
  sections.add([start, count]);
  final buf = StringBuffer('xref\n');
  for (final s in sections) {
    buf.write('${s[0]} ${s[1]}\n');
    for (var n = s[0]; n < s[0] + s[1]; n++) {
      buf.write('${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n');
    }
  }
  buf.write('trailer\n<< /Size $next /Root ${_writeValue(pdf.trailer['Root'])}'
      ' /ID ${_trailerId(pdf.trailer, src)}'
      ' /Prev ${pdf.lastXrefOffset} >>\n');
  buf.write('startxref\n$xrefAt\n%%EOF\n');
  out.add(utf8.encode(buf.toString()));
  return out.toBytes();
}


/* The native annotations of one file ( lot 236 ): every object of
   the /Annots arrays of the pages, parsed back into the model of
   pdf_annots. */
List<PdfAnnot> readAnnots(Uint8List src) {
  final pdf = _Pdf.parse(src);
  final pages = pdf._pageNumbers();
  final out = <PdfAnnot>[];
  for (var i = 0; i < pages.length; i++) {
    final dict = pdf.pageDict(i + 1);
    final raw = dict['Annots'];
    final List<dynamic> seats;
    if (raw is PdfStampRef) {
      final o = pdf.object(raw.num);
      seats = o is List ? o : const [];
    } else if (raw is List) {
      seats = raw;
    } else {
      continue;
    }
    for (final e in seats) {
      if (e is! PdfStampRef) continue;
      final o = pdf.object(e.num);
      if (o is Map<String, dynamic>) {
        final a = annotFromParsedDict(o, page: i + 1);
        if (a != null) out.add(a);
      }
    }
  }
  return out;
}

/* The native annotations write themselves into the file ( lot 236 ),
   the same incremental update as the marks: every annotation lands
   as an object of the /Annots array of its page with its own
   appearance stream ( /AP /N ), so every reader renders it the
   same. [removeNums] drops the seats of the arrays ( the objects
   stay in the file, the arrays forget them ). */
Uint8List stampAnnots(Uint8List src, List<PdfAnnot> adds,
    {List<int> removeNums = const []}) {
  if (adds.isEmpty && removeNums.isEmpty) return src;
  final pdf = _Pdf.parse(src);
  if (pdf.encrypted) {
    throw const PdfStampException('encrypted pdf');
  }
  final pages = pdf._pageNumbers();
  final remove = removeNums.toSet();

  /* the pages the update touches: the pages of the additions and
     every page whose array holds a removal */
  final byPage = <int, List<PdfAnnot>>{};
  final touched = <int>{};
  for (final a in adds) {
    if (a.page < 1 || a.page > pages.length) {
      throw const PdfStampException('page out of range');
    }
    (byPage[a.page] ??= []).add(a);
    touched.add(a.page);
  }
  if (remove.isNotEmpty) {
    for (var i = 1; i <= pages.length; i++) {
      final dict = pdf.pageDict(i);
      final raw = dict['Annots'];
      final List<dynamic> seats;
      if (raw is PdfStampRef) {
        final o = pdf.object(raw.num);
        seats = o is List ? o : const [];
      } else if (raw is List) {
        seats = raw;
      } else {
        continue;
      }
      for (final e in seats) {
        if (e is PdfStampRef && remove.contains(e.num)) {
          touched.add(i);
          break;
        }
      }
    }
  }

  /* the numbers of the new objects: the file grows after its
     highest number */
  var next = pdf.size;
  for (final e in pdf.xref.keys) {
    if (e >= next) next = e + 1;
  }

  final redefs = <int, Map<String, dynamic>>{};
  final annotObjs = <int, String>{};
  final apObjs = <int, String>{};
  for (final page in touched) {
    final pageNum = pages[page - 1];
    final dict = Map<String, dynamic>.from(pdf.pageDict(page));
    final raw = dict['Annots'];
    List<dynamic> seats;
    if (raw is PdfStampRef) {
      final o = pdf.object(raw.num);
      seats = o is List ? List<dynamic>.from(o) : <dynamic>[];
    } else if (raw is List) {
      seats = List<dynamic>.from(raw);
    } else {
      seats = <dynamic>[];
    }
    seats = [
      for (final e in seats)
        if (e is PdfStampRef && !remove.contains(e.num)) e,
    ];
    for (final a in byPage[page] ?? const <PdfAnnot>[]) {
      final annotNum = next++;
      final apNum =
          a.subtype == PdfAnnotSubtype.link ? null : next++;
      if (apNum != null) apObjs[apNum] = buildAppearanceObject(a);
      annotObjs[annotNum] =
          annotObjectToPdf(a, pageNum: pageNum, apNum: apNum);
      seats.add(PdfStampRef(annotNum, 0));
    }
    dict['Annots'] = seats;
    redefs[pageNum] = dict;
  }

  /* the update writes itself: the appearance streams, the
     annotations, the redefined pages, then the cross reference
     chained to the previous one through /Prev */
  final out = BytesBuilder(copy: false);
  out.add(src);
  final offsets = <int, int>{};
  void objectOut(int num, String body) {
    offsets[num] = out.length;
    out.add(utf8.encode('$num 0 obj\n$body\nendobj\n'));
  }

  for (final e in apObjs.entries) {
    objectOut(e.key, e.value);
  }
  for (final e in annotObjs.entries) {
    objectOut(e.key, e.value);
  }
  for (final e in redefs.entries) {
    objectOut(e.key, _writeDict(e.value));
  }

  /* the cross reference subsections of the update */
  final xrefAt = out.length;
  final nums = [...redefs.keys, ...annotObjs.keys, ...apObjs.keys]
    ..sort();
  final sections = <List<int>>[];
  var start = -2;
  var count = 0;
  for (final n in nums) {
    if (n != start + count) {
      if (count > 0) sections.add([start, count]);
      start = n;
      count = 0;
    }
    count++;
  }
  sections.add([start, count]);
  final buf = StringBuffer('xref\n');
  for (final s in sections) {
    buf.write('${s[0]} ${s[1]}\n');
    for (var n = s[0]; n < s[0] + s[1]; n++) {
      buf.write(
          '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n');
    }
  }
  buf.write('trailer\n<< /Size $next /Root '
      '${_writeValue(pdf.trailer['Root'])}'
      ' /ID ${_trailerId(pdf.trailer, src)} /Prev '
      '${pdf.lastXrefOffset} >>\n');
  buf.write('startxref\n$xrefAt\n%%EOF\n');
  out.add(utf8.encode(buf.toString()));
  return out.toBytes();
}

/* the seats of one embedded font: the numbers the update gave
   to the font of the glyphs and its companions */
class _FontObjects {
  final PdfFontEmbed embed;
  final int type0Num, cidNum, descNum, fileNum;
  const _FontObjects(this.embed, this.type0Num, this.cidNum,
      this.descNum, this.fileNum);
}

/* Reads the structure of one file for the tests: the pages of the
   tree in order, the content streams of the last version of every
   page, the encryption flag of the trailer */
PdfStampInfo readPdfStampInfo(Uint8List bytes) {
  final pdf = _Pdf.parse(bytes);
  final pages = pdf._pageNumbers();
  final contents = <int, List<int>>{};
  for (final num in pages) {
    final dict = pdf.object(num);
    final list = <int>[];
    if (dict is Map<String, dynamic>) {
      final c = dict['Contents'];
      if (c is PdfStampRef) {
        list.add(c.num);
      } else if (c is List) {
        for (final x in c) {
          if (x is PdfStampRef) list.add(x.num);
        }
      }
    }
    contents[num] = list;
  }
  return PdfStampInfo(pdf.encrypted, pdf.size, pages, contents);
}

/* FNV-1a 64 bit over the bytes, the hex of sixteen digits */
String _fnvHex(List<int> bytes, int seed) {
  var h = 0xcbf29ce484222325 ^ seed;
  for (final b in bytes) {
    h ^= b;
    h = (h * 0x100000001b3) & 0xffffffffffffffff;
  }
  var s = h.toRadixString(16);
  while (s.length < 16) {
    s = '0$s';
  }
  return s;
}

/* One string of the /ID as the hex form of the file: the parser
   reads <...> into one char per byte, the writer answers <...> */
String _hexStr(String s) {
  final b = StringBuffer('<');
  for (final c in s.codeUnits) {
    b.write(c.toRadixString(16).padLeft(2, '0'));
  }
  b.write('>');
  return b.toString();
}

/* The /ID of the update trailer ( ISO 32000-1, 7.5.5: the file
   trailer carries the identifier, 7.5.6: the update keeps it ):
   the identity of the original file rides along, a file without
   one gets a fresh deterministic pair hashed from its bytes */
String _trailerId(Map<String, dynamic> trailer, Uint8List src) {
  final id = trailer['ID'];
  if (id is List && id.length >= 2 &&
      id[0] is String && id[1] is String) {
    return '[ ${_hexStr(id[0] as String)} ${_hexStr(id[1] as String)} ]';
  }
  return '[ <${_fnvHex(src, 0)}> <${_fnvHex(src, 0x5a17)}> ]';
}

/* the dictionary of one object back to the syntax of the file: the
   parser only reads what the writer writes back, the streams stay
   behind their references */
String _writeDict(Map<String, dynamic> dict) {
  final out = StringBuffer('<<');
  for (final e in dict.entries) {
    out.write(' /${_writeName(e.key)} ${_writeValue(e.value)}');
  }
  out.write(' >>');
  return out.toString();
}

/* one name of the file: the regular letters pass, the others
   escape in the # form of the specification */
String _writeName(String name) {
  final out = StringBuffer();
  for (final c in name.runes) {
    if (c >= 0x21 && c <= 0x7e && c != 0x23 && c != 0x25) {
      out.writeCharCode(c);
    } else if (c <= 0xff) {
      out.write('#${c.toRadixString(16).padLeft(2, '0')}');
    } else {
      /* the wide characters travel as their UTF-8 bytes, one
         #XX escape per byte ( ISO 32000-1, 7.3.5 ) */
      for (final byte in utf8.encode(String.fromCharCode(c))) {
        out.write('#${byte.toRadixString(16).padLeft(2, '0')}');
      }
    }
  }
  return out.toString();
}

/* one value of the file back to its syntax: the parser maps the
   values of Dart onto the tokens of the format, the numbers drop
   their tail */
String _writeValue(dynamic v) {
  if (v == null) return 'null';
  if (v is bool) return v ? 'true' : 'false';
  if (v is int) return '$v';
  if (v is double) {
    return v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(4);
  }
  if (v is String) {
    final out = StringBuffer('(');
    for (final c in v.runes) {
      if (c == 0x28 || c == 0x29 || c == 0x5c) {
        out.write('\\${String.fromCharCode(c)}');
      } else if (c == 0x0a) {
        out.write('\\n');
      } else if (c == 0x0d) {
        out.write('\\r');
      } else if (c == 0x09) {
        out.write('\\t');
      } else if (c < 0x20) {
        out.write('\\${c.toRadixString(8).padLeft(3, '0')}');
      } else if (c <= 0x7e) {
        out.writeCharCode(c);
      } else {
        /* the wide characters travel as their UTF-8 bytes in the
           literal escape: the parser reads them back the same */
        for (final byte in utf8.encode(String.fromCharCode(c))) {
          out.write('\\${byte.toRadixString(8).padLeft(3, '0')}');
        }
      }
    }
    out.write(')');
    return out.toString();
  }
  if (v is PdfStampRef) return '${v.num} ${v.gen} R';
  if (v is List) {
    final out = StringBuffer('[');
    for (final x in v) {
      out.write(' ${_writeValue(x)}');
    }
    out.write(' ]');
    return out.toString();
  }
  if (v is Map<String, dynamic>) return _writeDict(v);
  return 'null';
}

/* The stamp in a background isolate: the big files never freeze
   the interface thread, the compute of the organiser calls it */
Uint8List stampPdfTask(
    (Uint8List, List<PdfStamp>, List<PdfFontEmbed>) args) =>
    stampPdf(args.$1, args.$2, embeds: args.$3);

/* The annotations in a background isolate ( lot 239 ): the same
   shape as stampPdfTask, the annotations travel as maps, the
   objects rebuild inside the isolate. */
Uint8List stampAnnotsTask(
    (Uint8List, List<Map<String, dynamic>>, List<int>) args) {
  final adds = <PdfAnnot>[];
  for (final m in args.$2) {
    final a = PdfAnnot.fromMap(m);
    if (a != null) adds.add(a);
  }
  return stampAnnots(args.$1, adds, removeNums: args.$3);
}

/* lot 241: the raw signature dictionaries of the file: every
   object that carries a /ByteRange and a /Contents, the Contents
   re-encoded as hex ( the parser of the stamper reads the <...>
   as the decoded string, one char per byte ). */
List<Map<String, dynamic>> readSignaturesRaw(Uint8List src) {
  final pdf = _Pdf.parse(src);
  final out = <Map<String, dynamic>>[];
  for (final objNum in pdf.xref.keys) {
    final o = pdf.object(objNum);
    if (o is! Map<String, dynamic>) continue;
    final br = o['ByteRange'];
    final ct = o['Contents'];
    if (br is! List || br.length != 4 || ct is! String) continue;
    out.add({
      'num': objNum,
      'byteRange': [for (final x in br) x is num ? x.toInt() : 0],
      'contents': hex.encode(ct.codeUnits),
    });
  }
  return out;
}
