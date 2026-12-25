/* Lot 608: the ask of a tile walks the physical resolution of
   the window and the debug pixel grid owns pure bands. The key
   of the cache rides the zoom AND the dpr ( two windows of two
   densities never share a tile, a window that changes monitor
   never serves the stale bitmap ), the bands walk one physical
   row of two. No engine: the suite walks the strings and the
   geometry.
    */
import 'dart:ui' show Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pixel_grid_debug.dart'
    show pixelGridBands;
import 'package:lestang_outils/pdf_editor/ui/viewer/rendered_page.dart'
    show tileCacheKey;

void main() {
  group('the key of a tile walks its zoom and its dpr', () {
    test('the same zoom and the same dpr read the same tile', () {
      expect(tileCacheKey('a.pdf', 3, 1.2, 1.0),
          equals(tileCacheKey('a.pdf', 3, 1.2, 1.0)));
    });

    test('a window that changes monitor never serves the stale density', () {
      /* the same zoom, the move 100 % -> 150 %: two keys, the old
         bitmap ages out of the byte budget */
      expect(tileCacheKey('a.pdf', 3, 1.2, 1.0),
          isNot(equals(tileCacheKey('a.pdf', 3, 1.2, 1.5))));
    });

    test('two zooms of one window read two tiles', () {
      expect(tileCacheKey('a.pdf', 3, 1.2, 1.0),
          isNot(equals(tileCacheKey('a.pdf', 3, 1.5, 1.0))));
    });

    test('two documents never share their tiles', () {
      expect(tileCacheKey('a.pdf', 3, 1.2, 1.0),
          isNot(equals(tileCacheKey('b.pdf', 3, 1.2, 1.0))));
    });
  });

  group('the debug pixel grid walks pure bands', () {
    test('one physical row of two at dpr 1', () {
      final bands = pixelGridBands(const Size(10, 6), 1.0);
      /* 5 vertical bands ( x 0, 2, 4, 6, 8 ) and 3 horizontal
         ones ( y 0, 2, 4 ) */
      expect(bands.length, 8);
      expect(bands[0], const Rect.fromLTWH(0, 0, 1, 6));
      expect(bands[4], const Rect.fromLTWH(8, 0, 1, 6));
      expect(bands[5], const Rect.fromLTWH(0, 0, 10, 1));
      expect(bands[7], const Rect.fromLTWH(0, 4, 10, 1));
    });

    test('the step reads 1 over dpr', () {
      final bands = pixelGridBands(const Size(10, 6), 2.0);
      /* 10 vertical bands and 6 horizontal ones */
      expect(bands.length, 16);
      expect(bands[0].width, closeTo(0.5, 1e-9));
      expect(bands[1].left, closeTo(1.0, 1e-9));
    });

    test('a fractional dpr keeps its own grid', () {
      final bands = pixelGridBands(const Size(10, 6), 1.5);
      /* step 2/3: 8 vertical bands and 5 horizontal ones */
      expect(bands.length, 13);
      expect(bands[0].width, closeTo(2 / 3, 1e-9));
      expect(bands[1].left, closeTo(4 / 3, 1e-9));
      expect(bands[8].top, closeTo(0, 1e-9));
      expect(bands[8].height, closeTo(2 / 3, 1e-9));
      expect(bands[8].width, closeTo(10, 1e-9));
    });
  });
}
