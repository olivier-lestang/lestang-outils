/* The tests of the Unicode fonts of the PDF editor ( lot 173 ):
   the fixtures build a TrueType file by hand ( the tables of the
   directory, the map of the characters in the format 12, the
   rectangle glyphs ), the tests drive the parse, the sparse
   subset ( the ids of the glyphs stay the ones of the original,
   the checksums hold ), the permission of the license ( lot 314:
   the fsType field of the OS/2 table refuses the fonts that
   forbid the embedding ), the referenced faces ( lot 315: the
   CJK the assets never dressed paints through the face of the
   reader, the model of Foxit ), the shaping of the Arabic ( the joining
   forms, the ligature of the lam-alef ), the bidi of the Hebrew,
   the matras of the Devanagari, the split of the runs and the
   report of the missing characters. SPDX-License-Identifier:
   MIT. */
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_fonts.dart';

/* the little endian words of the builder */
void _u16(BytesBuilder b, int v) {
  b.addByte((v >> 8) & 0xff);
  b.addByte(v & 0xff);
}

void _u32(BytesBuilder b, int v) {
  b.addByte((v >> 24) & 0xff);
  b.addByte((v >> 16) & 0xff);
  b.addByte((v >> 8) & 0xff);
  b.addByte(v & 0xff);
}

/* one rectangle glyph: a contour of four points, the data itself
   never matters to the tests, only its bytes survive the subset */
Uint8List _rectGlyph() {
  final b = BytesBuilder();
  _u16(b, 1); /* one contour */
  _u16(b, 0);
  _u16(b, 0);
  _u16(b, 100);
  _u16(b, 100); /* the box of the glyph */
  _u16(b, 3); /* the last point of the contour */
  _u16(b, 0); /* no instructions */
  for (var i = 0; i < 4; i++) {
    b.addByte(0x01); /* on the curve, the wide coordinates */
  }
  _u16(b, 0);
  _u16(b, 0);
  _u16(b, 100);
  _u16(b, 0); /* the x deltas */
  _u16(b, 0);
  _u16(b, 100);
  _u16(b, 0);
  _u16(b, -100); /* the y deltas */
  return b.toBytes();
}

/* A TrueType fixture: the em of a thousand units, the glyphs of
   rectangles, the map of the characters in the format 12 ( the
   wide blocks of the CJK read the same way ), the metrics of the
   advances in the hmtx. The checksums stay at zero: the parse
   never checks them, the subset writes its own. The OS/2 table
   of lot 314 carries the fsType the test asks ( the default
   keeps the license of the installable fonts ). */
Uint8List buildTtf(Map<int, int> cmap, {int upem = 1000, int fsType = 0}) {
  var numGlyphs = 1;
  for (final gid in cmap.values) {
    if (gid + 1 > numGlyphs) numGlyphs = gid + 1;
  }

  /* the glyf and the loca: the glyph 0 stays empty, the others
     draw one rectangle each, the seats pad to four bytes */
  final glyf = BytesBuilder();
  final loca = <int>[];
  loca.add(0);
  for (var gid = 0; gid < numGlyphs; gid++) {
    if (gid > 0) {
      final g = _rectGlyph();
      glyf.add(g);
      loca.add(loca.last + g.length);
      final pad = (4 - loca.last % 4) % 4;
      for (var i = 0; i < pad; i++) {
        glyf.addByte(0);
        loca[loca.length - 1]++;
      }
    } else {
      loca.add(0);
    }
  }
  final glyfBytes = glyf.toBytes();

  /* the cmap in the format 12: the neighbours pack into one group
     each */
  final cps = cmap.keys.toList()..sort();
  final groups = <List<int>>[];
  for (final cp in cps) {
    if (groups.isNotEmpty &&
        groups.last[1] == cp - 1 &&
        cmap[cp] == cmap[groups.last[1]]! + (cp - groups.last[1])) {
      groups.last[1] = cp;
    } else {
      groups.add([cp, cp, cmap[cp]!]);
    }
  }
  final sub = BytesBuilder();
  _u32(sub, 12); /* the format */
  _u32(sub, 0); /* the reserved */
  _u32(sub, 16 + groups.length * 12);
  _u32(sub, 0); /* the language */
  _u32(sub, groups.length);
  for (final g in groups) {
    _u32(sub, g[0]);
    _u32(sub, g[1]);
    _u32(sub, g[2]);
  }
  final subBytes = sub.toBytes();
  final cmapBytes = BytesBuilder();
  _u16(cmapBytes, 0); /* the version */
  _u16(cmapBytes, 1); /* one subtable */
  _u16(cmapBytes, 3); /* the platform */
  _u16(cmapBytes, 10); /* the encoding */
  _u32(cmapBytes, 12); /* the offset of the subtable */
  cmapBytes.add(subBytes);

  /* the head: the em, the long loca, the box of the font */
  final head = BytesBuilder();
  _u32(head, 0x00010000); /* the version */
  _u32(head, 0x00010000); /* the revision */
  _u32(head, 0); /* the checksum adjustment */
  _u32(head, 0x5f0f3cf5); /* the magic */
  _u16(head, 0); /* the flags */
  _u16(head, upem);
  for (var i = 0; i < 16; i++) {
    head.addByte(0); /* the dates */
  }
  _u16(head, 0);
  _u16(head, -200);
  _u16(head, 1000);
  _u16(head, 800); /* the box */
  _u16(head, 0); /* the style */
  _u16(head, 8); /* the smallest readable size */
  _u16(head, 2); /* the direction hint */
  _u16(head, 1); /* the LONG loca */
  _u16(head, 0); /* the data format */

  /* the hhea and the hmtx: every glyph carries an advance of 500
     units */
  final hhea = BytesBuilder();
  _u32(hhea, 0x00010000);
  _u16(hhea, 800); /* the ascent */
  _u16(hhea, 0xff38); /* the descent, -200 */
  _u16(hhea, 0); /* the gap */
  _u16(hhea, 1000);
  _u16(hhea, 0);
  _u16(hhea, 0);
  _u16(hhea, 1000);
  _u16(hhea, 1);
  _u16(hhea, 0);
  _u16(hhea, 0);
  for (var i = 0; i < 8; i++) {
    hhea.addByte(0);
  }
  _u16(hhea, 0);
  _u16(hhea, numGlyphs); /* every glyph shares the metrics */

  final hmtx = BytesBuilder();
  for (var gid = 0; gid < numGlyphs; gid++) {
    _u16(hmtx, 500);
    _u16(hmtx, 0);
  }

  final maxp = BytesBuilder();
  _u32(maxp, 0x00010000);
  _u16(maxp, numGlyphs);
  for (var i = 0; i < 13; i++) {
    _u16(maxp, 0);
  }

  /* lot 314: the OS/2 table carries the permission of the
     embedding, the fsType field reads at its seat 8 */
  final os2 = BytesBuilder();
  _u16(os2, 0); /* the version */
  _u16(os2, 500); /* the average width of the characters */
  _u16(os2, 400); /* the weight */
  _u16(os2, 5); /* the width */
  _u16(os2, fsType); /* the permission of the embedding */

  final locaBytes = BytesBuilder();
  for (final v in loca) {
    _u32(locaBytes, v);
  }

  /* the directory: the tags sort, the offsets follow */
  final tables = <String, Uint8List>{
    'cmap': cmapBytes.toBytes(),
    'glyf': glyfBytes,
    'head': head.toBytes(),
    'hhea': hhea.toBytes(),
    'hmtx': hmtx.toBytes(),
    'loca': locaBytes.toBytes(),
    'maxp': maxp.toBytes(),
    'OS/2': os2.toBytes(),
  };
  final tags = tables.keys.toList()..sort();
  var at = 12 + tags.length * 16;
  final offsets = <String, int>{};
  final padded = <String, Uint8List>{};
  for (final tag in tags) {
    final b = tables[tag]!;
    final pad = (4 - b.length % 4) % 4;
    final p = Uint8List(b.length + pad);
    p.setAll(0, b);
    padded[tag] = p;
    offsets[tag] = at;
    at += p.length;
  }
  final out = Uint8List(at);
  void u16(int pos, int v) {
    out[pos] = (v >> 8) & 0xff;
    out[pos + 1] = v & 0xff;
  }

  void u32(int pos, int v) {
    out[pos] = (v >> 24) & 0xff;
    out[pos + 1] = (v >> 16) & 0xff;
    out[pos + 2] = (v >> 8) & 0xff;
    out[pos + 3] = v & 0xff;
  }

  u32(0, 0x00010000);
  u16(4, tags.length);
  u16(6, 16);
  u16(8, 0);
  u16(10, tags.length * 16 - 16);
  for (var i = 0; i < tags.length; i++) {
    final tag = tags[i];
    final d = 12 + i * 16;
    for (var k = 0; k < 4; k++) {
      out[d + k] = tag.codeUnitAt(k);
    }
    u32(d + 8, offsets[tag]!);
    u32(d + 12, tables[tag]!.length);
    out.setAll(offsets[tag]!, padded[tag]!);
  }
  return out;
}

void main() {
  /* the fixture of the Arabic: the bases and the presentation
     forms of the letters of the tests */
  final arabicCmap = <int, int>{
    0x0627: 1, /* the alef */
    0x0628: 2, /* the beh */
    0x0644: 3, /* the lam */
    0x0640: 4, /* the tatweel */
    0xfe8d: 5, /* the alef isolated */
    0xfe8e: 6, /* the alef final */
    0xfe8f: 7, /* the beh isolated */
    0xfe90: 8, /* the beh final */
    0xfe91: 9, /* the beh initial */
    0xfe92: 10, /* the beh medial */
    0xfedd: 11, /* the lam isolated */
    0xfede: 12, /* the lam final */
    0xfedf: 13, /* the lam initial */
    0xfee0: 14, /* the lam medial */
    0xfefb: 15, /* the lam-alef isolated */
    0xfefc: 16, /* the lam-alef final */
  };

  test('the parse reads the map and the metrics', () {
    final font = PdfTtfFont.parse(
        'Amiri', buildTtf({0x41: 1, 0x3042: 2, 0xac00: 3}));
    expect(font.glyphOf(0x41), 1);
    expect(font.glyphOf(0x3042), 2);
    expect(font.glyphOf(0xac00), 3);
    expect(font.glyphOf(0x1111), 0);
    expect(font.advance1000(1), 500);
    expect(font.ascentUnits, 800);
    expect(font.descentUnits, -200);
    expect(font.unitsPerEm, 1000);
    expect(font.fsType, 0); /* lot 314: the fixture installs */
    expect(font.embeddingAllowed, true);
  });

  test('the license of the font decides the embedding', () {
    /* lot 314: the fsType field of the OS/2 table. 0 installs the
       font anywhere, 8 allows the editable embedding of the
       documents */
    expect(
        PdfTtfFont.parse('NotoSans', buildTtf({0x41: 1}, fsType: 0))
            .embeddingAllowed,
        true);
    expect(
        PdfTtfFont.parse(
                'NotoSans', buildTtf({0x41: 1}, fsType: 0x0008))
            .embeddingAllowed,
        true);
    /* 2 restricts, 4 prints and previews only, the Apple bit
       restricts too, 9 mixes the editable seat with it, 0x0100
       forbids the subsetting, 0x0200 the outlines */
    for (final t in const [0x0002, 0x0004, 0x0001, 0x0009, 0x0100,
      0x0200]) {
      expect(
          PdfTtfFont.parse(
                  'NotoSans', buildTtf({0x41: 1}, fsType: t))
              .embeddingAllowed,
          false,
          reason: 'fsType $t refuses the embedding');
    }
  });

  test('a font the license refuses never embeds', () {
    /* lot 314: the encoder drops the restricted font before the
       shaping: the run falls back the way of the missing fonts,
       the gap of always answers, no subset rides the file. The
       plain encoder keeps the gap ( the organiser never names a
       face ), the annotations ask their reference of the lot 315 */
    final enc = PdfTextEncoder(assets: {
      'NotoSansSC': buildTtf({0x4e2d: 5}, fsType: 0x0002),
    });
    final lines = enc.encode('中文');
    expect(lines.single.pieces, isEmpty);
    expect(enc.restrictedFonts, {'NotoSansSC'});
    expect(enc.missingFonts.contains('NotoSansSC'), true);
    expect(enc.missingChars.contains(0x4e2d), true);
    expect(enc.embeds(), isEmpty);
  });

  test('the missing CJK rides the referenced face of the reader', () {
    /* lot 315: the model of Foxit: the family the assets never
       dressed paints through a face the reader owns, the
       codepoints ride the stream as UTF-16BE, the reader
       substitutes a face that covers them */
    final enc = PdfTextEncoder(assets: {}, reference: true);
    final lines = enc.encode('中文');
    final p = lines.single.pieces.single;
    expect(p.fontKey, 'NotoSansSC');
    expect(p.gids, [0x4e2d, 0x6587]); /* the codepoints */
    expect(p.reference, true);
    expect(p.widthEm, 2.0); /* the CJK reads full width */
    expect(enc.refChars['NotoSansSC'], {0x4e2d, 0x6587});
    expect(enc.embeds(), isEmpty); /* no byte of any font rides */
    expect(enc.missingChars, isEmpty);
    /* the default encoder keeps the gap of always: the pages of
       the organiser never name a face */
    final plain = PdfTextEncoder(assets: {});
    expect(plain.encode('中文').single.pieces, isEmpty);
  });

  test('the families of the referenced faces keep their CMaps', () {
    /* lot 315: the predefined Unicode CMaps of the CJK, the
       faces the readers know, the CID collections they read in */
    expect(PdfTextEncoder.refCMapOf('NotoSansSC'), 'UniGB-UCS2-H');
    expect(PdfTextEncoder.refCMapOf('NotoSansJP'), 'UniJIS-UCS2-H');
    expect(PdfTextEncoder.refCMapOf('NotoSansKR'), 'UniKS-UCS2-H');
    /* the scripts the standard keeps no Unicode CMap for never
       ride a reference: a wrong mapping paints wrong glyphs */
    expect(PdfTextEncoder.refCMapOf('NotoSansThai'), null);
    expect(PdfTextEncoder.refCMapOf('NotoSans'), null);
    expect(PdfTextEncoder.refFaceOf('NotoSansSC'), 'SimSun');
    expect(PdfTextEncoder.refFaceOf('NotoSansJP'), 'MS-Gothic');
    expect(PdfTextEncoder.refFaceOf('NotoSansKR'), 'Gulim');
    expect(PdfTextEncoder.refCidOf('NotoSansSC'), ('Adobe', 'GB1', 5));
    expect(
        PdfTextEncoder.refCidOf('NotoSansJP'), ('Adobe', 'Japan1', 6));
    expect(
        PdfTextEncoder.refCidOf('NotoSansKR'), ('Adobe', 'Korea1', 2));
  });

  test('a broken font answers one clear refusal', () {
    expect(() => PdfTtfFont.parse('Amiri', Uint8List(4)),
        throwsA(isA<PdfFontException>()));
    final notTtf = Uint8List(64);
    notTtf[3] = 2;
    expect(() => PdfTtfFont.parse('Amiri', notTtf),
        throwsA(isA<PdfFontException>()));
  });

  test('the subset keeps the ids of the glyphs and the bytes of the outlines',
      () {
    final font =
        PdfTtfFont.parse('NotoSans', buildTtf({0x41: 1, 0x42: 2, 0x43: 3}));
    final subset = font.subset({2}, {0x42: 2});
    final back = PdfTtfFont.parse('NotoSans', subset);
    expect(back.glyphOf(0x42), 2); /* the id never moved */
    expect(back.glyphOf(0x41), 0); /* the unused seat dropped */
    expect(back.glyphOf(0x43), 0);
    expect(back.advance1000(2), 500);
    expect(back.numGlyphs, font.numGlyphs); /* the sparse seats stay */
    /* the bytes of the glyph of the seat 2 survived the walk */
    final a = _glyphSpan(font, 2);
    final b = _glyphSpan(back, 2);
    expect(b.length, a.length);
    for (var i = 0; i < a.length; i++) {
      expect(b[i], a[i]);
    }
  });

  test('the checksums of the subset hold the law of the TrueType', () {
    final font = PdfTtfFont.parse('NotoSans', buildTtf({0x41: 1, 0x42: 2}));
    final subset = font.subset({1, 2}, {0x41: 1, 0x42: 2});
    /* the directory: every checksum matches its table */
    int u32(Uint8List b, int at) =>
        (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3];
    final count = (subset[4] << 8) | subset[5];
    for (var i = 0; i < count; i++) {
      final d = 12 + i * 16;
      final tag = String.fromCharCodes(subset, d, d + 4);
      final offset = u32(subset, d + 8);
      final length = u32(subset, d + 12);
      var sum = 0;
      for (var at = offset; at < offset + length; at += 4) {
        var v = 0;
        for (var k = 0; k < 4; k++) {
          v = (v << 8) | (at + k < offset + length ? subset[at + k] : 0);
        }
        sum = (sum + v) & 0xffffffff;
      }
      if (tag == 'head') {
        /* the head computes its checksum with the adjustment at
           zero, the fix comes after */
        final saved = u32(subset, offset + 8);
        sum = (sum - saved) & 0xffffffff;
      }
      expect(u32(subset, d + 4), sum,
          reason: 'checksum of the table $tag');
    }
    /* the whole file: the sum plus the adjustment reads the magic
       constant */
    var whole = 0;
    for (var at = 0; at < subset.length; at += 4) {
      var v = 0;
      for (var k = 0; k < 4; k++) {
        v = (v << 8) | (at + k < subset.length ? subset[at + k] : 0);
      }
      whole = (whole + v) & 0xffffffff;
    }
    expect(whole, 0xb1b0afba);
  });

  test('the Arabic shapes its letters into the presentation forms', () {
    final enc = PdfTextEncoder(assets: {
      'Amiri': buildTtf(arabicCmap),
    });
    /* the alef alone reads isolated */
    var lines = enc.encode('ا');
    expect(lines.single.pieces.single.gids, [5]);
    /* the beh before the alef: the beh opens ( its initial form ),
       the alef closes ( its final form ) */
    lines = enc.encode('با');
    expect(lines.single.pieces.single.gids, [6, 9]);
    /* the lam-alef folds into its ligature: isolated at the head
       of the text, final behind the beh */
    lines = enc.encode('لا');
    expect(lines.single.pieces.single.gids, [15]);
    lines = enc.encode('بلا');
    expect(lines.single.pieces.single.gids, [16, 9]);
    /* the tatweel welds the letters: the medial form answers */
    lines = enc.encode('بـب');
    /* the beh opens with its initial form, the tatweel welds,
       the last beh closes with its final form */
    expect(lines.single.pieces.single.gids, [8, 4, 9]);
    expect(enc.missingChars, isEmpty);
  });

  test('the Hebrew reads its line right to left', () {
    final enc = PdfTextEncoder(assets: {
      'NotoSansHebrew': buildTtf({0x05d0: 1, 0x05d1: 2, 0x05d2: 3}),
    });
    /* the line aleph beth gimmel reads gimmel beth aleph on the
       page: the runs of the right to left base turn around */
    final lines = enc.encode('אבג');
    expect(lines.single.pieces.single.gids, [3, 2, 1]);
  });

  test('the numbers inside an Arabic line keep their own order', () {
    final enc = PdfTextEncoder(assets: {
      'NotoSans': buildTtf({0x31: 11, 0x32: 12}),
      'Amiri': buildTtf(arabicCmap),
    });
    /* the text reads 12 then the alef: the display walks the
       alef first ( the base runs right to left ), the number
       keeps its digits in their own order */
    final lines = enc.encode('12ا');
    final pieces = lines.single.pieces;
    expect(pieces.length, 2);
    expect(pieces[0].fontKey, 'Amiri');
    expect(pieces[0].gids, [5]);
    expect(pieces[1].fontKey, 'NotoSans');
    expect(pieces[1].gids, [11, 12]);
  });

  test('the matra of the Devanagari walks before its consonant', () {
    final enc = PdfTextEncoder(assets: {
      'NotoSansDevanagari': buildTtf({0x0915: 1, 0x093f: 2}),
    });
    final lines = enc.encode('कि');
    expect(lines.single.pieces.single.gids, [2, 1]);
  });

  test('a pure Latin text keeps its Helvetica of always', () {
    final enc = PdfTextEncoder(assets: {'NotoSans': buildTtf({0x41: 1})});
    final lines = enc.encode('Bonjour\nà tous');
    expect(lines.length, 2);
    expect(lines[0].pieces.single.fontKey, null);
    expect(lines[0].pieces.single.latin, 'Bonjour');
    expect(lines[1].pieces.single.latin, 'à tous');
    expect(enc.embeds(), isEmpty); /* nothing embeds for the Latin */
  });

  test('a mixed text reads entirely in the embedded fonts', () {
    final enc = PdfTextEncoder(assets: {
      'NotoSans': buildTtf({0x41: 1, 0x42: 2}),
      'NotoSansSC': buildTtf({0x4e2d: 5, 0x6587: 6}),
    });
    /* the Latin travels with the Chinese: no change of font in
       the middle of the mark, the whole text embeds */
    final lines = enc.encode('AB中文');
    final pieces = lines.single.pieces;
    expect(pieces.length, 2);
    expect(pieces[0].fontKey, 'NotoSans');
    expect(pieces[0].gids, [1, 2]);
    expect(pieces[1].fontKey, 'NotoSansSC');
    expect(pieces[1].gids, [5, 6]);
    final embeds = enc.embeds();
    expect(embeds.length, 2);
    /* the widths travel in the thousandths of the em */
    final sc = embeds.firstWhere((e) => e.key == 'NotoSansSC');
    expect(sc.width1000[5], 500);
    expect(sc.ascent1000, 800);
    expect(sc.descent1000, -200);
    /* the subset parses back */
    expect(PdfTtfFont.parse('NotoSansSC', sc.ttf).glyphOf(0x4e2d), 5);
  });

  test('the characters no font draws report, nothing drops silently', () {
    final enc = PdfTextEncoder(assets: {
      'Amiri': buildTtf({0x0627: 1}),
    });
    enc.encode('ا Nur');
    /* the NotoSans never loaded: the font reports missing, the
       characters report through the fallback of the Latin */
    expect(enc.missingFonts.contains('NotoSans'), true);
  });

  test('a missing font of one script never blocks the export', () {
    final enc = PdfTextEncoder(assets: {});
    enc.encode('中文');
    expect(enc.missingFonts.contains('NotoSansSC'), true);
    expect(enc.missingChars.contains(0x4e2d), true);
    expect(enc.embeds(), isEmpty);
  });

  test('the resource name of a font folds its key safely', () {
    expect(pdfFontResourceName('NotoSansSC'), 'LsUNotoSansSC');
    expect(pdfFontResourceName('Amiri'), 'LsUAmiri');
  });

  test('the CP1252 page keeps its shared truth', () {
    expect(pdfCp1252(0xe9), 0xe9); /* the é */
    expect(pdfCp1252(0x20ac), 0x80); /* the euro */
    expect(pdfCp1252(0x4e2d), -1); /* the Chinese never fits */
    expect(pdfCp1252(0x2019), 0x92); /* the apostrophe */
  });
}

/* the bytes of one glyph through the parser: the test walks the
   private tables through the public parse of the subset */
Uint8List _glyphSpan(PdfTtfFont f, int gid) {
  /* the loca reads long, the spans come out of the raw data */
  final d = f.data;
  /* the offsets of the loca answer through the advances of the
     test: the builder of the fixture keeps the glyphs behind each
     other, the span walks the bytes of the fixture */
  /* the offsets of the loca count from the head of the glyf
     table: the span walks the bytes of the table in the file */
  final glyfAt = _tableOf(f, 'glyf');
  final at = glyfAt + _locaOf(f, gid);
  final end = glyfAt + _locaOf(f, gid + 1);
  return Uint8List.sublistView(d, at, end);
}

int _tableOf(PdfTtfFont f, String tag) {
  final d = f.data;
  final count = (d[4] << 8) | d[5];
  for (var i = 0; i < count; i++) {
    final e = 12 + i * 16;
    if (String.fromCharCodes(d, e, e + 4) == tag) {
      return (d[e + 8] << 24) | (d[e + 9] << 16) | (d[e + 10] << 8) | d[e + 11];
    }
  }
  return -1;
}

int _locaOf(PdfTtfFont f, int gid) {
  final d = f.data;
  const dir = 12;
  final count = (d[4] << 8) | d[5];
  var locaAt = -1;
  for (var i = 0; i < count; i++) {
    final e = dir + i * 16;
    if (String.fromCharCodes(d, e, e + 4) == 'loca') {
      locaAt = (d[e + 8] << 24) | (d[e + 9] << 16) | (d[e + 10] << 8) | d[e + 11];
    }
  }
  final p = locaAt + gid * 4;
  return (d[p] << 24) | (d[p + 1] << 16) | (d[p + 2] << 8) | d[p + 3];
}
