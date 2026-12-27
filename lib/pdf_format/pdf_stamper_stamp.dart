part of 'pdf_stamper.dart';

/* Module: Page and annotation readers plus the incremental stamp writers.
   This part shares the stamper library so its private implementation
   types remain encapsulated. */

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
