/* Lot 361: the text pipeline of the OCR words. The confidence
   filter drops the words the recognition doubts, the NFC
   composition folds the split diacritics, the line bands read
   the flow ( the source of truth of the copy ), the hyphen at
   the end of a line stays what the page printed.
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';

OcrWorkerWord _w(String text, double score, int x, int y,
        [int h = 20, int w = 60]) =>
    OcrWorkerWord(text, score, x, y, w, h);

void main() {
  test('the confidence filter drops the doubtful words', () {
    final words = [
      _w('bonjour', 0.95, 0, 0),
      _w('x7..', 0.3, 100, 0), /* the junk of a photo border */
    ];
    expect(ocrKeepConfident(words).map((e) => e.text),
        ['bonjour']);
    expect(ocrKeepConfident(words, 0.9).map((e) => e.text),
        ['bonjour']);
    /* the cut sits at the boundary: a word AT the threshold
       stays, a hair under drops */
    expect(ocrKeepConfident([_w('limite', 0.5, 0, 0)]).length, 1);
    expect(
        ocrKeepConfident([_w('limite', 0.4999, 0, 0)]).length, 0);
  });

  test('the NFC composition folds the split diacritics', () {
    /* the base letter and its mark arrive APART: NFC folds
       them into the precomposed letter of the search */
    expect(nfcCompose('e\u0301'), 'é');
    expect(nfcCompose('de\u0301ja\u0300'), 'déjà');
    expect(nfcCompose('u\u0308'), 'ü');
    expect(nfcCompose('E\u0301'), 'É');
    expect(nfcCompose('c\u0327'), 'ç');
    /* the Greek pair of marks reads as ONE precomposed letter */
    expect(nfcCompose('\u03B9\u0308\u0301'), '\u0390');
    expect(nfcCompose('\u03B1\u0301'), '\u03AC');
    /* the Cyrillic short sign */
    expect(nfcCompose('\u0438\u0306'), '\u0439');
    /* the honest walk: a precomposed letter stays, an unknown
       mark stays beside its letter, nothing invents */
    expect(nfcCompose('déjà'), 'déjà');
    expect(nfcCompose('a\u0352'), 'a\u0352');
    expect(nfcCompose(''), '');
    expect(nfcCompose('e'), 'e');
  });

  test('the bands sort the words in the reading order', () {
    /* two lines, the SECOND one first in the raw list: the
       detection order is not the reading order, the bands are */
    final words = [
      _w('ligne', 0.9, 10, 120),
      _w('deux', 0.9, 90, 120),
      _w('première', 0.9, 10, 40),
      _w('ligne', 0.9, 120, 40),
    ];
    final bands = ocrLineBands(words);
    expect(bands.length, 2);
    expect(bands[0].map((e) => e.text), ['première', 'ligne']);
    expect(bands[1].map((e) => e.text), ['ligne', 'deux']);
  });

  test('the page text reads band by band and keeps the hyphen',
      () {
    /* the hyphen at the end of a line stays: the page printed
       it, the reconstitution on copy is risky, the low score
       word of the margin drops out */
    final words = [
      _w('démonstra-', 0.9, 10, 40),
      _w('tion', 0.9, 10, 120),
      _w('pub', 0.2, 300, 40), /* dropped: under the cut */
    ];
    expect(ocrPageText(words), 'démonstra-\ntion');
    /* an empty page answers an empty text */
    expect(ocrPageText([]), '');
    expect(ocrPageText([_w('x', 0.1, 0, 0)]), '');
  });

  test('the words of a render map back to the points of the page '
      '( lot 400 )', () {
    /* the render walks at 300 dpi, 300 pixels every 72 points:
       the boxes walk back, the text folds by the NFC
       composition */
    final w = ocrWordToPage(
        _w('facture', 0.99, 1250, 1500, 50, 100),
        300 / 72);
    expect(w.text, 'facture');
    expect(w.x, closeTo(300.0, 1e-9));
    expect(w.y, closeTo(360.0, 1e-9));
    expect(w.w, closeTo(24.0, 1e-9));
    expect(w.h, closeTo(12.0, 1e-9));
    expect(ocrWordToPage(_w('e\u0301', 0.9, 0, 0), 300 / 72).text,
        'é');
  });

  test('the layer places the words at the scale of the view '
      '( lot 400 )', () {
    final words = [
      const PageOcrWord('bonjour', 100, 200, 150, 20),
      const PageOcrWord('monde', 260, 200, 80, 20),
    ];
    /* the view doubles the points of the page, the boxes follow
       and the glyphs ride 72 % of the height of their box */
    final placed = ocrLayerPositions(words, 1190, 1684, 595, 842);
    expect(placed.length, 2);
    expect(placed[0].word.text, 'bonjour');
    expect(placed[0].left, closeTo(200, 1e-9));
    expect(placed[0].top, closeTo(400, 1e-9));
    expect(placed[0].width, closeTo(300, 1e-9));
    expect(placed[0].height, closeTo(40, 1e-9));
    expect(placed[0].fontSize, closeTo(28.8, 1e-9));
    expect(placed[1].left, closeTo(520, 1e-9));
    expect(placed[1].width, closeTo(160, 1e-9));
    /* an empty page or an empty box answers nothing */
    expect(ocrLayerPositions([], 1190, 1684, 595, 842), isEmpty);
    expect(ocrLayerPositions(words, 0, 0, 595, 842), isEmpty);
  });
}
