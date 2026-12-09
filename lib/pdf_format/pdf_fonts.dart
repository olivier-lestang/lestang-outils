/* The Unicode fonts of PDF files ( lot 173 ), shared by the render
   worker and the editor: the annotations
   of the languages of the site leave the single byte page of the
   Windows ANSI. A text holds one script or several: the pure
   Latin marks keep their Helvetica of the lot 172 ( a base font
   the readers hold, the accents travel in the single bytes, the
   screen never changed a pixel ), every mark that carries a
   character outside that page moves entirely into the fonts of
   the app ( no change of font in the middle of a word: the whole
   mark reads in the embedded fonts, the Latin included ). The
   file parses the TrueType fonts of the assets ( the tables of the
   outlines, the map of the characters, the metrics ), then writes
   a subset at the export: the glyphs the marks use, the outlines
   of the composites included, the ids of the glyphs untouched (
   the sparse subset: the numbers of the glyphs stay the ones of
   the original font, the page of the file keeps the widths of
   every glyph it draws ). The Arabic shapes through the
   presentation forms of Unicode ( the joining types of the
   standard, the ligatures of the lam-alef ), the Hebrew reads
   right to left, the Devanagari and the Bengali reorder the vowel
   signs that write before their consonant, the Thai and the
   Burmese pass as they are. The bidi walks the runs of the
   scripts: the right to left lines read their runs in the visual
   order, the numbers and the Latin inside them keep their own
   order. Lot 314: the license of every font reads in its
   OS/2 table, a font that forbids the embedding never rides
   a file. Lot 315: the CJK the assets never dressed paints
   through the referenced face of the reader ( the model of
   Foxit: the name, the Unicode CMap, no byte of the font ).
   All under an MIT or related Apache license.
   Standard(s): ISO 32000, section 9 (embedded TrueType fonts).
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

/* the refusal of the fonts: a broken asset throws one clear
   message, the export of the organiser shows it to the user */
class PdfFontException implements Exception {
  final String message;
  const PdfFontException(this.message);
  @override
  String toString() => message;
}

/* one character of the text to its byte of the Windows ANSI page:
   the shared truth of the Helvetica runs and the tests of the
   stream, -1 when the page holds nothing for the character */
int pdfCp1252(int code) {
  if (code >= 0x20 && code <= 0x7e) return code;
  if (code >= 0xa0 && code <= 0xff) return code;
  const latin1 = {
    0x20ac: 0x80, 0x201a: 0x82, 0x0192: 0x83, 0x201e: 0x84,
    0x2026: 0x85, 0x2020: 0x86, 0x2021: 0x87, 0x02c6: 0x88,
    0x2030: 0x89, 0x0160: 0x8a, 0x2039: 0x8b, 0x0152: 0x8c,
    0x017d: 0x8e, 0x2018: 0x91, 0x2019: 0x92, 0x201c: 0x93,
    0x201d: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97,
    0x02dc: 0x98, 0x2122: 0x99, 0x0161: 0x9a, 0x203a: 0x9b,
    0x0153: 0x9c, 0x017e: 0x9e, 0x0178: 0x9f,
  };
  return latin1[code] ?? -1;
}

/* the name of the resource of one font: the letters of the key
   stay, the others fold into their hex, the stream and the
   resources of the page always agree on the name */
String pdfFontResourceName(String key) {
  final out = StringBuffer('LsU');
  for (final c in key.runes) {
    if (c >= 0x41 && c <= 0x5a || c >= 0x61 && c <= 0x7a || c >= 0x30 && c <= 0x39) {
      out.writeCharCode(c);
    } else {
      out.write('#${c.toRadixString(16).padLeft(2, '0')}');
    }
  }
  return out.toString();
}

/* The font of one export, ready for the stamper: the subset of
   the TrueType file, the widths of the glyphs the marks drew (
   in the thousandths of the em, the units of the fonts of the
   PDF ), the ascent and the descent of the metrics, the box of
   the outlines. The stamper embeds it once, the pages reference
   it by its name. Lot 313: the ids of the glyphs walk back to
   their code points ( the first character of a glyph wins, the
   ligatures answer their presentation form ), the /ToUnicode of
   the stamper reads the map, the readers search and copy the
   text of the embedded words. */
class PdfFontEmbed {
  final String key;
  final Uint8List ttf;
  final List<int> gids;
  final Map<int, int> width1000;
  final int ascent1000;
  final int descent1000;
  final List<int> bbox1000;
  final Map<int, int> chars;
  const PdfFontEmbed(this.key, this.ttf, this.gids, this.width1000,
      this.ascent1000, this.descent1000, this.bbox1000,
      [this.chars = const {}]);
}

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
// Génération automatique depuis ArabicShaping.txt (Unicode 16.0.0) et les
// décompositions <isolated>/<final>/<initial>/<medial> (FB50-FDFF).
// 0 = pas de forme pour cette position (retomber sur le caractère de base).
const List<(int, int)> kArabicJoinDual = [
  (0x0620, 0x0620),
  (0x0626, 0x0626),
  (0x0628, 0x0628),
  (0x062A, 0x062E),
  (0x0633, 0x063F),
  (0x0641, 0x0647),
  (0x0649, 0x064A),
  (0x066E, 0x066F),
  (0x0678, 0x0687),
  (0x069A, 0x06BF),
  (0x06C1, 0x06C2),
  (0x06CC, 0x06CC),
  (0x06CE, 0x06CE),
  (0x06D0, 0x06D1),
  (0x06FA, 0x06FC),
  (0x06FF, 0x06FF),
  (0x0712, 0x0714),
  (0x071A, 0x071D),
  (0x071F, 0x0727),
  (0x0729, 0x0729),
  (0x072B, 0x072B),
  (0x072D, 0x072E),
  (0x074E, 0x0758),
  (0x075C, 0x076A),
  (0x076D, 0x0770),
  (0x0772, 0x0772),
  (0x0775, 0x0777),
  (0x077A, 0x077F),
  (0x07CA, 0x07EA),
  (0x0841, 0x0845),
  (0x0848, 0x0848),
  (0x084A, 0x0853),
  (0x0855, 0x0855),
  (0x0860, 0x0860),
  (0x0862, 0x0865),
  (0x0868, 0x0868),
  (0x0886, 0x0886),
  (0x0889, 0x088D),
  (0x08A0, 0x08A9),
  (0x08AF, 0x08B0),
  (0x08B3, 0x08B8),
  (0x08BA, 0x08C8),
];

const List<(int, int)> kArabicJoinRight = [
  (0x0622, 0x0625),
  (0x0627, 0x0627),
  (0x0629, 0x0629),
  (0x062F, 0x0632),
  (0x0648, 0x0648),
  (0x0671, 0x0673),
  (0x0675, 0x0677),
  (0x0688, 0x0699),
  (0x06C0, 0x06C0),
  (0x06C3, 0x06CB),
  (0x06CD, 0x06CD),
  (0x06CF, 0x06CF),
  (0x06D2, 0x06D3),
  (0x06D5, 0x06D5),
  (0x06EE, 0x06EF),
  (0x0710, 0x0710),
  (0x0715, 0x0719),
  (0x071E, 0x071E),
  (0x0728, 0x0728),
  (0x072A, 0x072A),
  (0x072C, 0x072C),
  (0x072F, 0x072F),
  (0x074D, 0x074D),
  (0x0759, 0x075B),
  (0x076B, 0x076C),
  (0x0771, 0x0771),
  (0x0773, 0x0774),
  (0x0778, 0x0779),
  (0x0840, 0x0840),
  (0x0846, 0x0847),
  (0x0849, 0x0849),
  (0x0854, 0x0854),
  (0x0856, 0x0858),
  (0x0867, 0x0867),
  (0x0869, 0x086A),
  (0x0870, 0x0882),
  (0x088E, 0x088E),
  (0x08AA, 0x08AC),
  (0x08AE, 0x08AE),
  (0x08B1, 0x08B2),
  (0x08B9, 0x08B9),
];

// base -> (isolated, final, initial, medial)
const Map<int, (int, int, int, int)> kArabicForms = {
  0x0622: (0xFE81, 0xFE82, 0x0000, 0x0000),
  0x0623: (0xFE83, 0xFE84, 0x0000, 0x0000),
  0x0624: (0xFE85, 0xFE86, 0x0000, 0x0000),
  0x0625: (0xFE87, 0xFE88, 0x0000, 0x0000),
  0x0626: (0xFE89, 0xFE8A, 0xFE8B, 0xFE8C),
  0x0627: (0xFE8D, 0xFE8E, 0x0000, 0x0000),
  0x0628: (0xFE8F, 0xFE90, 0xFE91, 0xFE92),
  0x0629: (0xFE93, 0xFE94, 0x0000, 0x0000),
  0x062A: (0xFE95, 0xFE96, 0xFE97, 0xFE98),
  0x062B: (0xFE99, 0xFE9A, 0xFE9B, 0xFE9C),
  0x062C: (0xFE9D, 0xFE9E, 0xFE9F, 0xFEA0),
  0x062D: (0xFEA1, 0xFEA2, 0xFEA3, 0xFEA4),
  0x062E: (0xFEA5, 0xFEA6, 0xFEA7, 0xFEA8),
  0x062F: (0xFEA9, 0xFEAA, 0x0000, 0x0000),
  0x0630: (0xFEAB, 0xFEAC, 0x0000, 0x0000),
  0x0631: (0xFEAD, 0xFEAE, 0x0000, 0x0000),
  0x0632: (0xFEAF, 0xFEB0, 0x0000, 0x0000),
  0x0633: (0xFEB1, 0xFEB2, 0xFEB3, 0xFEB4),
  0x0634: (0xFEB5, 0xFEB6, 0xFEB7, 0xFEB8),
  0x0635: (0xFEB9, 0xFEBA, 0xFEBB, 0xFEBC),
  0x0636: (0xFEBD, 0xFEBE, 0xFEBF, 0xFEC0),
  0x0637: (0xFEC1, 0xFEC2, 0xFEC3, 0xFEC4),
  0x0638: (0xFEC5, 0xFEC6, 0xFEC7, 0xFEC8),
  0x0639: (0xFEC9, 0xFECA, 0xFECB, 0xFECC),
  0x063A: (0xFECD, 0xFECE, 0xFECF, 0xFED0),
  0x0641: (0xFED1, 0xFED2, 0xFED3, 0xFED4),
  0x0642: (0xFED5, 0xFED6, 0xFED7, 0xFED8),
  0x0643: (0xFED9, 0xFEDA, 0xFEDB, 0xFEDC),
  0x0644: (0xFEDD, 0xFEDE, 0xFEDF, 0xFEE0),
  0x0645: (0xFEE1, 0xFEE2, 0xFEE3, 0xFEE4),
  0x0646: (0xFEE5, 0xFEE6, 0xFEE7, 0xFEE8),
  0x0647: (0xFEE9, 0xFEEA, 0xFEEB, 0xFEEC),
  0x0648: (0xFEED, 0xFEEE, 0x0000, 0x0000),
  0x0649: (0xFEEF, 0xFEF0, 0xFBE8, 0xFBE9),
  0x064A: (0xFEF1, 0xFEF2, 0xFEF3, 0xFEF4),
  0x0671: (0xFB50, 0xFB51, 0x0000, 0x0000),
  0x0679: (0xFB66, 0xFB67, 0xFB68, 0xFB69),
  0x067A: (0xFB5E, 0xFB5F, 0xFB60, 0xFB61),
  0x067B: (0xFB52, 0xFB53, 0xFB54, 0xFB55),
  0x067E: (0xFB56, 0xFB57, 0xFB58, 0xFB59),
  0x067F: (0xFB62, 0xFB63, 0xFB64, 0xFB65),
  0x0680: (0xFB5A, 0xFB5B, 0xFB5C, 0xFB5D),
  0x0683: (0xFB76, 0xFB77, 0xFB78, 0xFB79),
  0x0684: (0xFB72, 0xFB73, 0xFB74, 0xFB75),
  0x0686: (0xFB7A, 0xFB7B, 0xFB7C, 0xFB7D),
  0x0687: (0xFB7E, 0xFB7F, 0xFB80, 0xFB81),
  0x0688: (0xFB88, 0xFB89, 0x0000, 0x0000),
  0x068C: (0xFB84, 0xFB85, 0x0000, 0x0000),
  0x068D: (0xFB82, 0xFB83, 0x0000, 0x0000),
  0x068E: (0xFB86, 0xFB87, 0x0000, 0x0000),
  0x0691: (0xFB8C, 0xFB8D, 0x0000, 0x0000),
  0x0698: (0xFB8A, 0xFB8B, 0x0000, 0x0000),
  0x06A4: (0xFB6A, 0xFB6B, 0xFB6C, 0xFB6D),
  0x06A6: (0xFB6E, 0xFB6F, 0xFB70, 0xFB71),
  0x06A9: (0xFB8E, 0xFB8F, 0xFB90, 0xFB91),
  0x06AD: (0xFBD3, 0xFBD4, 0xFBD5, 0xFBD6),
  0x06AF: (0xFB92, 0xFB93, 0xFB94, 0xFB95),
  0x06B1: (0xFB9A, 0xFB9B, 0xFB9C, 0xFB9D),
  0x06B3: (0xFB96, 0xFB97, 0xFB98, 0xFB99),
  0x06BA: (0xFB9E, 0xFB9F, 0x0000, 0x0000),
  0x06BB: (0xFBA0, 0xFBA1, 0xFBA2, 0xFBA3),
  0x06BE: (0xFBAA, 0xFBAB, 0xFBAC, 0xFBAD),
  0x06C0: (0xFBA4, 0xFBA5, 0x0000, 0x0000),
  0x06C1: (0xFBA6, 0xFBA7, 0xFBA8, 0xFBA9),
  0x06C5: (0xFBE0, 0xFBE1, 0x0000, 0x0000),
  0x06C6: (0xFBD9, 0xFBDA, 0x0000, 0x0000),
  0x06C7: (0xFBD7, 0xFBD8, 0x0000, 0x0000),
  0x06C8: (0xFBDB, 0xFBDC, 0x0000, 0x0000),
  0x06C9: (0xFBE2, 0xFBE3, 0x0000, 0x0000),
  0x06CB: (0xFBDE, 0xFBDF, 0x0000, 0x0000),
  0x06CC: (0xFBFC, 0xFBFD, 0xFBFE, 0xFBFF),
  0x06D0: (0xFBE4, 0xFBE5, 0xFBE6, 0xFBE7),
  0x06D2: (0xFBAE, 0xFBAF, 0x0000, 0x0000),
  0x06D3: (0xFBB0, 0xFBB1, 0x0000, 0x0000),
};

// second caractère d'une ligature lam-alef -> (isolated, final)
const Map<int, (int, int)> kLamAlefForms = {
  0x0622: (0xFEF5, 0xFEF6),
  0x0623: (0xFEF7, 0xFEF8),
  0x0625: (0xFEF9, 0xFEFA),
  0x0627: (0xFEFB, 0xFEFC),
};

/* one piece of one line of a text: either the Helvetica of the lot
   172 ( the key stays null, the letters read their Windows ANSI
   bytes ), or one embedded font ( the glyphs travel as their ids,
   the widths come from the metrics of the TrueType ). The pieces
   arrive in the DISPLAY order: the encoder already walked the
   bidi, the stream draws them left to right. */
class PdfTextPiece {
  /* null for the Helvetica, the key of the font otherwise */
  final String? fontKey;
  /* the text of a Helvetica piece ( the escaping happens at the
     stream ), empty for the embedded fonts */
  final String latin;
  /* the glyphs of an embedded piece, in the display order, the
     codepoints of a referenced piece ( lot 315 ) */
  final List<int> gids;
  /* lot 315: the piece rides a face the reader owns ( the model
     of Foxit ), its gids hold the codepoints of the text */
  final bool reference;
  /* the width of the piece in fractions of the em: the stream
     positions the next piece behind it */
  final double widthEm;
  const PdfTextPiece.helvetica(this.latin, this.widthEm)
      : fontKey = null,
        gids = const [],
        reference = false;
  const PdfTextPiece.glyphs(this.fontKey, this.gids, this.widthEm)
      : latin = '',
        reference = false;
  const PdfTextPiece.reference(this.fontKey, this.gids, this.widthEm)
      : latin = '',
        reference = true;
}

/* one line of the text: the pieces read in the display order */
class PdfTextLine {
  final List<PdfTextPiece> pieces;
  const PdfTextLine(this.pieces);
}

/* The fonts of one export: the TrueType files of the assets parse
   once, the shaping of the texts asks them, the embeds of the
   subsets answer at the end. The loader of the organiser reads
   the assets it finds ( the manifest decides, a font the user
   never downloaded never blocks the export: its scripts report
   as missing, the rest draws ). */
class PdfTextEncoder {
  final Map<String, PdfTtfFont> fonts = {};
  /* the keys of the fonts the text asked and the assets never
     gave: the organiser warns the user once */
  final Set<String> missingFonts = {};
  /* the characters no loaded font draws: nothing drops silently */
  final Set<int> missingChars = {};
  /* lot 314: the fonts the license refuses to embed: their runs
     keep the gap of always, nothing rides a file against the
     law of its author */
  final Set<String> restrictedFonts = {};
  /* lot 315: the annotations ask the referenced faces: a family
     the assets never dressed ( the file missing, the license
     refusing ) paints through the face of the reader, the
     codepoints collect here for the /ToUnicode of the text */
  final Map<String, Set<int>> refChars = {};
  /* lot 315: the annotations turn the reference on, the
     organiser keeps its encoder of always ( the gap answers
     there, its page stamps never name a face ) */
  final bool reference;
  /* the glyphs every mark used, per font: the subsets keep them */
  final Map<String, Set<int>> _used = {};
  final Map<String, Map<int, int>> _chars = {};

  PdfTextEncoder({Map<String, Uint8List>? assets, this.reference = false}) {
    for (final e in (assets ?? const <String, Uint8List>{}).entries) {
      try {
        final f = PdfTtfFont.parse(e.key, e.value);
        /* lot 314: the license decides first: a font that forbids
           the embedding never registers, its runs fall back the
           way of the missing fonts */
        if (!f.embeddingAllowed) {
          restrictedFonts.add(e.key);
          continue;
        }
        fonts[e.key] = f;
      } on PdfFontException {
        /* a broken or missing font never stops the export */
        continue;
      }
    }
  }

  /* The key of the font of one character: the scripts of the
     site map on the fonts of the assets, the Latin, the Greek and
     the Cyrillic share the default sans. The characters of the
     Windows ANSI page answer null: they belong to the Helvetica
     of the lot 172 when the whole mark reads in it. */
  static String? familyOf(int cp) {
    if (cp >= 0x0e00 && cp <= 0x0e7f) return 'NotoSansThai';
    if (cp >= 0x0900 && cp <= 0x097f) return 'NotoSansDevanagari';
    if (cp >= 0x0980 && cp <= 0x09ff) return 'NotoSansBengali';
    if (cp >= 0x1000 && cp <= 0x109f) return 'NotoSansMyanmar';
    if (cp >= 0x0590 && cp <= 0x05ff) return 'NotoSansHebrew';
    if (cp >= 0x0600 && cp <= 0x06ff || cp >= 0x0750 && cp <= 0x077f ||
        cp >= 0x08a0 && cp <= 0x08ff || cp >= 0xfb50 && cp <= 0xfdff ||
        cp >= 0xfe70 && cp <= 0xfeff) {
      return 'Amiri';
    }
    /* the kana reads Japanese, the hangul reads Korean, the han
       reads the Chinese of the site */
    if (cp >= 0x3040 && cp <= 0x30ff || cp >= 0x31f0 && cp <= 0x31ff ||
        cp >= 0xff66 && cp <= 0xff9f) {
      return 'NotoSansJP';
    }
    if (cp >= 0xac00 && cp <= 0xd7a3 || cp >= 0x1100 && cp <= 0x11ff ||
        cp >= 0x3130 && cp <= 0x318f) {
      return 'NotoSansKR';
    }
    if (cp >= 0x3400 && cp <= 0x9fff || cp >= 0xf900 && cp <= 0xfaff ||
        cp >= 0x3000 && cp <= 0x303f || cp >= 0xff00 && cp <= 0xffef) {
      return 'NotoSansSC';
    }
    /* the Latin, the Greek and the Cyrillic share the sans of
       every day */
    return 'NotoSans';
  }

  /* one text to its lines of pieces: a text that holds only the
     characters of the Windows ANSI page keeps the Helvetica of
     the lot 172 ( a single piece per line, the stream never
     changed ), a text that holds anything else reads entirely in
     the embedded fonts ( the Latin included: no change of font in
     the middle of a word ). */
  List<PdfTextLine> encode(String text) {
    var unicode = false;
    for (final cp in text.runes) {
      if (pdfCp1252(cp) < 0 && cp != 0x0a) {
        unicode = true;
        break;
      }
    }
    if (!unicode) {
      /* the widths of the Helvetica come from the metrics of the
         standard: the pieces of one pure Latin line never split,
         the width never matters */
      return [
        for (final line in text.split('\n'))
          PdfTextLine(line.isEmpty
              ? const []
              : [PdfTextPiece.helvetica(line, _helveticaWidth(line))])
      ];
    }
    return [for (final line in text.split('\n')) _encodeLine(line)];
  }

  /* the widths of the Helvetica in fractions of the em: the
     thousandths of the standard metrics of the PDF, the pieces
     of the pure Latin lines never need them */
  static double _helveticaWidth(String s) {
    const widths = {
      0x20: 278, 0x21: 278, 0x22: 355, 0x23: 556, 0x24: 556, 0x25: 889,
      0x26: 667, 0x27: 191, 0x28: 333, 0x29: 333, 0x2a: 389, 0x2b: 584,
      0x2c: 278, 0x2d: 333, 0x2e: 278, 0x2f: 278, 0x30: 556, 0x31: 556,
      0x32: 556, 0x33: 556, 0x34: 556, 0x35: 556, 0x36: 556, 0x37: 556,
      0x38: 556, 0x39: 556, 0x3a: 278, 0x3b: 278, 0x3c: 584, 0x3d: 584,
      0x3e: 584, 0x3f: 556, 0x40: 1015, 0x41: 667, 0x42: 667, 0x43: 722,
      0x44: 722, 0x45: 667, 0x46: 611, 0x47: 778, 0x48: 722, 0x49: 278,
      0x4a: 500, 0x4b: 667, 0x4c: 556, 0x4d: 833, 0x4e: 722, 0x4f: 778,
      0x50: 667, 0x51: 778, 0x52: 722, 0x53: 667, 0x54: 611, 0x55: 722,
      0x56: 667, 0x57: 944, 0x58: 667, 0x59: 667, 0x5a: 611, 0x5b: 278,
      0x5c: 278, 0x5d: 278, 0x5e: 469, 0x5f: 556, 0x60: 333, 0x61: 556,
      0x62: 556, 0x63: 500, 0x64: 556, 0x65: 556, 0x66: 278, 0x67: 556,
      0x68: 556, 0x69: 222, 0x6a: 222, 0x6b: 500, 0x6c: 222, 0x6d: 833,
      0x6e: 556, 0x6f: 556, 0x70: 556, 0x71: 556, 0x72: 333, 0x73: 500,
      0x74: 278, 0x75: 556, 0x76: 500, 0x77: 722, 0x78: 500, 0x79: 500,
      0x7a: 500, 0x7b: 334, 0x7c: 260, 0x7d: 334, 0x7e: 584,
    };
    var units = 0;
    for (final cp in s.runes) {
      units += widths[cp] ?? 556;
    }
    return units / 1000;
  }

  /* lot 315: the predefined Unicode CMaps of the CJK families:
     the stream reads as UTF-16BE, the reader maps the codepoints
     and substitutes a face that covers them. The scripts the
     standard keeps no Unicode CMap for ( the Thai, the Arabic,
     the Hebrew... ) never ride a reference: a wrong mapping
     paints wrong glyphs, they keep the honest gap */
  static String? refCMapOf(String family) {
    if (family == 'NotoSansSC') return 'UniGB-UCS2-H';
    if (family == 'NotoSansJP') return 'UniJIS-UCS2-H';
    if (family == 'NotoSansKR') return 'UniKS-UCS2-H';
    return null;
  }

  /* the faces the readers know: pdfium walks its list of names
     ( SimSun answers ), the rest substitutes by coverage */
  static String refFaceOf(String family) {
    if (family == 'NotoSansJP') return 'MS-Gothic';
    if (family == 'NotoSansKR') return 'Gulim';
    return 'SimSun';
  }

  /* the CID collection the CMap reads in: the registry, the
     ordering and its supplement */
  static (String, String, int) refCidOf(String family) {
    if (family == 'NotoSansJP') return ('Adobe', 'Japan1', 6);
    if (family == 'NotoSansKR') return ('Adobe', 'Korea1', 2);
    return ('Adobe', 'GB1', 5);
  }

  /* one line of the Unicode path: the clusters shape, the bidi
     walks, the pieces group per font */
  PdfTextLine _encodeLine(String line) {
    if (line.isEmpty) return const PdfTextLine([]);
    final cps = line.runes.toList();

    /* the lam-alef and the joining forms of the Arabic: the walk
       visits the bases, the transparent marks never break a
       joining */
    final shaped = _shapeArabic(cps);

    /* the clusters: a base and the transparent marks that follow
       it travel as one unit, the bidi never separates them */
    final clusters = <_Cluster>[];
    for (final cp in shaped) {
      if (clusters.isNotEmpty && _clusterMark(cp)) {
        clusters.last.marks.add(cp);
      } else {
        clusters.add(_Cluster(cp));
      }
    }

    /* the matras of the Devanagari and the Bengali that write
       BEFORE their consonant: the vowel sign swaps with the
       cluster in front of it, the consonant reads behind */
    for (var i = 1; i < clusters.length; i++) {
      final c = clusters[i];
      if (c.base == 0x093f || c.base == 0x09bf) {
        final tmp = clusters[i - 1];
        clusters[i - 1] = c;
        clusters[i] = tmp;
        i++;
      }
    }

    /* the direction of every cluster: the Arabic and the Hebrew
       read right to left, the rest reads left to right */
    for (final c in clusters) {
      final f = familyOf(c.base);
      c.fontKey = f;
      c.rtl = f == 'Amiri' || f == 'NotoSansHebrew';
    }
    var baseRtl = false;
    for (final c in clusters) {
      if (c.rtl) {
        baseRtl = true;
        break;
      }
    }
    /* the blanks and the dashes of a right to left line read with
       their base: a space never drifts to the wrong end of the
       line */
    if (baseRtl) {
      for (final c in clusters) {
        if (!c.rtl && _neutral(c.base)) {
          c.rtl = true;
        }
      }
    }

    /* the bidi of the line: the runs of the same direction pack,
       the right to left base reads its runs from the end, the
       left to right runs inside keep their own order */
    var order = List<_Cluster>.from(clusters);
    if (baseRtl) {
      final runs = <List<_Cluster>>[];
      for (final c in order) {
        if (runs.isNotEmpty && runs.last.first.rtl == c.rtl) {
          runs.last.add(c);
        } else {
          runs.add([c]);
        }
      }
      /* the neutral runs ( the blanks between two runs of the
         same direction ) fold into them: the spaces of an Arabic
         line never drift */
      final folded = <List<_Cluster>>[];
      for (final run in runs) {
        if (folded.isNotEmpty && !run.first.rtl && !folded.last.last.rtl) {
          folded.last.addAll(run);
        } else {
          folded.add(run);
        }
      }
      /* the display walks the runs from the last one ( the base
         runs right to left ), and every right to left run reads
         inside out too: the first letter of a word sits at its
         right end, the left to right runs ( the numbers, the
         Latin ) keep their own order */
      final display = <_Cluster>[];
      for (final run in folded.reversed) {
        if (run.first.rtl) {
          display.addAll(run.reversed);
        } else {
          display.addAll(run);
        }
      }
      order = display;
    }

    /* the glyphs: every cluster reads its base and its marks in
       its font, the characters the font misses report, the pieces
       group the neighbours of the same font in the display
       order */
    final pieces = <PdfTextPiece>[];
    var gids = <int>[];
    var units = 0.0;
    String? pieceKey;
    var pieceRef = false;
    for (final c in order) {
      var key = c.fontKey;
      var font = fonts[key];
      if (font == null && key != null && reference &&
          refCMapOf(key) != null) {
        /* lot 315: the model of Foxit: the family the assets
           never dressed ( the file missing, or the license of
           the lot 314 refusing its bytes ) paints through the
           referenced face of the reader: the codepoints ride
           the stream as UTF-16BE, the reader substitutes a
           face that covers them, no byte of any font rides the
           update */
        if (pieceKey != key) {
          if (gids.isNotEmpty) {
            pieces.add(pieceRef
                ? PdfTextPiece.reference(pieceKey!, gids, units)
                : PdfTextPiece.glyphs(pieceKey, gids, units));
          }
          pieceKey = key;
          gids = <int>[];
          units = 0.0;
          pieceRef = true;
        }
        gids.add(c.base);
        units += 1.0;
        refChars.putIfAbsent(key, () => <int>{}).add(c.base);
        continue;
      }
      if (font == null) {
        missingFonts.add(key ?? '');
        /* the default sans takes over when the font of the script
           never loaded: the Latin reads, the script reports */
        key = 'NotoSans';
        font = fonts[key];
      }
      if (font == null) {
        /* no font at all: the characters report, nothing draws
           wrong */
        missingChars.add(c.base);
        continue;
      }
      final clusterCps = <int>[
        c.base,
        ...c.marks,
      ];
      var clusterUnits = 0.0;
      var clusterGids = <int>[];
      for (final cp in clusterCps) {
        final gid = font.glyphOf(cp);
        if (gid == 0) {
          missingChars.add(cp);
          continue;
        }
        clusterGids.add(gid);
        clusterUnits += (font.advance1000(gid)) / 1000;
        _used.putIfAbsent(key!, () => <int>{}).add(gid);
        _chars.putIfAbsent(key, () => <int, int>{}).putIfAbsent(cp, () => gid);
      }
      if (clusterGids.isEmpty) continue;
      if (pieceKey != key) {
        if (gids.isNotEmpty) {
          pieces.add(pieceRef
              ? PdfTextPiece.reference(pieceKey!, gids, units)
              : PdfTextPiece.glyphs(pieceKey, gids, units));
        }
        pieceKey = key;
        gids = <int>[];
        units = 0.0;
        pieceRef = false;
      }
      gids.addAll(clusterGids);
      units += clusterUnits;
    }
    if (gids.isNotEmpty) {
      pieces.add(pieceRef
          ? PdfTextPiece.reference(pieceKey!, gids, units)
          : PdfTextPiece.glyphs(pieceKey, gids, units));
    }
    return PdfTextLine(pieces);
  }

  /* the embeds of the export: every font the marks used gives
     its subset, the stamper writes them once */
  List<PdfFontEmbed> embeds() {
    final out = <PdfFontEmbed>[];
    for (final e in _used.entries) {
      final font = fonts[e.key];
      if (font == null) continue;
      out.add(font.embed(e.value, _chars[e.key] ?? const {}));
    }
    return out;
  }
}

/* the neutral characters of the bidi: the blanks and the common
   punctuation, they read with the base direction of their line */
bool _neutral(int cp) {
  return cp == 0x20 || cp >= 0x2000 && cp <= 0x206f ||
      cp >= 0x21 && cp <= 0x2f || cp >= 0x3a && cp <= 0x40 ||
      cp >= 0x5b && cp <= 0x60;
}

/* one cluster of the bidi: a base and its transparent marks, the
   reorder of the matras swaps the clusters whole */
class _Cluster {
  final int base;
  final List<int> marks = [];
  bool rtl = false;
  String? fontKey;
  _Cluster(this.base);
}

/* The shaping of the Arabic: the joining types walk the bases,
   the presentation forms replace the letters, the lam of the
   ligatures folds into the lam-alef. The walk returns the
   characters in the LOGICAL order, the bidi turns them into the
   display one. */
List<int> _shapeArabic(List<int> cps) {
  /* the walk only starts when the line holds Arabic bases */
  var any = false;
  for (final cp in cps) {
    if (PdfTextEncoder.familyOf(cp) == 'Amiri') {
      any = true;
      break;
    }
  }
  if (!any) return cps;

  final out = <int>[];
  var i = 0;
  /* prevJoined: the last base joins forward ( the letter before
     the next one connects ), the transparent marks never break
     it, the ZWNJ cuts it */
  var prevJoined = false;
  while (i < cps.length) {
    final cp = cps[i];
    if (_transparent(cp)) {
      out.add(cp);
      i++;
      continue;
    }
    if (cp == 0x200c) {
      /* the ZWNJ writes nothing, it only cuts the joining */
      prevJoined = false;
      i++;
      continue;
    }
    if (cp == 0x200d) {
      /* the ZWJ writes nothing, it keeps the joining open */
      i++;
      continue;
    }
    final dual = _inRanges(kArabicJoinDual, cp);
    final right = _inRanges(kArabicJoinRight, cp);
    /* the next base decides the form: the transparent marks and
       the ZWJ walk through, the ZWNJ cuts */
    var j = i + 1;
    var nextCp = 0;
    while (j < cps.length) {
      final n = cps[j];
      if (_transparent(n) || n == 0x200d) {
        j++;
        continue;
      }
      nextCp = n;
      break;
    }
    /* the next letter joins back when it joins to its previous
       side: the dual letters and the right joining ones both
       take the connection, the tatweel welds everything */
    final nextJoins = nextCp != 0 && nextCp != 0x200c &&
        (_inRanges(kArabicJoinDual, nextCp) ||
            _inRanges(kArabicJoinRight, nextCp) ||
            nextCp == 0x0640);
    /* the lam-alef: the lam joins forward and the next letter
       reads as an alef, the pair folds into the ligature */
    if (cp == 0x0644 && nextCp != 0 && kLamAlefForms.containsKey(nextCp)) {
      final lig = kLamAlefForms[nextCp]!;
      /* the ligature reads final behind a joined letter,
         isolated at the head of the word */
      out.add(prevJoined ? lig.$2 : lig.$1);
      prevJoined = false;
      i = j + 1; /* the alef of the pair reads inside the ligature */
      continue;
    }
    var form = cp;
    final shapes = kArabicForms[cp];
    if (shapes != null) {
      final (iso, fin, ini, med) = shapes;
      if (prevJoined && nextJoins && dual) {
        form = med != 0 ? med : cp;
      } else if (prevJoined && !nextJoins) {
        form = fin != 0 ? fin : cp;
      } else if (!prevJoined && nextJoins && dual) {
        form = ini != 0 ? ini : cp;
      } else {
        form = iso != 0 ? iso : cp;
      }
    } else if (prevJoined && right) {
      /* the bases without their own forms ( the letters the
         presentation blocks never drew ) stay as they are: the
         font shows their isolated shape */
      form = cp;
    }
    out.add(form);
    /* the letter joins forward when it connects on its left:
       the dual letters and the tatweel, the right joining ones
       close their word */
    prevJoined = dual || cp == 0x0640;
    i++;
  }
  return out;
}

/* The marks that ride the base of their cluster: the transparent
   harakat of the Arabic, the points of the Hebrew, the combining
   signs of the Devanagari, the Bengali, the Thai and the Burmese.
   The bidi never separates them from their base, the pre-base
   matras ( the Devanagari and the Bengali vowel signs that write
   before their consonant ) stay their own cluster: the reorder
   swaps them. */
bool _clusterMark(int cp) {
  if (_transparent(cp)) return true;
  /* the points and the cantillation of the Hebrew, the hyphen
     ( the maqaf ) and the dash stay spacing */
  if (cp >= 0x0591 && cp <= 0x05c7 && cp != 0x05be && cp != 0x05c0) {
    return true;
  }
  /* the combining signs of the Devanagari */
  if (cp >= 0x0900 && cp <= 0x0903 || cp == 0x093a || cp == 0x093c ||
      cp >= 0x0941 && cp <= 0x0948 || cp == 0x094d ||
      cp >= 0x0951 && cp <= 0x0957) {
    return true;
  }
  /* the combining signs of the Bengali */
  if (cp == 0x0981 || cp == 0x09bc || cp >= 0x09c1 && cp <= 0x09c8 ||
      cp == 0x09cd || cp >= 0x09e2 && cp <= 0x09e3) {
    return true;
  }
  /* the vowels above and below of the Thai */
  if (cp == 0x0e31 || cp >= 0x0e34 && cp <= 0x0e3a ||
      cp >= 0x0e47 && cp <= 0x0e4e) {
    return true;
  }
  /* the vowels and the signs of the Burmese */
  if (cp >= 0x102d && cp <= 0x1030 || cp == 0x1032 ||
      cp >= 0x1036 && cp <= 0x1039) {
    return true;
  }
  return false;
}

/* the transparent marks of the Arabic: the harakat ride their
   base, they never break a joining */
bool _transparent(int cp) {
  return cp >= 0x0610 && cp <= 0x061a ||
      cp >= 0x064b && cp <= 0x065f ||
      cp == 0x0670 ||
      cp >= 0x06d6 && cp <= 0x06dc ||
      cp >= 0x06df && cp <= 0x06e8 ||
      cp >= 0x06ea && cp <= 0x06ed ||
      cp >= 0x08d3 && cp <= 0x08ff && cp != 0x08f0 && cp != 0x08f1;
}

bool _inRanges(List<(int, int)> ranges, int cp) {
  var lo = 0, hi = ranges.length - 1;
  while (lo <= hi) {
    final mid = (lo + hi) ~/ 2;
    final r = ranges[mid];
    if (cp < r.$1) {
      hi = mid - 1;
    } else if (cp > r.$2) {
      lo = mid + 1;
    } else {
      return true;
    }
  }
  return false;
}
