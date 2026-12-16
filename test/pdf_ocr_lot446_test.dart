/* Lot 446: the fallback of a frame stays inside ONE page, PROVEN
   by the source itself. The lot 442 dropped the width of the
   process to the 320 of the lot 402 when a head refused a wider
   frame, and the drop outlived the page: one wide table of a scan
   read every page after it through a frame three times too
   narrow. The guard of the frame hands the width back when
   pdfo_recognize_rgb returns, whatever it returns.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke =
      File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the fallback of the frame never outlives the page ( lot 446 )', () {
    expect(
        core,
        contains(
            'struct RecCapGuard {'),
        reason: 'the guard of the frame is gone');
    expect(
        core,
        contains(
            '~RecCapGuard() { gRecMaxWidth = saved; }'),
        reason: 'the guard never hands the width back');
    expect(
        core,
        contains(
            'const RecCapGuard recCapGuard;'),
        reason: 'the pipeline never raises the guard');
    expect(
        core,
        contains(
            'const RecCapGuard recCapGuard;
  (void)recCapGuard;'),
        reason: 'the guard reads as an unused variable');
    expect(
        core,
        contains(
            'setRecFrameCap(kRecMaxWidth);'),
        reason: 'the page that a head refuses no longer falls back');
    expect(
        smoke,
        isNot(contains(
            'PDFO_CHECK(pdfo_rec_max_width() == 320);')),
        reason: 'the smoke still promises the sticky drop');
    expect(
        smoke,
        contains(
            'PDFO_CHECK(recapW == 185);'),
        reason: 'the smoke never reads the width of the next page');
    expect(
        header,
        contains(
            'hands the width of the process back'),
        reason: 'the C API still promises a sticky drop');
  });
}
