/* Lot 351: the opacity of the marks walks its whole road: the
   model carries it, the copies keep it, the export writes it as
   /CA on the annotation and as an ExtGState on its appearance,
   the import reads it back. Pure walks, the test suite judges.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';

void main() {
  test('annotFromMark writes the /CA of a faded mark, never of a full one',
      () {
    final faded = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            opacity: 0.5),
        pageW: 200,
        pageH: 100);
    expect(faded.opacity, 0.5);
    final plain = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50),
        pageW: 200,
        pageH: 100);
    expect(plain.opacity, isNull);
  });

  test('markFromAnnot reads the /CA back and clamps the wild values', () {
    const a = PdfAnnot(
      subtype: PdfAnnotSubtype.square,
      page: 1,
      rect: const [10, 30, 110, 80],
      opacity: 0.5,
    );
    final m = markFromAnnot(a, pageH: 100)!;
    expect(m.opacity, 0.5);
    const wild = PdfAnnot(
      subtype: PdfAnnotSubtype.square,
      page: 1,
      rect: const [10, 30, 110, 80],
      opacity: 1.7,
    );
    expect(markFromAnnot(wild, pageH: 100)!.opacity, 1.0);
  });

  test('the copies of the model keep the opacity', () {
    const m = PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 10,
        y: 20,
        w: 100,
        h: 50,
        opacity: 0.5);
    expect(m.withBox(x: 20).opacity, 0.5);
    expect(m.styled(color: 0xff0000ff).opacity, 0.5);
    expect(m.cloneMark().opacity, 0.5);
    expect(turnMark(m, 1, 200, 100).opacity, 0.5);
    expect(unrotateMark(m, 1, 200, 100).opacity, 0.5);
  });

  test('buildAppearanceObject answers the ExtGState of the fade', () {
    final faded = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            opacity: 0.5),
        pageW: 200,
        pageH: 100);
    final ap = buildAppearanceObject(faded);
    expect(ap.contains('/LsCa gs'), isTrue);
    expect(ap.contains('/CA 0.5'), isTrue);
    expect(ap.contains('/ca 0.5'), isTrue);
    final plain = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect, page: 1, x: 10, y: 20, w: 100, h: 50),
        pageW: 200,
        pageH: 100);
    expect(buildAppearanceObject(plain).contains('/LsCa'), isFalse);
  });

  test('annotObjectToPdf writes the /CA of the annotation', () {
    final faded = annotFromMark(
        const PdfMarkModel(
            type: PdfMarkType.rect,
            page: 1,
            x: 10,
            y: 20,
            w: 100,
            h: 50,
            opacity: 0.5),
        pageW: 200,
        pageH: 100);
    final pdf = annotObjectToPdf(faded, pageNum: 3, apNum: 7);
    expect(pdf.contains(' /CA 0.5'), isTrue);
  });
}
