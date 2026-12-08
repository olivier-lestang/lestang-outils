/* Lot 287: the annotations of the v2 editor: the metadata module,
   the mark to annotation converter, the store of the overlay and
   the incremental write of the stamper.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_annot_meta.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/marks_store.dart';

/* A one page file with one sticky note in its /Annots array ( the
   same builder as test/pdf_annots_test.dart ). */
Uint8List _onePage() {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 4 0 R /Annots [5 0 R] >>',
    4: '<< /Length 3 >>\nstream\nBT\nendstream',
    5: '<< /Type /Annot /Subtype /Text /Rect [10 10 50 30] '
        '/Contents (old note) /T (Olivier) /F 4 >>',
  };
  var out = '%PDF-1.4\n';
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  out += 'xref\n0 6\n0000000000 65535 f \n';
  for (var n = 1; n <= 5; n++) {
    out += '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n';
  }
  out += 'trailer\n<< /Size 6 /Root 1 0 R >>\n';
  out += 'startxref\n$xrefAt\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

void main() {
  test('pdfAnnotDateTz writes the instant with its UTC offset', () {
    expect(pdfAnnotDateTz(DateTime.utc(2026, 12, 8, 0, 56)),
        "D:20261208005600+00'00'");
    final d = DateTime(2026, 12, 8, 1, 56, 0);
    final s = pdfAnnotDateTz(d);
    expect(
        RegExp(r"^D:[0-9]{14}[+-][0-9]{2}'[0-9]{2}'$").hasMatch(s), isTrue);
    final off = d.timeZoneOffset.abs();
    final sign = d.timeZoneOffset.isNegative ? '-' : '+';
    expect(
        s,
        endsWith(
            "$sign${off.inHours.toString().padLeft(2, '0')}'"
            "${(off.inMinutes % 60).toString().padLeft(2, '0')}'"));
  });

  test('the metadata bundle wears author, dates and a uuid name', () {
    final m = annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8));
    expect(m.author, 'Olivier');
    expect(m.created, startsWith('D:20261208'));
    expect(m.modified, m.created);
    final uuid = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}'
        r'-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    expect(uuid.hasMatch(m.nm), isTrue);
  });

  test('the store walks add, undo, redo, erase, move and text', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 30, h: 40));
    s.add(const PdfMarkModel(
        type: PdfMarkType.text, page: 1, x: 50, y: 50, text: 'hi'));
    expect(s.count, 2);
    expect(s.selected, 1);
    expect(s.marks[0].author, 'Olivier');
    expect(s.marks[0].created, isNotNull);
    expect(s.updateSelectedText('hello'), isTrue);
    expect(s.marks[1].text, 'hello');
    expect(s.undo(), isTrue);
    expect(s.redo(), isTrue);
    expect(s.marks[1].text, 'hello');
    expect(s.moveSelected(2, 3), isTrue);
    expect(s.marks[1].x, 52);
    expect(s.eraseAt(10, 10), isTrue);
    expect(s.count, 1);
    expect(s.selected, -1);
  });

  test('the selection counts inside the page ( lot 295 )', () {
    final s = MarksStore(author: 'Olivier');
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 0, y: 0, w: 10, h: 10));
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 2, x: 0, y: 0, w: 10, h: 10));
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 5, y: 5, w: 10, h: 10));
    /* the last add selected the second mark of page 1 */
    expect(s.selected, 2);
    expect(s.selectedOnPage(1), 1);
    expect(s.selectedOnPage(2), -1);
    /* the overlay picks the first mark of page 2 by its local
       index, the store maps it to the global one */
    s.selectOnPage(2, 0);
    expect(s.selected, 1);
    expect(s.selectedOnPage(2), 0);
    s.selectOnPage(1, -1);
    expect(s.selected, -1);
    s.selectOnPage(9, 0);
    expect(s.selected, -1);
  });

  test('markFromDrag normalizes the box, a tremble leaves no mark', () {
    final m = markFromDrag(
        tool: 'rect', page: 1, x1: 50, y1: 60, x2: 10, y2: 20);
    expect(m, isNotNull);
    expect(m!.type, PdfMarkType.rect);
    expect(m.x, 10);
    expect(m.y, 20);
    expect(m.w, 40);
    expect(m.h, 40);
    expect(
        markFromDrag(tool: 'rect', page: 1, x1: 5, y1: 5, x2: 6, y2: 6),
        isNull);
  });

  test('the highlight wears yellow, the arrow snaps to the ray', () {
    final h = markFromDrag(
        tool: 'highlight', page: 1, x1: 0, y1: 0, x2: 20, y2: 10);
    expect(h!.color, kHighlightColor);
    final a =
        markFromDrag(tool: 'arrow', page: 1, x1: 0, y1: 0, x2: 10, y2: 1);
    expect(a!.type, PdfMarkType.arrow);
    expect(a.points[3], closeTo(0, 0.001));
    expect(
        markFromDrag(
            tool: 'freehand', page: 1, x1: 0, y1: 0, x2: 1, y2: 1,
            points: const [0, 0]),
        isNull);
    final f = markFromDrag(
        tool: 'freehand', page: 1, x1: 0, y1: 0, x2: 8, y2: 8,
        points: const [0, 0, 8, 8]);
    expect(f!.w, 8);
    expect(f.h, 8);
  });

  test('annotFromMark flips the frame and maps the subtypes', () {
    final meta =
        annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8, 0, 56));
    final r = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40),
        pageW: 200,
        pageH: 100,
        meta: meta);
    expect(r.subtype, PdfAnnotSubtype.square);
    expect(r.rect, [10, 40, 40, 80]);
    expect(r.author, 'Olivier');
    expect(r.created, "D:20261208005600+00'00'");
    expect(r.nm, isNotNull);
    expect(r.flags, 4);

    final a = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.arrow, page: 1, points: [0, 0, 50, 0]),
        pageW: 200, pageH: 100, meta: meta);
    expect(a.subtype, PdfAnnotSubtype.line);
    expect(a.line, [0, 100, 50, 100]);
    expect(a.lineEnds, ['None', 'OpenArrow']);

    final ink = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.freehand, page: 1, points: [0, 0, 10, 10]),
        pageW: 200, pageH: 100, meta: meta);
    expect(ink.subtype, PdfAnnotSubtype.ink);
    expect(ink.inkList, [
      [0, 100, 10, 90]
    ]);

    final h = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.highlight, page: 1, x: 5, y: 6, w: 20, h: 8),
        pageW: 200, pageH: 100, meta: meta);
    expect(h.subtype, PdfAnnotSubtype.highlight);
    expect(h.quadPoints, [5, 94, 25, 94, 5, 86, 25, 86]);

    final t = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.text, page: 1, x: 7, y: 8, text: 'Bonjour'),
        pageW: 200, pageH: 100, meta: meta);
    expect(t.subtype, PdfAnnotSubtype.freeText);
    expect(t.contents, 'Bonjour');
  });

  test('a mark that wears its own metadata keeps it', () {
    const m = PdfMarkModel(
      type: PdfMarkType.rect,
      page: 1,
      x: 1,
      y: 2,
      w: 3,
      h: 4,
      author: 'Ada',
      created: "D:20260101000000+01'00'",
      modified: "D:20260102000000+01'00'",
    );
    final a = annotFromMark(m, pageW: 200, pageH: 100);
    expect(a.author, 'Ada');
    expect(a.created, "D:20260101000000+01'00'");
    expect(a.modified, "D:20260102000000+01'00'");
  });

  test('stampAnnots writes the annotation with metadata and appearance', () {
    final meta =
        annotMeta(author: 'Olivier', now: DateTime.utc(2026, 12, 8, 0, 56));
    final a = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40),
        pageW: 200,
        pageH: 100,
        meta: meta);
    final out = stampAnnots(_onePage(), [a]);
    final raw = latin1.decode(out);
    expect(raw, contains('/Subtype /Square'));
    expect(raw, contains('/T (Olivier)'));
    expect(raw, contains("/CreationDate (D:20261208005600+00'00')"));
    expect(raw, contains('/AP << /N'));
    final back = readAnnots(out);
    expect(back.length, 2);
    final sq = back.firstWhere((e) => e.subtype == PdfAnnotSubtype.square);
    expect(sq.author, 'Olivier');
    expect(sq.created, "D:20261208005600+00'00'");
    expect(sq.rect, [10, 40, 40, 80]);
  });
}
