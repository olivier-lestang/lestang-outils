/* The tests of the selection of the text ( lot 238 ): the inverse
   of the display conversion round trips for every rotation, the
   hit test picks the nearest word, the span reads in order with
   its text and its line rects.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';

void main() {
  test('the display to pdf conversion round trips for every turn', () {
    const baseW = 200.0, baseH = 100.0;
    for (var q = 0; q < 4; q++) {
      final dispW = q % 2 == 1 ? baseH : baseW;
      final dispH = q % 2 == 1 ? baseW : baseH;
      const r = [20.0, 80.0, 90.0, 30.0]; /* l t r b, y up */
      final d = pdfRectToDisplay(
          r[0], r[1], r[2], r[3], q, baseW, baseH, dispW, dispH);
      final back = displayRectToPdf(d, q, baseW, baseH, dispW, dispH);
      expect(back[0], closeTo(r[0], 1e-9));
      expect(back[1], closeTo(r[1], 1e-9));
      expect(back[2], closeTo(r[2], 1e-9));
      expect(back[3], closeTo(r[3], 1e-9));
    }
  });

  test('the hit test picks the nearest word and grows of the slop', () {
    final words = buildTextWords('ab cd', [
      [0, 10, 5, 0],
      [5, 10, 9, 0],
      [9, 10, 10, 0],
      [10, 10, 14, 0],
      [14, 10, 18, 0],
    ]);
    expect(hitWordIndex(words, 4, 5), 0);
    expect(hitWordIndex(words, 12, 5), 1);
    expect(hitWordIndex(words, 11.5, 5, slop: 3), 1);
    expect(hitWordIndex(words, 100, 100), -1);
  });

  test('the span reads in order with its text and its line rects', () {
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
    expect(span.map((w) => w.text), ['cd', 'ef']);
    expect(spanText(span), 'cd\nef');
    expect(spanLineRects(span), [
      [10, 20, 19, 10],
      [0, 9, 9, 0],
    ]);
    expect(spanWords(words, const TextSelection(-1, -1)), isEmpty);
    expect(spanText(const []), '');
  });
}
