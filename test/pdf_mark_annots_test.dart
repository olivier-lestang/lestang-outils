/* Lot 287: the bridge marks -> native annotations and the
   metadata of ISO 32000 ( author, UTC dates, unique name,
   subject ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/pdf_annot_builder.dart';
import 'package:lestang_outils/pdf_editor/pdf_annots.dart';
import 'package:lestang_outils/pdf_editor/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/pdf_stamper.dart';

/* A one page file with a classic cross reference ( the fixture of
   pdf_annots_test ). */
Uint8List _onePage() {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 4 0 R >>',
    4: '<< /Length 3 >>\nstream\nBT\nendstream',
  };
  var out = '%PDF-1.4\n';
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  out += 'xref\n0 5\n0000000000 65535 f \n';
  for (var n = 1; n <= 4; n++) {
    out += offsets[n]!.toString().padLeft(10, '0') + ' 00000 n \n';
  }
  out += 'trailer\n<< /Size 5 /Root 1 0 R >>\n';
  out += 'startxref\n' + xrefAt.toString() + '\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

void main() {
  test('the UTC date wears the Z form of ISO 32000', () {
    final d = DateTime.utc(2026, 12, 7, 22, 5, 9);
    expect(pdfAnnotDateUtc(d), 'D:20261207220509Z');
    expect(
        RegExp(r'^D:\d{14}Z$').hasMatch(pdfAnnotDateUtc(DateTime.now())),
        isTrue);
  });

  test('the annotation name is a UUID v4', () {
    final nm = newAnnotNm();
    expect(
        RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}'
            r'-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')
            .hasMatch(nm),
        isTrue);
    expect(newAnnotNm() != newAnnotNm(), isTrue);
  });

  test('a rect mark flips to a /Square with the metadata', () {
    final a = markToAnnot(
      PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 30, h: 40),
      pageH: 100,
      author: 'Olivier',
      now: DateTime.utc(2026, 12, 7, 12, 0, 0),
    );
    expect(a.subtype, PdfAnnotSubtype.square);
    expect(a.rect, [10, 40, 40, 80]); // y up: bottom = 100-20-40
    expect(a.author, 'Olivier');
    expect(a.created, 'D:20261207120000Z');
    expect(a.modified, 'D:20261207120000Z');
    expect(a.nm, isNotNull);
    expect(a.subj, 'Rectangle');
    expect(a.flags, 4);
    final pdf = annotObjectToPdf(a, pageNum: 3, apNum: 9);
    expect(pdf, contains('/Subtype /Square'));
    expect(pdf, contains('/T (Olivier)'));
    expect(pdf, contains('/CreationDate (D:20261207120000Z)'));
    expect(pdf, contains('/M (D:20261207120000Z)'));
    expect(pdf, contains('/NM ('));
    expect(pdf, contains('/Subj (Rectangle)'));
    expect(pdf, contains('/F 4'));
    expect(pdf, contains('/AP << /N 9 0 R >>'));
  });

  test('the highlight carries its quad points, the ink its list', () {
    final h = markToAnnot(
      PdfMarkModel(
          type: PdfMarkType.highlight, page: 1, x: 0, y: 10, w: 50, h: 8),
      pageH: 100,
      author: 'o',
    );
    expect(h.subtype, PdfAnnotSubtype.highlight);
    expect(h.quadPoints, [0, 90, 50, 90, 0, 82, 50, 82]);
    final ink = markToAnnot(
      PdfMarkModel(
          type: PdfMarkType.freehand,
          page: 1,
          points: const [0, 0, 10, 10, 20, 0]),
      pageH: 100,
      author: 'o',
    );
    expect(ink.subtype, PdfAnnotSubtype.ink);
    expect(ink.inkList, [
      [0, 100, 10, 90, 20, 100]
    ]);
  });

  test('the arrow names its line ends', () {
    final a = markToAnnot(
      PdfMarkModel(
          type: PdfMarkType.arrow,
          page: 1,
          x: 0,
          y: 0,
          w: 10,
          h: 2,
          points: const [0, 0, 10, 2]),
      pageH: 100,
      author: 'o',
    );
    expect(a.subtype, PdfAnnotSubtype.line);
    expect(a.line, [0, 100, 10, 98]);
    expect(a.lineEnds, ['None', 'OpenArrow']);
    final pdf = annotObjectToPdf(a, pageNum: 3);
    expect(pdf, contains('/LE [ /None /OpenArrow ]'));
  });

  test('the round trip through the map keeps the metadata', () {
    final a = markToAnnot(
      PdfMarkModel(
          type: PdfMarkType.stamp,
          page: 2,
          x: 5,
          y: 5,
          w: 60,
          h: 20,
          text: 'APPROUVE'),
      pageH: 200,
      author: 'Olivier',
    );
    final b = PdfAnnot.fromMap(a.toMap());
    expect(b, isNotNull);
    expect(b!.subtype, a.subtype);
    expect(b.rect, a.rect);
    expect(b.author, 'Olivier');
    expect(b.created, a.created);
    expect(b.nm, a.nm);
    expect(b.subj, a.subj);
    expect(b.contents, 'APPROUVE');
  });

  test('the marks stamp as real annotations in the file', () {
    final src = _onePage();
    final marks = [
      PdfMarkModel(
          type: PdfMarkType.rect,
          page: 1,
          x: 10,
          y: 20,
          w: 30,
          h: 40,
          author: 'Olivier',
          created: 'D:20261207120000Z'),
      PdfMarkModel(
          type: PdfMarkType.freehand,
          page: 1,
          points: const [1, 2, 3, 4]),
    ];
    final annots = marksToAnnots(marks, [
      [200, 100]
    ], author: 'Olivier');
    expect(annots.length, 2);
    final out = stampAnnots(src, annots);
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail, contains('/Subtype /Square'));
    expect(tail, contains('/Subtype /Ink'));
    expect(tail, contains('/T (Olivier)'));
    expect(tail, contains('/CreationDate (D:20261207120000Z)'));
    final back = readAnnots(out);
    expect(back.length, 2);
    expect(back[0].subtype, PdfAnnotSubtype.square);
    expect(back[0].author, 'Olivier');
    expect(back[1].subtype, PdfAnnotSubtype.ink);
  });

  test('a mark without page size is skipped', () {
    expect(
        marksToAnnots(
            [PdfMarkModel(type: PdfMarkType.rect, page: 9)], const []),
        isEmpty);
  });
}
