/* Lot 287: the helpers of the mark to annotation converter
   ( the colors, the frame flips, the boxes of the point runs and
   the whole list ). The subtypes and the stamper round trip live in
   test/pdf_v2_marks_test.dart.
    */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';

void main() {
  test('annotRgb splits 0xRRGGBB into the /C array', () {
    expect(annotRgb(0xffdc2626), [0xdc / 255.0, 0x26 / 255.0, 0x26 / 255.0]);
    expect(annotRgb(0xff0000), [1.0, 0.0, 0.0]);
    expect(annotRgb(0x00ff00), [0.0, 1.0, 0.0]);
    expect(annotRgb(0x0000ff), [0.0, 0.0, 1.0]);
  });

  test('flipY walks the frame from y down to y up', () {
    expect(flipY(0, 100), 100);
    expect(flipY(100, 100), 0);
    expect(flipY(20, 100), 80);
  });

  test('quadOf writes the four corners of the box', () {
    expect(quadOf(5, 6, 20, 8, 100), [5, 94, 25, 94, 5, 86, 25, 86]);
  });

  test('flipPoints flips a flat run, rectOfPoints pads its box', () {
    expect(flipPoints(const [0, 0, 10, 10], 100), [0, 100, 10, 90]);
    expect(rectOfPoints(const [0, 0, 50, 0], 100), [-2, 98, 52, 102]);
  });

  test('annotsFromMarks skips the pages without size', () {
    final marks = [
      const PdfMarkModel(
          type: PdfMarkType.rect, page: 1, x: 1, y: 2, w: 3, h: 4),
      const PdfMarkModel(
          type: PdfMarkType.rect, page: 9, x: 1, y: 2, w: 3, h: 4),
    ];
    final out = annotsFromMarks(marks, [
      [200, 100]
    ], author: 'Olivier');
    expect(out.length, 1);
    expect(out.single.page, 1);
    expect(out.single.author, 'Olivier');
    expect(out.single.rect, [1, 94, 4, 98]);
  });


  test('layer name and annotation flags survive the annot round trip', () {
    final mark = PdfMarkModel(
        type: PdfMarkType.rect,
        page: 1,
        x: 1,
        y: 2,
        w: 3,
        h: 4,
        layerName: 'Calque A',
        annotFlags: 0x22);
    final annot = annotFromMark(mark, pageW: 200, pageH: 100);
    expect(annot.layerName, 'Calque A');
    expect(annot.flags & 0x22, 0x22);
    final back = markFromAnnot(annot, pageW: 200, pageH: 100);
    expect(back, isNotNull);
    expect(back!.layerName, 'Calque A');
    expect(back.annotFlags & 0x22, 0x22);
  });
}
