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
import 'package:crypto/crypto.dart';

import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_fonts.dart';
import 'package:lestang_outils/pdf_format/pdf_names.dart';

import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeBytes;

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

  /* lot 300: the span the raw body owns in the source file ( the
     bytes before the inflate, the /Length of the dictionary ), the
     compressed save of the rewrite copies them verbatim */
  final int srcStart;
  final int srcLen;
  const _StreamObject(this.dict, this.data,
      {this.srcStart = -1, this.srcLen = 0});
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

  /* lot 324: the /Info of the chain. The updates of the stamper
     append their own trailers ( the annots one drops the key ),
     the walk keeps the /Info of the newest section that carries
     one: the file of a save reads the dictionary its save wrote */
  PdfStampRef? info;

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
     highest value ( the updates only grow the file ). Lot 324:
     the /Info keeps the newest section that carries one, the
     sections walk newest first, the first one seen wins */
  void _takeTrailer(Map<String, dynamic> dict) {
    if (size == 0) {
      trailer = dict;
      final s = dict['Size'];
      if (s is int && s > size) size = s;
    }
    final s = dict['Size'];
    if (s is int && s > size) size = s;
    final i = dict['Info'];
    if (info == null && i is PdfStampRef) info = i;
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

  /* the PNG predictors of /DecodeParms: every row of the data
     opens with its filter byte ( 0 none, 1 sub, 2 up, 3 average,
     4 paeth ), the bytes rebuild themselves out of the decoded
     row and the row above, the writers of the wild files
     ( Foxit, PDF-XChange ) lean on the trick inside their xref
     streams and the parser reads nothing without it */
  static Uint8List _unpredict(Uint8List d, Map<String, dynamic> p) {
    final pred = p['Predictor'];
    if (pred is! int || pred < 10) return d;
    var columns = 1;
    var colors = 1;
    var bpc = 8;
    final c = p['Columns'];
    if (c is int && c > 0) columns = c;
    final cl = p['Colors'];
    if (cl is int && cl > 0) colors = cl;
    final bc = p['BitsPerComponent'];
    if (bc is int && bc > 0) bpc = bc;
    var bpp = (colors * bpc + 7) >> 3;
    if (bpp < 1) bpp = 1;
    final rowlen = (columns * colors * bpc + 7) >> 3;
    if (rowlen < 1) return d;
    final rows = d.length ~/ (rowlen + 1);
    if (rows < 1) return d;
    final out = Uint8List(rows * rowlen);
    final prev = Uint8List(rowlen);
    var src = 0;
    var dst = 0;
    for (var r = 0; r < rows; r++) {
      final ft = d[src];
      src++;
      for (var i = 0; i < rowlen; i++) {
        var cur = d[src];
        src++;
        final left = i >= bpp ? out[dst + i - bpp] : 0;
        final up = prev[i];
        final ul = i >= bpp ? prev[i - bpp] : 0;
        if (ft == 1) {
          cur = (cur + left) & 0xff;
        } else if (ft == 2) {
          cur = (cur + up) & 0xff;
        } else if (ft == 3 || ft == 14) {
          cur = (cur + ((left + up) >> 1)) & 0xff;
        } else if (ft == 4 || ft == 15) {
          final g = left + up - ul;
          final ga = g > left ? g - left : left - g;
          final gb = g > up ? g - up : up - g;
          final gc = g > ul ? g - ul : ul - g;
          final near = (ga <= gb && ga <= gc)
              ? left
              : (gb <= gc ? up : ul);
          cur = (cur + near) & 0xff;
        }
        out[dst + i] = cur;
      }
      for (var i = 0; i < rowlen; i++) {
        prev[i] = out[dst + i];
      }
      dst += rowlen;
    }
    return Uint8List.sublistView(out, 0, dst);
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

  /* lot 500: the JPEG bytes of one image XObject written by
     buildImageObject. The ASCIIHex layer is undone here, the DCT
     layer stays encoded so the editor can place the very same JPEG. */
  List<int>? imageBytes(int num) {
    final o = object(num);
    if (o is! _StreamObject) return null;
    if (pdfNameOf(o.dict['Subtype']) != 'Image') return null;
    final raw = o.data;
    final f = o.dict['Filter'];
    final filters = <String?>[];
    if (f is List) {
      for (final x in f) {
        filters.add(pdfNameOf(x));
      }
    } else {
      filters.add(pdfNameOf(f));
    }
    final names = filters.whereType<String>().toList();
    final dctOnly = names.length == 1 && names[0] == 'DCTDecode';
    final asciiThenDct = names.length == 2 &&
        names[0] == 'ASCIIHexDecode' &&
        names[1] == 'DCTDecode';
    if (!dctOnly && !asciiThenDct) return null;
    if (dctOnly) return raw;
    int digit(int c) {
      if (c >= 48 && c <= 57) return c - 48;
      if (c >= 65 && c <= 70) return c - 55;
      if (c >= 97 && c <= 102) return c - 87;
      return -1;
    }
    final out = <int>[];
    var high = -1;
    for (final c in raw) {
      if (c == 0x3e) break; /* > */
      final v = digit(c);
      if (v < 0) continue;
      if (high < 0) {
        high = v;
      } else {
        out.add(high * 16 + v);
        high = -1;
      }
    }
    return out;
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
         asks for it, the plain streams answer as they are, the
         PNG predictor of /DecodeParms undoes itself after the
         inflate ( the xref streams of the wild writers carry
         one: Foxit, PDF-XChange and friends ) */
      final filterRaw = v['Filter'];
      /* lot 303: the names of a filter chain read through the
         name type, a bare name and an array both answer */
      final filter = filterRaw is List
          ? [for (final e in filterRaw) pdfNameOf(e)]
          : pdfNameOf(filterRaw);
      /* lot 300: the raw span of the body, before the filters
         decode it, the compressed save copies it verbatim */
      final rawStart = start;
      final rawLen = data.length;
      var parms = v['DecodeParms'] ?? v['DP'];
      if (filter == 'FlateDecode') {
        data = Uint8List.fromList(ZLibCodec().decode(data));
        if (parms is Map<String, dynamic>) {
          data = _unpredict(data, parms);
        }
      } else if (filter is List && filter.contains('FlateDecode')) {
        data = Uint8List.fromList(ZLibCodec().decode(data));
        if (parms is List) {
          final i = filter.indexOf('FlateDecode');
          if (i >= 0 && i < parms.length) {
            final one = parms[i];
            if (one is Map<String, dynamic>) {
              data = _unpredict(data, one);
            }
          }
        }
      }
      return _StreamObject(v, data, srcStart: rawStart, srcLen: rawLen);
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

  /* Lot 302: the /Rotate of one page: the viewer turns the page
     clockwise by that many degrees on the screen, 0 ( the default )
     90, 180 or 270. The value is inheritable: a leaf without /Rotate
     walks up its /Parents, so the rotation a whole tree carries
     answers for every page of it. Out of range values read 0, the
     callers only ever compose clean quarter turns. */
  int pageRotate(int pageNum) {
    var node = pageDict(pageNum);
    for (var depth = 0; depth < 32; depth++) {
      final v = node['Rotate'];
      if (v is num) {
        final r = ((v.round() % 360) + 360) % 360;
        return r % 90 == 0 ? r : 0;
      }
      final parent = node['Parent'];
      if (parent is! PdfStampRef) return 0;
      final p = object(parent.num);
      if (p is! Map<String, dynamic>) return 0;
      node = p;
    }
    return 0;
  }

  /* Lot 306: the corner the coordinates of one page start from.
     The pages drawn off the zero corner exist ( the scanners and
     friends draw into a box the size of the glass, the /MediaBox
     rides the corner of the scan ), every mark of the overlay
     walks from the display frame of the viewer into the true user
     space, the origin of the box the viewer shows belongs to the
     walk. The CropBox wins ( the one pdfium answers the size of ),
     the MediaBox stands when no crop rides the tree, both inherit
     like /Rotate. [0, 0] answers when nothing readable stands. */
  List<double> pageOrigin(int pageNum) {
    final crop = _boxCorner(pageDict(pageNum), 'CropBox');
    if (crop != null) return crop;
    return _boxCorner(pageDict(pageNum), 'MediaBox') ?? const [0.0, 0.0];
  }

  /* the low corner of one box key, up the /Parents */
  List<double>? _boxCorner(
      Map<String, dynamic> node, String key) {
    for (var depth = 0; depth < 32; depth++) {
      final raw = node[key];
      if (raw is List && raw.length >= 2 && raw[0] is num && raw[1] is num) {
        return [(raw[0] as num).toDouble(), (raw[1] as num).toDouble()];
      }
      final parent = node['Parent'];
      if (parent is! PdfStampRef) return null;
      final p = object(parent.num);
      if (p is! Map<String, dynamic>) return null;
      node = p;
    }
    return null;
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
    /* lot 303: a name a dictionary VALUE wears answers its own
       type, so the writer returns it to its slash and never to a
       literal string; the KEYS stay plain Strings ( a key is a
       name by grammar ) */
    if (c == 0x2f /* / */) return PdfStampName(_readName());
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
  /* lot 303: a source a producer left broken ( the string
     /Type of XChange, the save of the lot 302 ) reads repaired,
     the dictionaries the update rewrites keep their names */
  src = repairPageTypeBytes(src);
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
     outlines, the map of the text ( lot 313 ) */
  final fontRefs = <String, PdfStampRef>{};
  final fontObjs = <_FontObjects>[];
  for (final embed in embeds) {
    final type0Num = next++;
    final cidNum = next++;
    final descNum = next++;
    final fileNum = next++;
    final touniNum = embed.chars.isEmpty ? null : next++;
    fontRefs[embed.key] = PdfStampRef(type0Num, 0);
    fontObjs.add(_FontObjects(embed, type0Num, cidNum, descNum,
        fileNum, touniNum));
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
     metrics, the FontFile2 holds the subset of the outlines ( the
     shared writer of the pages and the annotations, lot 313 ) */
  _writeEmbedFonts(out, offsets, fontObjs, objectOut);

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
List<PdfAnnot> readAnnots(Uint8List src) =>
    [for (final s in readAnnotSeats(src)) s.value];

/* Lot 298: the seats of the /Annots arrays with the object number
   each annotation sits on: the editor imports the annotations a
   third party wrote ( PDF-XChange and friends ) so they answer
   the selection, and the save drops the old seats before it
   writes the marks back, no duplicate ever lands. */
List<MapEntry<int, PdfAnnot>> readAnnotSeats(Uint8List src) {
  final pdf = _Pdf.parse(src);
  final pages = pdf._pageNumbers();
  final out = <MapEntry<int, PdfAnnot>>[];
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
        final a = annotFromParsedDict(o, page: i + 1,
            imageLoader: (ref) =>
                ref is PdfStampRef ? pdf.imageBytes(ref.num) : null);
        if (a != null) out.add(MapEntry(e.num, a));
      }
    }
  }
  return out;
}

/* Lot 420: the seats of the /Annots arrays as the comment threads
   of the file read them: the object number of every annotation,
   its page, the words and the metadata of one message, its review
   state and the object of the message it answers ( /IRT ). Every
   markup walks, the ones the editor never wrote included: a file
   commented in Acrobat or PDF-XChange opens with its threads. */
List<PdfSeatNote> readSeatNotes(Uint8List src) {
  final pdf = _Pdf.parse(src);
  final pages = pdf._pageNumbers();
  final out = <PdfSeatNote>[];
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
      if (o is! Map<String, dynamic>) continue;
      final a = annotFromParsedDict(o, page: i + 1,
          imageLoader: (ref) =>
              ref is PdfStampRef ? pdf.imageBytes(ref.num) : null);
      if (a == null) continue;
      final irt = o['IRT'];
      final flags = o['F'];
      out.add(PdfSeatNote(
        seat: e.num,
        page: i + 1,
        subtype: pdfAnnotSubtypeName(a.subtype),
        rect: a.rect,
        parent: irt is PdfStampRef ? irt.num : null,
        contents: a.contents,
        author: a.author ?? '',
        created: a.created ?? '',
        modified: a.modified ?? '',
        nm: a.nm,
        color: a.color,
        stateModel: a.stateModel,
        state: a.state,
        locked: flags is num && (flags.toInt() & 128) != 0,
        marked: a.threadMarked,
        hasThread: a.hasThread,
        threadRoot: a.threadRoot,
        replyType: a.replyType,
      ));
    }
  }
  return out;
}

/* Lot 302: the /Rotate of every page of the file, 1-based, the
   inheritance of the pages tree applied: the screen and the save
   both compose the marks with the quarter turn the viewer applies,
   the native annotations live in the unrotated user space ( the
   dissection of the KIP files: Foxit and PDF-XChange never touch
   /M nor /Rect at a rotation, they only turn /Rotate ). A broken
   file answers an empty list, the callers read 0 for every page. */
List<int> readPageRotations(Uint8List src) {
  try {
    final pdf = _Pdf.parse(src);
    final pages = pdf._pageNumbers();
    return [for (var i = 1; i <= pages.length; i++) pdf.pageRotate(i)];
  } catch (_) {
    return const [];
  }
}

/* Lot 306: the origin of every page of the file, 1-based, the
   CropBox the viewer shows first, the MediaBox the fallback, the
   inheritance of the pages tree applied: the marks walk between
   the display frame and the user space, a page drawn off the
   zero corner answers the corner its box starts from. A broken
   file answers an empty list, the callers read [0, 0] for every
   page. */
List<List<double>> readPageOrigins(Uint8List src) {
  try {
    final pdf = _Pdf.parse(src);
    final pages = pdf._pageNumbers();
    return [for (var i = 1; i <= pages.length; i++) pdf.pageOrigin(i)];
  } catch (_) {
    return const [];
  }
}

/* The native annotations write themselves into the file ( lot 236 ),
   the same incremental update as the marks: every annotation lands
   as an object of the /Annots array of its page with its own
   appearance stream ( /AP /N ), so every reader renders it the
   same. [removeNums] drops the seats of the arrays ( the objects
   stay in the file, the arrays forget them ). Lot 313: [embeds]
   names the embedded fonts of the wide runs. Lot 315: [refs]
   names the referenced faces ( the model of Foxit ), the
   families the assets never dressed. */
Uint8List stampAnnots(Uint8List src, List<PdfAnnot> adds,
    {List<int> removeNums = const [],
    List<PdfFontEmbed> embeds = const [],
    Map<String, Set<int>> refs = const {}}) {
  if (adds.isEmpty && removeNums.isEmpty) return src;
  /* lot 303: a source a producer left broken ( the string
     /Type of XChange, the save of the lot 302 ) reads repaired,
     the pages the update touches answer their names again and
     the second save heals the file */
  src = repairPageTypeBytes(src);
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

  /* lot 313: the seats of the embedded fonts the wide runs paint:
     one family of objects per font, every appearance of the
     update shares them */
  final fontNums = <String, int>{};
  final fontObjs = <_FontObjects>[];
  for (final embed in embeds) {
    final type0Num = next++;
    final cidNum = next++;
    final descNum = next++;
    final fileNum = next++;
    final touniNum = embed.chars.isEmpty ? null : next++;
    fontNums[embed.key] = type0Num;
    fontObjs.add(_FontObjects(embed, type0Num, cidNum, descNum,
        fileNum, touniNum));
  }

  /* lot 315: the seats of the referenced faces: the reader owns
     the bytes of the font, the file keeps its name, its Unicode
     CMap and the /ToUnicode of its text, the appearances share
     the objects the way the embedded families do */
  final refObjs = <_RefFontObjects>[];
  for (final e in refs.entries) {
    final type0Num = next++;
    final cidNum = next++;
    final descNum = next++;
    final touniNum = next++;
    fontNums[e.key] = type0Num;
    refObjs.add(_RefFontObjects(e.key, e.value, type0Num, cidNum,
        descNum, touniNum));
  }

  final redefs = <int, Map<String, dynamic>>{};
  final annotObjs = <int, String>{};
  final apObjs = <int, String>{};
  final imageObjs = <int, String>{};
  /* lot 420: the numbers of every annotation of the update come
     first ( the reply points at the object of its parent through
     /IRT, the parent answers its unique name /NM ): one pass of
     numbering, then the bodies, the cross reference walking the
     numbers in order */
  final ordered = touched.toList()..sort();
  final nmNums = <String, int>{};
  final imageNums = <int, int>{};
  final pageAnnots = <int, List<int>>{};
  for (final page in ordered) {
    final nums = <int>[];
    for (final a in byPage[page] ?? const <PdfAnnot>[]) {
      final annotNum = next++;
      /* the appearance of the annotation ( the link carries none ) */
      if (a.subtype != PdfAnnotSubtype.link) next++;
      if (a.subtype == PdfAnnotSubtype.stamp &&
          a.imageBytes != null && a.imageBytes!.isNotEmpty &&
          a.imageWidth > 0 && a.imageHeight > 0) {
        imageNums[annotNum] = next++;
      }
      nums.add(annotNum);
      final nm = a.nm;
      if (nm != null && nm.isNotEmpty) nmNums[nm] = annotNum;
    }
    pageAnnots[page] = nums;
  }
  for (final page in ordered) {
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
    final adds = byPage[page] ?? const <PdfAnnot>[];
    final nums = pageAnnots[page] ?? const <int>[];
    for (var i = 0; i < adds.length && i < nums.length; i++) {
      final a = adds[i];
      final annotNum = nums[i];
      final apNum = a.subtype == PdfAnnotSubtype.link ? null : annotNum + 1;
      if (apNum != null) {
        /* lot 313: the wide runs reference the embedded fonts,
           the resources of the appearance point at the shared
           objects of the save */
        final imageNum = imageNums[annotNum];
        if (imageNum != null) {
          imageObjs[imageNum] = buildImageObject(a);
        }
        apObjs[apNum] = buildAppearanceObject(a,
            fontNums: fontNums, imageNum: imageNum);
      }
      /* lot 420: the object of the parent of a reply, resolved by
         the unique name /NM the update just numbered ( a name the
         update does not carry answers no /IRT, the reply stays a
         root and the readers show it alone ) */
      final pnm = a.parentNm;
      final irt = pnm == null || pnm.isEmpty ? null : nmNums[pnm];
      annotObjs[annotNum] = annotObjectToPdf(a,
          pageNum: pageNum, apNum: apNum, irtNum: irt,
          imageNum: imageNums[annotNum]);
      seats.add(PdfStampRef(annotNum, 0));
    }
    dict['Annots'] = seats;
    redefs[pageNum] = dict;
  }

  /* the update writes itself: the appearance streams, the
     annotations, the redefined pages, the fonts of the wide
     runs, then the cross reference chained to the previous one
     through /Prev */
  final out = BytesBuilder(copy: false);
  out.add(src);
  final offsets = <int, int>{};
  void objectOut(int num, String body) {
    offsets[num] = out.length;
    out.add(utf8.encode('$num 0 obj\n$body\nendobj\n'));
  }

  for (final e in imageObjs.entries) {
    objectOut(e.key, e.value);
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
  /* lot 313: the fonts of the wide runs, the shared writer of
     the embedded families, then the referenced faces of the lot
     315 ( the model of Foxit ) */
  _writeEmbedFonts(out, offsets, fontObjs, objectOut);
  _writeRefFonts(out, refObjs, objectOut);

  /* the cross reference subsections of the update */
  final xrefAt = out.length;
  final nums = <int>[
    ...redefs.keys,
    ...annotObjs.keys,
    ...apObjs.keys,
    ...imageObjs.keys,
    for (final f in fontObjs) ...[
      f.type0Num,
      f.cidNum,
      f.descNum,
      f.fileNum,
      if (f.touniNum != null) f.touniNum!,
    ],
    for (final f in refObjs) ...[
      f.type0Num,
      f.cidNum,
      f.descNum,
      f.touniNum,
    ],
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
   to the font of the glyphs and its companions. Lot 313: the
   /ToUnicode ( the map the readers walk to search and copy the
   text ) sits beside the others, null when the embed carries no
   character map */
class _FontObjects {
  final PdfFontEmbed embed;
  final int type0Num, cidNum, descNum, fileNum;
  final int? touniNum;
  const _FontObjects(this.embed, this.type0Num, this.cidNum,
      this.descNum, this.fileNum, this.touniNum);
}

/* lot 313: the objects of every embedded font, shared by the
   updates of the pages ( lot 173 ) and the ones of the
   annotations: the stream of the outlines ( the only binary body
   of the update ), the descriptor of the metrics, the
   CIDFontType2 with the widths, the Type0 the resources name,
   and the /ToUnicode that maps the ids back to the text ( the
   searches and the copies of the readers walk it, the way
   XChange writes it ). Every font lands once per update, the
   pages and the appearances share the objects */
void _writeEmbedFonts(BytesBuilder out, Map<int, int> offsets,
    List<_FontObjects> fontObjs,
    void Function(int num, String body) objectOut) {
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
    final touni =
        f.touniNum == null ? '' : ' /ToUnicode ${f.touniNum} 0 R';
    objectOut(
        f.type0Num,
        '<< /Type /Font /Subtype /Type0 /BaseFont /$baseName '
        '/Encoding /Identity-H '
        '/DescendantFonts [${f.cidNum} 0 R]$touni >>');
    final touniNum = f.touniNum;
    if (touniNum != null) {
      final cmap = _toUnicodeCMap(f.embed.chars);
      objectOut(touniNum,
          '<< /Length ${utf8.encode(cmap).length} >>\nstream\n'
          '$cmap\nendstream');
    }
  }
}

/* lot 315: one referenced face, the model of Foxit: the file
   names a font the machine of the reader owns ( SimSun and its
   peers ), the predefined Unicode CMap reads the stream as
   UTF-16BE and the reader substitutes a face that covers the
   codepoints when the name sits nowhere. The /ToUnicode keeps
   the text whole for the search and the copy: some readers
   never read the predefined CMaps, the text never turns into
   mojibake. The face carries no /FontFile2: no byte of any
   font rides the update, the license never meets the file */
class _RefFontObjects {
  final String key;
  final Set<int> cps;
  final int type0Num, cidNum, descNum, touniNum;
  const _RefFontObjects(this.key, this.cps, this.type0Num, this.cidNum,
      this.descNum, this.touniNum);
}

void _writeRefFonts(BytesBuilder out, List<_RefFontObjects> refObjs,
    void Function(int num, String body) objectOut) {
  for (final f in refObjs) {
    final face = PdfTextEncoder.refFaceOf(f.key);
    final cmap = PdfTextEncoder.refCMapOf(f.key)!;
    final cid = PdfTextEncoder.refCidOf(f.key);
    /* the codepoints map to themselves: the stream paints them,
       the /ToUnicode repeats them, the readers that never read
       the predefined CMaps still own the text */
    final touni = <int, int>{};
    for (final cp in f.cps) {
      touni[cp] = cp;
    }
    final touniData = _toUnicodeCMap(touni);
    objectOut(
        f.descNum,
        '<< /Type /FontDescriptor /FontName /$face /Flags 4 '
        '/FontBBox [0 -200 1000 900] /ItalicAngle 0 /Ascent 800 '
        '/Descent -200 /CapHeight 700 /StemV 80 >>');
    objectOut(
        f.cidNum,
        '<< /Type /Font /Subtype /CIDFontType2 /BaseFont /$face '
        '/CIDSystemInfo << /Registry (${cid.$1}) /Ordering '
        '(${cid.$2}) /Supplement ${cid.$3} >> /FontDescriptor '
        '${f.descNum} 0 R /CIDToGIDMap /Identity /DW 1000 >>');
    objectOut(
        f.type0Num,
        '<< /Type /Font /Subtype /Type0 /BaseFont /$face '
        '/Encoding /$cmap /DescendantFonts [${f.cidNum} 0 R] '
        '/ToUnicode ${f.touniNum} 0 R >>');
    objectOut(
        f.touniNum,
        '<< /Length ${utf8.encode(touniData).length} >>\nstream\n'
        '$touniData\nendstream');
  }
}

/* lot 313: the CMap of /ToUnicode ( ISO 32000-1, 9.10.3 ): the
   ids of the file map back to the Unicode of their characters,
   the blocks of bfchar walk a hundred entries at most */
String _toUnicodeCMap(Map<int, int> chars) {
  final sorted = chars.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  final out = StringBuffer(
      '/CIDInit /ProcSet findresource begin\n'
      '12 dict begin\n'
      'begincmap\n'
      '/CIDSystemInfo << /Registry (Adobe) /Ordering (UCS) '
      '/Supplement 0 >> def\n'
      '/CMapName /Adobe-Identity-UCS def\n'
      '/CMapType 2 def\n'
      '1 begincodespacerange\n'
      '<0000> <ffff>\n'
      'endcodespacerange\n');
  for (var i = 0; i < sorted.length; i += 100) {
    final block = sorted.skip(i).take(100).toList();
    out.write('${block.length} beginbfchar\n');
    for (final e in block) {
      out.write('<${e.key.toRadixString(16).padLeft(4, '0')}> '
          '<${e.value.toRadixString(16).padLeft(4, '0')}>\n');
    }
    out.write('endbfchar\n');
  }
  out.write('endcmap\n'
      'CMapName currentdict /CMap defineresource pop\n'
      'end\n'
      'end');
  return out.toString();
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

/* Lot 371: the /ID of an INCREMENTAL save ( the decision of Olivier,
   12/12 ): the first string keeps the identity of the original file
   ( ISO 32000-2 7.5.5 ), the SECOND REGENERATES at every save from
   the moment of the save ( the md5 recipe of the lot 348: the seed
   and the size of the file ), one answer per save, exactly like
   Acrobat and Foxit. A file without a pair grows a fresh one hashed
   from its bytes. */
String _updateId(Map<String, dynamic> trailer, Uint8List src,
    String idSeed) {
  final id = trailer['ID'];
  final first = (id is List && id.length >= 2 && id[0] is String)
      ? _hexStr(id[0] as String)
      : '<${_fnvHex(src, 0)}>';
  final second =
      '<${md5.convert(utf8.encode('$idSeed|${src.length}')).toString()}>';
  return '[ $first $second ]';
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
  /* lot 303: a name the parser read answers its own type, so the
     page dictionaries the update rewrites keep their names and
     pdfium never meets /Type ( Page ) */
  if (v is PdfStampName) return '/${_writeName(v.name)}';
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

/* Lot 311: the idempotent save. The task reads every seat of the
   source itself ( ours of a previous save, the ones of a third
   party, the ones an assembly baked into a pasted page ) and
   drops them all before the marks write back: a file saved
   twice, or saved after a paste of a page that carried its own
   annotations, never grows a duplicate. The callers stop
   tracking imported numbers: the bytes of the source own the
   truth, every seat of the file walks out. Top level, it walks
   inside a compute isolate: pure bytes in, pure bytes out.
   Lot 313: the third seat carries the TrueType bytes of the
   assets the wide runs asked ( the screen scans the runs, the
   root bundle loads on the root isolate ), the runs read their
   pieces here, the subsets of the fonts ride the update. Lot
   315: the encoder of the task asks the referenced faces, a
   family the assets never dressed paints through the face of
   the reader instead of the gap. */
Uint8List stampAnnotsSaveTask(
    (Uint8List, List<Map<String, dynamic>>,
        Map<String, Uint8List>) args) {
  final adds = <PdfAnnot>[];
  for (final m in args.$2) {
    final a = PdfAnnot.fromMap(m);
    if (a != null) adds.add(a);
  }
  final embeds = <PdfFontEmbed>[];
  var refs = const <String, Set<int>>{};
  if (args.$3.isNotEmpty) {
    /* lot 315: the annotations ask the referenced faces: a run
       the assets never dressed ( the font missing, the license
       refusing ) paints through the face of the reader instead
       of the gap of always */
    final enc = PdfTextEncoder(assets: args.$3, reference: true);
    for (final a in adds) {
      _encodeWideRuns(enc, a);
    }
    embeds.addAll(enc.embeds());
    refs = enc.refChars;
  }
  return stampAnnots(args.$1, adds,
      removeNums: [for (final s in readAnnotSeats(args.$1)) s.key],
      embeds: embeds,
      refs: refs);
}

/* The Info dictionary of a save ( lot 324 ): the Producer walks
   to the name and the version of the editor, the ModDate to the
   moment of the save, the market convention the dissected
   editors follow ( Acrobat, Foxit, PDF-XChange: the tool that
   wrote the last bytes answers for them ). Everything else
   crosses untouched: the title, the author, the subject, the
   keywords, the Creator of the original ( its creation tool,
   never touched ) and its CreationDate stay the words of their
   author. The update rides the same incremental append as the
   annotations: the original bytes never move, the new
   dictionary lands as a new object at the end of the file, the
   trailer chain walks to it. An encrypted or wild file answers
   its own bytes: a metadata never breaks a save.
   Lot 348: the saves of the editor flatten this layer right
   after ( saveRewriteTask ): the words land inside ONE complete
   rewrite, no /Prev chain rides the final file.
   SPDX-License-Identifier: MIT. */

/// The producer of every save: the name of the editor and its
/// version, the convention of the dissected files ( Foxit signs
/// "Foxit PDF Editor", Acrobat its name and build ). The version
/// follows the pubspec.
const String kSaveProducer = 'Lestang PDF Editor 1.7.26';

/// The /Info dictionary of [src] as the writer reads it: the
/// tests walk it back, the chain of the updates answers the
/// newest dictionary. Null when the file carries none, the
/// broken files throw, the callers of the save never walk here.
Map<String, dynamic>? readInfoDict(Uint8List src) {
  final pdf = _Pdf.parse(src);
  final ref = pdf.info;
  if (ref == null) return null;
  final o = pdf.object(ref.num);
  return o is Map<String, dynamic> ? o : null;
}

/// The save writes its own name into the /Info of the file:
/// [modDate] carries the moment of the save ( the D: form with
/// the UTC offset, the annots walk the same ), the Producer
/// walks to [kSaveProducer], the other fields cross untouched,
/// a file without /Info grows one. The dictionary lands as a
/// new object behind the highest number of the file, the same
/// seat rule as the annotations, the sections of the annots
/// keep chaining under it.
/// The incremental save of the /Info ( lot 324, lot 371 ): the
/// original bytes never move, the new dictionary lands as a new
/// object at the end of the file, the trailer carries /Prev and a
/// second /ID regenerated from [modDate]. This is the save a signed
/// or certified file accepts ( the decision of Olivier, 12/12 ).
/// Lot 525: when the catalog carries an XMP packet the save
/// patches its three tags of the tool ( pdf:Producer,
/// xmp:ModifyDate, xmp:MetadataDate ), the words of the author
/// never move, a packet without the tags keeps its bytes.
Uint8List stampSaveInfo(Uint8List src, String modDate) {
  try {
    final pdf = _Pdf.parse(src);
    if (pdf.encrypted) return src;
    var dict = <String, dynamic>{};
    final ref = pdf.info;
    if (ref != null) {
      final o = pdf.object(ref.num);
      if (o is Map<String, dynamic>) {
        dict = Map<String, dynamic>.from(o);
      }
    }
    /* the two fields of the save: the seats in place keep their
       order, the absent ones walk in at the end */
    dict['Producer'] = kSaveProducer;
    dict['ModDate'] = modDate;
    /* lot 525: the XMP of the catalog walks with the /Info when
       the file carries one ( Acrobat and the browsers display it
       first ): only the tags of the tool move, the words of the
       author never do */
    final xmp = _xmpSaveAppend(pdf, modDate);
    var num = pdf.size;
    for (final e in pdf.xref.keys) {
      if (e >= num) num = e + 1;
    }
    final out = BytesBuilder(copy: false);
    out.add(src);
    final offsets = <int, int>{};
    offsets[num] = out.length;
    out.add(utf8.encode('$num 0 obj\n${_writeDict(dict)}\nendobj\n'));
    var size = num + 1 > pdf.size ? num + 1 : pdf.size;
    if (xmp != null) {
      /* the patched packet rides a new stream object at a free
         seat, the revised catalog answers at its OWN seat: the
         newest xref row overrides the elder, the original bytes
         never move ( the same redef rule as the annots ) */
      final catNum = xmp.$1;
      final metaNum = num + 1;
      final bytes = utf8.encode(xmp.$2);
      offsets[metaNum] = out.length;
      /* the stream opens at its own object header: the row of the
         seat names the '9 0 obj' the readers parse, a bare
         dictionary would leave the /Metadata of the catalog
         pointing at bytes no reader resolves ( the rewrite would
         drop the packet as an object that never parses ) */
      out.add(utf8.encode(
          '$metaNum 0 obj\n'
          '<< /Type /Metadata /Subtype /XML /Length ${bytes.length} >>'
          '\nstream\n'));
      out.add(bytes);
      out.add(utf8.encode('\nendstream\nendobj\n'));
      final cat = Map<String, dynamic>.from(xmp.$3);
      cat['Metadata'] = PdfStampRef(metaNum, 0);
      offsets[catNum] = out.length;
      out.add(utf8.encode('$catNum 0 obj\n${_writeDict(cat)}\nendobj\n'));
      if (metaNum + 1 > size) size = metaNum + 1;
    }
    /* the rows of the update, the chain keeps its elders: the
       sections group the consecutive seats ( the same walk as the
       annots ), the catalog override names the seat the file
       already owns */
    final xrefAt = out.length;
    final nums = offsets.keys.toList()..sort();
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
    buf.write('trailer\n<< /Size $size '
        '/Root ${_writeValue(pdf.trailer['Root'])}');

    /* lot 371: the incremental save regenerates the second /ID at
       every save ( the first keeps the identity of the original ) */
    buf.write(' /ID ${_updateId(pdf.trailer, src, modDate)} /Info $num 0 R');
    buf.write(' /Prev ${pdf.lastXrefOffset} >>\n');
    buf.write('startxref\n$xrefAt\n%%EOF\n');
    out.add(utf8.encode(buf.toString()));
    return out.toBytes();
  } catch (_) {
    /* the wild file answers its own bytes: the save walks on
       with the words of the original producer */
    return src;
  }
}

/* Lot 525: the XMP of the catalog, the honest save of the
   metadata of the tool. The /Info says the producer and the
   moment, but the readers that walk the XMP first ( Acrobat, the
   browsers, the indexers ) answer the words of the packet: a
   file born under another tool kept saying its old producer in
   its properties while the /Info told the truth. The patch
   replaces ONLY the three tags of the tool inside the packet:
   pdf:Producer, xmp:ModifyDate and xmp:MetadataDate; the words of
   the author ( the title, the author, the CreateDate, the
   rights ) never move, an absent tag stays absent, the save
   never invents structure. The answer names ( the seat of the
   catalog, the patched text, the catalog of the file ) or null
   when nothing rides: a file without a packet, a catalog inside
   an object stream, a stream that does not read like XMP, all
   answer null and the save never breaks on a metadata. */
(int, String, Map<String, dynamic>)? _xmpSaveAppend(
    _Pdf pdf, String modDate) {
  final rootRef = pdf.trailer['Root'];
  if (rootRef is! PdfStampRef) return null;
  /* the revised catalog lands at its own seat, a catalog the
     newest table holds inside an object stream ( a compressed
     child, rare but legal ) never answers here: the override
     would name a seat the classic rows of the file never held */
  final seat = pdf.xref[rootRef.num];
  if (seat == null || seat.objstmNum != 0) return null;
  final root = pdf.object(rootRef.num);
  if (root is! Map<String, dynamic>) return null;
  final metaRef = root['Metadata'];
  if (metaRef is! PdfStampRef) return null;
  final meta = pdf.object(metaRef.num);
  if (meta is! _StreamObject) return null;
  final text = utf8.decode(meta.data, allowMalformed: true);
  /* the wrapper of every packet of the XMP specification, the
     wild streams of the world answer null here */
  if (!text.contains('x:xmpmeta')) return null;
  final patched = _xmpSavePatch(text, modDate);
  if (patched == null) return null;
  return (rootRef.num, patched, root);
}

/* The three tags of the tool: the first occurrence of each answers,
   a packet never carries two. Null when the packet holds none of
   them: the save keeps the bytes of the file. */
String? _xmpSavePatch(String xmp, String modDate) {
  final when = _xmpDateOf(modDate);
  var out = xmp;
  var changed = false;
  for (final e in <(String, String)>[
    ('xmp:ModifyDate', when),
    ('xmp:MetadataDate', when),
    ('pdf:Producer', kSaveProducer),
  ]) {
    final open = '<${e.$1}>';
    final close = '</${e.$1}>';
    final a = out.indexOf(open);
    if (a < 0) continue;
    final b = out.indexOf(close, a);
    if (b < 0) continue;
    out = out.substring(0, a + open.length) + e.$2 + out.substring(b);
    changed = true;
  }
  return changed ? out : null;
}

/* The D: moment of the annots walks to the W3C form the XMP asks:
   D:20261220143312+01'00' answers 2026-12-20T14:33:12+01:00, a Z
   answers Z, a wild string answers the UTC of its digits ( the
   save never throws on a date ). */
String _xmpDateOf(String modDate) {
  var s = modDate;
  if (s.startsWith('D:')) s = s.substring(2);
  var end = 0;
  final digits = StringBuffer();
  for (var i = 0; i < s.length && digits.length < 14; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 0x30 && c <= 0x39) {
      digits.write(s[i]);
      end = i + 1;
    }
  }
  final d = digits.toString().padRight(14, '0');
  var tail = s.substring(end).trim();
  /* the offset of the D: form closes on a quote ( +01'00' ): the
     W3C form ends at the minutes, the closing quote never answers
     a colon of its own */
  if (tail.endsWith("'")) tail = tail.substring(0, tail.length - 1);
  final zone = tail.startsWith('Z')
      ? 'Z'
      : (tail.startsWith('+') || tail.startsWith('-'))
          ? tail.replaceAll("'", ':')
          : 'Z';
  return '${d.substring(0, 4)}-${d.substring(4, 6)}-${d.substring(6, 8)}'
      'T${d.substring(8, 10)}:${d.substring(10, 12)}:${d.substring(12, 14)}'
      '$zone';
}

/// The save info in a background isolate ( the same doctrine as
/// the annots task ): pure bytes and the moment of the save walk
/// in, the bytes of the save walk out.
Uint8List stampSaveInfoTask((Uint8List, String) args) =>
    stampSaveInfo(args.$1, args.$2);

/* lot 313: the pieces of the wide runs. The text of a run that
   holds a character outside the single byte page reads entirely
   in the fonts of the assets ( the law of the lot 173: no change
   of font in the middle of a word, the Latin travels with the
   CJK ), the pieces ride the run map ( 'pc', one list per line
   of the run, one map per piece: the Latin keeps its face, the
   glyphs keep their ids and their width ), the guard of two
   hundred glyphs a line keeps the appearances lean. A CJK run
   the assets never dressed rides the referenced face of the
   reader ( lot 315, the model of Foxit ): the codepoints paint
   through the substituted face, no gap anymore. The other
   scripts keep the gap of always: the truth of the words stays
   in /Contents and /RC, nothing drops silently ( the encoder
   reports the missing families ). */
void _encodeWideRuns(PdfTextEncoder enc, PdfAnnot a) {
  if (a.runs == null) return;
  for (final r in a.runs!) {
    if (r['pc'] != null) continue;
    final tx = r['tx'];
    if (tx is! String) continue;
    var wide = false;
    for (final cp in tx.runes) {
      if (cp != 0x0a && pdfCp1252(cp) < 0) {
        wide = true;
        break;
      }
    }
    if (!wide) continue;
    final lines = enc.encode(tx);
    final pieces = <List<Map<String, dynamic>>>[];
    var guard = 0;
    for (final line in lines) {
      final row = <Map<String, dynamic>>[];
      for (final p in line.pieces) {
        if (p.fontKey == null) {
          row.add(<String, dynamic>{'t': p.latin});
          continue;
        }
        if (guard + p.gids.length > 200) break;
        guard += p.gids.length;
        row.add(<String, dynamic>{
          'k': p.fontKey,
          'g': p.gids,
          'w': p.widthEm,
        });
      }
      pieces.add(row);
    }
    r['pc'] = pieces;
  }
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

/* lot 472: the certification signature of the file ( ISO 32000-2,
   12.8.2.2 ). The catalog names it under /Perms /DocMDP, and the
   dictionary it names carries a /Reference array whose /SigRef of
   /TransformMethod /DocMDP holds the level in its /TransformParams
   /P: 1 forbids every change, 2 allows the form fields, the page
   templates and the signatures, 3 adds the annotations. A producer
   that writes the transform without the catalog entry still gets
   read: the level is then the MOST restrictive of the references the
   signature dictionaries carry, which is what the readers of
   reference apply when /Perms lies. */
class PdfDocMdp {
  const PdfDocMdp(this.p, this.sigNum, this.fromPerms);

  /// 1 no change, 2 the forms and the signatures, 3 the annotations
  /// too.
  final int p;

  /// The object number of the signature dictionary, null when the
  /// catalog named it inline.
  final int? sigNum;

  /// True when the catalog named it ( /Perms /DocMDP ).
  final bool fromPerms;
}

/// The certification of [src], null when the file carries none.
PdfDocMdp? readDocMdp(Uint8List src) {
  try {
    final pdf = _Pdf.parse(src);
    final root = _resolveDict(pdf, pdf.trailer['Root']);
    if (root != null) {
      final perms = _resolveDict(pdf, root['Perms']);
      final raw = perms == null ? null : perms['DocMDP'];
      final sig = _resolveDict(pdf, raw);
      final level = sig == null ? null : _docMdpLevelOf(pdf, sig);
      if (level != null) {
        return PdfDocMdp(level, raw is PdfStampRef ? raw.num : null, true);
      }
    }
    /* no catalog entry: the references of the signature dictionaries
       answer, the most restrictive first ( a certified document that
       lost its /Perms entry keeps its certification ). The walk reads
       every object of the file, it only runs when the bytes name the
       transform at all: a compressed catalog hides the name, and the
       entry above answered it then */
    if (!_holdsAscii(src, 'DocMDP')) return null;
    var best = 0;
    int? bestNum;
    for (final num in pdf.xref.keys) {
      Map<String, dynamic>? o;
      try {
        final v = pdf.object(num);
        o = v is Map<String, dynamic> ? v : null;
      } catch (_) {
        o = null;
      }
      if (o == null || !o.containsKey('ByteRange')) continue;
      final level = _docMdpLevelOf(pdf, o);
      if (level == null) continue;
      if (best == 0 || level < best) {
        best = level;
        bestNum = num;
      }
    }
    return best == 0 ? null : PdfDocMdp(best, bestNum, false);
  } catch (_) {
    return null;
  }
}

/// True when [b] holds [s] as ASCII, the cheap guard of the walks
/// that read every object of the file.
bool _holdsAscii(Uint8List b, String s) {
  final n = s.codeUnits;
  outer:
  for (var i = 0; i + n.length <= b.length; i++) {
    if (b[i] != n[0]) continue;
    for (var j = 1; j < n.length; j++) {
      if (b[i + j] != n[j]) continue outer;
    }
    return true;
  }
  return false;
}

/// The dictionary [v] names ( an indirect reference, the body of a
/// stream object, or the dictionary itself ), null when it names no
/// dictionary.
Map<String, dynamic>? _resolveDict(_Pdf pdf, dynamic v) {
  var x = v;
  if (x is PdfStampRef) x = pdf.object(x.num);
  if (x is _StreamObject) x = x.dict;
  return x is Map<String, dynamic> ? x : null;
}

/// The /P of the /DocMDP transform of [sig], null when the dictionary
/// carries none, or a version of the transform this reader does not
/// know.
int? _docMdpLevelOf(_Pdf pdf, Map<String, dynamic> sig) {
  /* a producer may name the /SigRef itself under /Perms /DocMDP
     instead of the signature dictionary that carries it */
  if (pdfNameOf(sig['TransformMethod']) == 'DocMDP') {
    final own = _resolveDict(pdf, sig['TransformParams']);
    if (own == null) return null;
    final v = pdfNameOf(own['V']);
    if (v != null && v != '1.2') return null;
    final p = own['P'];
    return p is int && p >= 1 && p <= 3 ? p : null;
  }
  final refs = sig['Reference'];
  if (refs is! List) return null;
  for (final r in refs) {
    final ref = _resolveDict(pdf, r);
    if (ref == null) continue;
    if (pdfNameOf(ref['TransformMethod']) != 'DocMDP') continue;
    final params = _resolveDict(pdf, ref['TransformParams']);
    if (params == null) continue;
    /* 1.2 is the version of the transform the ISO defines; a later
       one is never guessed */
    final v = pdfNameOf(params['V']);
    if (v != null && v != '1.2') continue;
    final p = params['P'];
    if (p is! int || p < 1 || p > 3) continue;
    return p;
  }
  return null;
}


/* Lot 523: the reachable set of the rewrite. The walk starts at the
   trailer roots ( /Root, /Info ) and follows every indirect reference
   of the parsed graph, the object streams included through their
   children. A file without a root, an empty answer or any surprise
   answers null: the caller then keeps every object and the rewrite
   stays the copy-everything of the lot 300, never a guess. */
Set<int>? _rewriteReachable(_Pdf pdf) {
  try {
    final root = pdf.trailer['Root'];
    final info = pdf.trailer['Info'];
    final roots = <int>[
      if (root is PdfStampRef) root.num,
      if (info is PdfStampRef) info.num,
    ];
    if (roots.isEmpty) return null;
    final seen = <int>{};
    final stack = <int>[...roots];
    while (stack.isNotEmpty) {
      final num = stack.removeLast();
      if (!seen.add(num)) continue;
      dynamic parsed;
      try {
        parsed = pdf.object(num);
      } catch (_) {
        /* an object that never parses never blocks the walk: the pass
           one of the rewrite already refused to copy it */
        continue;
      }
      _rewriteWalkValue(parsed, stack);
    }
    if (seen.length < 2) return null;
    return seen;
  } catch (_) {
    return null;
  }
}

/* The value walk of the reachability sweep: dictionaries, arrays and
   streams answer their children, the raw bytes of a stream never hide a
   reference ( the operators name resources, the dictionaries carry the
   refs ). */
void _rewriteWalkValue(dynamic value, List<int> stack) {
  final work = <dynamic>[value];
  while (work.isNotEmpty) {
    final v = work.removeLast();
    if (v is PdfStampRef) {
      stack.add(v.num);
    } else if (v is _StreamObject) {
      work.add(v.dict);
    } else if (v is Map<String, dynamic>) {
      work.addAll(v.values);
    } else if (v is List) {
      work.addAll(v);
    }
  }
}

/* Lot 300: the compressed save, the full rewrite Foxit and
   PDF-XChange perform on their own saves. The objects of the
   latest version of the xref chain land in a fresh file: the
   plain ones copy their raw bytes verbatim ( the streams never
   re-encode, their /Length lies stay lies that work ), the ones
   the wild writers buried inside object streams ride inside a
   new object stream ( their decoded content copies as it was ),
   and the cross reference itself becomes a /Type /XRef stream,
   flated and filtered by the PNG Up predictor ( /Predictor 12,
   the same filter the reader of lot 298 undoes ). The history of
   the incremental updates drops away, exactly like the rewrite
   of the two reference editors. An encrypted file, or any
   surprise on the way, answers the original bytes unchanged: the
   caller saves what it read.
   Lot 348: the rewrite carries the /ID of the file ( ISO
   32000-1, 7.5.8.2: the dictionary of the xref stream serves
   as the trailer ): the first string keeps the identity of the
   original, the second REGENERATES at every save when the
   caller walks the moment of the save in [idSeed], the rule
   Acrobat and Foxit follow and PXC freezes, a caller without a
   seed answers the deterministic pair of the bytes.
   Top level, it walks inside a compute isolate: pure bytes in,
   pure bytes out. */
Uint8List compressPdfTask(Uint8List src, {String? idSeed}) {
  try {
    /* lot 303: the objects copy verbatim, a broken /Type would
       survive the rewrite: the bytes read repaired first */
    src = repairPageTypeBytes(src);
    final pdf = _Pdf.parse(src);
    if (pdf.encrypted) return src;
    final b = pdf.b;
    /* the raw bytes hold no string helper: the search walks the
       needle by hand, from the offset of the entry */
    int find(String needle, int from) {
      final n = needle.codeUnits;
      outer:
      for (var i = from; i + n.length <= b.length; i++) {
        for (var j = 0; j < n.length; j++) {
          if (b[i + j] != n[j]) continue outer;
        }
        return i;
      }
      return -1;
    }

    var top = pdf.size;
    for (final k in pdf.xref.keys) {
      if (k >= top) top = k + 1;
    }

    /* pass 1: the latest objects of the chain. The entries of the
       object streams group by their parent, the entries at an
       offset pin the span they own: from the object header to
       the endobj, past the raw stream body when the object holds
       one ( the parse of the stamper kept the raw start and the
       raw length of every stream, the indirect /Length included
       ). The old object streams and xref streams answer nothing:
       the rewrite grows its own. */
    final ends = <int, int>{};
    final gens = <int, int>{};
    final stmKids = <int, Set<int>>{};
    for (var num = 1; num < pdf.size; num++) {
      final e = pdf.xref[num];
      if (e == null) continue;
      if (e.objstmNum > 0) {
        (stmKids[e.objstmNum] ??= {}).add(num);
        continue;
      }
      dynamic parsed;
      try {
        parsed = pdf._objectAt(e.offset);
      } catch (_) {
        continue;
      }
      var skip = false;
      if (parsed is Map<String, dynamic> &&
          (pdfNameOf(parsed['Type']) == 'ObjStm' ||
              pdfNameOf(parsed['Type']) == 'XRef')) {
        skip = true;
      }
      if (parsed is _StreamObject &&
          (pdfNameOf(parsed.dict['Type']) == 'ObjStm' ||
              pdfNameOf(parsed.dict['Type']) == 'XRef')) {
        skip = true;
      }
      if (skip) continue;
      var end = -1;
      if (parsed is _StreamObject && parsed.srcStart >= 0) {
        /* the stream body ends at its raw span, the object rides
           on to its own endobj past it */
        final stop = parsed.srcStart + parsed.srcLen;
        var k = stop;
        while (k < b.length &&
            (b[k] == 0x20 || b[k] == 0x0a || b[k] == 0x0d ||
                b[k] == 0x09)) {
          k++;
        }
        if (String.fromCharCodes(b, k, k + 9) == 'endstream') {
          end = k + 9;
        } else {
          final s = find('endstream', parsed.srcStart);
          if (s < 0) continue;
          end = s + 9;
        }
        final eo = find('endobj', end);
        if (eo < 0) continue;
        ends[num] = eo + 6;
      } else {
        /* a plain object ends at its OWN endobj: the search must
           stop there, the next endobj belongs to the neighbor
           and would copy it twice */
        final s = find('endobj', e.offset);
        if (s < 0) continue;
        ends[num] = s + 6;
      }
      gens[num] = e.gen;
    }

    /* Lot 523: the orphans drop away. The pages a realign replaced
       leave their original images unreferenced: a rewrite that copies
       every live object of the xref carries megabytes of dead weight
       ( the 10,9 Mo save of the 20/12 held 4,61 Mo of scans no page
       drew ). The keep set walks the references of the latest graph
       from the trailer roots; anything the walk never reaches never
       copies. The walk stays conservative: a file without a root, or
       any surprise on the way, answers null and every object keeps
       its seat, the rewrite never guesses. The children of the
       object streams keep their seats too: their parent re-emits its
       decoded pairs unchanged below, and the dead weight of a save
       never sits inside an object stream, it sits in the image
       streams the plain rows own. */
    final keep = _rewriteReachable(pdf);
    if (keep != null) {
      ends.removeWhere((objectNum, end) => !keep.contains(objectNum));
    }

    /* pass 2: the bodies. The plain objects copy first, their
       numbers keep their order, the offsets land as they write */
    final out = BytesBuilder(copy: false);
    out.add(Uint8List.fromList(
        '%PDF-1.7\n%\xc7\xec\x8f\xa2\n'.codeUnits));
    final offsets = <int, int>{};
    final nums = ends.keys.toList()..sort();
    for (final num in nums) {
      offsets[num] = out.length;
      out.add(Uint8List.sublistView(
          b, pdf.xref[num]!.offset, ends[num]!));
    }

    /* pass 3: the new object streams, one per old parent that
       still holds live children. The decoded content rides as it
       was ( the header pairs name the original numbers, the
       bodies never moved ), the flate of Dart squeezes it again */
    final stmNew = <int, int>{};
    var next = top;
    for (final s in stmKids.keys) {
      final obj = pdf.object(s);
      if (obj is! _StreamObject) continue;
      final z = Uint8List.fromList(ZLibCodec().encode(obj.data));
      final n = obj.dict['N'] is int ? obj.dict['N'] as int : 0;
      final first = obj.dict['First'] is int ? obj.dict['First'] as int : 0;
      stmNew[s] = next;
      /* the new object stream owns its row of the table too: a
         type 1 at the offset it lands at, or its children ( the
         type 2 rows that name it ) would point at a free seat */
      offsets[next] = out.length;
      out.add(Uint8List.fromList('$next 0 obj\n'
          '<< /Type /ObjStm /N $n /First $first '
          '/Length ${z.length} /Filter /FlateDecode >> stream\n'
          .codeUnits));
      out.add(z);
      out.add(Uint8List.fromList('\nendstream\nendobj\n'.codeUnits));
      next++;
    }

    /* pass 4: the xref stream. Every number up to the highest
       owns one row of seven bytes ( the type, the offset, the
       generation ), the rows travel as their Up differences, the
       predictor the readers undo since lot 298 */
    final total = next + 1;
    final xrefNum = next;
    next++;
    final raw = Uint8List(total * 7);
    Uint8List flated() {
      final pred = Uint8List(total * 8);
      final prev = Uint8List(7);
      var pp = 0;
      var rp = 0;
      for (var r = 0; r < total; r++) {
        pred[pp++] = 2;
        for (var i = 0; i < 7; i++) {
          pred[pp++] = (raw[rp + i] - prev[i]) & 0xff;
          prev[i] = raw[rp + i];
        }
        rp += 7;
      }
      return Uint8List.fromList(ZLibCodec().encode(pred));
    }
    void cut(int pos, int width, int v) {
      var n = v;
      for (var i = width - 1; i >= 0; i--) {
        raw[pos + i] = n & 0xff;
        n >>= 8;
      }
    }

    var pos = 0;
    void row(int type, int f2, int f3) {
      raw[pos] = type;
      cut(pos + 1, 4, f2);
      cut(pos + 5, 2, f3);
      pos += 7;
    }

    row(0, 0, 0);
    for (var num = 1; num < total; num++) {
      if (num == xrefNum) {
        /* the xref stream owns its own row: the offset lands once
           the fixed point below settles ( the row lives inside the
           stream, the stream starts at the offset the row names ) */
        row(1, 0, 0);
        continue;
      }
      final e = num < pdf.size ? pdf.xref[num] : null;
      if (e != null && e.objstmNum > 0 && stmNew.containsKey(e.objstmNum)) {
        row(2, stmNew[e.objstmNum]!, e.index);
      } else if (offsets.containsKey(num)) {
        row(1, offsets[num]!, gens[num] ?? 0);
      } else {
        row(0, 0, 0);
      }
    }
    final root = pdf.trailer['Root'];
    final info = pdf.trailer['Info'];
    /* the rows filter and flate. The offset of the xref object
       never moves: it is the position its header lands at, the
       table writes that constant inside its own rows ( the
       digits of /Length change the size of the head, never the
       place it starts ) */
    final xrefAt = out.length;
    pos = xrefNum * 7;
    row(1, xrefAt, 0);
    final z = flated();
    final dict = StringBuffer('<< /Type /XRef /Size $total /W [ 1 4 2 ] ');
    if (root is PdfStampRef) dict.write('/Root ${root.num} 0 R ');
    if (info is PdfStampRef) dict.write('/Info ${info.num} 0 R ');
    /* lot 348: the /ID rides the dictionary of the xref stream
       ( the trailer of the rewrite ), the first string keeps
       the identity of the original, the second regenerates from
       the moment of the save */
    dict.write('/ID ${_rewriteId(pdf.trailer, src, idSeed)} ');
    dict.write('/Filter /FlateDecode /DecodeParms << /Columns 7 '
        '/Predictor 12 >> /Length ${z.length} >> stream\n');
    final head = '$xrefNum 0 obj\n${dict.toString()}';
    out.add(Uint8List.fromList(head.codeUnits));
    out.add(z);
    out.add(Uint8List.fromList('\nendstream\nendobj\n'.codeUnits));
    out.add(Uint8List.fromList('startxref\n$xrefAt\n%%EOF\n'.codeUnits));
    return out.toBytes();
  } catch (_) {
    return src;
  }
}

/* Lot 348: the /ID pair of the rewrite. The first string of
   the source keeps its seat ( the identity of the original,
   ISO 32000-1 7.5.5: the update carries the identifier along ),
   a file without a pair grows a fresh one hashed from its bytes
   ( the deterministic FNV of the lot 324 ). The second string
   regenerates at every save when the caller walks the moment in
   [idSeed]: the md5 digest of the Adobe recipe ( the moment of
   the save, the size of the file ), one answer per save. */
String _rewriteId(Map<String, dynamic> trailer, Uint8List src,
    String? idSeed) {
  final id = trailer['ID'];
  final first = (id is List && id.length >= 2 && id[0] is String)
      ? _hexStr(id[0] as String)
      : '<${_fnvHex(src, 0)}>';
  final second = idSeed == null
      ? '<${_fnvHex(src, 0x5a17)}>'
      : '<${md5.convert(utf8.encode('$idSeed|${src.length}')).toString()}>';
  return '[ $first $second ]';
}

/* Lot 348: the COMPLETE rewrite of a save, the choice of the
   10/12: NO incremental layer rides the saved file. The
   signature of the lot 324 lands first ( in memory, the words
   of the producer walk the chain the way the readers do ), the
   rewrite of the lot 300 flattens every layer right after: the
   answer holds ONE xref stream, no /Prev chain, and the second
   /ID regenerates from the moment of the save. An encrypted or
   wild file answers its own bytes: the app never rewrites what
   it cannot parse ( the editor refuses the encrypted files at
   open, the entire recalc of /Encrypt stays out of the app ).
   Top level, it walks inside a compute isolate: the bytes and
   the moment of the save walk in, the bytes of the rewrite walk
   out. */
Uint8List saveRewriteTask((Uint8List, String) args) {
  final signed = stampSaveInfo(args.$1, args.$2);
  return compressPdfTask(signed, idSeed: args.$2);
}


/* Lot 510: conservative inspection and incremental replacement of scanned
   pages by a JPEG quality 90. The inspector accepts one full-page image as
   the last painted content. Text or vectors painted before it are baked into
   the rendered JPEG and require allowCoveredText. Annotations, rotation,
   transparency, multiple images and content after the image are refused.
   The writer appends new objects and never rewrites the source prefix. */
class PdfRealignPageInspection {
  const PdfRealignPageInspection({
    required this.page,
    required this.ok,
    required this.reason,
    required this.coveredText,
    required this.widthPt,
    required this.heightPt,
    this.jpegOffset = 0,
    this.jpegLength = 0,
    this.imageWidth = 0,
    this.imageHeight = 0,
  });

  final int page;
  final bool ok;
  final String reason;
  final bool coveredText;
  final double widthPt;
  final double heightPt;

  /* Lot 523: the direct DCT road. A page the inspection proved to be
     exactly one bare /DCTDecode full-page image answers the raw span of
     its embedded JPEG here; every other shape keeps the zeros and the
     ordinary render answers. */
  final int jpegOffset;
  final int jpegLength;
  final int imageWidth;
  final int imageHeight;

  Map<String, dynamic> toMap() => {
        'page': page,
        'ok': ok,
        'reason': reason,
        'coveredText': coveredText,
        'widthPt': widthPt,
        'heightPt': heightPt,
        'jpegOffset': jpegOffset,
        'jpegLength': jpegLength,
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
      };

  static PdfRealignPageInspection? fromMap(Map<String, dynamic> m) {
    final page = m['page'];
    final ok = m['ok'];
    final reason = m['reason'];
    final covered = m['coveredText'];
    final w = m['widthPt'];
    final h = m['heightPt'];
    if (page is! int || ok is! bool || reason is! String ||
        covered is! bool || w is! num || h is! num) {
      return null;
    }
    final jpegOffset = m['jpegOffset'];
    final jpegLength = m['jpegLength'];
    final imageWidth = m['imageWidth'];
    final imageHeight = m['imageHeight'];
    return PdfRealignPageInspection(
      page: page,
      ok: ok,
      reason: reason,
      coveredText: covered,
      widthPt: w.toDouble(),
      heightPt: h.toDouble(),
      jpegOffset: jpegOffset is int ? jpegOffset : 0,
      jpegLength: jpegLength is int ? jpegLength : 0,
      imageWidth: imageWidth is int ? imageWidth : 0,
      imageHeight: imageHeight is int ? imageHeight : 0,
    );
  }
}

class PdfPageJpegReplacement {
  const PdfPageJpegReplacement({
    required this.page,
    required this.jpeg,
    required this.width,
    required this.height,
    required this.pageWidthPt,
    required this.pageHeightPt,
    required this.sha256,
    this.allowCoveredText = false,
  });

  final int page;
  final Uint8List jpeg;
  final int width;
  final int height;
  final double pageWidthPt;
  final double pageHeightPt;
  final String sha256;
  final bool allowCoveredText;
}

class _RealignToken {
  const _RealignToken(this.text,
      {this.number = false, this.name = false, this.string = false});
  final String text;
  final bool number;
  final bool name;
  final bool string;
}

bool _realignBlank(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

bool _realignDelimiter(int c) =>
    _realignBlank(c) || c == 0x28 || c == 0x29 || c == 0x3c ||
    c == 0x3e || c == 0x5b || c == 0x5d || c == 0x7b ||
    c == 0x7d || c == 0x2f || c == 0x25;

List<_RealignToken> _realignTokens(String source) {
  final b = source.codeUnits;
  final out = <_RealignToken>[];
  final number = RegExp(r'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)$');
  var i = 0;
  while (i < b.length) {
    final c = b[i];
    if (_realignBlank(c)) {
      i++;
      continue;
    }
    if (c == 0x25) {
      while (i < b.length && b[i] != 10 && b[i] != 13) i++;
      continue;
    }
    if (c == 0x2f) {
      final start = ++i;
      while (i < b.length && !_realignDelimiter(b[i])) i++;
      out.add(_RealignToken(String.fromCharCodes(b, start, i), name: true));
      continue;
    }
    if (c == 0x3c && i + 1 < b.length && b[i + 1] == 0x3c) {
      out.add(const _RealignToken('<<'));
      i += 2;
      continue;
    }
    if (c == 0x3c) {
      i++;
      while (i < b.length && b[i] != 0x3e) i++;
      if (i < b.length) i++;
      out.add(const _RealignToken('string', string: true));
      continue;
    }
    if (c == 0x28) {
      var depth = 1;
      i++;
      while (i < b.length && depth > 0) {
        final d = b[i];
        if (d == 0x5c) {
          i += 2;
          continue;
        }
        if (d == 0x28) depth++;
        if (d == 0x29) depth--;
        i++;
      }
      out.add(const _RealignToken('string', string: true));
      continue;
    }
    if (c == 0x5b || c == 0x5d) {
      out.add(_RealignToken(String.fromCharCode(c)));
      i++;
      continue;
    }
    final start = i;
    while (i < b.length && !_realignDelimiter(b[i])) i++;
    if (i == start) {
      i++;
      continue;
    }
    final text = String.fromCharCodes(b, start, i);
    out.add(_RealignToken(text, number: number.hasMatch(text)));
  }
  return out;
}

Map<String, dynamic>? _realignMap(_Pdf pdf, dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is PdfStampRef) {
    final object = pdf.object(value.num);
    if (object is Map<String, dynamic>) return object;
  }
  return null;
}

List<double>? _realignBox(dynamic raw) {
  if (raw is! List || raw.length < 4) return null;
  final out = <double>[];
  for (var i = 0; i < 4; i++) {
    final value = raw[i];
    if (value is! num || !value.toDouble().isFinite) return null;
    out.add(value.toDouble());
  }
  return out;
}

List<double>? _realignInheritedBox(
    _Pdf pdf, Map<String, dynamic> dict, String key) {
  Map<String, dynamic>? node = dict;
  for (var depth = 0; depth < 32; depth++) {
    final current = node;
    if (current == null) return null;
    final box = _realignBox(current[key]);
    if (box != null) return box;
    final parent = current['Parent'];
    if (parent is! PdfStampRef) return null;
    node = _realignMap(pdf, parent);
  }
  return null;
}

Map<String, dynamic>? _realignResources(
    _Pdf pdf, Map<String, dynamic> dict) {
  Map<String, dynamic>? node = dict;
  for (var depth = 0; depth < 32; depth++) {
    final current = node;
    if (current == null) return null;
    final resources = _realignMap(pdf, current['Resources']);
    if (resources != null) return resources;
    final parent = current['Parent'];
    if (parent is! PdfStampRef) return null;
    node = _realignMap(pdf, parent);
  }
  return null;
}

String? _realignContent(_Pdf pdf, Map<String, dynamic> dict) {
  final raw = dict['Contents'];
  final refs = <PdfStampRef>[];
  if (raw is PdfStampRef) {
    refs.add(raw);
  } else if (raw is List && raw.isNotEmpty) {
    for (final value in raw) {
      if (value is! PdfStampRef) return null;
      refs.add(value);
    }
  } else {
    return null;
  }
  final out = StringBuffer();
  var total = 0;
  for (final ref in refs) {
    final object = pdf.object(ref.num);
    if (object is! _StreamObject) return null;
    total += object.data.length;
    if (total > 8 * 1024 * 1024) return null;
    out.write(latin1.decode(object.data));
    out.write('\n');
  }
  return out.toString();
}

const Set<String> _realignNonPainting = <String>{
  'q', 'Q', 'cm', 'BT', 'ET', 'Tf', 'Td', 'TD', 'Tm', 'T*', 'Tc', 'Tw',
  'Tz', 'TL', 'Ts', 'Tr', 'rg', 'RG', 'g', 'G', 'k', 'K', 'gs', 'cs',
  'CS', 'sc', 'SC', 'scn', 'SCN', 'w', 'J', 'j', 'M', 'd', 'ri', 'i',
  'm', 'l', 'c', 'v', 'y', 'h', 're', 'W', 'W*', 'n',
};

const Set<String> _realignPainting = <String>{
  'Tj', 'TJ', "'", '"', 'S', 's', 'f', 'F', 'f*', 'B', 'B*', 'b', 'b*',
  'sh',
};

PdfRealignPageInspection _realignFailure(int page, String reason,
        {bool coveredText = false, double widthPt = 0, double heightPt = 0}) =>
    PdfRealignPageInspection(
      page: page,
      ok: false,
      reason: reason,
      coveredText: coveredText,
      widthPt: widthPt,
      heightPt: heightPt,
    );

PdfRealignPageInspection _inspectRealignPage(
    _Pdf pdf, int pageNumber, int pageObject) {
  final page = pageNumber;
  try {
    final xrefEntry = pdf.xref[pageObject];
    if (xrefEntry != null && xrefEntry.objstmNum != 0) {
      return _realignFailure(page, 'object stream', widthPt: 0, heightPt: 0);
    }
    final rawDict = pdf.object(pageObject);
    if (rawDict is! Map<String, dynamic>) {
      return _realignFailure(page, 'page object', widthPt: 0, heightPt: 0);
    }
    final dict = rawDict;
    const pageKeys = <String>{
      'Type', 'Parent', 'MediaBox', 'CropBox', 'Resources', 'Contents',
      'Rotate', 'Annots', 'Group',
    };
    for (final key in dict.keys) {
      if (!pageKeys.contains(key)) {
        return _realignFailure(page, 'page key $key',
            widthPt: 0, heightPt: 0);
      }
    }
    final crop = _realignInheritedBox(pdf, dict, 'CropBox') ??
        _realignInheritedBox(pdf, dict, 'MediaBox');
    if (crop == null || crop[2] <= crop[0] || crop[3] <= crop[1]) {
      return _realignFailure(page, 'page box');
    }
    final widthPt = crop[2] - crop[0];
    final heightPt = crop[3] - crop[1];
    var rotationNode = dict;
    var rotation = 0;
    for (var depth = 0; depth < 32; depth++) {
      final rawRotation = rotationNode['Rotate'];
      if (rawRotation is num) {
        rotation = ((rawRotation.toInt() % 360) + 360) % 360;
        break;
      }
      final parent = rotationNode['Parent'];
      if (parent is! PdfStampRef) break;
      final parentDict = _realignMap(pdf, parent);
      if (parentDict == null) break;
      rotationNode = parentDict;
    }
    if (rotation != 0) {
      return _realignFailure(page, 'rotation', widthPt: widthPt, heightPt: heightPt);
    }
    final annots = dict['Annots'];
    if (annots is PdfStampRef || (annots is List && annots.isNotEmpty)) {
      return _realignFailure(page, 'annotations', widthPt: widthPt, heightPt: heightPt);
    }
    /* Lot 522: a page /Group carries transparency, but NAPS2 marks
       every scan with a plain group over DeviceRGB, a group an opaque
       full-page JPEG cannot see: that shape answers inert and the
       writer erases it. Every other group keeps its refusal. */
    if (dict.containsKey('Group')) {
      final group = _realignMap(pdf, dict['Group']);
      final shape = group == null ? null : pdfNameOf(group['S']);
      final cs = group == null ? null : pdfNameOf(group['CS']);
      final inert = group != null &&
          shape == 'Transparency' &&
          (cs == 'DeviceRGB' || cs == 'DeviceGray') &&
          !group.containsKey('I') &&
          !group.containsKey('K');
      if (!inert) {
        return _realignFailure(page, 'transparency group',
            widthPt: widthPt, heightPt: heightPt);
      }
    }
    final content = _realignContent(pdf, dict);
    if (content == null) {
      return _realignFailure(page, 'content', widthPt: widthPt, heightPt: heightPt);
    }
    final tokens = _realignTokens(content);
    if (tokens.any((t) => t.text == 'BI')) {
      return _realignFailure(page, 'inline image', widthPt: widthPt, heightPt: heightPt);
    }
    final resources = _realignResources(pdf, dict);
    if (resources == null) {
      return _realignFailure(page, 'resources', widthPt: widthPt, heightPt: heightPt);
    }
    final xobjects = _realignMap(pdf, resources['XObject']);
    if (xobjects == null || xobjects.length != 1) {
      return _realignFailure(page, 'xobjects', widthPt: widthPt, heightPt: heightPt);
    }
    final extgstates = _realignMap(pdf, resources['ExtGState']);
    if (extgstates != null) {
      for (final value in extgstates.values) {
        final state = _realignMap(pdf, value);
        if (state == null) continue;
        final ca = state['ca'];
        final CA = state['CA'];
        final bm = state['BM'];
        if ((ca is num && ca.toDouble() < 0.999) ||
            (CA is num && CA.toDouble() < 0.999) ||
            (bm is PdfStampName && bm.name != 'Normal')) {
          return _realignFailure(page, 'transparency', widthPt: widthPt, heightPt: heightPt);
        }
      }
    }

    var candidate = -1;
    var jpegOffset = 0;
    var jpegLength = 0;
    var imageWidthPx = 0;
    var imageHeightPx = 0;
    for (var i = 0; i < tokens.length; i++) {
      if (tokens[i].text != 'Do') continue;
      if (candidate >= 0 || i < 8 || tokens[i - 1].name == false ||
          tokens[i - 2].text != 'cm') {
        return _realignFailure(page, 'multiple images', widthPt: widthPt, heightPt: heightPt);
      }
      final matrix = <double>[];
      for (var k = i - 8; k <= i - 3; k++) {
        if (!tokens[k].number) {
          return _realignFailure(page, 'image matrix', widthPt: widthPt, heightPt: heightPt);
        }
        matrix.add(double.parse(tokens[k].text));
      }
      const tolerance = 0.51;
      if ((matrix[0] - widthPt).abs() > tolerance ||
          (matrix[3] - heightPt).abs() > tolerance ||
          matrix[1].abs() > tolerance || matrix[2].abs() > tolerance ||
          (matrix[4] - crop[0]).abs() > tolerance ||
          (matrix[5] - crop[1]).abs() > tolerance) {
        return _realignFailure(page, 'image not full page', widthPt: widthPt, heightPt: heightPt);
      }
      final imageName = tokens[i - 1].text;
      final imageRef = xobjects[imageName];
      if (imageRef is! PdfStampRef) {
        return _realignFailure(page, 'image resource', widthPt: widthPt, heightPt: heightPt);
      }
      final image = pdf.object(imageRef.num);
      if (image is! _StreamObject) {
        return _realignFailure(page, 'image object',
            widthPt: widthPt, heightPt: heightPt);
      }
      final imageWidth = image.dict['Width'];
      final imageHeight = image.dict['Height'];
      if (pdfNameOf(image.dict['Subtype']) != 'Image' ||
          imageWidth is! int || imageHeight is! int ||
          imageWidth <= 0 || imageHeight <= 0 ||
          image.dict['SMask'] != null || image.dict['Mask'] != null ||
          image.dict['ImageMask'] == true) {
        return _realignFailure(page, 'image object',
            widthPt: widthPt, heightPt: heightPt);
      }
      /* Lot 523: the direct DCT road. The bare /DCTDecode filter
         ( never an array, never decode parms ) with its raw span
         pinned by the parser answers the original bytes of the scan:
         no render, no q80 tile between the scan and the deskew.
         Every other filter keeps the ordinary render. */
      /* Lot 525: a /Decode array ( the inverted greys of some
         scanners, the remapped ranges of a producer ) never rides
         the slice: the raw JPEG answers the pixels BEFORE the
         remap, the ordinary render applies it. The gate keeps the
         honest road of the render. */
      if (pdfNameOf(image.dict['Filter']) == 'DCTDecode' &&
          image.dict['DecodeParms'] == null &&
          image.dict['Decode'] == null &&
          image.srcStart >= 0 && image.srcLen > 0) {
        jpegOffset = image.srcStart;
        jpegLength = image.srcLen;
      }
      imageWidthPx = imageWidth;
      imageHeightPx = imageHeight;
      candidate = i;
    }
    if (candidate < 0) {
      return _realignFailure(page, 'no image', widthPt: widthPt, heightPt: heightPt);
    }
    for (var i = candidate + 1; i < tokens.length; i++) {
      final token = tokens[i];
      if (token.number || token.text == 'q' || token.text == 'Q' ||
          token.text == 'cm') {
        continue;
      }
      return _realignFailure(page, 'content after image', widthPt: widthPt, heightPt: heightPt);
    }

    var coveredText = false;
    for (var i = 0; i < candidate; i++) {
      final token = tokens[i];
      if (token.number || token.name || token.string ||
          token.text == '[' || token.text == ']') {
        continue;
      }
      if (token.text == 'W' || token.text == 'W*') {
        return _realignFailure(page, 'clipping',
            widthPt: widthPt, heightPt: heightPt);
      }
      if (_realignNonPainting.contains(token.text)) continue;
      if (_realignPainting.contains(token.text)) {
        coveredText = true;
        continue;
      }
      return _realignFailure(page, 'unsupported operator ${token.text}',
          widthPt: widthPt, heightPt: heightPt);
    }
    return PdfRealignPageInspection(
      page: page,
      ok: true,
      reason: '',
      coveredText: coveredText,
      widthPt: widthPt,
      heightPt: heightPt,
      jpegOffset: jpegOffset,
      jpegLength: jpegLength,
      imageWidth: imageWidthPx,
      imageHeight: imageHeightPx,
    );
  } catch (e) {
    return _realignFailure(page, '$e');
  }
}

List<PdfRealignPageInspection> inspectPdfRealignPages(
    Uint8List src, List<int> pages) {
  final pdf = _Pdf.parse(src);
  if (pdf.encrypted) throw const PdfStampException('encrypted pdf');
  final numbers = pdf._pageNumbers();
  final seen = <int>{};
  for (final page in pages) {
    if (page < 1 || page > numbers.length || !seen.add(page)) {
      throw ArgumentError('invalid realign page $page');
    }
  }
  return [
    for (final page in pages) _inspectRealignPage(pdf, page, numbers[page - 1])
  ];
}

List<Map<String, dynamic>> inspectPdfRealignPagesTask(
    (Uint8List, List<int>) args) {
  return [
    for (final inspection in inspectPdfRealignPages(args.$1, args.$2))
      inspection.toMap(),
  ];
}

/* Lot 523: the probe of the direct DCT road. The slice must open like
   the JPEG the inspection announced: the same SOF walk the writer
   reads, a grayscale or a three-component frame, the exact announced
   size. Anything else answers false and the caller walks the ordinary
   render, never a refusal the user reads. */
bool realignDirectJpegValid(Uint8List bytes, int width, int height) {
  final probe = _jpegProbe(bytes);
  if (probe == null) return false;
  if (probe[0] != width || probe[1] != height) return false;
  return probe[2] == 1 || probe[2] == 3;
}

/* Lot 523: the direct DCT road reads the ORIGINAL embedded bytes of a
   page the inspection proved. The read and the probe walk a compute
   isolate, the UI thread never touches the file. A slice that moved
   ( the file changed under the run ), or that does not open like the
   announced JPEG, answers null: the caller falls back to the ordinary
   render. Top level, the path and the announced span walk in, the JPEG
   bytes walk out. */
Uint8List? realignDirectJpegTask((String, int, int, int, int) args) {
  final path = args.$1;
  final offset = args.$2;
  final length = args.$3;
  final width = args.$4;
  final height = args.$5;
  if (offset < 0 || length <= 0 || width <= 0 || height <= 0) {
    return null;
  }
  try {
    final handle = File(path).openSync();
    try {
      handle.setPositionSync(offset);
      final bytes = handle.readSync(length);
      if (bytes.length != length) return null;
      if (!realignDirectJpegValid(bytes, width, height)) return null;
      return bytes;
    } finally {
      handle.closeSync();
    }
  } catch (_) {
    return null;
  }
}

/* Lot 523: the SOF walk answers the size AND the component count: the
   direct DCT road feeds a grayscale or a three-component frame to the
   shared decoder, anything else falls back to the ordinary render. */
List<int>? _jpegProbe(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xff || bytes[1] != 0xd8) return null;
  const sof = <int>{
    0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7,
    0xc9, 0xca, 0xcb, 0xcd, 0xce, 0xcf,
  };
  var i = 2;
  while (i + 4 <= bytes.length) {
    if (bytes[i] != 0xff) {
      i++;
      continue;
    }
    while (i < bytes.length && bytes[i] == 0xff) i++;
    if (i >= bytes.length) break;
    final marker = bytes[i++];
    if (marker == 0xd9 || marker == 0xda) break;
    if (marker == 0x01 || (marker >= 0xd0 && marker <= 0xd7)) continue;
    if (i + 2 > bytes.length) break;
    final length = (bytes[i] << 8) | bytes[i + 1];
    if (length < 2 || i + length > bytes.length) break;
    if (sof.contains(marker) && length >= 8) {
      final height = (bytes[i + 3] << 8) | bytes[i + 4];
      final width = (bytes[i + 5] << 8) | bytes[i + 6];
      final components = bytes[i + 7];
      if (width > 0 && height > 0) return <int>[width, height, components];
      return null;
    }
    i += length;
  }
  return null;
}

List<int>? _jpegSize(Uint8List bytes) {
  final probe = _jpegProbe(bytes);
  if (probe == null) return null;
  return <int>[probe[0], probe[1]];
}

Uint8List replacePdfPagesWithJpeg(
    Uint8List src, List<PdfPageJpegReplacement> replacements) {
  if (replacements.isEmpty) return src;
  final pdf = _Pdf.parse(src);
  if (pdf.encrypted) throw const PdfStampException('encrypted pdf');
  final pages = pdf._pageNumbers();
  var next = pdf.size;
  for (final key in pdf.xref.keys) {
    if (key >= next) next = key + 1;
  }
  final inspections = <int, PdfRealignPageInspection>{};
  for (final replacement in replacements) {
    if (replacement.page < 1 || replacement.page > pages.length) {
      throw ArgumentError('invalid realign replacement page ${replacement.page}');
    }
    final pageObject = pages[replacement.page - 1];
    inspections.putIfAbsent(
        pageObject, () => _inspectRealignPage(pdf, replacement.page, pageObject));
  }
  final redefs = <int, Map<String, dynamic>>{};
  final streams = <int, (Map<String, dynamic>, Uint8List)>{};
  final touched = <int>{};
  final seenPages = <int>{};
  for (final replacement in replacements) {
    final page = replacement.page;
    if (page < 1 || page > pages.length || !seenPages.add(page)) {
      throw ArgumentError('invalid realign replacement page $page');
    }
    final inspection = inspections[pages[page - 1]]!;
    if (!inspection.ok) {
      throw PdfStampException('page ${replacement.page}: ${inspection.reason}');
    }
    if (inspection.coveredText && !replacement.allowCoveredText) {
      throw PdfStampException('page ${replacement.page}: covered text');
    }
    final size = _jpegSize(replacement.jpeg);
    if (size == null) {
      throw ArgumentError('JPEG dimensions do not match page ${replacement.page}');
    }
    if (size[0] != replacement.width || size[1] != replacement.height) {
      throw ArgumentError('JPEG dimensions do not match page ${replacement.page}');
    }
    final digest = sha256.convert(replacement.jpeg).toString();
    if (digest.toLowerCase() != replacement.sha256.toLowerCase()) {
      throw ArgumentError('JPEG hash does not match page ${replacement.page}');
    }
    if (!(replacement.pageWidthPt > 0) || !(replacement.pageHeightPt > 0) ||
        !replacement.pageWidthPt.isFinite || !replacement.pageHeightPt.isFinite) {
      throw ArgumentError('invalid realign page size');
    }
    final pixelRatio = replacement.width / replacement.height;
    final pageRatio = replacement.pageWidthPt / replacement.pageHeightPt;
    if ((pixelRatio - pageRatio).abs() > pixelRatio * 0.02) {
      throw ArgumentError('JPEG aspect ratio does not match page ${replacement.page}');
    }

    final pageObject = pages[page - 1];
    final dict = Map<String, dynamic>.from(pdf.pageDict(page));
    final imageNumber = next++;
    final contentNumber = next++;
    final imageRef = PdfStampRef(imageNumber, 0);
    final contentRef = PdfStampRef(contentNumber, 0);
    dict['Contents'] = contentRef;
    dict['MediaBox'] = <num>[0, 0, replacement.pageWidthPt, replacement.pageHeightPt];
    dict['CropBox'] = <num>[0, 0, replacement.pageWidthPt, replacement.pageHeightPt];
    dict['Rotate'] = 0;
    dict.remove('Group');
    dict['Resources'] = <String, dynamic>{
      'ProcSet': <PdfStampName>[
        PdfStampName('PDF'),
        PdfStampName('ImageB'),
        PdfStampName('ImageC'),
      ],
      'XObject': <String, dynamic>{'RealignIm': imageRef},
    };
    redefs[pageObject] = dict;
    streams[imageNumber] = (
      <String, dynamic>{
        'Type': PdfStampName('XObject'),
        'Subtype': PdfStampName('Image'),
        'Width': replacement.width,
        'Height': replacement.height,
        'ColorSpace': PdfStampName('DeviceRGB'),
        'BitsPerComponent': 8,
        'Filter': PdfStampName('DCTDecode'),
        'Length': replacement.jpeg.length,
      },
      replacement.jpeg,
    );
    final content = utf8.encode(
        'q\n${replacement.pageWidthPt} 0 0 ${replacement.pageHeightPt} 0 0 cm\n'
        '/RealignIm Do\nQ\n');
    streams[contentNumber] = (<String, dynamic>{'Length': content.length}, content);
    touched.add(pageObject);
    touched.add(imageNumber);
    touched.add(contentNumber);
  }

  final out = BytesBuilder(copy: false);
  out.add(src);
  final offsets = <int, int>{};
  for (final entry in streams.entries) {
    offsets[entry.key] = out.length;
    out.add(utf8.encode('${entry.key} 0 obj\n'));
    out.add(utf8.encode('${_writeDict(entry.value.$1)}\nstream\n'));
    out.add(entry.value.$2);
    out.add(utf8.encode('\nendstream\nendobj\n'));
  }
  for (final entry in redefs.entries) {
    offsets[entry.key] = out.length;
    out.add(utf8.encode('${entry.key} 0 obj\n${_writeDict(entry.value)}\nendobj\n'));
  }
  final numbers = touched.toList()..sort();
  final sections = <List<int>>[];
  var start = -2;
  var count = 0;
  for (final number in numbers) {
    if (number != start + count) {
      if (count > 0) sections.add(<int>[start, count]);
      start = number;
      count = 0;
    }
    count++;
  }
  sections.add(<int>[start, count]);
  final xrefAt = out.length;
  final buffer = StringBuffer('xref\n');
  for (final section in sections) {
    buffer.write('${section[0]} ${section[1]}\n');
    for (var n = section[0]; n < section[0] + section[1]; n++) {
      buffer.write('${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n');
    }
  }
  buffer.write('trailer\n<< /Size $next /Root ${_writeValue(pdf.trailer['Root'])}'
      ' /ID ${_trailerId(pdf.trailer, src)} /Prev ${pdf.lastXrefOffset} >>\n');
  buffer.write('startxref\n$xrefAt\n%%EOF\n');
  out.add(utf8.encode(buffer.toString()));
  return out.toBytes();
}

Uint8List replacePdfPagesWithJpegTask(
    (Uint8List, List<List<dynamic>>) args) {
  final replacements = <PdfPageJpegReplacement>[];
  for (final raw in args.$2) {
    if (raw.length != 8 || raw[0] is! int || raw[1] is! Uint8List ||
        raw[2] is! int || raw[3] is! int || raw[4] is! num ||
        raw[5] is! num || raw[6] is! String || raw[7] is! bool) {
      throw ArgumentError('bad realign replacement');
    }
    replacements.add(PdfPageJpegReplacement(
      page: raw[0] as int,
      jpeg: raw[1] as Uint8List,
      width: raw[2] as int,
      height: raw[3] as int,
      pageWidthPt: (raw[4] as num).toDouble(),
      pageHeightPt: (raw[5] as num).toDouble(),
      sha256: raw[6] as String,
      allowCoveredText: raw[7] as bool,
    ));
  }
  return replacePdfPagesWithJpeg(args.$1, replacements);
}
