/* The tests of the highlight builder ( lot 239 ): one annotation
   per line of the span, the rect reordered to [ l b r t ], the
   yellow and the PDF date.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_annot_builder.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';

void main() {
  test('one highlight per line, the rect reordered and the date', () {
    final words = buildTextWords('ab cd\nef', [
      [0, 20, 9, 10],
      [5, 20, 9, 10],
      [0, 20, 0, 10],
      [10, 20, 19, 10],
      [14, 20, 18, 10],
      [0, 9, 0, 0],
      [0, 9, 4, 0],
      [5, 9, 9, 0],
    ]);
    final span = spanWords(words, const TextSelection(1, 2));
    final annots = selectionToHighlightAnnots(span,
        page: 2, now: DateTime.utc(2026, 12, 6, 10, 30, 5));
    expect(annots.length, 2);
    expect(annots[0].subtype, PdfAnnotSubtype.highlight);
    expect(annots[0].page, 2);
    expect(annots[0].rect, [10, 10, 19, 20]);
    expect(annots[1].rect, [0, 0, 9, 9]);
    expect(annots[0].color, [1, 1, 0]);
    expect(annots[0].flags, 4);
    expect(annots[0].modified, 'D:20261206103005');
    expect(selectionToHighlightAnnots(const [], page: 1), isEmpty);
  });

  test('the sticky note anchored at the tapped point', () {
    final a = noteAnnotAt(3, 100, 200,
        contents: 'hello', now: DateTime.utc(2026, 12, 6, 8, 0, 0));
    expect(a.subtype, PdfAnnotSubtype.text);
    expect(a.page, 3);
    expect(a.rect, [100, 200, 118, 218]);
    expect(a.contents, 'hello');
    expect(a.modified, 'D:20261206080000');
  });
}
