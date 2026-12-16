/* Lot 444: the boxes of the detector follow the reference, PROVEN by
   the source itself. db_postprocess of PaddleOCR walks the contours of
   OpenCV, which are EIGHT connected, scores a contour with
   box_score_fast ( the mean of the map over the polygon of its
   minAreaRect, never over the pixels it covers ), keeps the first
   max_candidates of the yml and grows the survivor by the unclip
   distance ON EACH SIDE. This core walked four neighbours, scored the
   pixels of the component and grew the box by half of the distance.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke =
      File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the boxes follow the reference ( lot 444 )', () {
    expect(
        core,
        contains(
            'const int kDetMaxCandidates = 3000;'),
        reason: 'the ceiling of the components of a map is gone');
    expect(
        core,
        contains(
            'for (int dy = -1; dy <= 1; dy++) {'),
        reason: 'the flood fill walks four neighbours again');
    expect(
        core,
        contains(
            'if (dx == 0 && dy == 0) continue;'),
        reason: 'the flood fill reads the pixel itself');
    expect(
        core,
        contains(
            'const double score = boxSum / ((double)bw * (double)bh);'),
        reason: 'the score reads the pixels of the component');
    expect(
        core,
        isNot(contains(
            'double count = 0.0;')),
        reason: 'the mean over the pixels of the component is back');
    expect(
        core,
        contains(
            'const int x = clampInt((int)std::floor(b.x - d), 0, mapW - 1);'),
        reason: 'the unclip grows by half of the distance');
    expect(
        core,
        isNot(contains(
            'const int x = clampInt((int)std::floor(b.x - d / 2), 0, mapW - 1);')),
        reason: 'the unclip of the lot 402 rides again');
    expect(
        smoke,
        contains(
            'pdfo_boxes_from_map(diag.data(), 32, 32, nullptr, 0) == 1'),
        reason: 'the smoke never joins two blocks on a corner');
    expect(
        smoke,
        contains(
            'pdfo_check_near(__LINE__, boxes[0].score, 0.5, "rectangle score");'),
        reason: 'the smoke never reads the rectangle score');
    expect(
        smoke,
        contains(
            'speckle.data(), 400, 400, nullptr, 0) =='),
        reason: 'the smoke never checks max_candidates');
    expect(
        smoke,
        contains(
            'boxes[0].x == 3 && boxes[0].y == 8 && boxes[0].w == 14 &&'),
        reason: 'the smoke walks the box of the half distance');
    expect(
        header,
        contains(
            'box_score_fast'),
        reason: 'the C API does not name the score of the reference');
    expect(
        header,
        contains(
            'max_candidates'),
        reason: 'the C API lost the ceiling of the components');
  });
}
