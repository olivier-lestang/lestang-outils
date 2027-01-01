/* Lot 608: the ask of a tile walks the physical resolution of
   the window and the debug pixel grid owns pure bands. The key
   of the cache rides the zoom AND the dpr ( two windows of two
   densities never share a tile, a window that changes monitor
   never serves the stale bitmap ), the bands walk one physical
   row of two. No engine: the suite walks the strings and the
   geometry.
   Lot 609: the pure geometry of the visible grid joins the suite
   ( ADR 0017 ): the cells that cover the window plus one cell of
   margin, the clamp of a cell to the page box and the display
   points of the crop the worker clips, no engine walks here.
   Lot 615: the wall of the crop asks joins the suite: the guard
   reads the crop the ask names, never the page it lives in, an
   honest ask of a giant page keeps its scale.
   Lot 616: the wall doubles to 16384 pixels a side: the honest
   rasters of the 8K screens keep their scale under the bound.
    */
import 'dart:ui' show Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pixel_grid_debug.dart'
    show pixelGridBands;
import 'package:lestang_outils/pdf_editor/ui/viewer/rendered_page.dart'
    show tileCacheKey, visibleCellsOf, cellRectOf, cropPtsOf,
        kVisibleCellW, kVisibleCellH, kVisibleCellMaxWPx,
        kVisibleCellMaxHPx, PhysicalTileGrid;
import 'package:lestang_outils/render_worker/pdf_worker_main.dart'
    show cropWallOf;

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

  /* lot 609: the truth table of the visible grid ( ADR 0017 ). The
     window grows by one cell on every side, the cells clamp to the
     page box, the eviction walks this table outside the viewer. */
  group('the visible grid covers the window plus one cell ( lot 609 )', () {
    test('the cell of the grid owns 1280 by 720', () {
      expect(kVisibleCellW, 1280.0);
      expect(kVisibleCellH, 720.0);
    });

    test('a window inside one cell answers the cells it grew into', () {
      final cells = visibleCellsOf(
          const Rect.fromLTWH(10, 10, 50, 50), const Size(600, 400));
      /* the window grows to (-1270,-710)-(1330,790), the page keeps
         the cells the box owns: one cell */
      expect(cells, {(0, 0)});
    });

    test('a window across a cell boundary answers the cells of both', () {
      final cells = visibleCellsOf(
          const Rect.fromLTWH(1270, 0, 100, 100),
          const Size(4000, 2000));
      /* ( 0,0 ), ( 1,0 ) and ( 2,0 ) of the columns: the growth
         reaches 2650 and the cell 2 starts at 2560, the rows answer
         ( 0 ) and ( 1 ) the same way */
      expect(cells, {(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1)});
    });

    test('the growth adds the cells the margin covers', () {
      final cells = visibleCellsOf(
          const Rect.fromLTWH(1300, 800, 100, 100),
          const Size(4000, 3000));
      /* the window touches ( 1,1 ), the growth answers the cells
         ( 0..2, 0..2 ) */
      expect(cells, {(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1),
          (0, 2), (1, 2), (2, 2)});
    });

    test('a window outside the page answers nothing', () {
      expect(
          visibleCellsOf(const Rect.fromLTWH(-5000, -5000, 100, 100),
              const Size(600, 400)),
          isEmpty);
    });

    test('a degenerate page answers nothing', () {
      expect(visibleCellsOf(const Rect.fromLTWH(0, 0, 100, 100),
          const Size(0, 400)), isEmpty);
    });
  });

  group('the cell rect clamps to the page box ( lot 609 )', () {
    test('a cell inside the page keeps its rect', () {
      expect(cellRectOf(0, 0, const Size(4000, 3000)),
          const Rect.fromLTWH(0, 0, 1280, 720));
    });

    test('the last column owns the edge alone', () {
      expect(cellRectOf(3, 0, const Size(4000, 3000)),
          const Rect.fromLTWH(3840, 0, 160, 720));
    });

    test('a cell outside the page answers the empty rect', () {
      expect(cellRectOf(9, 9, const Size(4000, 3000)), Rect.zero);
    });
  });

  group('the crop walks the display points of the page ( lot 609 )', () {
    test('the logical rect maps back into the points of the page', () {
      expect(cropPtsOf(const Rect.fromLTWH(120, 240, 360, 480), 1.2),
          [100.0, 200.0, 300.0, 400.0]);
    });

    test('a degenerate rect never walks the ask', () {
      expect(cropPtsOf(Rect.zero, 1.2), isNull);
      expect(cropPtsOf(const Rect.fromLTWH(0, 0, 10, 10), 0.0), isNull);
    });
  });

  group('the physical tile grid keeps every edge on an integer pixel', () {
    test('an odd page owns variable right and bottom remainders', () {
      final grid = PhysicalTileGrid(
          page: const Size(1501, 937.5), dpr: 1.25);
      expect(grid.tileWidthPx, 1600);
      expect(grid.tileHeightPx, 900);
      expect(grid.pageWidthPx, 1876);
      expect(grid.pageHeightPx, 1171);
      final right = grid.rectOf(1, 0)!;
      expect((right.x, right.width), (1600, 276));
      final bottom = grid.rectOf(0, 1)!;
      expect((bottom.y, bottom.height), (900, 271));
      expect(grid.rectOf(2, 0), isNull);
      expect(grid.rectOf(0, 2), isNull);
    });

    test('portrait and landscape tiles round-trip at every density', () {
      for (final dpr in [1.0, 1.25, 1.5, 2.0, 3.0]) {
        for (final page in [
          const Size(1501.25, 937.75),
          const Size(937.75, 1501.25),
        ]) {
          final grid = PhysicalTileGrid(page: page, dpr: dpr);
          expect(grid.tileWidthPx, lessThanOrEqualTo(kVisibleCellMaxWPx));
          expect(grid.tileHeightPx, lessThanOrEqualTo(kVisibleCellMaxHPx));
          expect(grid.tileWidthPx * grid.tileHeightPx,
              lessThanOrEqualTo(5000000));
          for (var col = 0; col < grid.columnCount; col++) {
            for (var row = 0; row < grid.rowCount; row++) {
              final tile = grid.rectOf(col, row)!;
              final logical = tile.logicalRect(dpr);
              expect(logical.left * dpr, closeTo(tile.x, 1e-6));
              expect(logical.top * dpr, closeTo(tile.y, 1e-6));
              expect(logical.width * dpr, closeTo(tile.width, 1e-6));
              expect(logical.height * dpr, closeTo(tile.height, 1e-6));
              expect(tile.x + tile.width,
                  lessThanOrEqualTo(grid.pageWidthPx));
              expect(tile.y + tile.height,
                  lessThanOrEqualTo(grid.pageHeightPx));
              final physicalScale = (96.0 / 72.0) * dpr;
              final crop = tile.cropPts(physicalScale)!;
              expect(crop[0] * physicalScale, closeTo(tile.x, 1e-6));
              expect(crop[1] * physicalScale, closeTo(tile.y, 1e-6));
              expect(crop[2] * physicalScale, closeTo(tile.width, 1e-6));
              expect(crop[3] * physicalScale, closeTo(tile.height, 1e-6));
            }
          }
        }
      }
    });

    test('DPR 3 stays below the native five megapixel budget', () {
      final grid = PhysicalTileGrid(
          page: const Size(4000, 3000), dpr: 3.0);
      expect(grid.tileWidthPx, 2560);
      expect(grid.tileHeightPx, 1440);
      expect(grid.tileWidthPx * grid.tileHeightPx, 3686400);
    });

    test('a fractional scroll still selects valid physical cells', () {
      final grid = PhysicalTileGrid(
          page: const Size(4000, 3000), dpr: 1.25);
      const visible = Rect.fromLTWH(1270.2, 799.7, 100.1, 100.2);
      final cells = grid.visibleCellsOf(visible);
      expect(cells, containsAll({(0, 0), (1, 1)}));
      expect(cells, visibleCellsOf(visible, grid.page, 1.25));
      for (final cell in cells) {
        expect(grid.rectOf(cell.$1, cell.$2), isNotNull);
      }
    });
  });

  group('the wall of the crop reads the crop alone ( lot 615 )', () {
    test('an honest ask of a giant page keeps its scale', () {
      /* the REGION map: 3600 pt wide, the cells of the visible
         grid at 200 % and 250 %: the wall of the page capped
         every ask above 2.27 before, the tiles landed smaller
         than their seats */
      expect(cropWallOf(2.4, 533.3, 300.0), 2.4);
      expect(cropWallOf(3.0, 426.7, 240.0), 3.0);
    });

    test('a hostile crop stays bounded at the wall of the lot', () {
      expect(cropWallOf(1.0, 20000, 100), 16384 / 20000);
      expect(cropWallOf(1.0, 100, 20000), 16384 / 20000);
    });

    test('a degenerate crop never walks the wall', () {
      expect(cropWallOf(3.0, 0, 0), 3.0);
      expect(cropWallOf(0.0, 400, 300), 0.0);
    });
  });


  group('the wall doubles for the 8K screens ( lot 616 )', () {
    test('the honest rasters of the big pages keep their scale', () {
      /* the whole-page road of the handle: the REGION map of
         3600 pt crossed the 8192 of the old bound at the scale
         of 2.28 ( the cap read 2.27 ), the A0 poster of 3370 pt
         at the dpi of 200 crossed it too ( the cap read 2.43 ) */
      expect(cropWallOf(2.31, 3600, 2778), 2.31);
      expect(cropWallOf(2.78, 3370, 2384), 2.78);
    });

    test('the bound reads 16384 pixels a side now', () {
      expect(cropWallOf(1.0, 16384, 100), 1.0);
      expect(cropWallOf(1.0, 20000, 100), 16384 / 20000);
      expect(cropWallOf(1.0, 100, 20000), 16384 / 20000);
    });
  });
}
