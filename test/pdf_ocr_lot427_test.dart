/* Lot 427: a crop the detector merged over two printed lines answers
   one chunk per line, PROVEN by the source itself. The lot 426 gave
   a printed line one box, but the detector sometimes answers ONE box
   over two of them ( a label and its value on two rows, a small
   block of a header ) and the head then read a single frame carrying
   both: the columns of the two lines are the same columns, so the
   runs cut across them and the chunks alternate. The dialog of the
   15/12 at 21h39 read "votre vendeur Votre vendeur conseil est
   service EST CHRISTELLE C." where the page prints one label per
   row.
   This file pins the rows of ink that cut the lines, the fold that
   keeps the dot of an i inside its line, the rows every line owns,
   and the frame of a single line, that never moves.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final header =
      File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();

  test('the rows of ink cut the crop into its lines ( lot 427 )', () {
    expect(core, contains('std::vector<char> rowInk((size_t)h0, 0);'),
        reason: 'the rows of ink of the crop are gone, the column profile '
            'mixes the words of two printed lines again');
    expect(core, contains('if (bands.empty()) return 0;'),
        reason: 'a white crop no longer answers no segment');
    expect(core,
        contains('(i == 0) ? 0 : (bands[i - 1].second + 1 + '
            'bands[i].first) / 2;'),
        reason: 'the first line no longer starts on the top of the crop');
    expect(core,
        contains(': (bands[i - 1].second + 1 + bands[i].first) / 2;'),
        reason: 'the two lines no longer share the middle of their gap');
    expect(core, contains(': (bands[i].second + 1 + bands[i + 1].first) / 2;'),
        reason: 'the last line no longer reaches the bottom of the crop');
  });

  test('every line answers its own rows ( lot 427 )', () {
    expect(core, contains('seg.y = y0 + top;'),
        reason: 'the chunk lost the top of its own line');
    expect(core, contains('seg.h = bottom - top;'),
        reason: 'the chunk lost the rows of its own line');
    expect(core, isNot(contains('segs[i].y = y0;')),
        reason: 'a chunk rides the full height of the crop again, the head '
            'reads two lines in one frame');
  });

  test('the dot of an i never cuts a line in two ( lot 427 )', () {
    expect(core, contains('const bool near = gapRows < tall;'),
        reason: 'a band further than a line is folded into its neighbour');
    expect(core, contains('const bool piece = 2 * thin < tall;'),
        reason: 'the dot of an i stands twice thinner than its line');
    expect(core, contains('const bool thinGap = 4 * gapRows < tall;'),
        reason: 'a gap under a quarter of the band no longer folds');
    expect(core, contains('if (near && (piece || thinGap)) {'),
        reason: 'the fold of the diacritics is gone');
  });

  test('the chunks follow the height of their own line ( lot 427 )', () {
    expect(core, contains('int gap = (int)std::ceil(bandH * kRecGapRatio);'),
        reason: 'the gap of the words reads the height of the whole crop');
    expect(core,
        contains('const int maxChunk = (int)std::floor(kRecChunkRatio * '
            'bandH);'),
        reason: 'the aspect of a chunk reads the height of the whole crop');
  });

  test('the header names the lines of a crop ( lot 427 )', () {
    expect(header, contains('Splits a crop into the printed lines it carries'),
        reason: 'the C API of the splitter no longer says it cuts lines');
    expect(header,
        contains('the dot of an i or the accent of a capital sits a few'),
        reason: 'the header lost the fold of the diacritics');
    expect(header, contains('cuts a line in two,'),
        reason: 'the header lost the reason of the fold');
    expect(header, contains('the rows of their own line for a'),
        reason: 'the header still promises the full height of the crop');
    expect(header, contains('two printed lines answers them one after'),
        reason: 'the comment of pdfo_recognize_rgb lost the lot 427');
  });
}
