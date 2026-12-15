/* Lot 424: the detector reads the page in tiles, PROVEN by the source
   itself. A 300 dpi A4 scan lands on the core as 2480 by 3507 pixels,
   and pdfo_prep_det shrinks the longer side under kDetMaxSide ( 1568 ):
   the model then reads the page at 134 dpi, where the eight point lines
   of the general conditions stand ten pixels high and never answer a
   box. The measurement of the 15/12 says the same thing twice: NAPS2 (
   Tesseract ) reads 364 words on the first page of the Lapeyre invoice,
   the core read 99, and every word it kept scored 0.96. The filter was
   never the problem, the detector never saw the rest of the page.
   This file pins the tiling with no compiler and no model: the
   constants, the rectangle preparation of the detector, the grid of the
   seams, the single answer of a word caught twice, and the fact that
   the whole page call still answers what it always did.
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
        contains('return prepDetRect(rgb, w, h, 0, 0, w, h, out, cap, pw, '
            'ph, ratio);'),
        reason: 'the whole page call of pdfo_prep_det no longer walks the '
            'full rectangle, the smoke and the Dart contract of the lot '
            '421 read other bytes');
  });

  test('the page is cut in tiles that fit under the cap ( lot 424 )', () {
    expect(core, contains('const int kTileOverlap = 96;'),
        reason: 'the seam of two tiles is gone, a word sitting on a border '
            'would be cut in two halves neither tile reads');
    expect(core, contains('int tileCount(int size) {'),
        reason: 'the number of tiles of an axis is gone');
    expect(core, contains('int tileStart(int i, int n, int size) {'),
        reason: 'the origin of a tile is gone');
    expect(core, contains('if (size <= kDetMaxSide) return 1;'),
        reason: 'a page under the cap must stay one single tile, the path '
            'of the small images and of the smoke never moves');
  });

  test('a word caught by two tiles answers once ( lot 424 )', () {
    expect(core,
        contains('bool sameBox(const PdfoBox& a, const PdfoBox& b) {'),
        reason: 'the dedupe of the seams is gone, the text layer carries '
            'every word of a seam twice');
    expect(core, contains('if (page.score > kept.score) kept = page;'),
        reason: 'the sharper of the two answers of a seam is no longer '
            'the one that stays');
  });

  test('the pipeline detects tile by tile and reads the page boxes', () {
    expect(core, contains('detectPage(rgb, w, h, det, detCtx, &boxes)'),
        reason: 'pdfo_recognize_rgb no longer calls the tiled detection, '
            'the whole page lands on the model at 134 dpi again');
    expect(core, contains('const int ox = b.x;'),
        reason: 'the boxes already walk the pixels of the page, dividing '
            'them by a ratio would slide every word of a tile');
    expect(core, isNot(contains('const int ox = dartRound(b.x / ratio);')),
        reason: 'the old single tile mapping is back');
  });

  test('the header names the tiles of the detection ( lot 424 )', () {
    expect(header, contains('cut in tiles that overlap by 96 pixels'),
        reason: 'the C API of the core no longer says how the detection '
            'walks a page taller than the cap');
  });
}
