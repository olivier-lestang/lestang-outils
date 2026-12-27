part of 'pdf_stamper.dart';

/* Module: Font objects, PDF value serialization and background isolate tasks.
   This part shares the stamper library so its private implementation
   types remain encapsulated. */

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

