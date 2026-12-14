/* Lot 403: the tests of the Dart side of the OCR: the yml
   dictionary the worker validates and the FFI contract pins of
   the native core. The pipeline itself ( the det prep, the det
   post, the band splitter, the rec prep, the argmax, the CTC
   greedy decode ) lives in the C++ core of the lot 402, its
   native smoke walks every piece on the CI, the pure Dart twins
   and their tests are gone.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_dict.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_native.dart';

void main() {
  test('the yml dictionary parses and the space closes it ( lot 337 )', () {
    const yml = 'PostProcess:\n  character_dict:\n  - a\n  - b\r\n'
        '  - c\nNext:\n  x: 1';
    expect(parseOcrYmlDict(yml), ['a', 'b', 'c']);
    expect(loadRecDict(yml), ['a', 'b', 'c', ' ']);
  });

  test('the yml quotes of the dictionary strip from the entries '
      '( lot 399 )', () {
    /* the yml quotes its digits and punctuation ( a plain 0
       reads as a number to YAML ) and doubles the quote inside */
    const yml = "PostProcess:\n  character_dict:\n  - a\n  - '0'\n"
        "  - '1'\r\n  - ''''\n  - '!'\n  - /\nNext:\n  x: 1";
    expect(parseOcrYmlDict(yml), ['a', '0', '1', "'", '!', '/']);
    expect(loadRecDict(yml), ['a', '0', '1', "'", '!', '/', ' ']);
  });

  test('the FFI structs pin the C layout ( lot 403 )', () {
    /* PdfoBox: int x, y, w, h then double score, the ABI aligns
       the double to its 8 bytes */
    expect(ffi.sizeOf<PdfoBoxNative>(), 24);
    /* PdfoWord: the box, the score, then the two int offsets of
       the text buffer */
    expect(ffi.sizeOf<PdfoWordNative>(), 32);
  });

  test('the native core answers null on the CI, its closure on the '
      'desktop ( lot 403 )', () {
    final native = nativeRecognizeWords();
    if (native == null) return; /* the CI runner carries no core */
    expect(native, isA<Function>());
  });
}
