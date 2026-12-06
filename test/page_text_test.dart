/* The tests of the text of the pages ( lot 235 ): the parsing of
   the worker answer, the split into words with their union rects
   and their lines, the hit test of the selection.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart';

void main() {
  test('the worker answer parses, the broken ones answer null', () {
    final raw = PageTextRaw.fromMap({
      'ok': true,
      'text': 'ab cd',
      'rects': [
        [0, 10, 5, 0],
        [5, 10, 9, 0],
      ],
    });
    expect(raw, isNotNull);
    expect(raw!.text, 'ab cd');
    expect(raw.rects.length, 2);
    expect(PageTextRaw.fromMap({'ok': true}), isNull);
    expect(PageTextRaw.fromMap({'text': 3, 'rects': []}), isNull);
    expect(PageTextRaw.fromMap({'text': 'a', 'rects': 'x'})!.rects,
        isEmpty);
  });

  test('the words split on the whitespace and union their rects', () {
    final words = buildTextWords('ab cd', [
      [0, 10, 5, 0],
      [5, 10, 9, 0],
      [9, 10, 10, 0],
      [10, 10, 14, 0],
      [14, 10, 18, 0],
    ]);
    expect(words.length, 2);
    expect(words[0].text, 'ab');
    expect(words[0].start, 0);
    expect(words[0].length, 2);
    expect(words[0].rect, [0, 10, 9, 0]);
    expect(words[1].text, 'cd');
    expect(words[1].start, 3);
    expect(words[0].line, 0);
    expect(words[1].line, 0);
  });

  test('a new line starts when the top walks away', () {
    final words = buildTextWords('ab\ncd', [
      [0, 20, 9, 10],
      [5, 20, 9, 10],
      [0, 20, 0, 10],
      [0, 9, 9, 0],
      [5, 9, 9, 0],
    ]);
    expect(words.length, 2);
    expect(words[0].line, 0);
    expect(words[1].line, 1);
  });

  test('a word with a missing rect is dropped whole', () {
    expect(buildTextWords('ab', [
      [0, 10, 5, 0],
    ]), isEmpty);
    expect(buildTextWords('', []), isEmpty);
  });

  test('the hit test keeps the words that walk over the rect', () {
    final words = buildTextWords('ab cd', [
      [0, 10, 5, 0],
      [5, 10, 9, 0],
      [9, 10, 10, 0],
      [10, 10, 14, 0],
      [14, 10, 18, 0],
    ]);
    final hits = wordsOverlapping(words, [4, 11, 12, -1]);
    expect(hits.map((w) => w.text), ['ab', 'cd']);
    expect(wordsOverlapping(words, [20, 10, 30, 0]), isEmpty);
  });
}
