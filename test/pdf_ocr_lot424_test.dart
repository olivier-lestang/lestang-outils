/* Lot 424: the detector reads the page in tiles, PROVEN by the source
   itself. A 300 dpi A4 scan lands on the core as 2480 by 3507 pixels,
   and pdfo_prep_det shrinks the longer side under gDetCap ( 1568, the
   kDetCapDefault of the lot 476 ):
   the model then reads the page at 134 dpi, where the eight point lines
   of the general conditions stand ten pixels high and never answer a
   box. The measurement of the 15/12 says the same thing twice: NAPS2 (
   Tesseract ) reads 364 words on the first page of the Lapeyre invoice,
   the core read 99, and every word it kept scored 0.96. The filter was
   never the problem, the detector never saw the rest of the page.
   This file pins the detector with no compiler and no model: the
   constants, the rectangle preparation of the detector, the grid of the
   seams, and the fact that the whole page call still answers what it
   always did. Which piece OWNS a word is the lot 425, its own file.
   Lot 478 replaced the square tiles with full-width bands and renamed
   the axis helpers; the assertions below pin that current contract.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

  test('the detector prepares one rectangle of the page ( lot 424 )', () {
    expect(core, contains('static int prepDetRect('),
        reason: 'the preparation of a rectangle of the page is gone, the '
            'tiles have no way to read their own pixels');
    expect(core, contains('rx + (x + 0.5) * (double)tw / rw - 0.5'),
        reason: 'the sampling forgot the origin of the tile, every tile '
            'would read the top left corner of the page');
    expect(
        core,
        contains('prepDetRect(rgb, w, h, 0, 0, w, h, gDetCap, out, cap,'),
        reason: 'the whole page call of pdfo_prep_det no longer walks the '
            'full rectangle with the cap, the smoke and the Dart contract '
            'of the lot 421 read other bytes');
  });

  test('the page is cut in bands that fit under the cap ( lot 424 )', () {
    expect(core, contains('const int kTileOverlap = 96;'),
        reason: 'the seam of two bands is gone, a word sitting on a border '
            'would be cut in two halves neither band reads');
    expect(core, contains('int axisCount(int size, int extent) {'),
        reason: 'the number of bands of an axis is gone');
    expect(
        core, contains('int axisStart(int i, int n, int size, int extent) {'),
        reason: 'the origin of a band is gone');
    expect(core, contains('if (size <= extent) return 1;'),
        reason: 'a page under the extent must stay one single band, the path '
            'of the small images and of the smoke never moves');
  });

  test('the pipeline detects tile by tile and reads the page boxes', () {
    expect(core, contains('detectPage(rgb, w, h, det, detCtx, &boxes)'),
        reason: 'pdfo_recognize_rgb no longer calls the tiled detection, '
            'the whole page lands on the model at 134 dpi again');
    expect(core, contains('const int cx = clampInt(b.x, 0, w - 1);'),
        reason: 'the boxes already walk the pixels of the page, dividing '
            'them by a ratio would slide every word of a tile');
    expect(core, isNot(contains('const int ox = dartRound(b.x / ratio);')),
        reason: 'the old single tile mapping is back');
  });

  test('the header names the bands of the detection ( lot 424 )', () {
    expect(header,
        contains('in BANDS of its full width, seamed by 96 pixels'),
        reason: 'the C API of the core no longer says how the detection '
            'walks a page taller than the cap');
  });
}
