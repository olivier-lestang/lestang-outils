/* Lot 428: a gap twice the height of the line separates two COLUMNS,
   PROVEN by the source itself. The lot 427 cut a crop in its printed
   lines, but the chunks still packed every run of a line until the
   frame reached its aspect: a table row of the invoice ( code,
   designation, quantity, unit, three amounts ) landed in three or
   four frames, each carrying pieces of neighbouring cells, and the
   dialog read "901710 DERBOURSABLE LA OSE HT EUR". A cell sits a
   hundred pixels from its neighbour where the line stands twenty
   five high; a word space stays under half of the height. The frame
   now breaks on the COLUMN, so every cell answers its own segment.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

  test('the gap of a column is twice the height of the line ( lot 428 )', () {
    expect(core, contains('const double kRecColGapRatio = 2.0;'),
        reason: 'the gap of a column is gone, a table row packs in one '
            'frame again');
    expect(core,
        contains('const int columnGap = (int)std::ceil(bandH * '
            'kRecColGapRatio);'),
        reason: 'the column gap no longer follows the height of the line');
  });

  test('a run leaves its chunk on the column, not only on the aspect '
      '( lot 428 )', () {
    expect(core, contains('const int gapBefore = runStart[(size_t)r] - '
        'runEnd[(size_t)r - 1];'),
        reason: 'the walk no longer reads the gap before a run');
    expect(core, contains('if (!wide && gapBefore <= columnGap) continue;'),
        reason: 'a run joins its chunk whatever the gap before it');
    expect(core, contains('pushChunk(chunkFirst, r - 1);'),
        reason: 'the cell of the two columns before the gap never closes');
    expect(core, contains('pushChunk(chunkFirst, (int)runStart.size() - 1);'),
        reason: 'the last cell of the line never answers');
    expect(core, contains('const auto pushChunk = [&](int from, int to) {'),
        reason: 'the segment of a cell is built in one place only');
    expect(core, contains('seg.w = runEnd[(size_t)to] - '
        'runStart[(size_t)from] + 1;'),
        reason: 'a segment no longer covers the runs of its own cell');
  });

  test('the header names the column of a table row ( lot 428 )', () {
    expect(header, contains('separates two COLUMNS'),
        reason: 'the C API of the splitter no longer says it cuts columns');
    expect(header, contains('every cell of a table row answers its own'),
        reason: 'the header lost the reason of the column gap');
  });
}
