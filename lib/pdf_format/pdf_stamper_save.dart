part of 'pdf_stamper.dart';

/* Module: Info and XMP saves, signature reads and the complete rewrite.
   This part shares the stamper library so its private implementation
   types remain encapsulated. */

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
    */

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
/// Lot 525: when the catalog owns an XMP /Metadata stream the same
/// honesty walks there ( the Producer, the ModifyDate and the
/// MetadataDate of the flow, the words the readers that prefer the
/// XMP display, Acrobat first ) through the native core of
/// pdf_xmp.dart: the treatment of the PDF files lives in C++, the
/// rule of Olivier. The files without XMP answer their bytes of
/// always.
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
    var num = pdf.size;
    for (final e in pdf.xref.keys) {
      if (e >= num) num = e + 1;
    }
    final out = BytesBuilder(copy: false);
    out.add(src);
    final at = out.length;
    out.add(utf8.encode('$num 0 obj\n${_writeDict(dict)}\nendobj\n'));
    /* lot 525: the XMP flow of the catalog answers the same
       honesty as /Info. Only a catalog that owns a /Metadata
       stream ( /Type /Metadata ) walks here: the flow decodes (
       the flate of the writers, the plain bytes of the hand-made
       files ), the native core of pdf_xmp.dart updates the three
       fields the readers that prefer the XMP display ( Acrobat
       first ), and the update lands as a new /Metadata object
       plus a copy of the catalog that points at it. A file without
       XMP, an exotic filter, a date that does not parse: the
       answer stays bit-identical to the lot 324, the honest save
       never guesses an XML. */
    final rowOffsets = <int>[at];
    var rootOut = _writeValue(pdf.trailer['Root']);
    final catalog = _resolveDict(pdf, pdf.trailer['Root']);
    final metaRef = catalog == null ? null : catalog['Metadata'];
    if (metaRef is PdfStampRef) {
      final meta = pdf.object(metaRef.num);
      if (meta is _StreamObject &&
          pdfNameOf(meta.dict['Type']) == 'Metadata') {
        final filter = meta.dict['Filter'];
        final flate = filter == null ||
            pdfNameOf(filter) == 'FlateDecode' ||
            (filter is List &&
                filter.any((f) => pdfNameOf(f) == 'FlateDecode'));
        final iso = xmpIsoDateOfPdfDate(modDate);
        if (flate && iso != null) {
          /* the reader of the stream already undid the flate of
             the filter: the flow walks in decoded, a second pass
             would cook the bytes twice and the honest save would
             answer the bytes of always */
          final flow = meta.data;
          final xmp =
              pdfXmpUpdate(flow, producer: kSaveProducer, modifyDate: iso);
          if (xmp != null) {
            final metaNum = num + 1;
            final catNum = num + 2;
            final packed =
                Uint8List.fromList(ZLibCodec(level: 9).encode(xmp));
            final metaAt = out.length;
            out.add(utf8.encode(
                '$metaNum 0 obj\n<< /Type /Metadata /Subtype /XML '
                '/Length ${packed.length} /Filter /FlateDecode >>\n'
                'stream\n'));
            out.add(packed);
            out.add(utf8.encode('\nendstream\nendobj\n'));
            rowOffsets.add(metaAt);
            final catAt = out.length;
            final newCatalog = Map<String, dynamic>.from(catalog!);
            newCatalog['Metadata'] = PdfStampRef(metaNum, 0);
            out.add(utf8.encode(
                '$catNum 0 obj\n${_writeDict(newCatalog)}\nendobj\n'));
            rowOffsets.add(catAt);
            rootOut = '$catNum 0 R';
          }
        }
      }
    }
    final xrefAt = out.length;
    final rows = rowOffsets.length;
    final size = num + rows > pdf.size ? num + rows : pdf.size;
    final buf = StringBuffer('xref\n$num $rows\n');
    for (final o in rowOffsets) {
      buf.write('${o.toString().padLeft(10, '0')} 00000 n \n');
    }
    buf.write('trailer\n<< /Size $size /Root $rootOut');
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

