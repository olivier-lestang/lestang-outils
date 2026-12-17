/* Lot 467: the frame of the recognition follows resize_norm_img of
   Paddle to the letter, PROVEN by the source itself. The lot 442
   gave the frame the natural width of the line, which was right on
   a long one and short on a word: the reference never goes under
   the 320 / 48 of the training, because max_wh_ratio of
   TextRecognizer starts at rec_image_shape[2] / rec_image_shape[1]
   and only grows. imgW = int( imgH * max_wh_ratio ), resized_w =
   ceil( imgH * w / h ) bounds the columns the crop fills, and the
   np.zeros of resize_norm_img pads the rest: a 0.0 in the -1..1
   scale of the head, never the -1 of the ink. The cap of
   pdfo_set_rec_max_width keeps bounding the memory of one frame.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke =
      File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the frame never falls under the 320 of the training ( lot 467 )',
      () {
    expect(
        core,
        contains(
            'const double ratio = (double)w0 / (double)h0;'),
        reason: 'the frame no longer reads the ratio of the crop once');
    expect(
        core,
        contains(
            'if (rec < kRecMaxWidth) rec = kRecMaxWidth;'),
        reason: 'the floor of 320 of resize_norm_img is gone again');
    expect(
        core,
        contains(
            'rec = clampInt(rec, 1, gRecMaxWidth);'),
        reason: 'the cap of the frame no longer bounds the width');
    expect(
        core,
        contains(
            '(int)std::ceil((double)kRecHeight * ratio), 1, rec);'),
        reason: 'the columns the crop fills are not the ceil of the ratio');
    expect(
        core,
        contains(
            '(double)w0 / used - 0.5'),
        reason: 'the sampling still spreads the crop over the whole frame');
    expect(
        core,
        isNot(contains(
            'dartRound((double)w0 * kRecHeight / h0)')),
        reason: 'the frame of the lot 442 rounds its own width again');
  });

  test('the pad of the frame is a zero, never the ink ( lot 467 )', () {
    expect(
        core,
        contains(
            'out[i] = 0.0f;'),
        reason: 'the pad of the frame is not the zero of np.zeros');
    expect(
        core,
        contains(
            'if (x >= used) {'),
        reason: 'nothing separates the line from the pad');
    expect(
        smoke,
        contains(
            'pdfo_check_near(__LINE__, frame[192], 0.0, "pad blue channel");'),
        reason: 'the smoke never reads the pad of the frame');
    expect(
        smoke,
        contains(
            'PDFO_CHECK(recW == 320);'),
        reason: 'the smoke never checks the floor of 320');
    expect(
        smoke,
        contains(
            'PDFO_CHECK(recW == 2048);'),
        reason: 'the smoke lost the cap of the frame');
  });

  test('the header names the floor of the frame ( lot 467 )', () {
    expect(
        header,
        contains(
            'never falls under 320'),
        reason: 'the C API does not say the frame has a floor');
    expect(
        header,
        contains(
            'the frame IS the line'),
        reason: 'the C API lost the sentence of the lot 442');
  });
}
