/* Lot 443: the score of a line reads the characters the CTC kept,
   PROVEN by the source itself. The lot 397 averaged pdfo_step_confidence
   over EVERY step of the head: the blanks between two glyphs and the
   repeated steps of the greedy path carry the highest probabilities of
   their row, so a line the head had read wrong answered 0.98 and the
   filter of the Dart side at 0.5 never dropped a word. The rule of
   rec_postprocess reads the other way: the mean of the max of the steps
   the decode KEEPS, the repeats collapsed and the blank out. That score
   falls where the head hesitates, and the 0.5 of kOcrMinScore keeps its
   meaning.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke =
      File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the score of a line reads the kept steps ( lot 443 )', () {
    expect(
        core,
        contains(
            'PDFO_EXPORT double pdfo_line_confidence(const int* idx, int n,'),
        reason: 'the mean of the kept steps is not exported');
    expect(
        core,
        contains(
            'pdfo_line_confidence(idx.data(), steps, logits.data(), classes);'),
        reason: 'the word keeps the mean over every step');
    expect(
        core,
        isNot(contains(
            'sum += pdfo_step_confidence(&logits[(size_t)st * classes], '
            'classes);')),
        reason: 'the loop still sums every step of the row');
    expect(
        core,
        contains(
            'if (kept <= 0) return 0.0;'),
        reason: 'a line nothing keeps answers a score');
    expect(
        core,
        contains(
            'sum += pdfo_step_confidence(&logits[(size_t)s * classes], classes);'),
        reason: 'the kept step no longer carries its max');
    expect(
        header,
        contains(
            'PDFO_EXPORT double pdfo_line_confidence(const int* idx, int n,'),
        reason: 'the C API hides the score of a line');
    expect(
        header,
        contains(
            'the mean of the max probability of the'),
        reason: 'the C API does not say which steps it reads');
    expect(
        smoke,
        contains(
            'words[0].score, 0.85'),
        reason: 'the smoke walks the old mean of the four steps');
    expect(
        smoke,
        contains(
            'pdfo_line_confidence(kept, 4, &line[0][0], 3)'),
        reason: 'the smoke never checks the rule on its own');
  });
}
