/* The tile store of the world map: the 'borders' layer cut in
   geographic tiles by tools/build_tiles.py, loaded per visible tile
   instead of one huge path for the whole planet ( lot 133 ).

   Lot 165: the tiles of a view die with the view ( the geometry key
   changes with the center and the window, a tile of an old key never
   answers again and the store empties at the switch instead of
   stacking dead views in the LRU ), and the warm cache carries a
   vertex budget: a deep zoom hoarded megabytes of dense Paths under a
   plain count of entries.

   The database assets/db/tiles.db travels with the application like
   geo.db: when it is missing the store stays inactive and the painter
   draws exactly as before, the tile is an acceleration, never a
   dependency.

   The grid: a level z cuts the lon/lat degrees in 2^z x 2^z cells,
   x grows east from -180, y grows north from -90. Each row is a blob
   like the features of geo.db: u32 LE then float32 LE pairs. The kind
   'p' rows are closed fill fragments ( Sutherland-Hodgman ), the 'o'
   rows are open boundary polylines: the cut edges never stroke.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

import 'package:lestang_outils/core/database.dart' as db;
import 'package:lestang_outils/features/maps/world_projection.dart' show ee, eeInv, eeAspect;

/* the deepest level written by tools/build_tiles.py */
const int kTileMaxLevel = 8;

/* the wanted size of a tile on screen: the level is chosen so a tile
   spans roughly this many pixels, the tiles neither pile up nor
   stretch beyond recognition */
const double kTileTargetPx = 400;

/* the vertex budget of the warm cache ( lot 165 ): a count of entries
   alone let a deep zoom pile up dense tiles, one built border tile of
   the level 8 holds thousands of vertices and its two Paths weigh a
   megabyte of native heap each. The store evicts the oldest tiles
   until the stored vertices fall under this budget, whatever their
   density */
const int kTilePointBudget = 1200000;

/* one decoded row of the tiles database */
class TileRow {
  final String kind; // 'p' fill fragment, 'o' boundary polyline
  final Float32List pts; // absolute lon/lat pairs
  const TileRow(this.kind, this.pts);
}

/* the single store of the application: the painter and the map screen
   share the same warm tiles */
final TileStore tileStore = TileStore.instance;

/* the zoom level of the grid for a given zoom: a tile covers
   360 / 2^z degrees, the world plane spans 2 * aspect units and one
   unit weighs scale * zoom pixels on screen */
int tileLevelFor(double zoom, double scale, double aspect) {
  final tilesAcross = scale * zoom * 2 * aspect / kTileTargetPx;
  if (tilesAcross <= 1) return 0;
  final level = (math.log(tilesAcross) / math.ln2).round();
  return level.clamp(0, kTileMaxLevel);
}

/* the recentered longitude: the window of the center meridian */
double _recentered(double lon, double center) =>
    ((lon - center + 540) % 360) - 180;

/* the coefficient of the longitude in the Equal Earth plane: the
   x of ee() is lon * rad * cos(theta) * coef / eeXmax, the coefficient
   shrinks as the latitude leaves the equator */
double _eeCoefLat(double lat) =>
    ee(lat, 1.0).dx; // x of one degree of longitude at this latitude

/* the plane rectangles of a tile, in the plane of the world map ( the
   y rises north, the Rect stores min as top ): a tile crossing the
   seam meridian of the center unfolds in two rectangles, one on each
   edge of the map */
List<Rect> tilePlaneRects(
    int z, int x, int y, double center, double aspect, bool equalEarth) {
  final g = 1 << z;
  final stepLon = 360.0 / g, stepLat = 180.0 / g;
  final lonW = -180.0 + x * stepLon;
  final latS = -90.0 + y * stepLat;
  final latN = latS + stepLat;
  final r0 = _recentered(lonW, center);
  final r1 = _recentered(lonW + stepLon, center);
  final out = <Rect>[];
  void add(double a, double b) {
    if (equalEarth) {
      /* the longitude coefficient shrinks away from the equator: the
         widest x sits at the latitude of the tile closest to it */
      final near0 = latS.abs() < latN.abs() ? latS : latN;
      final c = _eeCoefLat(near0);
      out.add(Rect.fromLTRB(a * c * eeAspect, ee(latS, 0.0).dy,
          b * c * eeAspect, ee(latN, 0.0).dy));
    } else {
      out.add(Rect.fromLTRB(a / 180 * aspect, latS / 90,
          b / 180 * aspect, latN / 90));
    }
  }

  if (r1 >= r0) {
    add(r0, r1);
  } else {
    /* the tile crosses the seam: the two visible halves of the same
       tile sit on the two edges of the map, the recentered space
       already wraps at +-180 so each half runs to its edge */
    add(r0, 180.0);
    add(-180.0, r1);
  }
  return out;
}

/* the lon/lat bounding box of a plane rectangle, conservative: Equal
   Earth inverts the four corners, the flat mode reads the degrees
   back, the caller inflates before cutting the tile index range */
List<double> planeLonLatBounds(
    Rect plane, double aspect, bool equalEarth) {
  var w = 1e9, e = -1e9, s = 1e9, n = -1e9;
  for (final c in <Offset>[
    Offset(plane.left, plane.top),
    Offset(plane.right, plane.top),
    Offset(plane.left, plane.bottom),
    Offset(plane.right, plane.bottom)
  ]) {
    double lon, lat;
    if (equalEarth) {
      /* a corner of the window sits outside the oval at the first zoom
         already ( the screen shows the grey margins around the map
         and the transformed rectangle grows with the zoom ): the
         inversion clamps to the edge of the normalized plane, the
         bounds stay conservative. Without the clamp the latitude
         came back NaN, the NaN comparisons kept the sentinels of
         the box and the tile range closed on an empty selection:
         the globe of Equal Earth vanished at the first zoom */
      final inv = eeInv((c.dx / eeAspect).clamp(-1.0, 1.0),
          c.dy.clamp(-1.0, 1.0));
      lon = inv[0];
      lat = inv[1];
    } else {
      lon = c.dx * 180 / aspect;
      lat = c.dy * 90;
    }
    if (lon < w) w = lon;
    if (lon > e) e = lon;
    if (lat < s) s = lat;
    if (lat > n) n = lat;
  }
  return [w, e, s, n];
}

/* the tiles of a level whose plane meets the visible plane rectangle:
   the lon/lat bounds of the window give the index range, each
   candidate then answers by its own plane rectangles, the seam tiles
   count twice */
List<List<int>> tilesInPlane(
    int level, Rect plane, double center, double aspect, bool equalEarth) {
  final g = 1 << level;
  final stepLon = 360.0 / g, stepLat = 180.0 / g;
  final b = planeLonLatBounds(plane, aspect, equalEarth);
  final inflate = stepLon + 2.0;
  final x0 = math.max(0, ((b[0] - inflate + 180) / stepLon).floor());
  final x1 = math.min(g - 1, ((b[1] + inflate + 180) / stepLon).floor());
  final y0 = math.max(0, ((b[2] - inflate / 2 + 90) / stepLat).floor());
  final y1 = math.min(g - 1, ((b[3] + inflate / 2 + 90) / stepLat).floor());
  final out = <List<int>>[];
  for (var x = x0; x <= x1; x++) {
    for (var y = y0; y <= y1; y++) {
      for (final r in tilePlaneRects(level, x, y, center, aspect, equalEarth)) {
        if (r.overlaps(plane)) {
          out.add([x, y]);
          break;
        }
      }
    }
  }
  return out;
}

/* decodes one geometry blob: u32 LE count then float32 LE pairs */
TileRow decodeTileRow(String kind, Uint8List geom) {
  final head = ByteData.sublistView(geom, 0, 4);
  final n = head.getUint32(0, Endian.little);
  final copy = Uint8List.fromList(geom.sublist(4, 4 + n * 8));
  return TileRow(kind, Float32List.view(copy.buffer, 0, n * 2));
}

/* the built geometry of a tile never travels between the painter
   instances: a global store keeps them warm, the painter rebuilds
   after a change of center, of projection or of style */
class TileStore extends ChangeNotifier {
  static final TileStore instance = TileStore._();
  TileStore._();

  Database? _database;
  bool _tried = false;

  /* the built tiles: the key 'geometryKey|z/x/y', the value whatever
     the painter built for that tile */
  final Map<String, Object> built = <String, Object>{};
  final Set<String> _pending = <String>{};

  /* the geometry key the warm tiles belong to ( lot 165 ): the built
     paths project the recentered window of a precise view, a tile of
     another key never answers the current painter */
  String? _gkey;
  int _builtPoints = 0;
  final Map<String, int> _weights = <String, int>{};

  int get builtPoints => _builtPoints;

  bool get active => _database != null;

  /* opens tiles.db once: a missing asset leaves the store inactive,
     the painter falls back on the full geometry of before */
  Future<void> ensure() async {
    if (_tried) return;
    _tried = true;
    try {
      _database = await db.openAssetDb('tiles.db');
    } catch (_) {
      /* no tiles in this bundle: the layers of geo.db draw as before */
    }
    if (_database != null) notifyListeners();
  }

  static String key(String gkey, int z, int x, int y) => '$gkey|$z/$x/$y';

  /* the built tiles of a view die with the view ( lot 165 ): the
     geometry key carries the center, the projection and the size of
     the window, and the recentring of Equal Earth shifts every vertex
     by a latitude-dependent amount, no canvas matrix ever reuses a
     tile of another center. The plain LRU of the lot 133 kept the
     dead entries warm until six hundred newer tiles pushed them out:
     a navigation of a few seconds stacked views and views of dense
     Paths in the native heap, the world map took hundreds of
     megabytes for nothing. The first question of a new key empties
     the store, the visible tiles rebuild in the background while the
     raw rings of the layer answer meanwhile */
  void _switchKey(String gkey) {
    if (_gkey == gkey) return;
    _gkey = gkey;
    built.clear();
    _weights.clear();
    _builtPoints = 0;
    _pending.clear();
  }

  Object? cached(String gkey, int z, int x, int y) {
    _switchKey(gkey);
    final k = key(gkey, z, x, y);
    final v = built[k];
    /* the hit refreshes the age of the tile: the eviction below takes
       the first key of the map and a plain assignment never moves an
       existing key, a tile drawn at every frame still sat at its old
       place and a long navigation evicted the visible tiles, the
       painter rebuilt them in a loop and the deep zoom dragged */
    if (v != null && built.length > 1) {
      built.remove(k);
      built[k] = v;
    }
    return v;
  }

  /* the rows of a tile, queried only once the database is open */
  List<TileRow> rows(int z, int x, int y) {
    final database = _database;
    if (database == null) return const <TileRow>[];
    var rs = database.select(
        'SELECT kind, n, geom FROM tiles WHERE map=? AND layer=? AND z=?'
        ' AND x=? AND y=?',
        ['world', 'borders', z, x, y]);
    /* the shipped tiles.db stores the legacy keys ( lot 294 ): retry
       once with them, a rebuilt tiles.db answers on the first query */
    if (rs.isEmpty) {
      rs = database.select(
          'SELECT kind, n, geom FROM tiles WHERE map=? AND layer=? AND z=?'
          ' AND x=? AND y=?',
          [db.legacyDbMapKeys['world']!, db.legacyDbLayerKeys['borders']!,
            z, x, y]);
    }
    return [
      for (final r in rs)
        decodeTileRow(r['kind'] as String, r['geom'] as Uint8List)
    ];
  }

  /* builds a missing tile in the background: the painter asks during
     its paint, the store wakes the screen once the tile is ready,
     nothing blocks the frame */
  void request(
      String gkey, int z, int x, int y, Object Function() build,
      [int Function(Object)? weigh]) {
    _switchKey(gkey);
    final k = key(gkey, z, x, y);
    if (built.containsKey(k) || _pending.contains(k)) return;
    _pending.add(k);
    Future(() async {
      Object value;
      try {
        await ensure();
        value = build();
      } catch (_) {
        /* a broken tile draws nothing rather than crashing the map */
        value = const <String, Object>{};
      }
      _pending.remove(k);
      built[k] = value;
      final w = weigh?.call(value) ?? 0;
      _weights[k] = w;
      _builtPoints += w;
      /* the warm cache stays bounded: the least recently drawn tile
         leaves first, the visible tiles stay warm because every draw
         refreshes their age in cached(); the budget of the lot 165
         counts the stored vertices, the count of entries alone let a
         deep zoom hoard megabytes of dense Paths */
      while (built.length > 600 || _builtPoints > kTilePointBudget) {
        if (built.isEmpty) break;
        final oldest = built.keys.first;
        built.remove(oldest);
        _builtPoints -= _weights.remove(oldest) ?? 0;
      }
      _queueNotify();
    });
  }

  /* the idle trim ( lot 140 ): the built tiles of the world leave
     the memory while the user works on another screen, the next visit
     on the world card builds them again in the background, the cold
     tiles answer by the raw rings of the layer meanwhile */
  void trim() {
    built.clear();
    _weights.clear();
    _builtPoints = 0;
    _pending.clear();
  }

  /* one repaint per wave of built tiles: the first ready tile of a
     burst wakes the screen, the ones built in the same turn of the
     event loop join the same notification instead of waking a
     repaint each */
  bool _notifyQueued = false;
  void _queueNotify() {
    if (_notifyQueued) return;
    _notifyQueued = true;
    Timer.run(() {
      _notifyQueued = false;
      notifyListeners();
    });
  }
}
