/* Lot 478: the detector reads the page in BANDS of its full width, under
   an AREA of one inference, PROVEN by the source itself.
   The probe of the lot 476 measured two things at once: the memory of
   the runtime walks the AREA of its input ( a 2496 by 2496 input, 6.23
   megapixels, refused by the machine where the 2.46 of the 1568 tiles
   went through ), and the shape of the pieces was wrong, not their
   size: a printed line is wide and flat, so cutting the page in square
   tiles cut every line wider than a tile ( the 1713 pixels of the
   invoice against the 1568 of a tile ), while cutting it in BANDS of
   the full width never cuts a line under the 96 pixels of the seam.
   This file pins the cap read as an area, the grid that derives the two
   extents of a page from it, the preparation that obeys the rectangle
   the grid hands it instead of shrinking it again, the cells that read
   the same extents, and the one input the whole page walks with.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final core = File('native/pdf_ocr/pdf_ocr_native.cpp').readAsStringSync();
  final head = File('native/pdf_ocr/pdf_ocr_native.h').readAsStringSync();
  final smoke = File('native/pdf_ocr/pdf_ocr_smoke.cpp').readAsStringSync();

  test('the cap of one inference is an area ( lot 478 )', () {
    expect(core, contains('const long budget = (long)gDetCap * (long)gDetCap;'),
        reason: 'the cap still bounds a SIDE, so a band of the full width '
            'of a page would be shrunk by a cap that never measured it');
    expect(core, contains('g.ex = axisExtent(w);'),
        reason: 'the width of a band no longer takes the room the reference '
            'gives it ( its max_side_limit ), and a wide page falls back on '
            'columns that cut every line');
    expect(core, contains('if (size <= kDetLongLimit) return size;'),
        reason: 'axisExtent no longer keeps a page under the max_side_limit');
  });

  test('the height of a band is what the area leaves of its width', () {
    expect(core, contains('long band = budget / (long)g.ex;'),
        reason: 'the height of a band is not derived from the area left by '
            'its width');
    expect(core, contains('band = (band / kDetMultiple) * kDetMultiple;'),
        reason: 'a band whose height is not a multiple of 32 makes the '
            'detector read a strip of black padding of its own height');
    expect(core, contains('if (band < kDetMinBand) band = kDetMinBand;'),
        reason: 'a page of extreme proportions asks bands of a few pixels, '
            'which the detector reads as nothing');
  });

  test('the preparation obeys the rectangle the grid hands it', () {
    expect(
        core,
        contains('double r = (tw >= th) ? (double)sideLimit / tw : '
            '(double)sideLimit / th;'),
        reason: 'the shrink still reads the cap of the area, so a band of '
            '2480 by 960 is shrunk to 63 % before it reaches the model');
    expect(core, contains('const int sideCap = r > 1.0 ? kDetLongLimit : sideLimit;'),
        reason: 'the clamp of the prepared size disagrees with the ratio '
            'that prepared it');
    expect(core, contains('prepDetRect(rgb, w, h, 0, 0, w, h, gDetCap, out, cap,'),
        reason: 'the whole page call of pdfo_prep_det no longer passes the '
            'cap, its contract of the lot 421 moves');
  });

  test('the grid walks the page, the cells read the same extents', () {
    expect(core, contains('const DetGrid grid = detGrid(w, h);'),
        reason: 'the page is not read through the grid');
    expect(core, contains('const int x0 = axisStart(tx, cols, w, grid.ex);'),
        reason: 'the bands start on an extent of their own, the ownership '
            'of the lot 425 would follow another rectangle than the ink');
    expect(core, contains('const int cellX0 = axisCellStart(tx, cols, w, grid.ex);'),
        reason: 'the cell of a box is computed on an extent the bands never '
            'used');
    expect(core, contains('axisCellStart(ty, rows, h, grid.ey)'),
        reason: 'the vertical ownership of the boxes ignores the band extent');
    for (final gone in <String>[
      'tileCount(',
      'tileStart(',
      'tileLen(',
      'tileCellStart(',
      'tileCellEnd(',
    ]) {
      expect(core.contains(gone), isFalse,
          reason: 'the old extent of the lot 424 still answers $gone, so one '
              'of the two geometries reads gDetCap behind the back of the grid');
    }
  });

  test('one input, one map, one box list for the whole page', () {
    final input = core.indexOf('std::vector<float> detIn;');
    final loop = core.indexOf('for (int ty = 0; ty < rows; ty++) {');
    expect(input >= 0 && loop > input, isTrue,
        reason: 'the input of the detector is allocated inside the loop of '
            'the bands, so a 600 dpi page churns an allocation of thirty '
            'megabytes for every one of its eighteen bands');
    expect(core, contains('detIn.resize((size_t)detNeed);'),
        reason: 'the input of a band is rebuilt instead of being resized in '
            'the buffer the page owns');
    expect(core.contains('detIn.shrink_to_fit();'), isFalse,
        reason: 'the input is freed between two bands, which lowers no peak '
            '( the map is allocated before the runtime is asked ) and puts a '
            'malloc of the whole band back into the loop');
  });

  test('the probe of the bands answers the shapes of the measure', () {
    expect(smoke, contains('PDFO_CHECK(bandDet.calls == 4);'),
        reason: 'nothing proves that an A4 at 300 dpi answers four bands and '
            'not six square tiles');
    expect(smoke, contains('PDFO_CHECK(bandDet.lastW == 2496 && '
        'bandDet.lastH == 960);'),
        reason: 'a band does not reach the model at the resolution of the '
            'page');
    expect(smoke, contains('pdfo_set_det_cap(4000);'),
        reason: 'the area of the reference ( its max_side_limit squared ) is '
            'never walked over the same page');
  });

  test('the header says the cap is an area ( lot 478 )', () {
    expect(head, contains('lot 478: the cap is an AREA, the square of its side'),
        reason: 'the exported contract still promises a side, the app or the '
            'probe cannot know what pdfo_set_det_cap bounds');
    expect(head, contains('the copy the cell refuses rejoins its line'),
        reason: 'the doc of pdfo_recognize_rgb lost the lot 477');
  });
}
