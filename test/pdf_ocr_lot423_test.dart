/* Lot 423: the text layer of the OCR carries its own separators,
   and the recognition frame walks the scale of its own yml. Two
   contracts, both pure: a sweep of the reader must answer the
   spaces and the lines of the print ( the layer used to glue
   "L'ensemble sera" into "L'ensemblesera" and the lines into
   one ), and the rec frame must never wear the ImageNet
   statistics of the detector. SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show OcrLayerWord, PageOcrWord, ocrLayerPositions, ocrLayerStrings;
import 'package:lestang_outils/pdf_editor/ocr/ppocrv6.dart'
    show ppocrv6Mean, ppocrv6RecScale, ppocrv6Std;

/// One placed word, the shapes the layer builds.
OcrLayerWord word(String text, double left, double top,
        [double width = 40, double height = 12]) =>
    OcrLayerWord(
        PageOcrWord(text, left, top, width, height), left, top, width,
        height, height * 0.72);

void main() {
  group('the separators of the text layer', () {
    test('a space between two words of the same line', () {
      final texts = ocrLayerStrings([
        word("L'ensemble", 0, 0),
        word('sera', 60, 0),
      ]);
      expect(texts, ["L'ensemble ", 'sera\n']);
    });

    test('a newline at the end of each line, never a glue', () {
      final texts = ocrLayerStrings([
        word('premiere', 0, 0),
        word('ligne', 80, 0),
        word('seconde', 0, 20),
        word('ligne', 80, 20),
      ]);
      expect(texts, ['premiere ', 'ligne\n', 'seconde ', 'ligne\n']);
      expect(texts.join(), 'premiere ligne\nseconde ligne\n');
    });

    test('a space the recognition emitted never doubles', () {
      final texts = ocrLayerStrings([
        word('géré ', 0, 0),
        word(' par', 60, 0),
      ]);
      expect(texts, ['géré ', 'par\n']);
      expect(texts.join(), 'géré par\n');
    });

    test('a single word closes its line', () {
      expect(ocrLayerStrings([word('seul', 0, 0)]), ['seul\n']);
    });

    test('an empty word carries no separator', () {
      expect(ocrLayerStrings([word('', 0, 0), word('mot', 40, 0)]),
          ['', 'mot\n']);
    });

    test('the layer positions still land every word in its box', () {
      final placed = ocrLayerPositions(
          [const PageOcrWord('mot', 10, 20, 30, 12)], 100, 200, 50, 100);
      expect(placed.length, 1);
      expect(placed.first.left, 20);
      expect(placed.first.top, 40);
      expect(placed.first.width, 60);
      expect(ocrLayerStrings(placed), ['mot\n']);
    });
  });

  group('the scale of the recognition frame', () {
    test('the rec frame walks v / 127.5 - 1, not the ImageNet', () {
      expect(ppocrv6RecScale, 127.5);
      /* the two ends of the ramp: black answers -1, white +1, the
         padded pixels of the frame stay black */
      double scale(int v) => v / ppocrv6RecScale - 1;
      expect(scale(0), -1.0);
      expect(scale(255), 1.0);
      /* the ImageNet statistics answer 2.12 and 2.25 there: the
         doubled contrast the head read every glyph through */
      final blackImagenet = (0 / 255 - ppocrv6Mean[0]) / ppocrv6Std[0];
      expect(blackImagenet, lessThan(-2.0));
    });
  });
}
