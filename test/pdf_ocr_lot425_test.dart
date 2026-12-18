/* Lot 425: every word has ONE owner, PROVEN by the source itself. The
   lot 424 cut a page taller than the 1568 pixels of the detector in
   tiles that overlap, and folded the twins of a seam by their centre
   and their size within ten pixels. Two tiles never agree that well on
   a wide line: they disagree by tens of pixels on its ends while
   covering 95 % of the same ink, so nothing was folded and the words
   of every seam came back twice ( the dialog of the 15/12 at 20h31
   reads "RUE RUE ARMAND ARMA NUMES", 190 boxes on the invoice against
   139 before the tiling, 348 on the contract against 228 ).
   The fix is arithmetical: every axis splits the page at the middle of
   its seams, one cell per tile, the cells partition the page, and a
   box belongs to the tile whose cell holds its centre. A second guard
   catches the two boxes of one seam that straddle the boundary with
   shifted centres: half of the union, or the bigger box swallowing the
   smaller one at the same height, is the same ink.
   This file pins that ownership, that guard, the reading order and the
   log line that counts boxes and words apart ( a box carries a CHUNK
   of the line, never a single word ). Lot 478 renamed the axis helpers
   for full-width bands; it did not change the ownership rule pinned below.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final screen =
      File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();

  test('every axis splits the page in one cell per band ( lot 425 )', () {
    expect(
        core, contains('int axisCellStart(int i, int n, int size, int extent) {'),
        reason: 'the cell of a band is gone, a word of a seam answers in '
            'two bands again');
    expect(
        core, contains('int axisCellEnd(int i, int n, int size, int extent) {'),
        reason: 'the end of the cell of a band is gone');
    expect(core, contains('axisStart(i - 1, n, size, extent) + extent +'),
        reason: 'the first boundary of a cell is no longer the middle of '
            'the seam its two bands share');
    expect(core, contains('return seam / 2;'),
        reason: 'the boundary must sit in the middle of the seam, not on '
            'one of its edges');
    expect(core, contains('if (i >= n - 1) return size;'),
        reason: 'the last band must own up to the edge of the page, or '
            'the right strip and the bottom strip have no owner');
  });

  test('a box belongs to the cell of its centre ( lot 425 )', () {
    expect(
        core,
        contains('const int cellX0 = axisCellStart(tx, cols, w, grid.ex);'),
        reason: 'the detection no longer asks for the cell of its band');
    expect(core, contains('const int cx = page.x + page.w / 2;'),
        reason: 'the centre of the box left the page space');
    expect(
        core,
        contains('if (cx < cellX0 || cx >= cellX1 || cy < cellY0 || '
            'cy >= cellY1) {'),
        reason: 'the ownership test is gone, a seam answers twice');
  });

  test('two boxes of the same ink answer once ( lot 425 )', () {
    expect(core, contains('long boxIntersection(const PdfoBox& a, '
        'const PdfoBox& b) {'),
        reason: 'the shared area of two boxes is gone');
    expect(core, contains('bool sameInk(const PdfoBox& a, '
        'const PdfoBox& b) {'),
        reason: 'the second guard of the seams is gone');
    expect(core, contains('const double kTileSameIou = 0.50;'),
        reason: 'two boxes covering half of each other are not folded');
    expect(core, contains('const double kTileSwallow = 0.75;'),
        reason: 'a line no longer swallows the word boxes it covers');
    expect(core, contains('ratio <= kTileSameHeight'),
        reason: 'a box merged over two lines could swallow them both');
    expect(core, contains('if (!twin) boxes->push_back(page);'),
        reason: 'both answers of a seam reach the text layer');
    expect(core, contains('if (page.score > kept.score) kept = page;'),
        reason: 'the softer of two answers of a seam is kept');
    expect(core, isNot(contains('kTileSamePx')),
        reason: 'the ten pixel tolerance is back: it never matched a '
            'wide line and doubled the page');
    expect(
        core,
        isNot(contains(
            'bool sameBox(const PdfoBox& a, const PdfoBox& b) {')),
        reason: 'the pixel dedupe of the lot 424 is back');
  });

  test('the boxes of every tile read in the order of the page ( lot 425 )',
      () {
    expect(core, contains('sortReadingOrder(*boxes);'),
        reason: 'the boxes stay in the order of the tiles, the layer then '
            'reads the right column before the left one');
  });

  test('the log counts the boxes and the words apart ( lot 425 )', () {
    expect(screen, contains('boxes, '),
        reason: 'the log still calls a box a word, and a box carries a '
            'whole chunk of the line');
    expect(screen, contains('words, score '),
        reason: 'the log no longer counts the words of the text, the '
            'compare with NAPS2 has no number');
  });

  test('the header says the box has one owner ( lot 425 )', () {
    expect(header, contains('one single owner, the cell of its centre'),
        reason: 'the C API of the core no longer says who owns a box');
  });
}
