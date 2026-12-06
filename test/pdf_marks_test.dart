/* The tests of the marks of the PDF editor ( lot 172, the runs
   of the fonts of the lot 173 ): the
   model reads in pure Dart, the tests drive the un-rotation of
   the displayed pages, the generator of the content streams and
   the hit test of the gestures. SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/pdf_fonts.dart';
import 'package:lestang_outils/pdf_editor/pdf_marks.dart';

import 'pdf_fonts_test.dart' show buildTtf;

void main() {
  /* the base frame of the tests: 200 x 100 points, the marks of
     the display read their box from the top left corner */
  const baseW = 200.0, baseH = 100.0;

  test('a quarter turn walks the box back to the base frame', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40);
    final u = unrotateMark(m, 1, baseW, baseH);
    expect(u.x, 20);
    expect(u.y, 60);
    expect(u.w, 40);
    expect(u.h, 30);
  });

  test('a half turn mirrors the box on both axes', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40);
    final u = unrotateMark(m, 2, baseW, baseH);
    expect(u.x, 160);
    expect(u.y, 40);
    expect(u.w, 30);
    expect(u.h, 40);
  });

  test('three quarter turns walk the box the other way', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40);
    final u = unrotateMark(m, 3, baseW, baseH);
    expect(u.x, 140);
    expect(u.y, 10);
    expect(u.w, 40);
    expect(u.h, 30);
  });

  test('no turn and four turns keep the box where it is', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40);
    expect(unrotateMark(m, 0, baseW, baseH).x, 10);
    expect(unrotateMark(m, 4, baseW, baseH).x, 10);
    expect(unrotateMark(m, 5, baseW, baseH).x, 20);
  });

  test('two half turns bring the box home', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.freehand,
        page: 1,
        x: 10,
        y: 20,
        w: 30,
        h: 40,
        points: [12, 22, 30, 50, 38, 58]);
    final u = unrotateMark(unrotateMark(m, 2, baseW, baseH), 2, baseW, baseH);
    expect(u.x, 10);
    expect(u.y, 20);
    expect(u.w, 30);
    expect(u.h, 40);
    expect(u.points, [12, 22, 30, 50, 38, 58]);
  });

  test('the freehand points walk with the box', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.freehand,
        page: 1,
        x: 10,
        y: 20,
        w: 30,
        h: 40,
        points: [10, 20, 40, 60]);
    final u = unrotateMark(m, 1, baseW, baseH);
    expect(u.points, [20, 90, 60, 60]);
  });

  test('the moved mark keeps its shape', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.line, page: 1, x: 10, y: 20, w: 30, h: 40);
    final d = m.moved(5, -7);
    expect(d.x, 15);
    expect(d.y, 13);
    expect(d.w, 30);
    expect(d.h, 40);
    expect(d.type, PdfMarkType.line);
  });

  test('the hit test lands fat around the shapes', () {
    final rect = const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40);
    expect(rect.hits(12, 22), true);
    expect(rect.hits(6, 16), true);
    expect(rect.hits(2, 12), false);
    final line = const PdfMarkModel(
        type: PdfMarkType.line, page: 1, x: 10, y: 20, w: 30, h: 40);
    expect(line.hits(40, 60), true);
    expect(line.hits(10, 20), true);
    expect(line.hits(25, 30), true);
    expect(line.hits(25, 5), false);
    final free = const PdfMarkModel(
        type: PdfMarkType.freehand,
        page: 1,
        x: 10,
        y: 20,
        w: 30,
        h: 40,
        points: [50, 50, 70, 80]);
    expect(free.hits(52, 52), true);
    expect(free.hits(72, 82), true);
    expect(free.hits(10, 20), false);
  });

  test('the rectangle writes the outline of its box', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40)
    ], pageW: 200, pageH: 100);
    expect(s.contains('1.5 w'), true);
    expect(s.contains('10 40 30 40 re S'), true);
  });

  test('the ellipse draws four Bézier arcs', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.ellipse, page: 1, x: 10, y: 20, w: 40, h: 60)
    ], pageW: 200, pageH: 100);
    /* the four arcs close back on the start point */
    expect(' c '.allMatches(s).length, 4);
    expect(s.contains('m '), true);
    expect(s.endsWith('S\n'), true);
  });

  test('the line runs corner to corner with round caps', () {
    final s = pdfMarkContent([
      const PdfMarkModel(type: PdfMarkType.line, page: 1, x: 10, y: 20, w: 30, h: 40)
    ], pageW: 200, pageH: 100);
    expect(s.contains('1 J '), true);
    expect(s.contains('10 40 m '), true);
    expect(s.contains('40 80 l S'), true);
  });

  test('the highlight washes the box through the soft state', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.highlight,
          page: 1,
          x: 10,
          y: 20,
          w: 30,
          h: 12,
          color: 0xfffde047)
    ], pageW: 200, pageH: 100);
    expect(s.contains('q /LsGs gs '), true);
    expect(s.contains(' re f Q'), true);
    expect(s.contains('0.992 0.878 0.278 rg'), true);
  });

  test('the freehand joins its points', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.freehand,
          page: 1,
          x: 10,
          y: 20,
          w: 30,
          h: 40,
          points: [10, 20, 20, 30, 30, 20])
    ], pageW: 200, pageH: 100);
    expect(s.contains('10 80 m '), true);
    expect(s.contains('20 70 l 30 80 l S'), true);
    expect(s.contains('1 j '), true);
  });

  test('a freehand of one point never writes', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.freehand,
          page: 1,
          x: 10,
          y: 20,
          w: 30,
          h: 40,
          points: [10, 20])
    ], pageW: 200, pageH: 100);
    expect(s, '');
  });

  test('the text writes in Helvetica with its leading', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.text,
          page: 1,
          x: 10,
          y: 20,
          text: 'Bonjour\ndeux',
          fontSize: 14)
    ], pageW: 200, pageH: 100);
    expect(s.contains('BT /LsF 14 Tf '), true);
    expect(s.contains('18.9 TL '), true);
    expect(s.contains('(Bonjour) Tj'), true);
    expect(s.contains('T* (deux) Tj'), true);
    expect(s.contains('ET'), true);
  });

  test('the accents travel in their Windows ANSI byte', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.text, page: 1, x: 10, y: 20, text: 'éàü')
    ], pageW: 200, pageH: 100);
    expect(s.contains(r'(\351\340\374)'), true);
  });

  test('the reserved characters escape, the strangers drop', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.text, page: 1, x: 10, y: 20, text: r'a(b)c\d€中')
    ], pageW: 200, pageH: 100);
    expect(s.contains(r'(a\(b\)c\\d'), true);
    /* the euro sign keeps its Windows byte 0x80, the Chinese drops */
    expect(s.contains(r'\200'), true);
    expect(s.contains('中'), false);
  });

  test('the empty text writes nothing', () {
    final s = pdfMarkContent([
      const PdfMarkModel(type: PdfMarkType.text, page: 1, x: 10, y: 20)
    ], pageW: 200, pageH: 100);
    expect(s, '');
  });

  test('the colours of the stroke and of the fill read right', () {
    final s = pdfMarkContent([
      const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 1, h: 1,
          color: 0x0000ff)
    ], pageW: 200, pageH: 100);
    expect(s.startsWith('0.0 0.0 1.0 RG '), true);
  });

  test('a pure Latin text reads the same with and without the encoder', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.text,
        page: 1,
        x: 10,
        y: 20,
        w: 0,
        h: 0,
        text: 'Bonjour\ndeux');
    final plain = pdfMarkContent([m], pageW: 200, pageH: 100);
    final enc = PdfTextEncoder(assets: {
      'NotoSans': buildTtf({0x42: 1}),
    });
    final shaped =
        pdfMarkContent([m], pageW: 200, pageH: 100, encoder: enc);
    expect(shaped, plain);
  });

  test('the text of another script reads its glyphs in the hex strings',
      () {
    final m = const PdfMarkModel(
        type: PdfMarkType.text,
        page: 1,
        x: 10,
        y: 20,
        w: 0,
        h: 0,
        text: '中');
    final enc = PdfTextEncoder(assets: {
      'NotoSansSC': buildTtf({0x4e2d: 7}),
    });
    final s = pdfMarkContent([m], pageW: 200, pageH: 100, encoder: enc);
    /* the run picks its font, the glyph reads as its four hex
       digits */
    expect(s.contains('/LsUNotoSansSC 14 Tf <0007> Tj'), true);
    expect(s.contains('/LsF'), true);
    /* the subsets answer for the stamper */
    expect(enc.embeds().single.key, 'NotoSansSC');
  });

  test('the redaction paints an opaque black box', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.redact,
        page: 1,
        x: 10,
        y: 20,
        w: 30,
        h: 40);
    final s = pdfMarkContent([m], pageW: 200, pageH: 100);
    /* the black comes from nowhere else: the box fills in the
       plain opaque ink, the colour of the palette never enters */
    expect(s.contains('0 0 0 rg '), true);
    expect(s.contains('10 40 30 40 re f'), true);
  });

  test('the arrow moves its two ends', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.arrow,
        page: 1,
        x: 10,
        y: 20,
        w: 30,
        h: 40,
        points: [10, 20, 40, 60]);
    final d = m.moved(5, -7);
    expect(d.points, [15, 13, 45, 53]);
    /* the hit test reads the box like the line */
    expect(d.hits(45, 50), true);
    expect(d.hits(45, 65), false);
  });

  test('the arrow writes its line and its filled head', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.arrow,
        page: 1,
        x: 10,
        y: 20,
        w: 30,
        h: 40,
        points: [10, 20, 40, 60]);
    final s = pdfMarkContent([m], pageW: 200, pageH: 100);
    expect(s.contains('1 J '), true);
    expect(s.contains('10 80 m '), true);
    expect(s.contains('40 40 l S '), true);
    expect(s.endsWith('f\n'), true);
    /* the un-rotation walks the ends like the ink */
    final u = unrotateMark(m, 1, 200, 100);
    expect(u.points, [20, 90, 60, 60]);
  });

  test('the moved freehand walks its ink with its box', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.freehand,
        page: 1,
        x: 10,
        y: 20,
        w: 30,
        h: 40,
        points: [12, 22, 30, 50]);
    final d = m.moved(2, 3);
    expect(d.points, [14, 25, 32, 53]);
    expect(d.x, 12);
    expect(d.y, 23);
  });

  test('the magnet snaps the end of a run to its nearest ray', () {
    /* the aim drifts inside the tolerance: the end walks onto the
       nearest ray, the length of the run never bends */
    final flat = snappedLineEnd(10, 20, 60, 22);
    expect(flat[0], closeTo(60.04, 0.02));
    expect(flat[1], 20);
    final diag = snappedLineEnd(0, 0, 30, 32);
    expect(diag[0], closeTo(31.0, 0.02));
    expect(diag[1], closeTo(31.0, 0.02));
    final up = snappedLineEnd(0, 0, 1, 40);
    expect(up[0], closeTo(0, 0.02));
    expect(up[1], closeTo(40.01, 0.02));
    /* an aim between the rays keeps its own angle */
    final skew = snappedLineEnd(0, 0, 17.32, 10);
    expect(skew[0], closeTo(17.32, 0.001));
    expect(skew[1], closeTo(10, 0.001));
  });

  test('the ends stick to the frames of the neighbour marks', () {
    final rect = const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40);
    final near = snappedPointToMarks(15.5, 25, [rect]);
    expect(near[0], 10);
    /* the aim sits 5 points from the left edge and 5 from the top
       one, both stick: the end walks onto the corner of the frame */
    expect(near[1], 20);
    final low = snappedPointToMarks(50, 18, [rect]);
    expect(low[0], 50);
    expect(low[1], 20);
    /* a far point never jumps */
    final far = snappedPointToMarks(80, 90, [rect]);
    expect(far, [80, 90]);
  });

  test('the line keeps its two ends when the drag kept them', () {
    final m = const PdfMarkModel(
        type: PdfMarkType.line,
        page: 1,
        x: 0,
        y: 0,
        w: 30,
        h: 30,
        points: [0, 30, 30, 0]);
    final s = pdfMarkContent([m], pageW: 200, pageH: 100);
    /* the run climbs from the bottom left to the top right, the
       diagonal of the box never mirrors it */
    expect(s.contains('0 70 m '), true);
    expect(s.contains('30 100 l S'), true);
  });
}
