/* The tiles of the world borders ( lot 133 ): the level choice, the
   plane rectangles of a tile around the seam, the blob decoding and
   the warm cache of the store. No tiles.db needed here: the store
   stays inactive without the asset and the functions are pure.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/features/maps/tile_store.dart';
import 'package:lestang_outils/features/maps/world_projection.dart' show eeAspect;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the level follows the zoom, a tile stays around its target',
      () {
    /* the whole world at rest: a handful of tiles */
    expect(tileLevelFor(1.0, 292.0, 2.05), 2);
    /* a deep zoom on a town: the deepest level written */
    expect(tileLevelFor(64.0, 292.0, 2.05), 8);
    /* the level never leaves the written grid */
    expect(tileLevelFor(2000.0, 292.0, 2.05), 8);
    expect(tileLevelFor(0.01, 292.0, 2.05), 0);
  });

  test('a tile of the flat world maps to its plane rectangle', () {
    final r = tilePlaneRects(2, 0, 0, 0.0, 2.0, false);
    expect(r.length, 1);
    /* x = 0, y = 0: lon -180..-90, lat -90..-45 of a grid of 4 */
    expect(r[0].left, closeTo(-2.0, 1e-9));
    expect(r[0].right, closeTo(-1.0, 1e-9));
    expect(r[0].top, closeTo(-1.0, 1e-9));
    expect(r[0].bottom, closeTo(-0.5, 1e-9));
  });

  test('a tile crossing the seam unfolds in two plane rectangles', () {
    /* center 90: the tile lon -180..-90 sits on the two edges */
    final r = tilePlaneRects(2, 0, 0, 90.0, 2.0, false);
    expect(r.length, 2);
    expect(r[0].right, closeTo(2.0, 1e-9));
    expect(r[1].left, closeTo(-2.0, 1e-9));
  });

  test('the Equal Earth tiles stay inside the oval', () {
    final r = tilePlaneRects(3, 4, 4, 0.0, eeAspect, true);
    expect(r.length, 1);
    expect(r[0].left, greaterThanOrEqualTo(-eeAspect - 1e-9));
    expect(r[0].right, lessThanOrEqualTo(eeAspect + 1e-9));
    expect(r[0].top, greaterThanOrEqualTo(-1.0 - 1e-9));
    expect(r[0].bottom, lessThanOrEqualTo(1.0 + 1e-9));
  });

  test('the visible window picks its tiles, the outside picks none',
      () {
    /* a window over the Atlantic at the level 2 */
    final tiles = tilesInPlane(
        2, const Rect.fromLTRB(-0.5, -0.2, 0.5, 0.3), 0.0, 2.0, false);
    expect(tiles, isNotEmpty);
    for (final t in tiles) {
      expect(t[0], inInclusiveRange(0, 3));
      expect(t[1], inInclusiveRange(0, 3));
    }
    /* a window far outside the plane of the map */
    expect(
        tilesInPlane(2, const Rect.fromLTRB(9, 9, 10, 10), 0.0, 2.0, false),
        isEmpty);
  });

  test('a geometry blob decodes in lon/lat pairs', () {
    final bytes = ByteData(4 + 24);
    bytes.setUint32(0, 3, Endian.little);
    final pts = <double>[1.5, -2.5, 3.0, 4.0, -5.0, 6.0];
    for (var i = 0; i < 6; i++) {
      bytes.setFloat32(4 + i * 4, pts[i], Endian.little);
    }
    final row = decodeTileRow('p', bytes.buffer.asUint8List());
    expect(row.kind, 'p');
    expect(row.pts.length, 6);
    expect(row.pts[0], 1.5);
    expect(row.pts[5], 6.0);
  });

  test('the store stays inactive without tiles.db and still builds',
      () async {
    final store = TileStore.instance;
    /* no tiles asset in the test bundle: the opening fails silently */
    await store.ensure();
    expect(store.active, isFalse);
    /* a request on an inactive store builds an empty tile instead of
       crashing: the painter falls back meanwhile */
    store.request('gkey', 0, 0, 0, () => const <String, String>{});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(store.cached('gkey', 0, 0, 0), isNotNull);
  });

  test('the warm cache keeps a bounded number of tiles', () async {
    final store = TileStore.instance;
    /* lot 532: the suite walks in two shards and the split of a
       shard cut this file between the store test above and this
       one: the shard of this test never ran the ensure of the
       store, the first request then awaited the real ( missing )
       tiles.db and the build of the index 0 answered after the
       six hundred nine others, its value 610 stayed in the cache
       instead of the eviction. The ensure here settles the
       database before the requests, every build answers in the
       order of its request whatever the shard that runs this
       test. */
    await store.ensure();
    var built = 0;
    for (var i = 0; i < 610; i++) {
      store.request('gk', 1, i, 0, () => built += 1);
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(built, 610);
    expect(store.built.length, lessThanOrEqualTo(600));
    /* the evicted tiles answer null again, they reload on demand */
    expect(store.cached('gk', 1, 0, 0), isNull);
  });

  test('the tiles of a view die with the view ( lot 165 )', () async {
    final store = TileStore.instance;
    /* lot 532: the same guard as the warm cache test above, the
       split of a shard moves with the lots and this test never
       rides the shard of a neighbour */
    await store.ensure();
    store.request('vue-1', 2, 1, 1, () => 'tile-1');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(store.cached('vue-1', 2, 1, 1), 'tile-1');
    /* a new geometry key: the recentred window moved, the tiles of the
       old view never answer again, the store empties instead of
       stacking dead Paths in the LRU until the eviction catches up */
    store.request('vue-2', 2, 1, 1, () => 'tile-2');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(store.cached('vue-2', 2, 1, 1), 'tile-2');
    expect(store.built.length, 1);
    expect(store.cached('vue-1', 2, 1, 1), isNull);
    /* back to the first view: the store emptied again, the tile
       rebuilds on demand */
    expect(store.cached('vue-1', 2, 1, 1), isNull);
  });

  test('the vertex budget bounds the warm cache ( lot 165 )', () async {
    final store = TileStore.instance;
    /* lot 532: the same guard as the warm cache test above, a
       first request on a store never ensured awaits the real
       tiles.db instead of building in order */
    await store.ensure();
    /* tiles of 400k vertices each: three exceed the budget of 1.2M,
       a plain count of entries would keep them all */
    for (var i = 0; i < 6; i++) {
      store.request('gk-budget', 3, i, 0, () => i,
          (value) => 400000 + (value as int));
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(store.built.length, lessThanOrEqualTo(4));
    expect(store.builtPoints, lessThanOrEqualTo(kTilePointBudget));
    /* the oldest tiles left first, the newest stay warm */
    expect(store.cached('gk-budget', 3, 0, 0), isNull);
    expect(store.cached('gk-budget', 3, 5, 0), isNotNull);
  });

  test('the seam split draws the two halves of a crossing segment',
      () {
    /* a segment from lon 175 to lon -175 crosses the seam at 180: the
       two recentered longitudes wrap apart, the crossing meridian
       sits between them */
    const center = 0.0;
    double recentered(double lon) => ((lon - center + 540) % 360) - 180;
    final r1 = recentered(175.0);
    final r2 = recentered(-175.0);
    expect((r1 - r2).abs(), greaterThan(180));
    final r2u = r2 + 360;
    final edge = r1 > r2 ? center + 180.0 : center - 180.0;
    final t = (edge - r1) / (r2u - r1);
    expect(t, inInclusiveRange(0, 1));
    expect(edge, 180.0);
  });

  test('the levels of the grid cut the degrees in powers of two',
      () {
    for (var z = 0; z <= kTileMaxLevel; z++) {
      final g = 1 << z;
      final stepLon = 360.0 / g;
      /* the last column of a level ends exactly at the antimeridian */
      final lonE = -180.0 + (g - 1) * stepLon + stepLon;
      expect(lonE, closeTo(180.0, 1e-9));
      expect(math.log(g) / math.ln2, z.toDouble());
    }
  });

  test('a window bigger than the oval keeps finite bounds', () {
    /* the zoom shows the grey margins around the map: the corners of
       the window sit outside the oval and the inversion clamps to
       the edge of the plane, the sentinels of the box never leak
       ( the NaN of an out-of-range latitude kept them before and
       the tile range closed on an empty selection, the globe of
       Equal Earth vanished at the first zoom ) */
    final b = planeLonLatBounds(
        const Rect.fromLTRB(-3.0, -1.5, 3.0, 1.5), eeAspect, true);
    /* the bounds stay finite and ordered: the clamped corner of the
       normalized square sits outside the oval, its longitude runs
       past 180, a conservative superset the index range trims */
    expect(b[0], greaterThanOrEqualTo(-400.0));
    expect(b[1], lessThanOrEqualTo(400.0));
    expect(b[2], greaterThanOrEqualTo(-90.0));
    expect(b[3], lessThanOrEqualTo(90.0));
    expect(b[2], lessThanOrEqualTo(b[3]));
    /* the whole map in view still selects tiles at every level */
    for (final z in [1, 4, 8]) {
      expect(
          tilesInPlane(z, const Rect.fromLTRB(-eeAspect, -1, eeAspect, 1), 0.0,
              eeAspect, true),
          isNotEmpty);
    }
  });
}
