/* Lot 392: the tests of the verdict of one walk of the OCR. The
   screen answered one message for three stories: no page
   rendered ( the models never asked ), no word read, or words
   the confidence cut dropped. The report of the two documents
   that answered "Aucun texte n'a été reconnu" without a single
   recognition is the reason of the verdict. Pure code, the CI
   walks it. SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart';

void main() {
  test('a page carrying its text ends the walk on the text', () {
    final end = ocrWalkEnd(
        pages: 3,
        rendered: 3,
        wordsFound: 120,
        wordsKept: 118,
        pagesWithText: 2);
    expect(end, OcrWalkEnd.text);
    expect(ocrEndKey(end), isNull);
  });

  test('a walk that rendered no page says it did not complete', () {
    final end = ocrWalkEnd(
        pages: 2,
        rendered: 0,
        wordsFound: 0,
        wordsKept: 0,
        pagesWithText: 0);
    expect(end, OcrWalkEnd.neverAsked);
    expect(ocrEndKey(end), 'pdf-ocr-failed');
  });

  test('a walk without a page answers the refusal of the ask', () {
    expect(
        ocrWalkEnd(
            pages: 0,
            rendered: 0,
            wordsFound: 0,
            wordsKept: 0,
            pagesWithText: 0),
        OcrWalkEnd.neverAsked);
  });

  test('pages the models walked without a word answer no text', () {
    final end = ocrWalkEnd(
        pages: 1,
        rendered: 1,
        wordsFound: 0,
        wordsKept: 0,
        pagesWithText: 0);
    expect(end, OcrWalkEnd.nothing);
    expect(ocrEndKey(end), 'pdf-ocr-none');
  });

  test('words under the confidence floor leave the walk doubtful', () {
    final end = ocrWalkEnd(
        pages: 1,
        rendered: 1,
        wordsFound: 400,
        wordsKept: 0,
        pagesWithText: 0);
    expect(end, OcrWalkEnd.doubtful);
    expect(ocrEndKey(end), 'pdf-ocr-failed');
  });

  test('the two keys of the verdict live in the glossary', () {
    final g = jsonDecode(
            File('lib/pdf_editor/l10n/fr.arb').readAsStringSync())
        as Map<String, dynamic>;
    for (final k in ['pdf-ocr-failed', 'pdf-ocr-none']) {
      expect(g.containsKey(k), isTrue,
          reason: 'the glossary misses the key $k');
    }
  });
}
