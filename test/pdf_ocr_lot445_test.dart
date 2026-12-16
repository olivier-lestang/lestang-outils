/* Lot 445: the detection grows a small page, PROVEN by the source
   itself. DetResizeForTest of the reference carries limit_side_len 736
   with limit_type min and max_side_limit 4000: the SHORTER side of a
   page never stands under 736 pixels, the longer never passes 4000. The
   lot 398 only SHRANK a page that passed the cap and never grew one, so
   a photo of a page, a scan at 100 dpi and a capture of a window landed
   on the detector at ten pixels of glyph height and answered no box at
   all. The page that passes the 1568 of the cap keeps its tiles: the
   reference would shrink it, the tiles of the lot 424 read more.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke =
      File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the small page grows to the 736 of the reference ( lot 445 )', () {
    expect(
        core,
        contains(
            'const int kDetMinSideLen = 736;'),
        reason: 'the shorter side of the reference is gone');
    expect(
        core,
        contains(
            'const int kDetLongLimit = 4000;'),
        reason: 'the longer side of the reference is gone');
    expect(
        core,
        contains(
            'double grow = (double)kDetMinSideLen / shortSide;'),
        reason: 'the prep of the detector never grows a page');
    expect(
        core,
        contains(
            'if (tw == w && th == h) {'),
        reason: 'the growth walks the tiles of a big page');
    expect(
        core,
        contains(
            'const int sideCap = r > 1.0 ? kDetLongLimit : kDetMaxSide;'),
        reason: 'the grown page is clamped to the cap of the tiles');
    expect(
        smoke,
        contains(
            'PDFO_CHECK(pW == 1856 && pH == 736);'),
        reason: 'the smoke never checks the map of a grown page');
    expect(
        smoke,
        contains(
            'pdfo_check_near(__LINE__, ratio, 18.4, "detection ratio");'),
        reason: 'the smoke never checks the ratio of the growth');
    expect(
        header,
        contains(
            'limit_side_len of the det yml'),
        reason: 'the C API does not name the rule of the reference');
  });
}
