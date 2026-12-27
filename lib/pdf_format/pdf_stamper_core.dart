part of 'pdf_stamper.dart';

/* Module: Core values and the cross-reference, object and page-tree reader.
   This part shares the stamper library so its private implementation
   types remain encapsulated. */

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
