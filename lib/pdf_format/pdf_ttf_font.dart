/* The TrueType parser of the app fonts ( lot 173 ): the tables of the
   outlines, the map of the characters, the metrics of the advances, then
   the sparse subset written at the export ( the glyph ids stay the ones
   of the original font ). The parse throws on the fonts of the wrong
   kind, the loader of the assets catches and skips them. Standard(s):
   ISO 32000, section 9 ( embedded TrueType fonts ). */
import 'dart:typed_data';

import 'pdf_font_base.dart';

/* One parsed TrueType file: the tables the editor reads, the map
   of the characters, the metrics of the advances. The parse
   throws on the fonts of the wrong kind ( the variable fonts of
   the CFF outlines never pass ), the loader of the assets catches
   and skips them. */
class PdfTtfFont {
  final String key;
  final Uint8List data;
  late int unitsPerEm;
  late int numGlyphs;
  late int indexToLocFormat;
  late int ascentUnits;
  late int descentUnits;
  late List<int> bboxUnits;
  final Map<int, int> cmap = {};
  late List<int> advances;
  /* lot 314: the permission of the embedding, the fsType field
     of the OS/2 table: 0 ( the default when the font carries
     none ) means the license installs the font anywhere */
  int fsType = 0;
  late Uint8List _glyf;
  late List<int> _loca;
  final Map<int, Set<int>> _components = {};

  PdfTtfFont(this.key, this.data);

  static PdfTtfFont parse(String key, Uint8List data) {
    final f = PdfTtfFont(key, data);
    f._parse();
    return f;
  }

  int _u16(int at) => (data[at] << 8) | data[at + 1];
  int _u32(int at) =>
      (data[at] << 24) | (data[at + 1] << 16) | (data[at + 2] << 8) | data[at + 3];

  /* one signed word of the file: the negative coordinates and
     the descents keep their two's complement */
  int _s16(int at) {
    final v = _u16(at);
    return v > 0x7fff ? v - 0x10000 : v;
  }

  /* lot 314: the license answers here. The low nibble of the
     fsType field: 0 installs the font anywhere, 8 allows the
     editable embedding of the documents, 2 restricts, 4 prints
     and previews only. The bit 8 forbids the subsetting, the
     bit 9 the outlines: the subsets need both, a font that
     answers false never rides a PDF */
  bool get embeddingAllowed {
    final perm = fsType & 0x000f;
    return (perm == 0 || perm == 0x0008) && (fsType & 0x0300) == 0;
  }

  /* the offset of one table of the directory, -1 when the font
     keeps none: the tables of the outlines rule the parse */
  int _table(String tag) {
    final count = _u16(4);
    for (var i = 0; i < count; i++) {
      final at = 12 + i * 16;
      if (String.fromCharCodes(data, at, at + 4) == tag) return _u32(at + 8);
    }
    return -1;
  }

  void _parse() {
    if (data.length < 12) {
      throw const PdfFontException('font too short');
    }
    final version = _u32(0);
    if (version != 0x00010000 && version != 0x74727565 /* true */) {
      throw const PdfFontException('font not ttf');
    }
    final glyfAt = _table('glyf');
    final locaAt = _table('loca');
    final headAt = _table('head');
    final hheaAt = _table('hhea');
    final hmtxAt = _table('hmtx');
    final maxpAt = _table('maxp');
    final cmapAt = _table('cmap');
    if (glyfAt < 0 || locaAt < 0 || headAt < 0 || hheaAt < 0 ||
        hmtxAt < 0 || maxpAt < 0 || cmapAt < 0) {
      throw const PdfFontException('font tables missing');
    }
    unitsPerEm = _u16(headAt + 18);
    indexToLocFormat = _u16(headAt + 50);
    if (indexToLocFormat != 0 && indexToLocFormat != 1) {
      throw const PdfFontException('loca format broken');
    }
    bboxUnits = [_s16(headAt + 36), _s16(headAt + 38),
      _s16(headAt + 40), _s16(headAt + 42)];
    ascentUnits = _u16(hheaAt + 4);
    descentUnits = _s16(hheaAt + 6);
    numGlyphs = _u16(maxpAt + 4);
    if (numGlyphs < 1 || unitsPerEm <= 0) {
      throw const PdfFontException('font metrics broken');
    }

    /* lot 314: the permission of the embedding reads the OS/2
       table when the font carries one: the parse stays tolerant,
       the loader of the assets decides on the answer */
    final os2At = _table('OS/2');
    if (os2At >= 0 && os2At + 10 <= data.length) {
      fsType = _u16(os2At + 8);
    }

    /* the loca: the offsets of the glyphs, the long format reads
       four bytes, the short one reads two and doubles them */
    _loca = List<int>.filled(numGlyphs + 1, 0);
    if (indexToLocFormat == 0) {
      for (var i = 0; i <= numGlyphs; i++) {
        _loca[i] = _u16(locaAt + i * 2) * 2;
      }
    } else {
      for (var i = 0; i <= numGlyphs; i++) {
        _loca[i] = _u32(locaAt + i * 4);
      }
    }
    _glyf = Uint8List.sublistView(data, glyfAt);

    /* the metrics: the glyphs after the shared ones read the
       advance of the last shared entry */
    final shared = _u16(hheaAt + 34);
    advances = List<int>.filled(numGlyphs, 0);
    for (var i = 0; i < numGlyphs; i++) {
      if (i < shared) {
        advances[i] = _u16(hmtxAt + i * 4);
      } else {
        advances[i] = shared > 0 ? _u16(hmtxAt + (shared - 1) * 4) : 0;
      }
    }

    /* the map of the characters: the format 12 covers the wide
       blocks ( the CJK ), the format 4 covers the rest, the best
       wins per character */
    final subCount = _u16(cmapAt + 2);
    var best4 = -1, best12 = -1;
    for (var i = 0; i < subCount; i++) {
      final at = cmapAt + 4 + i * 8;
      final platform = _u16(at);
      final encoding = _u16(at + 2);
      final offset = _u32(at + 4);
      /* the offset of the subtable counts from the head of the
         cmap table, the format of the subtable reads at that
         seat: the format 4 keeps it on two bytes, the format 12
         spreads it on four ( the little two byte read answers 0,
         the wide one tells the truth ) */
      final subAt = cmapAt + offset;
      final format = _u16(subAt);
      final formatWide = format == 0 ? _u32(subAt) : format;
      if (format == 4 && best4 < 0 &&
          (platform == 3 && encoding == 1 || platform == 0)) {
        best4 = subAt;
      }
      if (formatWide == 12 && best12 < 0 &&
          (platform == 3 && encoding == 10 || platform == 0)) {
        best12 = subAt;
      }
    }
    if (best12 >= 0) {
      /* the groups of the format 12 start behind the count: the
         format, the reserved, the length and the language take
         sixteen bytes */
      final n = _u32(best12 + 16);
      for (var i = 0; i < n; i++) {
        final at = best12 + 20 + i * 12;
        final start = _u32(at), end = _u32(at + 4), gid = _u32(at + 8);
        for (var c = start; c <= end && c - start < 0x10000; c++) {
          cmap[c] = gid + (c - start);
        }
      }
    }
    if (best4 >= 0) {
      final segCount = _u16(best4 + 6) ~/ 2;
      final endAt = best4 + 14, startAt = endAt + segCount * 2 + 2;
      final deltaAt = startAt + segCount * 2, rangeAt = deltaAt + segCount * 2;
      for (var i = 0; i < segCount; i++) {
        final end = _u16(endAt + i * 2), start = _u16(startAt + i * 2);
        final delta = _u16(deltaAt + i * 2);
        final rangeOffset = _u16(rangeAt + i * 2);
        for (var c = start; c <= end; c++) {
          int gid;
          if (rangeOffset == 0) {
            gid = (c + delta) & 0xffff;
          } else {
            final at = rangeAt + i * 2 + rangeOffset + (c - start) * 2;
            if (at + 2 > data.length) continue;
            gid = _u16(at);
            if (gid != 0) gid = (gid + delta) & 0xffff;
          }
          if (gid != 0) cmap.putIfAbsent(c, () => gid);
        }
      }
    }
  }

  /* the glyph of one character, 0 when the font draws nothing
     for it: the zero glyph of TrueType shows the blank */
  int glyphOf(int cp) => cmap[cp] ?? 0;

  /* the advance of one glyph in the thousandths of the em: the
     units of the fonts of the PDF */
  int advance1000(int gid) =>
      (gid >= 0 && gid < numGlyphs)
          ? (advances[gid] * 1000 / unitsPerEm).round()
          : 0;

  /* the bytes of one glyph in the table of the outlines */
  Uint8List _glyphData(int gid) {
    if (gid < 0 || gid >= numGlyphs) return Uint8List(0);
    final a = _loca[gid], b = _loca[gid + 1];
    if (b <= a) return Uint8List(0);
    return Uint8List.sublistView(_glyf, a, b);
  }

  /* the components of one composite glyph, the composites of the
     composites included: a subset never loses a stroke */
  Set<int> componentsOf(int gid) {
    final cached = _components[gid];
    if (cached != null) return cached;
    final out = <int>{};
    /* the seat lands before the walk: a composite that points at
       its own glyph never loops for ever */
    _components[gid] = out;
    final g = _glyphData(gid);
    if (g.length >= 2 && (g[0] << 8 | g[1]) < 0) {
      /* the negative count of the contours marks the composite:
         the pairs of the flag and the glyph walk until the last
         component */
      var at = 10;
      while (at + 4 <= g.length) {
        final flags = (g[at] << 8) | g[at + 1];
        final comp = (g[at + 2] << 8) | g[at + 3];
        at += 4;
        at += (flags & 0x0001) != 0 ? 4 : 2;
        if ((flags & 0x0080) != 0) {
          at += 8;
        } else if ((flags & 0x0040) != 0) {
          at += 4;
        } else if ((flags & 0x0008) != 0) {
          at += 2;
        }
        if (comp < numGlyphs) {
          out.add(comp);
          out.addAll(componentsOf(comp));
        }
        if ((flags & 0x0020) != 0) {
          /* the instructions of the composite follow the last
             component: their length counts the bytes the walk
             never reads */
          var instr = 0;
          if (at + 2 <= g.length) instr = (g[at] << 8) | g[at + 1];
          at += 2 + instr;
        }
        if ((flags & 0x0008) == 0) break; /* no more components */
      }
    }
    return out;
  }

  /* Writes the sparse subset of the used glyphs: the ids stay the
     ones of the original font, the glyphs the marks never drew
     keep empty seats, the directory carries the checksums the
     readers check. The chars map only the characters that land
     on a kept glyph. */
  Uint8List subset(Set<int> usedGids, Map<int, int> charToGid) {
    final keep = <int>{0, ...usedGids};
    for (final gid in usedGids) {
      keep.addAll(componentsOf(gid));
    }
    final glyphBytes = <int, Uint8List>{};
    for (final gid in keep) {
      glyphBytes[gid] = _glyphData(gid);
    }

    /* the new glyf: the kept glyphs stack in order, the seats pad
       to four bytes the way the TrueType wants them */
    final glyf = BytesBuilder(copy: false);
    final newLoca = List<int>.filled(numGlyphs + 1, 0);
    var at = 0;
    for (var gid = 0; gid <= numGlyphs; gid++) {
      newLoca[gid] = at;
      if (gid < numGlyphs && keep.contains(gid)) {
        final g = glyphBytes[gid] ?? Uint8List(0);
        glyf.add(g);
        at += g.length;
        final pad = (4 - at % 4) % 4;
        for (var i = 0; i < pad; i++) {
          glyf.addByte(0);
          at++;
        }
      }
    }
    final glyfBytes = glyf.toBytes();

    /* the hmtx of the subset: every glyph keeps its seat, the
       unused ones read zero */
    final hmtx = BytesBuilder(copy: false);
    for (var gid = 0; gid < numGlyphs; gid++) {
      final adv = keep.contains(gid) ? advances[gid] : 0;
      hmtx.addByte(adv >> 8);
      hmtx.addByte(adv & 0xff);
      hmtx.addByte(0);
      hmtx.addByte(0);
    }
    final hmtxBytes = hmtx.toBytes();

    /* the loca of the subset, the long format only */
    final locaBytes = BytesBuilder(copy: false);
    for (var gid = 0; gid <= numGlyphs; gid++) {
      final v = newLoca[gid];
      locaBytes.addByte(v >> 24 & 0xff);
      locaBytes.addByte(v >> 16 & 0xff);
      locaBytes.addByte(v >> 8 & 0xff);
      locaBytes.addByte(v & 0xff);
    }
    final locaData = locaBytes.toBytes();

    /* the head keeps its seat, the loca turns long, the checksum
     fixes itself at the end */
    Uint8List copyTable(String tag) {
      final at = _table(tag);
      var len = 0;
      final count = _u16(4);
      for (var i = 0; i < count; i++) {
        final d = 12 + i * 16;
        if (String.fromCharCodes(data, d, d + 4) == tag) {
          len = _u32(d + 12);
          break;
        }
      }
      if (at < 0 || len <= 0 || at + len > data.length) {
        throw PdfFontException('$tag table broken');
      }
      return Uint8List.fromList(Uint8List.sublistView(data, at, at + len));
    }

    final headBytes = copyTable('head');
    headBytes[50] = 0;
    headBytes[51] = 1;
    for (var i = 8; i < 12; i++) {
      headBytes[i] = 0;
    }

    /* the metrics of the subset keep their original count: the
       unused glyphs read the zero advance */
    final hheaBytes = copyTable('hhea');
    hheaBytes[34] = (numGlyphs >> 8) & 0xff;
    hheaBytes[35] = numGlyphs & 0xff;

    final maxpBytes = copyTable('maxp');

    final cmapBytes = _buildCmap4(charToGid);

    /* the tables the subset copies as they are: the readers of the
       PDF never read them, the readers of the system font do */
    final tables = <String, Uint8List>{
      'cmap': cmapBytes,
      'glyf': glyfBytes,
      'head': headBytes,
      'hhea': hheaBytes,
      'hmtx': hmtxBytes,
      'loca': locaData,
      'maxp': maxpBytes,
    };
    for (final tag in const ['name', 'OS/2', 'post']) {
      final at = _table(tag);
      if (at >= 0) {
        /* the length of the table reads its own seat of the
           directory: the copies never eat their neighbours */
        var len = 0;
        final count = _u16(4);
        for (var i = 0; i < count; i++) {
          final d = 12 + i * 16;
          if (String.fromCharCodes(data, d, d + 4) == tag) {
            len = _u32(d + 12);
            break;
          }
        }
        if (len <= 0 || at + len > data.length) continue;
        tables[tag] = Uint8List.fromList(
            Uint8List.sublistView(data, at, at + len));
      }
    }
    return _buildTtf(tables);
  }

  /* a cmap of the format 4 over the kept characters: the segments
     pack the neighbours, the glyph ids stay the originals */
  Uint8List _buildCmap4(Map<int, int> charToGid) {
    final entries = charToGid.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    if (entries.isEmpty) {
      /* the empty map still writes one valid segment: the reader
         wants the shape of the table */
      entries.add(const MapEntry(0xffff, 0));
    }
    /* the segments: the neighbours pack, the runs where the glyph
       rises with the character read as a delta, the others read
       their own array of ids */
    final segs = <List<int>>[];
    var i = 0;
    while (i < entries.length) {
      var j = i;
      while (j + 1 < entries.length &&
          entries[j + 1].key == entries[j].key + 1 &&
          entries[j + 1].value == entries[j].value + 1) {
        j++;
      }
      segs.add([entries[i].key, entries[j].key, 0]); /* start, end, mode */
      i = j + 1;
    }
    final last = segs.last;
    if (last[1] != 0xffff) {
      segs.add([0xffff, 0xffff, 0]);
    }
    final segCount = segs.length;
    final glyphArrays = <List<int>>[];
    final idDeltas = List<int>.filled(segCount, 0);
    final rangeOffsets = List<int>.filled(segCount, 0);
    for (var s = 0; s < segCount; s++) {
      final start = segs[s][0], end = segs[s][1];
      final firstGid = charToGid[start] ?? 0;
      var contiguous = true;
      for (var c = start; c <= end; c++) {
        if ((charToGid[c] ?? 0) != firstGid + (c - start)) {
          contiguous = false;
          break;
        }
      }
      if (contiguous) {
        idDeltas[s] = (firstGid - start) & 0xffff;
        rangeOffsets[s] = 0;
        glyphArrays.add(const []);
      } else {
        glyphArrays
            .add([for (var c = start; c <= end; c++) charToGid[c] ?? 0]);
      }
    }
    final headerLen = 16 + segCount * 8;
    var glyphAt = headerLen;
    final glyphStarts = <int>[];
    for (final a in glyphArrays) {
      glyphStarts.add(glyphAt);
      glyphAt += a.length * 2;
    }
    /* the range offset of one segment: the distance from its own
       seat to its array of ids, the formula of the specification */
    for (var s = 0; s < segCount; s++) {
      if (rangeOffsets[s] == 0 && glyphArrays[s].isEmpty) continue;
      /* the formula of the specification: the offset counts from
         the seat of the segment to its array of ids */
      rangeOffsets[s] = glyphStarts[s] - (16 + segCount * 6 + s * 2);
    }
    final out = BytesBuilder(copy: false);
    void u16(int v) {
      out.addByte(v >> 8 & 0xff);
      out.addByte(v & 0xff);
    }

    /* the header of the table: one subtable, the platform of the
       Windows and its Unicode encoding */
    u16(0); /* the version of the table */
    u16(1); /* one subtable */
    u16(3); /* the platform */
    u16(1); /* the encoding */
    u16(0);
    u16(12); /* the offset of the subtable */
    u16(4); /* the format */
    var length = 16 + segCount * 8;
    for (final a in glyphArrays) {
      length += a.length * 2;
    }
    u16(length);
    u16(0); /* the language */
    u16(segCount * 2);
    /* the search fields of the specification: the readers of the
       wild files read them, the subsets stay polite */
    var es = 0;
    while ((1 << (es + 1)) <= segCount) {
      es++;
    }
    u16(2 * (1 << es)); /* the search range */
    u16(es); /* the entry selector */
    u16(segCount * 2 - 2 * (1 << es)); /* the range shift */
    for (final s in segs) {
      u16(s[1]);
    }
    u16(0); /* the reserved pad */
    for (final s in segs) {
      u16(s[0]);
    }
    for (var s = 0; s < segCount; s++) {
      u16(idDeltas[s]);
    }
    for (var s = 0; s < segCount; s++) {
      u16(rangeOffsets[s]);
    }
    for (final a in glyphArrays) {
      for (final gid in a) {
        u16(gid);
      }
    }
    return out.toBytes();
  }

  /* one TrueType out of the tables: the directory sorts the tags,
     the checksums fill the seats, the head fixes the whole file */
  Uint8List _buildTtf(Map<String, Uint8List> tables) {
    final tags = tables.keys.toList()..sort();
    final numTables = tags.length;
    var entrySelector = 0;
    while ((1 << (entrySelector + 1)) <= numTables) {
      entrySelector++;
    }
    final searchRange = 16 * (1 << entrySelector);

    /* the seat of every table: the data pads to four bytes */
    final padded = <String, Uint8List>{};
    for (final tag in tags) {
      final b = tables[tag]!;
      final pad = (4 - b.length % 4) % 4;
      final p = Uint8List(b.length + pad);
      p.setAll(0, b);
      padded[tag] = p;
    }
    var at = 12 + numTables * 16;
    final offsets = <String, int>{};
    for (final tag in tags) {
      offsets[tag] = at;
      at += padded[tag]!.length;
    }
    final total = at;

    final out = Uint8List(total);
    void u16(int pos, int v) {
      out[pos] = v >> 8 & 0xff;
      out[pos + 1] = v & 0xff;
    }

    void u32(int pos, int v) {
      out[pos] = v >> 24 & 0xff;
      out[pos + 1] = v >> 16 & 0xff;
      out[pos + 2] = v >> 8 & 0xff;
      out[pos + 3] = v & 0xff;
    }

    u32(0, 0x00010000);
    u16(4, numTables);
    u16(6, searchRange);
    u16(8, entrySelector);
    u16(10, numTables * 16 - searchRange);
    for (var i = 0; i < numTables; i++) {
      final tag = tags[i];
      final b = padded[tag]!;
      final d = 12 + i * 16;
      for (var k = 0; k < 4; k++) {
        out[d + k] = tag.codeUnitAt(k);
      }
      u32(d + 4, _checksum(b, 0, b.length));
      u32(d + 8, offsets[tag]!);
      u32(d + 12, b.length);
      out.setAll(offsets[tag]!, b);
    }

    /* the checksum of the whole file with the adjustment at zero
       fixes the adjustment of the head */
    final headAt = offsets['head']!;
    for (var i = 8; i < 12; i++) {
      out[headAt + i] = 0;
    }
    final whole = _checksum(out, 0, out.length);
    final adjust = (0xb1b0afba - whole) & 0xffffffff;
    u32(headAt + 8, adjust);
    return out;
  }

  /* the sum of the big endian words of one range, the tail pads
     with zeros the way the TrueType counts */
  static int _checksum(Uint8List b, int from, int to) {
    var sum = 0;
    var i = from;
    while (i < to) {
      var v = 0;
      for (var k = 0; k < 4; k++) {
        v = (v << 8) | (i + k < to ? b[i + k] : 0);
      }
      sum = (sum + v) & 0xffffffff;
      i += 4;
    }
    return sum;
  }

  /* the embed of the subset for the stamper: the widths of the
     used glyphs in the units of the PDF */
  PdfFontEmbed embed(Set<int> usedGids, Map<int, int> charToGid) {
    final ttf = subset(usedGids, charToGid);
    final gids = usedGids.toList()..sort();
    final widths = <int, int>{};
    for (final gid in gids) {
      widths[gid] = advance1000(gid);
    }
    /* lot 313: the ids back to the characters ( the ordered walk
       keeps the first code point of every glyph ) */
    final chars = <int, int>{};
    final keys = charToGid.keys.toList()..sort();
    for (final cp in keys) {
      final gid = charToGid[cp]!;
      if (!usedGids.contains(gid)) continue;
      chars.putIfAbsent(gid, () => cp);
    }
    return PdfFontEmbed(
      key,
      ttf,
      gids,
      widths,
      (ascentUnits * 1000 / unitsPerEm).round(),
      (descentUnits * 1000 / unitsPerEm).round(),
      [for (final v in bboxUnits) (v * 1000 / unitsPerEm).round()],
      chars,
    );
  }
}
