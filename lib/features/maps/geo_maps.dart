/* The geographical maps: France ( with overseas territories ) and the
   European Union. The geometries come from the SQLite database, the
   rendering follows the colours of the web ( js/france, js/union ) in
   two light / dark palettes. The Union colours each member state; the
   painter and the screen stay generic, the world map lives in
   world_map.dart.
   SPDX-License-Identifier: MIT. */
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/core/database.dart' as db;
import 'package:lestang_outils/core/countries.dart' show countryName;
import 'package:lestang_outils/core/l10n.dart' show Translator, populationLabel;
import 'package:lestang_outils/core/numerals.dart' show formatClock, formatInt;
import 'package:lestang_outils/features/maps/departments.dart';
import 'package:lestang_outils/features/maps/map_settings.dart';
import 'package:lestang_outils/features/maps/map_styles.dart';
import 'package:lestang_outils/features/maps/map_traits.dart';
import 'package:lestang_outils/features/maps/station_icons.dart';
import 'package:lestang_outils/features/maps/transport_lanes.dart';
import 'package:lestang_outils/features/maps/union_palette.dart';
import 'package:lestang_outils/features/maps/union_lakes.dart';
import 'package:lestang_outils/features/maps/france_points.dart';
import 'package:lestang_outils/features/maps/world_clocks.dart';
import 'package:lestang_outils/features/maps/world_data.dart';
import 'package:lestang_outils/features/maps/world_map.dart';
import 'package:lestang_outils/features/maps/world_projection.dart';
import 'package:lestang_outils/features/maps/tile_store.dart';

/* ---------------- the styles ( map_styles.dart ) ---------------- */

/* the colour of a transport line: the label of the base carries it
   behind a pipe ( m1|#FFBE00 ), the style answers the bare records;
   the lines of the towns carry their badge behind a second pipe
   ( widfT3a|#FF5A00|T3a ), the colour stops at the next pipe */
Color transportColorOf(String label, Color fallback) {
  var k = label.indexOf('|');
  if (k < 0) return fallback;
  var c = label.substring(k + 1);
  final cut = c.indexOf('|');
  if (cut >= 0) c = c.substring(0, cut);
  final v = int.tryParse('0xff${c.replaceFirst('#', '')}');
  return v == null ? fallback : Color(v);
}

/* the badge of a transport line when the label carries none: the
   parisian labels stop at their colour ( m1|#FFBE00 ), the family
   letter goes away and the number or the letter of the line answers
   ( m3b -> 3b, ra -> A, tj -> J ), like the pills of the web */
/* the idle trim ( lot 140 ): the shaped labels of the painter leave
   the memory while the user works on another screen, they shape
   again at the next visit, the painter of every map rebuilds its
   own projected geometry when its screen comes back */
void mapsUnloadLabels() => MapPainter._shaped.clear();

String transportBadgeOf(String code) {
  if (code.length > 1) {
    final family = code[0];
    final rest = code.substring(1);
    if (family == 'm') return rest;
    if (family == 'r' || family == 't') return rest.toUpperCase();
  }
  return code.toUpperCase();
}

/* France metropolis: x = lon * cos(46.245), y = lat */
MapSettings franceSettings(bool light) => MapSettings(
      /* lot 293: the strokes of the card come from the single table of
         tools/maps/map-traits.csv ( generated into map_traits.g.dart
         by tools/maps/gen_traits.py ), in stacking order */
      layersFromRules('france', light),
      {
        'big-cities': PointStyle(
            light ? const Color(0xff212529) : const Color(0xfff1f3f5), 2.2,
            minZoom: -1),
        'prefecture-seats': PointStyle(
            light ? const Color(0xff495057) : const Color(0xffadb5bd), 1.6,
            minZoom: 1.2),
        'sub-prefectures': PointStyle(
            light ? const Color(0xff495057) : const Color(0xffadb5bd), 1.1,
            minZoom: 2.5),
        'cities': PointStyle(
            light ? const Color(0xff495057) : const Color(0xffadb5bd), 1.2,
            minZoom: 2.5),
        'stations': PointStyle(
            light ? const Color(0xffc2255c) : const Color(0xffff74b6), 0.9,
            minZoom: 6.0),
        'paris-stations': PointStyle(
            light ? const Color(0xffc2255c) : const Color(0xffff74b6), 0.9,
            minZoom: 26.0),
        'lgv-stations': PointStyle(
            light ? const Color(0xff5f3dc4) : const Color(0xffb197fc), 1.3,
            minZoom: 5.0),
      },
      {
        'big-cities': -1,
        'prefecture-seats': 3,
        'sub-prefectures': 8,
        'cities': 7,
      },
      const Rect.fromLTRB(
          (2.30 - 6.0) * 0.6918, 51.85, (2.30 + 6.0) * 0.6918, 41.35),
    );

/* frames of the overseas territories: west longitude, north latitude,
   width, height */
const double _c46 = 0.6918;
const overseasFrames = <String, Rect>{
  'Guadeloupe': Rect.fromLTRB(
      (61.51 - 0.7) * _c46, 16.18 + 0.7, (61.51 + 0.7) * _c46, 16.18 - 0.7),
  'Martinique': Rect.fromLTRB(
      (61.02 - 0.5) * _c46, 14.64 + 0.5, (61.02 + 0.5) * _c46, 14.64 - 0.5),
  'Guyane': Rect.fromLTRB(
      (53.2 - 2.5) * _c46, 4.0 + 2.5, (53.2 + 2.5) * _c46, 4.0 - 2.5),
  'La Réunion': Rect.fromLTRB(
      (55.5 - 0.8) * _c46, -21.05 + 0.8, (55.5 + 0.8) * _c46, -21.05 - 0.8),
  'Mayotte': Rect.fromLTRB(
      (45.16 - 0.5) * _c46, -12.78 + 0.5, (45.16 + 0.5) * _c46, -12.78 - 0.5),
};

/* European Union: same units as France */
MapSettings unionSettings(bool light) => MapSettings(
      /* lot 293: same table as the France card; the painter keeps its
         LOD switch on the members-* / others-* keys */
      layersFromRules('european-union', light),
      {
        'capitals': PointStyle(
            light ? const Color(0xffc92a2a) : const Color(0xffff8787), 2.0,
            minZoom: -1),
        'cities': PointStyle(
            light ? const Color(0xff212529) : const Color(0xfff1f3f5), 1.2,
            minZoom: 3.0),
        'lgv-stations': PointStyle(
            light ? const Color(0xff5f3dc4) : const Color(0xffb197fc), 1.3,
            minZoom: 5.0),
        /* the stations of the borrowed metro of Paris, the same
           radii and zooms as the France card */
        'stations': PointStyle(
            light ? const Color(0xffc2255c) : const Color(0xffff74b6), 0.9,
            minZoom: 6.0),
        'paris-stations': PointStyle(
            light ? const Color(0xffc2255c) : const Color(0xffff74b6), 0.9,
            minZoom: 26.0),
      },
      {
        'capitals': -1,
        'cities': 6,
      },
      const Rect.fromLTRB(
          (15.0 - 23.0) * 0.6918, 67.0, (15.0 + 23.0) * 0.6918, 35.0),
    );

/* the rulers of the world live outside the rectangle of the globe
   no more ( lot 153 ): the strips overlay the map at the edges of the
   window, in screen pixels, their sizes never follow the zoom */
const double _rulerW = 30, _rulerH = 16;

/* the fit of a map in its box: the scale of the plane and the offsets
   of its origin; the map fills the box, the strips of the rulers draw
   over it from their own painter; the painter and the pointer share
   this fit, the one without the other used to place the equator under
   the finger */
class MapFit {
  final double scale, dx, dy;
  const MapFit(this.scale, this.dx, this.dy);
}

MapFit mapFit(Rect b, Size size) {
  final scale = math.min(
      size.width / b.width, size.height / -b.height);
  final dx =
      (size.width - b.width * scale) / 2 - b.left * scale;
  final dy =
      (size.height + b.height * scale) / 2 + b.top * scale;
  return MapFit(scale, dx, dy);
}

/* the screen position of a point of the plane under the matrix of the
   zoom: the strips of the rulers ( lot 153 ) read the very same fit
   as the painter of the map */
Offset rulerScreen(Offset plane, MapFit fit, Matrix4 m) =>
    MatrixUtils.transformPoint(
        m,
        Offset(
            fit.dx + plane.dx * fit.scale,
            fit.dy - plane.dy * fit.scale));

/* the plane y of a parallel: Equal Earth keeps its horizontal lines,
   the flat map of the web keeps the plain degrees */
double rulerLatPlaneY(double lat, bool equalEarth) =>
    equalEarth ? ee(lat, 0).dy : lat / 90;

/* the screen x where the meridian crosses the horizontal screen line
   yTick ( lot 153 ): the flat map keeps its meridians vertical, Equal
   Earth bends them and the latitude of the crossing comes from a
   bisection, the tick of the strip sits on the true meridian instead
   of the equator; NaN answers when the whole meridian floats above or
   under the line, the strip then shows nothing */
double rulerLonTickX(double r, double yTick, MapFit fit, Matrix4 m,
    {required bool equalEarth, required double aspect}) {
  if (!equalEarth) {
    return rulerScreen(Offset(r / 180 * aspect, 0), fit, m).dx;
  }
  Offset at(double lat) {
    final p = ee(lat, r);
    return rulerScreen(Offset(p.dx * eeAspect, p.dy), fit, m);
  }

  final top = at(90), bottom = at(-90);
  if (top.dy > yTick && bottom.dy > yTick) return double.nan;
  if (top.dy < yTick && bottom.dy < yTick) return double.nan;
  var lo = -90.0, hi = 90.0;
  /* the screen y falls when the latitude rises: the half above the
     line keeps its upper bound, the half under keeps the lower one */
  for (var i = 0; i < 48; i++) {
    final mid = (lo + hi) / 2;
    if (at(mid).dy < yTick) {
      hi = mid;
    } else {
      lo = mid;
    }
  }
  return at((lo + hi) / 2).dx;
}

/* the strips of the rulers of the world, pinned to the edges of the
   window in screen pixels ( lot 153 ): they used to live inside the
   rectangle of the globe and the first zoom threw them out of the
   frame; they overlay the map, they never catch the pointer and the
   numbers keep their size whatever the zoom */
class MapRulerPainter extends CustomPainter {
  final Rect bounds;
  final TransformationController transformation;
  final Color textColor;
  final bool light;
  final bool equalEarth;
  final double center;

  MapRulerPainter(this.bounds, this.transformation, this.textColor,
      {required this.light,
      required this.equalEarth,
      required this.center})
      : super(repaint: transformation);

  @override
  bool shouldRepaint(MapRulerPainter old) =>
      old.light != light ||
      old.equalEarth != equalEarth ||
      old.center != center ||
      old.bounds != bounds ||
      old.textColor != textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fit = mapFit(bounds, size);
    final m = transformation.value;
    final aspect = bounds.width / 2;
    /* the strips share the rounded corners of the frame of the map */
    canvas.clipRRect(RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(12)));
    final bg = Paint()
      ..color =
          light ? const Color(0x14000000) : const Color(0x1fffffff);
    final stroke = Paint()
      ..color =
          light ? const Color(0x66000000) : const Color(0x77ffffff)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    /* the longitude strip spans the whole width of the window at its
       top, the latitude strip sits under it at its left, the corner
       belongs to the longitudes */
    canvas.drawRect(Offset.zero & Size(size.width, _rulerH), bg);
    canvas.drawRect(
        Rect.fromLTWH(0, _rulerH, _rulerW, size.height - _rulerH), bg);
    canvas.drawLine(
        const Offset(0, _rulerH), Offset(size.width, _rulerH), stroke);
    canvas.drawLine(const Offset(_rulerW, _rulerH),
        Offset(_rulerW, size.height), stroke);
    /* the numbers of the strips live in small texts, the colour of
       the labels of the painter, in plain screen pixels */
    void num(String s, Offset at, bool center) {
      final tp = TextPainter(
          text: TextSpan(
              text: s,
              style: TextStyle(fontSize: 8.5, color: textColor)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(
          canvas, center ? at.translate(-tp.width / 2, 0) : at);
    }

    /* the longitude: a tick every 15 degrees, a number every 30, at
       the screen x where the true meridian crosses the strip ( lot
       153 ): the tick of the Equal Earth map used to sit at the
       equator and read one longitude for another at high latitudes */
    const tickY = _rulerH * 0.65;
    for (var r = -180.0; r < 180.0; r += 15) {
      final x = rulerLonTickX(r, tickY, fit, m,
          equalEarth: equalEarth, aspect: aspect);
      if (x.isNaN) continue;
      canvas.drawLine(Offset(x, tickY), Offset(x, _rulerH), stroke);
      if (r % 30 != 0) continue;
      final real = ((r + center + 540) % 360) - 180;
      num(
          real == 0
              ? '0'
              : '${real.abs().round()}°${real > 0 ? 'E' : 'O'}',
          Offset(x, 1.5),
          true);
    }
    /* the latitude: a tick every 10 degrees, a number every 30, at
       the screen y of the parallel, horizontal on both projections */
    for (var lat = -80.0; lat <= 80.0; lat += 10) {
      final y = rulerScreen(
              Offset(fit.dx, rulerLatPlaneY(lat, equalEarth)), fit, m)
          .dy;
      canvas.drawLine(
          Offset(_rulerW * 0.55, y), Offset(_rulerW, y), stroke);
      if (lat % 30 != 0) continue;
      num(
          lat == 0
              ? '0'
              : '${lat.abs().round()}°${lat > 0 ? 'N' : 'S'}',
          Offset(2, y - 10.5),
          false);
    }
  }
}

/* the round distance of the scale bar: the largest step that keeps
   the bar within maxWidth screen pixels, the smallest step when the
   zoom leaves nothing bigger; the world at rest takes two thousand
   kilometres, a deep zoom on a town takes a hundred metres */
const scaleSteps = <double>[
  0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000,
];

double scaleDistance(double kmPerPx, [double maxWidth = 90]) {
  var dist = scaleSteps.first;
  for (final t in scaleSteps) {
    if (t <= maxWidth * kmPerPx) dist = t;
  }
  return dist;
}

/* the kilometres one screen pixel weighs: one plane unit reads a
   degree of latitude on the two cards of the countries, the whole
   equator spread over the width of the world; the gates of the
   layers and the labels of the cities read the bar through it */
double kmPerPixel(String map, Rect bounds, double scale, double zoom) {
  final kmPerUnit = map == 'world' ? 111.32 * 360 / bounds.width : 111.32;
  return kmPerUnit / (scale * zoom);
}

/* the label of the bar: metres under the kilometre, whole kilometres
   above, never a decimal */
String scaleLabel(double dist) => dist < 1
    ? '${(dist * 1000).round()} m'
    : '${dist.round()} km';

/* one clipped piece of stroke with its bounds: at a high zoom only
   the pieces the screen touches come back into the drawn path */
class _StrokePiece {
  final Rect bounds;
  final Path path;
  const _StrokePiece(this.bounds, this.path);}

/* one transport line of the lane split ( lot 296 ): its plane points
   and the runs that partition them, every stretch of the line that
   another line shares walks its own lane, the rest keeps the centre */
class _TransportLane {
  final List<Offset> points;
  final List<LaneRun> runs;
  const _TransportLane(this.points, this.runs);
}

/* the projected geometry of a map, built once then reused at every
   frame: the fills, the strokes and the member tints as ready Paths */
class _MapGeometry {
  final Map<String, Path> fills = <String, Path>{};
  final Map<String, Path> strokes = <String, Path>{};
  final Map<String, List<Path>> tints = <String, List<Path>>{};
  /* the transport lines that share a stretch of their geometry with
     another line: their plane points and the runs that partition them,
     the painter shifts the shared runs perpendicularly at draw time
     ( the lane step follows the zoom, the geometry cache does not ) */
  final Map<String, List<_TransportLane>> transportLanes =
      <String, List<_TransportLane>>{};
  /* the strokes cut in pieces with their bounds, for the culling of
     the off-screen rings at a high zoom */
  final Map<String, List<_StrokePiece>> strokePieces =
      <String, List<_StrokePiece>>{};
  final Map<String, Rect> strokeBounds = <String, Rect>{};
}

/* one single geometry stays cached: the Paths of a layer at the 1:10M
   precision own tens of megabytes, the previous map releases its own
   when the key changes */
_MapGeometry? _geometryCache;
String? _geometryCacheKey;

/* the built geometry of one tile of the world borders: the fill of its
   'p' fragments and the stroke of its 'o' polylines, projected in the
   plane of the current view; the tile store keeps them warm, the key
   travels the center, the projection and the fit of the painter */
class _TileGeom {
  final Path fill;
  final Path stroke;
  /* the vertices the tile stores in the warm cache: the budget of the
     lot 165 weighs the built tiles, the evictions follow the density */
  final int points;
  const _TileGeom(this.fill, this.stroke, this.points);
}

/* the lon/lat bounds of every feature of a layer, computed once per
   layer object: the fallback of a cold tile selects the few rings that
   meet the window instead of walking the whole planet */
final Expando<List<Rect>> _featureBounds = Expando<List<Rect>>();

List<Rect> featureBounds(db.GeoLayer layer) {
  final cached = _featureBounds[layer];
  if (cached != null) return cached;
  final out = <Rect>[];
  for (final f in layer.features) {
    var w = 1e9, e = -1e9, s = 1e9, n = -1e9;
    for (var i = 0; i + 1 < f.points.length; i += 2) {
      final x = f.points[i].toDouble(), y = f.points[i + 1].toDouble();
      if (x < w) w = x;
      if (x > e) e = x;
      if (y < s) s = y;
      if (y > n) n = y;
    }
    out.add(Rect.fromLTRB(w, s, e, n));
  }
  return _featureBounds[layer] = out;
}

/* ---------------- the painter ---------------- */

class MapPainter extends CustomPainter {
  final String map;
  final Map<String, db.GeoLayer> layers;
  final Map<String, List<db.NamedPoint>> points;
  final MapSettings settings;
  final TransformationController transformation;
  final Color textColor;
  final DateTime worldTime; // time of the night zone
  final bool light;
  final WorldStyle? worldStyle; // style of the dialog, ocean by default
  final bool worldNight; // night zone lit or unlit
  final bool worldSun; // the subsolar spot
  final bool worldMoon; // the sublunar spot ( lot 160 )
  final bool worldGrid; // equator, tropics and polar circles
  final bool worldTz; // the time zone borders
  final bool worldEqualEarth; // Equal Earth or flat equirectangular
  final Map<String, String>
      worldConflicts; // the choices of the disputed borders menu
  final bool worldBorders; // solid border stroke lit or unlit
  final Set<String>? transportCodes; // the drawn line codes, the icon
  // of a station counts only the pills its bubble can show ( lot 296 )
  final bool euMembers; // the member states group lit or unlit ( lot 295 )
  final bool euOthers; // the other states group lit or unlit ( lot 295 )
  final double center; // center meridian, like the dialog of the web

  MapPainter(this.map, this.layers, this.points, this.settings,
      this.transformation, this.textColor, this.worldTime, this.light,
      {this.worldStyle,
      this.worldNight = true,
      this.worldSun = false,
      this.worldMoon = false,
      this.worldGrid = false,
      this.worldTz = false,
      this.worldEqualEarth = true,
      this.worldConflicts = const <String, String>{},
      this.worldBorders = true,
      this.euMembers = true,
      this.euOthers = true,
      this.transportCodes,
      this.center = 0})
      : super(repaint: transformation);

  /* half width of the world plane: Equal Earth keeps its oval, the
     flat equirectangular mode of the web spans twice as wide */
  late final double _aspect = settings.bounds.width / 2;

  @override
  bool shouldRepaint(MapPainter old) =>
      old.map != map ||
      old.worldTime != worldTime ||
      old.light != light ||
      old.worldStyle != worldStyle ||
      old.worldNight != worldNight ||
      old.worldSun != worldSun ||
      old.worldMoon != worldMoon ||
      old.worldGrid != worldGrid ||
      old.worldTz != worldTz ||
      old.worldEqualEarth != worldEqualEarth ||
      old.worldBorders != worldBorders ||
      old.euMembers != euMembers ||
      old.euOthers != euOthers ||
      !_codesEqual(old.transportCodes, transportCodes) ||
      old.center != center ||
      old.layers.length != layers.length ||
      old.points.length != points.length ||
      !_mapEquals(old.worldConflicts, worldConflicts);

  static bool _codesEqual(Set<String>? a, Set<String>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return false;
    if (a.length != b.length) return false;
    return a.containsAll(b);
  }

  static bool _mapEquals(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (b[e.key] != e.value) return false;
    }
    return true;
  }

  /* the projected geometry, cached across the painter instances and
     across the frames: panning and zooming used to clip and reproject
     every vertex of every layer at each frame, which froze the
     navigation; only the inputs the geometry truly depends on rebuild
     it, the zoom and the time stay out */
  /* the key of the geometry: everything the projected Paths depend on.
     The tile store shares it, a tile built for one view answers any
     painter with the same key. */
  String _geometryKey(Size size) {
    final b = settings.bounds;
    final keys = layers.keys.toList()..sort();
    final conflicts = worldConflicts.entries.toList()
      ..sort((a, c) => a.key.compareTo(c.key));
    return [
      map,
      center.toStringAsFixed(6),
      worldEqualEarth.toString(),
      size.width.toStringAsFixed(2),
      size.height.toStringAsFixed(2),
      b.left.toStringAsFixed(4),
      b.top.toStringAsFixed(4),
      b.right.toStringAsFixed(4),
      b.bottom.toStringAsFixed(4),
      keys.join(','),
      for (final c in conflicts) '${c.key}=${c.value}',
    ].join('|');
  }

  _MapGeometry _geometry(Size size, Offset Function(double, double) toPlane) {
    final key = _geometryKey(size);
    final cached = _geometryCache;
    if (cached != null && _geometryCacheKey == key) return cached;

    final geo = _MapGeometry();
    final disputed = map == 'world' ? disputedState(worldConflicts) : null;
    for (final e in settings.layers.entries) {
      final layer = layers[e.key];
      if (layer == null) continue;
      final st = e.value;
      /* the tiled world borders never build here: the tile store draws
         them per visible tile, the huge merged path of the whole
         planet stays out of memory ( lot 133 ). Without tiles.db the
         layer builds as before and the loops below draw it. */
      if (map == 'world' && tileStore.active && e.key == 'borders') {
        continue;
      }
      /* the fill of the layer, closed subpaths of the clipped
         rings; the three scales of the Union build their tinted
         paths side by side, the painter picks its scale
         ( lot 176 ) */
      if (map == 'european-union' && e.key.startsWith('members-')) {
        /* one pastel tint per member state, like the web */
        geo.tints[e.key] = [
          for (final f in layer.features)
            () {
              final p = Path();
              _addFeatureToPath(p, f, toPlane, close: true);
              return p;
            }()
        ];
      } else if (st.fill != null) {
        final p = Path();
        if (map == 'world') {
          /* recentering: the ring cut at the seam meridian then comes
             back through the other edge, no more inverted colour
             bands; this is the wmRingClip of the web, ported in
             world_map.dart */
          for (final f in layer.features) {
            for (final piece in ringClip(f.points, center)) {
              for (var i = 0; i + 1 < piece.length; i += 2) {
                final q = _worldScreen(piece[i], piece[i + 1], toPlane);
                if (i == 0) {
                  p.moveTo(q.dx, q.dy);
                } else {
                  p.lineTo(q.dx, q.dy);
                }
              }
              p.close();
            }
          }
        } else {
          for (final f in layer.features) {
            _addFeatureToPath(p, f, toPlane, close: true);
          }
        }
        geo.fills[e.key] = p;
      }
      /* the stroke of the layer: every clipped piece with its bounds,
         plus the merged path of the whole layer; the width follows the
         zoom at the draw only */
      if (st.color.alpha == 0 && st.width == 0) continue;
      /* the transport lines of the France card and the borrowed
         metro of the Union card: one path per feature, the colour of
         each line travels in the label of the base ( m1|#FFBE00 ),
         the merged stroke of the layer stays out */
      if ((map == 'france' || map == 'european-union') &&
          (e.key == 'paris' || e.key == 'city-transports')) {
        /* lot 293, rewritten per segment in lot 296: the stretches
           exactly shared by several lines split into parallel lanes,
           like the pre-offset tracks of the web site; the lane runs
           of each feature come from transport_lanes.dart, the shift
           itself is applied at draw time because the lane step
           follows the zoom */
        final feats = layer.features;
        final lines = <List<List<double>>>[
          for (final f in feats)
            [
              for (var i = 0; i + 1 < f.points.length; i += 2)
                [f.points[i].toDouble(), f.points[i + 1].toDouble()]
            ]
        ];
        final laneRuns = laneRunsOf(lines, [for (final f in feats) f.label]);
        final paths = <Path>[];
        final lanes = <_TransportLane>[];
        for (var i = 0; i < feats.length; i++) {
          final f = feats[i];
          final p = Path();
          _addFeatureToPath(p, f, toPlane, close: st.closes);
          paths.add(p);
          lanes.add(_TransportLane(
              [
                for (var j = 0; j + 1 < f.points.length; j += 2)
                  toPlane(f.points[j].toDouble(), f.points[j + 1].toDouble())
              ],
              laneRuns[i]));
        }
        geo.tints[e.key] = paths;
        geo.transportLanes[e.key] = lanes;
        continue;
      }
      final merged = Path();
      final pieces = <_StrokePiece>[];
      if (map == 'world') {
        for (final f in layer.features) {
          if (!st.closes) {
            /* lot 156: a river or a high-speed line is an OPEN
               polyline: the ring loop below wrapped every piece
               around ( ( 2 i + 2 ) % length ) and its closing chord
               drew a straight line from the mouth of every river
               back to its source, across lands and seas. The walker
               of the tile outlines already draws an open line of
               the world the right way: recentered longitudes, a
               segment straddling a seam meridian splits at the two
               edges */
            final p = Path();
            _strokeTileOutline(p, f.points, toPlane, const []);
            if (p.getBounds().isEmpty) continue;
            pieces.add(_StrokePiece(p.getBounds(), p));
            merged.addPath(p, Offset.zero);
            continue;
          }
          for (final piece in ringClip(f.points, center)) {
            /* the closing edges along a seam meridian are not stroked
               ( wmStrokeClipped ), the segments inside a skip box of
               the disputed menu are not stroked either */
            final edgeW = center - 180.0, edgeE = center + 180.0;
            var pen = false;
            final p = Path();
            final n = piece.length ~/ 2;
            for (var i = 0; i < n; i++) {
              final x1 = piece[2 * i], y1 = piece[2 * i + 1];
              final jn = (2 * i + 2) % piece.length;
              final x2 = piece[jn], y2 = piece[jn + 1];
              if ((x1 - x2).abs() < 1e-9 &&
                  ((x1 - edgeW).abs() < 1e-9 ||
                      (x1 - edgeE).abs() < 1e-9)) {
                pen = false;
                continue;
              }
              if (disputed != null &&
                  e.key == 'borders' &&
                  disputedSkip(disputed.skipBoxes, x1, y1, x2, y2)) {
                pen = false;
                continue;
              }
              final q1 = _worldScreen(x1, y1, toPlane);
              final q2 = _worldScreen(x2, y2, toPlane);
              if (pen) {
                p.lineTo(q2.dx, q2.dy);
              } else {
                p.moveTo(q1.dx, q1.dy);
                p.lineTo(q2.dx, q2.dy);
                pen = true;
              }
            }
            if (p.getBounds().isEmpty) continue;
            pieces.add(_StrokePiece(p.getBounds(), p));
            merged.addPath(p, Offset.zero);
          }
        }
      } else {
        for (final f in layer.features) {
          final p = Path();
          _addFeatureToPath(p, f, toPlane, close: st.closes);
          if (p.getBounds().isEmpty) continue;
          pieces.add(_StrokePiece(p.getBounds(), p));
          merged.addPath(p, Offset.zero);
        }
      }
      geo.strokes[e.key] = merged;
      geo.strokeBounds[e.key] = merged.getBounds();
      geo.strokePieces[e.key] = pieces;
    }
    _geometryCache = geo;
    _geometryCacheKey = key;
    return geo;
  }

  /* the stroke of a layer, reduced to the pieces the screen touches:
     at a high zoom the off-screen rings no longer reach the raster,
     when everything shows the merged path draws as it is, without a
     copy */
  Path? _visibleStroke(String key, Rect visible) {
    final geo = _geometryCache!;
    final full = geo.strokes[key];
    final bounds = geo.strokeBounds[key];
    final pieces = geo.strokePieces[key];
    if (full == null || bounds == null || pieces == null) return null;
    final screen = visible.inflate(8);
    if (screen.left <= bounds.left &&
        screen.top <= bounds.top &&
        screen.right >= bounds.right &&
        screen.bottom >= bounds.bottom) {
      return full;
    }
    final p = Path();
    for (final piece in pieces) {
      if (piece.bounds.overlaps(screen)) p.addPath(piece.path, Offset.zero);
    }
    return p;
  }

  /* the recentered longitude: the center picks the middle meridian,
     the centered longitude equals the real longitude minus this
     meridian */
  double _recentered(double lon) => ((lon - center + 540) % 360) - 180;

  /* the visible part of the plane of the map: the screen rectangle of
     the zoom read back through the fit, the y rises north */
  Rect _visiblePlane(Rect visible, MapFit fit) {
    return Rect.fromLTRB(
        (visible.left - fit.dx) / fit.scale,
        (fit.dy - visible.bottom) / fit.scale,
        (visible.right - fit.dx) / fit.scale,
        (fit.dy - visible.top) / fit.scale);
  }

  /* the stroke of one clipped piece of a ring: the closing edges along
     a seam meridian are not stroked ( wmStrokeClipped ), the segments
     inside a skip box of the disputed menu are not stroked either;
     shared by the fallback of the cold tiles */
  void _strokePiece(Path out, List<double> piece,
      Offset Function(double, double) toPlane) {
    final disputed = map == 'world' ? disputedState(worldConflicts) : null;
    final edgeW = center - 180.0, edgeE = center + 180.0;
    var pen = false;
    final n = piece.length ~/ 2;
    for (var i = 0; i < n; i++) {
      final x1 = piece[2 * i], y1 = piece[2 * i + 1];
      final jn = (2 * i + 2) % piece.length;
      final x2 = piece[jn], y2 = piece[jn + 1];
      if ((x1 - x2).abs() < 1e-9 &&
          ((x1 - edgeW).abs() < 1e-9 || (x1 - edgeE).abs() < 1e-9)) {
        pen = false;
        continue;
      }
      if (disputed != null &&
          disputedSkip(disputed.skipBoxes, x1, y1, x2, y2)) {
        pen = false;
        continue;
      }
      final q1 = _worldScreen(x1, y1, toPlane);
      final q2 = _worldScreen(x2, y2, toPlane);
      if (pen) {
        out.lineTo(q2.dx, q2.dy);
      } else {
        out.moveTo(q1.dx, q1.dy);
        out.lineTo(q2.dx, q2.dy);
        pen = true;
      }
    }
  }

  /* the stroke of one open polyline of a tile: no closing, the real
     boundary only; a segment crossing the seam meridian splits at the
     edge and its two halves draw on the two edges of the map */
  void _strokeTileOutline(Path out, Float32List pts,
      Offset Function(double, double) toPlane,
      List<List<double>> skipBoxes) {
    final edgeW = center - 180.0, edgeE = center + 180.0;
    var pen = false;
    final n = pts.length ~/ 2;
    Offset proj(double r, double lat) {
      final p = _worldPlane(r, lat);
      return toPlane(p.dx, p.dy);
    }

    for (var i = 0; i + 1 < n; i++) {
      final x1 = pts[2 * i].toDouble(), y1 = pts[2 * i + 1].toDouble();
      final x2 = pts[2 * i + 2].toDouble(), y2 = pts[2 * i + 3].toDouble();
      if ((x1 - x2).abs() < 1e-9 &&
          ((x1 - edgeW).abs() < 1e-9 || (x1 - edgeE).abs() < 1e-9)) {
        pen = false;
        continue;
      }
      if (disputedSkip(skipBoxes, x1, y1, x2, y2)) {
        pen = false;
        continue;
      }
      final r1 = _recentered(x1), r2 = _recentered(x2);
      if ((r1 - r2).abs() > 180) {
        /* the two halves of a segment straddling the seam */
        final r2u = r2 + (r1 > r2 ? 360 : -360);
        final edge = r1 > r2 ? edgeE : edgeW;
        final t = (edge - r1) / (r2u - r1);
        final ye = y1 + (y2 - y1) * t;
        final q1 = proj(r1, y1);
        final qe = proj(edge, ye);
        if (pen) {
          out.lineTo(qe.dx, qe.dy);
        } else {
          out.moveTo(q1.dx, q1.dy);
          out.lineTo(qe.dx, qe.dy);
        }
        final other = edge == edgeE ? edgeW : edgeE;
        final qo = proj(other, ye);
        final q2 = proj(r2, y2);
        out.moveTo(qo.dx, qo.dy);
        out.lineTo(q2.dx, q2.dy);
        pen = true;
        continue;
      }
      final q1 = proj(r1, y1);
      final q2 = proj(r2, y2);
      if (pen) {
        out.lineTo(q2.dx, q2.dy);
      } else {
        out.moveTo(q1.dx, q1.dy);
        out.lineTo(q2.dx, q2.dy);
        pen = true;
      }
    }
  }

  /* builds one tile in the background: the painter asks during its
     paint, the store runs the query and the projection later, the
     screen wakes and the next paint finds the tile warm */
  void _requestTile(String gkey, int z, int x, int y,
      Offset Function(double, double) toPlane) {
    final here = center;
    final skip = disputedState(worldConflicts).skipBoxes;
    tileStore.request(gkey, z, x, y, () {
      final rows = tileStore.rows(z, x, y);
      final fill = Path();
      final stroke = Path();
      var points = 0;
      for (final r in rows) {
        points += r.pts.length ~/ 2;
        if (r.kind == 'p') {
          for (final piece in ringClip(r.pts, here)) {
            for (var i = 0; i + 1 < piece.length; i += 2) {
              final q = _worldScreen(piece[i], piece[i + 1], toPlane);
              if (i == 0) {
                fill.moveTo(q.dx, q.dy);
              } else {
                fill.lineTo(q.dx, q.dy);
              }
            }
            fill.close();
          }
        } else {
          _strokeTileOutline(stroke, r.pts, toPlane, skip);
        }
      }
      return _TileGeom(fill, stroke, points);
    }, (value) => (value as _TileGeom).points);
  }

  /* the world borders drawn per tile: the warm tiles add their built
     geometry, the cold ones ask the store and the raw rings of the
     layer answer for this frame, the canvas clips the overflow */
  void _drawTiledBorders(Canvas canvas, Size size, MapFit fit, Rect visible,
      Offset Function(double, double) toPlane, double zoom) {
    final layer = layers['borders']!;
    final st = settings.layers['borders']!;
    final aspect = settings.bounds.width / 2;
    final level = tileLevelFor(zoom, fit.scale, aspect);
    /* the transformed rectangle grows with the zoom ( the whole canvas
       seen through the transformation ): without the intersection a
       deep zoom would ask the store for every tile of the level,
       the window of the plane never leaves the bounds of the map */
    final plane = _visiblePlane(visible, fit)
        .intersect(Rect.fromLTRB(-aspect, -1, aspect, 1));
    final tiles = tilesInPlane(level, plane, center, aspect, worldEqualEarth);
    final gkey = _geometryKey(size);
    final fills = Path();
    final strokes = Path();
    var w = 1e9, e = -1e9, s = 1e9, n = -1e9;
    var cold = false;
    for (final t in tiles) {
      final built = tileStore.cached(gkey, level, t[0], t[1]);
      if (built is _TileGeom) {
        if (st.fill != null) fills.addPath(built.fill, Offset.zero);
        strokes.addPath(built.stroke, Offset.zero);
        continue;
      }
      cold = true;
      _requestTile(gkey, level, t[0], t[1], toPlane);
      for (final r
          in tilePlaneRects(level, t[0], t[1], center, aspect, worldEqualEarth)) {
        if (r.left < w) w = r.left;
        if (r.right > e) e = r.right;
        if (r.top < s) s = r.top;
        if (r.bottom > n) n = r.bottom;
      }
    }
    if (cold) {
      /* the fallback selects the few rings that meet the cold area by
         their lon/lat bounds, the whole planet never walks */
      final area = Rect.fromLTRB(w, s, e, n);
      final bnds = planeLonLatBounds(area, aspect, worldEqualEarth);
      final fb = featureBounds(layer);
      for (var i = 0; i < layer.features.length; i++) {
        final b = fb[i];
        if (b.left > bnds[1] + 2 ||
            b.right < bnds[0] - 2 ||
            b.top > bnds[3] + 2 ||
            b.bottom < bnds[2] - 2) {
          continue;
        }
        for (final piece in ringClip(layer.features[i].points, center)) {
          if (st.fill != null) {
            for (var k = 0; k + 1 < piece.length; k += 2) {
              final q = _worldScreen(piece[k], piece[k + 1], toPlane);
              if (k == 0) {
                fills.moveTo(q.dx, q.dy);
              } else {
                fills.lineTo(q.dx, q.dy);
              }
            }
            fills.close();
          }
          _strokePiece(strokes, piece, toPlane);
        }
      }
    }
    if (st.fill != null) {
      canvas.drawPath(fills, Paint()..color = st.fill!);
    }
    if (worldBorders && st.color.alpha != 0) {
      canvas.drawPath(
          strokes,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = st.color
            ..strokeWidth = st.width / zoom
            ..isAntiAlias = true);
    }
  }


  /* the plane of the world from an ALREADY recentered longitude. The
     pieces of ringClip, the graticule and the time zones arrive in the
     window of the center ( center - 180 .. center + 180 ): subtracting
     the center gives the recentered longitude directly. Wrapping that
     longitude again folded the two edge meridians onto the same one:
     every piece touching an edge bent across the map, whole bands
     inverted their colours and the equator collapsed to a point */
  Offset _worldPlane(double r, double lat) {
    if (worldEqualEarth) {
      final p = ee(lat, r);
      return Offset(p.dx * eeAspect, p.dy);
    }
    return Offset(r / 180 * _aspect, lat / 90);
  }

  /* screen position of a point given in the window of the center */
  Offset _worldScreen(
      double lon, double lat, Offset Function(double, double) toPlane) {
    final p = _worldPlane(lon - center, lat);
    return toPlane(p.dx, p.dy);
  }

  /* screen position of a point of the database: raw longitude, wrapped
     once into the window of the center, then projected */
  Offset _toScreen(
      double x, double y, Offset Function(double, double) toPlane) {
    if (map != 'world') return toPlane(x, y);
    final p = _worldPlane(_recentered(x), y);
    return toPlane(p.dx, p.dy);
  }

  /* the shape of the world map in screen coordinates: the Equal Earth
     oval sampled two degrees at a time along its edge ( the pole
     lines, then the two curved flank meridians ), the whole rounded
     rectangle in the flat mode, where nothing shows behind the map */
  Path _worldShape(Offset Function(double, double) toPlane) {
    final path = Path();
    if (!worldEqualEarth) {
      path.addRRect(RRect.fromRectAndRadius(
          Rect.fromPoints(toPlane(-_aspect, 1), toPlane(_aspect, -1)),
          const Radius.circular(12)));
      return path;
    }
    var first = true;
    void add(Offset p) {
      if (first) {
        path.moveTo(p.dx, p.dy);
        first = false;
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }

    for (var c = center - 180.0; c <= center + 180.0 + 1e-9; c += 2.0) {
      add(_worldScreen(c, 90, toPlane));
    }
    for (var la = 88.0; la >= -90.0; la -= 2.0) {
      add(_worldScreen(center + 180.0, la, toPlane));
    }
    for (var c = center + 180.0; c >= center - 180.0 - 1e-9; c -= 2.0) {
      add(_worldScreen(c, -90, toPlane));
    }
    for (var la = -88.0; la <= 90.0; la += 2.0) {
      add(_worldScreen(center - 180.0, la, toPlane));
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final b = settings.bounds;
    final m = transformation.value;
    final zoom = m.getMaxScaleOnAxis();
    final inverseScale = 1.0 / zoom;
    /* the map fills its box, the strips of the rulers overlay it from
       their own painter in screen pixels ( lot 153 ) */
    final fit = mapFit(b, size);
    final scale = fit.scale;
    final dx = fit.dx;
    final dy = fit.dy;
    /* the plane y rises, the screen y falls */
    Offset toPlane(double x, double y) =>
        Offset(dx + x * scale, dy - y * scale);
    /* the part of the canvas the zoom shows, in the coordinates of the
       map: the off-screen strokes stay out of the drawn path at a
       high zoom, the chip machines raster only what the eye sees */
    final visible = MatrixUtils.transformRect(m, Offset.zero & size);
    /* the kilometres of one pixel of the screen, the reading of the
       bar: the gates of the transports and of the labels answer it */
    final kmPerPx = kmPerPixel(map, b, scale, zoom);
    final barKm = scaleDistance(kmPerPx);
    /* the scale of the countries of the Union ( lot 176 ): the
       coarse outlines at rest, the middle ones under eight
       hundred kilometres of bar, the fine ones under three
       hundred; the painter draws the active pair alone, the
       other variants sleep in the cache */
    final unionScale = map == 'european-union'
        ? (barKm > 800 ? '110m' : (barKm > 300 ? '50m' : '10m'))
        : '';

    final style = worldStyle ?? worldStyles['ocean']!;
    /* the rectangle behind the globe stays grey: in Equal Earth the
       four corners of the rectangle lie outside the oval, the ocean
       gradient only paints inside the shape of the map ( the outside
       of the web, here a plain grey that tells the globe from the
       page ); the outline is drawn at the end of paint, above
       everything */
    if (map == 'world') {
      final rect =
          Rect.fromPoints(toPlane(-_aspect, 1), toPlane(_aspect, -1));
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(12)),
          Paint()
            ..color = light
                ? const Color(0xffe4e7ec)
                : const Color(0xff16181d));
      canvas.save();
      canvas.clipPath(_worldShape(toPlane));
      worldBackground(canvas, rect, style);
      canvas.restore();
    }

    /* the geometry comes from the cache, the paint alone stays here */
    final geo = _geometry(size, toPlane);
    /* the tiled pass of the world borders: the visible tiles draw their
       own geometry, the cold ones fall back on the raw rings of the
       layer while the store builds them in the background */
    if (map == 'world' && tileStore.active && layers.containsKey('borders')) {
      _drawTiledBorders(canvas, size, fit, visible, toPlane, zoom);
    }
    /* filled outlines first */
    for (final e in settings.layers.entries) {
      final layer = layers[e.key];
      if (layer == null) continue;
      final st = e.value;
      if (map == 'european-union' &&
          (e.key.startsWith('members-') || e.key.startsWith('others-')) &&
          !e.key.endsWith('-$unionScale')) {
        continue;
      }
      /* lot 295: the country borders stay on the card when their
         button sleeps: the stroke alone answers the switch at 2.2
         screen pixels, the tint and the fill of the states never
         draw without their group */
      if (map == 'european-union' &&
          ((e.key.startsWith('members-') && !euMembers) ||
              (e.key.startsWith('others-') && !euOthers))) {
        continue;
      }
      if (map == 'european-union' && e.key.startsWith('members-')) {
        /* one pastel tint per member state, like the web */
        final tinted = geo.tints[e.key] ?? const <Path>[];
        for (var i = 0; i < layer.features.length && i < tinted.length; i++) {
          /* lot 293: one pastel tint per member state, forced very
             light so the names read on it in both themes */
          canvas.drawPath(tinted[i],
              Paint()
                ..color = veryLight(
                    euPalette[layer.features[i].label] ?? defaultEuTint));
        }
        continue;
      }
      if (st.fill == null) continue;
      /* the tiled pass above already drew the world borders */
      if (map == 'world' && e.key == 'borders' && tileStore.active) {
        continue;
      }
      /* the station buildings of the world card draw in their own
         pass below ( lot 168, the squares of lot 170 ): a ring
         covers less than a pixel at the scale of the planet, the
         whole net drew its rings as a fine violet dust over the
         continents, the generic passes never touch them */
      if (map == 'world' && e.key == 'lgv-stations') {
        continue;
      }
      final p = geo.fills[e.key];
      if (p == null) continue;
      canvas.drawPath(p, Paint()..color = st.fill!);
    }
    /* strokes on top: the width and the dashes are counter-scaled by
       the zoom, they keep a constant on-screen size */
    /* the contested borders chosen in the menu: the solid stroke skips
       the boxes of the taken views, the erased borders come back as
       dotted overlays ( WM_DISPUTED of the web ) */
    final disputed = map == 'world' ? disputedState(worldConflicts) : null;
    for (final e in settings.layers.entries) {
      final layer = layers[e.key];
      if (layer == null) continue;
      final st = e.value;
      if (map == 'european-union' &&
          (e.key.startsWith('members-') || e.key.startsWith('others-')) &&
          !e.key.endsWith('-$unionScale')) {
        continue;
      }
      if (st.color.alpha == 0 && st.width == 0) continue;
      /* lot 295: the outline of the states stays on the card when
         their button sleeps: a plain stroke of 2.2 screen pixels,
         the colour of the rule, no dashes; the tinted drawing of
         the group lit answers the button as before */
      if (map == 'european-union' &&
          ((e.key.startsWith('members-') && !euMembers) ||
              (e.key.startsWith('others-') && !euOthers))) {
        final p0 = _visibleStroke(e.key, visible);
        if (p0 != null) {
          canvas.drawPath(
              p0,
              Paint()
                ..style = PaintingStyle.stroke
                ..color = st.color
                ..strokeWidth = 2.2 / zoom
                ..isAntiAlias = true);
        }
        continue;
      }
      /* lot 293: one gate per stroke, read from the table: the layer
         draws only when the bar reads gateKm or less ( the communes,
         the borrowed French networks and the public transports each
         carry their own gate in the CSV ) */
      final gate = traitRuleOf(map, e.key)?.gateKm;
      if (gate != null && barKm > gate) {
        continue;
      }
      /* the station buildings of the world card draw in their own
         pass below ( lot 168, the squares of lot 170 ): the generic
         passes never touch them */
      if (map == 'world' && e.key == 'lgv-stations') {
        continue;
      }
      /* the tiled pass above already stroked the world borders, the
         switch of the menu was answered there */
      if (map == 'world' && e.key == 'borders' && tileStore.active) {
        continue;
      }
      /* the land stays when the borders are switched off: only the
         stroke of the country borders follows the switch, the fill of
         the continents comes from the same layer of the database */
      if (map == 'world' && e.key == 'borders' && !worldBorders) {
        continue;
      }
      /* the transport lines of the France card and the borrowed
         metro of the Union card: every line keeps the colour of its
         label, the stroke of the style answers the bare records */
      if ((map == 'france' || map == 'european-union') &&
          (e.key == 'paris' || e.key == 'city-transports')) {
        final tinted = geo.tints[e.key] ?? const <Path>[];
        final lanes = geo.transportLanes[e.key];
        /* the on-screen centre-to-centre step of two lanes: the stroke
           width plus a gap, counter-scaled by the zoom like the width */
        final laneStep = (st.width + 2.0) / zoom;
        for (var i = 0; i < layer.features.length && i < tinted.length; i++) {
          final paint = Paint()
            ..style = PaintingStyle.stroke
            ..color = transportColorOf(layer.features[i].label, st.color)
            ..strokeWidth = st.width / zoom
            ..isAntiAlias = true;
          final lane = lanes != null && i < lanes.length ? lanes[i] : null;
          /* lot 296: the shared stretches alone shift, the rest keeps
             the centre: the branch of Cergy draws beside its RER,
             the branch point keeps the two lines together */
          if (lane != null && lane.runs.any((r) => r.factor != 0)) {
            for (final r in lane.runs) {
              canvas.drawPath(
                  lanePath(lane.points.sublist(r.from, r.to), r.factor,
                      laneStep,
                      close: st.closes &&
                          r.from == 0 &&
                          r.to == lane.points.length),
                  paint);
            }
            continue;
          }
          canvas.drawPath(tinted[i], paint);
        }
        continue;
      }
      final p = _visibleStroke(e.key, visible);
      if (p == null) continue;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..color = st.color
        ..strokeWidth = st.width / zoom
        ..isAntiAlias = true;
      if (st.dashes == null) {
        canvas.drawPath(p, paint);
      } else {
        for (final piece in p.computeMetrics()) {
          double moved = 0;
          final total = piece.length;
          final pattern = st.dashes!;
          var k = 0;
          while (moved < total) {
            final step = pattern[k % pattern.length] / zoom;
            final end = math.min(moved + step, total);
            canvas.drawPath(piece.extractPath(moved, end), paint);
            moved = end + pattern[(k + 1) % pattern.length] / zoom;
            k += 2;
          }
        }
      }
    }
    if (map == 'world') {
      /* the borders erased by a taken view come back as dotted
         overlays, the colour of the ordinary border */
      final rContested = traitRuleOf('world', '(decor) disputed');
      if (disputed != null &&
          disputed.dotted.isNotEmpty &&
          rContested != null) {
        /* lot 293: colour, dot radius and spacing read from the table */
        drawDisputedDotted(
            canvas,
            (lon, lat) => _worldScreen(lon, lat, toPlane),
            worldStyleColor(style, rContested.colorStyle ?? 'border'),
            disputed.dotted,
            center,
            1.0 / zoom,
            radius: rContested.pointRadius ?? 1.25,
            spacing: rContested.pointSpacing ?? 4.5);
      }
      /* equator, tropics and polar circles ( lot 293: width and dash
         patterns read from the table ) */
      if (worldGrid) {
        drawGraticule(
            canvas,
            (lon, lat) => _worldScreen(lon, lat, toPlane),
            style,
            1.0 / zoom,
            center,
            rule: traitRuleOf('world', '(decor) grid'));
      }
      /* the Natural Earth time zone borders, dashed */
      if (worldTz) {
        drawTimeZones(
            canvas,
            (lon, lat) => _worldScreen(lon, lat, toPlane),
            style,
            center,
            1.0 / zoom,
            rule: traitRuleOf('world', '(decor) timezones'));
      }
      /* night zone of the world, in its own file */
      if (worldNight) {
        drawNightZone(canvas, toPlane, worldTime, style, center,
            aspect: _aspect, equalEarth: worldEqualEarth);
      }
    }
    /* Guernsey and Jersey join the France card once the bar of the
       scale reads two hundred kilometres or less: at the scale of the
       whole country their rings weigh less than a pixel, they arrive
       with the zoom instead of painting noise ( lot 133, the rings
       of the Union card, lon/lat degrees ) */
    final gRule = traitRuleOf('france', '(off-base) guernsey-jersey');
    if (map == 'france' &&
        gRule != null &&
        (gRule.gateKm == null || barKm <= gRule.gateKm!)) {
      /* lot 293: gate, width and colours read from the table */
      final gSt = strokeStyleOf(gRule, light);
      final fill = Paint()
        ..color = gSt.fill ?? const Color(0xffc3ccd9);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..color = gSt.color
        ..strokeWidth = gSt.width * inverseScale
        ..isAntiAlias = true;
      for (final ring in guernseyRings) {
        _drawIslandRing(canvas, ring, toPlane, fill, stroke);
      }
      for (final ring in jerseyRings) {
        _drawIslandRing(canvas, ring, toPlane, fill, stroke);
      }
    }
    /* the station buildings of the world card draw above their lines
       ( lot 168, the squares of lot 170 ): under a hundred kilometres
       of bar a ring of the base covers less than a screen pixel
       until the station itself fills the view, the whole net read as
       a dust of shapeless points; each ring smaller than a readable
       outline draws as a square of five screen pixels, the footprint
       of a building stays legible at every zoom and the true outline
       takes over when the ring itself grows */
    final gareRule = traitRuleOf('world', 'lgv-stations');
    if (map == 'world' &&
        gareRule != null &&
        (gareRule.gateKm == null || barKm <= gareRule.gateKm!)) {
      final st = settings.layers['lgv-stations'];
      final layer = layers['lgv-stations'];
      if (st != null && layer != null) {
        const square = 5.0;
        const readable = 7.0;
        final fill = st.fill == null
            ? null
            : (Paint()..color = st.fill!);
        /* lot 293: the rim of the square reads widthAlt of the table */
        final squareStroke = Paint()
          ..style = PaintingStyle.stroke
          ..color = st.color
          ..strokeWidth = (gareRule.widthAlt ?? 1.0) * inverseScale
          ..isAntiAlias = true;
        final ringStroke = Paint()
          ..style = PaintingStyle.stroke
          ..color = st.color
          ..strokeWidth = st.width * inverseScale
          ..isAntiAlias = true;
        for (final f in layer.features) {
          final pieces = ringClip(f.points, center);
          if (pieces.isEmpty) continue;
          final piece = pieces.first;
          var n = 0;
          var sx = 0.0;
          var sy = 0.0;
          var left = 0.0;
          var top = 0.0;
          var right = 0.0;
          var bottom = 0.0;
          var first = true;
          for (var i = 0; i + 1 < piece.length; i += 2) {
            final q = _worldScreen(piece[i], piece[i + 1], toPlane);
            sx += q.dx;
            sy += q.dy;
            n++;
            if (first) {
              left = q.dx;
              top = q.dy;
              right = q.dx;
              bottom = q.dy;
              first = false;
            } else {
              if (q.dx < left) left = q.dx;
              if (q.dx > right) right = q.dx;
              if (q.dy < top) top = q.dy;
              if (q.dy > bottom) bottom = q.dy;
            }
          }
          if (n == 0) continue;
          final screenWide = (right - left) * zoom;
          final screenHigh = (bottom - top) * zoom;
          if (screenWide < readable && screenHigh < readable) {
            final r = Rect.fromCenter(
                center: Offset(sx / n, sy / n),
                width: square * inverseScale,
                height: square * inverseScale);
            if (fill != null) canvas.drawRect(r, fill);
            canvas.drawRect(r, squareStroke);
            continue;
          }
          final p = Path();
          for (var i = 0; i + 1 < piece.length; i += 2) {
            final q = _worldScreen(piece[i], piece[i + 1], toPlane);
            if (i == 0) {
              p.moveTo(q.dx, q.dy);
            } else {
              p.lineTo(q.dx, q.dy);
            }
          }
          p.close();
          if (fill != null) canvas.drawPath(p, fill);
          canvas.drawPath(p, ringStroke);
        }
      }
    }
    /* points and labels: radii and texts counter-scaled, constant size
       on screen whatever the zoom; the labels never overlap, every
       placed one keeps its place */
    final placed = <Rect>[];
    for (final e in settings.points.entries) {
      final list = points[e.key];
      if (list == null) continue;
      final st = e.value;
      final minZoom = st.minZoom ?? 0;
      if (zoom < minZoom) continue;
      /* the stations of the transports wait for the scale like their
         lines: no point of a family the map keeps off the screen */
      if (publicTransportKeys.contains(e.key) && barKm > kTransportScaleKm) {
        continue;
      }
      final paint = Paint()..color = st.color;
      /* the station points of the transports draw as icons, at the same
         distance as their lines; the dot stays as a fallback while the
         PNG is not decoded yet */
      final useIcons = stationIconPointKeys.contains(e.key);
      for (final pt in list) {
        final pos = _toScreen(pt.x, pt.y, toPlane);
        if (pos.dx < -60 ||
            pos.dy < -60 ||
            pos.dx > size.width + 60 ||
            pos.dy > size.height + 60) {
          continue;
        }
        if (useIcons) {
          final key = e.key == 'lgv-stations'
              ? lgvStationIconKey(light)
              : stationIconKey(pt.info, light,
                  knownCodes: transportCodes);
          if (key != null &&
              drawStationIcon(
                  canvas, key, pos, stationIconSizePx * 0.5 * inverseScale)) {
            continue;
          }
        }
        canvas.drawCircle(pos, st.radius * inverseScale, paint);
      }
      final labelZoom = settings.labelsMinZoom[e.key];
      /* the persistent name of a city reads the bar: one kilometre or
         less on the cards of the countries, the bubble of the pointer
         answers the rest; the world keeps the zoom of the web */
      if (labelZoom != null &&
          (map == 'world'
              ? zoom >= labelZoom
              : barKm <= kCityLabelScaleKm)) {
        for (final pt in list) {
          _label(canvas, pt.name, _toScreen(pt.x, pt.y, toPlane),
              offset: (st.radius + 2) * inverseScale,
              scale: inverseScale,
              placed: placed);
        }
      }
    }
    /* road shields of the Union at high zooms */
    if (map == 'european-union' && zoom > 15) {
      final shields = <String, List<Color>>{
        'refs-aut': [const Color(0xffd0141a), Colors.white],
        'refs-rn': [const Color(0xffd0141a), Colors.white],
        'refs-rd': [const Color(0xffe8c220), Colors.black],
      };
      for (final e in shields.entries) {
        final list = points[e.key];
        if (list == null) continue;
        for (final pt in list) {
          _badgeLabel(canvas, pt.name, _toScreen(pt.x, pt.y, toPlane),
              background: e.value[0],
              text: e.value[1],
              scale: inverseScale);
        }
      }
    }
    /* the subsolar spot, above the cities, under the outline */
    if (map == 'world' && worldSun) {
      drawSunSpot(
          canvas,
          (lon, lat) => _worldScreen(lon, lat, toPlane),
          worldTime,
          center,
          1.0 / zoom);
    }
    /* the sublunar spot follows its sun ( lot 160 ), the pale dot
       beside the yellow one, the same slider drives both */
    if (map == 'world' && worldMoon) {
      drawMoonSpot(
          canvas,
          (lon, lat) => _worldScreen(lon, lat, toPlane),
          worldTime,
          center,
          1.0 / zoom);
    }
    /* the outline of the globe, above everything: it marks the edges of
       the world map and tells it from the screen background; the
       rulers of the globe live in their own painter over the edges
       of the window ( lot 153 ), this one draws the map alone */
    if (map == 'world') {
      worldOutline(
          canvas,
          Rect.fromPoints(
              toPlane(-_aspect, 1), toPlane(_aspect, -1)),
          1.0 / zoom,
          style,
          rule: traitRuleOf('world', '(decor) outline'));
    }
  }

  void _addFeatureToPath(
      Path p, db.GeoFeature f, Offset Function(double, double) v,
      {bool close = false}) {
    final pts = f.points;
    if (pts.isEmpty) return;
    var first = true;
    for (var i = 0; i + 1 < pts.length; i += 2) {
      final pos = _toScreen(pts[i], pts[i + 1], v);
      if (first) {
        p.moveTo(pos.dx, pos.dy);
        first = false;
      } else {
        p.lineTo(pos.dx, pos.dy);
      }
    }
    /* the closing is drawn only for polygon layers: on an open polyline
       ( river, road ), close() drew a straight chord that appeared as a
       bar when zoomed; the segments of France and of the Union stay
       joined as they are: their long straight lines ( the maritime
       boundaries, the chords across the lagoons ) used to be read as
       antimeridian crossings, cut, and closed, which drew triangles
       in the Channel, over Poland, Finland, the Urals and Turkey;
       only the world map splits its rings, with the ringClip passes
       of the geometry */
    if (close) p.close();
  }

  /* one Channel island ring: lon/lat degrees to the plane of the
     France card, filled like the neighbouring land then outlined */
  void _drawIslandRing(Canvas canvas, List<double> ring,
      Offset Function(double, double) toPlane, Paint fill, Paint stroke) {
    final p = Path();
    var first = true;
    for (var i = 0; i + 1 < ring.length; i += 2) {
      /* the rings of the Channel Islands already live in the units of
         the France card ( longitude shrunk by the cosine of the 46th
         parallel, the latitude as it is ): the multiplication of the
         lot 133 applied the cosine a second time and threw the
         islands into the middle of the Cotentin, nobody saw them
         again in the Channel */
      final pos = toPlane(ring[i], ring[i + 1]);
      if (first) {
        p.moveTo(pos.dx, pos.dy);
        first = false;
      } else {
        p.lineTo(pos.dx, pos.dy);
      }
    }
    p.close();
    canvas.drawPath(p, fill);
    canvas.drawPath(p, stroke);
  }

  /* the shaped labels, cached: shaping a text is one of the heaviest
     works of the painter, every city name used to re-shape at each
     frame; the font sizes round to half a pixel so a zoom sweeps a
     few buckets, and the cache empties itself when it grows too big */
  static final Map<String, TextPainter> _shaped = {};

  static void _rememberShaped(String key, TextPainter tp) {
    if (_shaped.length > 2000) _shaped.clear();
    _shaped[key] = tp;
  }

  TextPainter _shapedLabel(String text, double size) {
    final key = 'l|$text|${(size * 2).round()}|${textColor.value}';
    final cached = _shaped[key];
    if (cached != null) return cached;
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              fontSize: size,
              color: textColor,
              backgroundColor:
                  light ? const Color(0x66000000) : const Color(0x66ffffff))),
      textDirection: TextDirection.ltr,
    )..layout();
    _rememberShaped(key, tp);
    return tp;
  }

  TextPainter _shapedBadge(String caption, double size, Color color) {
    final key = 'b|$caption|${(size * 2).round()}|${color.value}';
    final cached = _shaped[key];
    if (cached != null) return cached;
    final tp = TextPainter(
      text: TextSpan(
          text: caption,
          style: TextStyle(
              fontSize: size,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.5 * (size / 9))),
      textDirection: TextDirection.ltr,
    )..layout();
    _rememberShaped(key, tp);
    return tp;
  }

  bool _label(Canvas canvas, String text, Offset pos,
      {double offset = 3, double scale = 1, List<Rect>? placed}) {
    /* the glyphs shape ONCE at their full size and paint under a local
       counter-scale: the text used to be shaped at 10 / zoom, the
       rasteriser carved tiny bitmaps that the zoom blew up into
       squares; shaped at 10 the outlines follow the zoom and the
       city names stay crisp whatever the depth ( lot 133 ) */
    final tp = _shapedLabel(text, 10);
    /* a placed label never covers the already drawn ones: when zoomed
       the dense cities overlapped and became unreadable */
    final rect = Rect.fromLTRB(
        pos.dx + offset,
        pos.dy - tp.height / 2 * scale,
        pos.dx + offset + tp.width * scale,
        pos.dy + tp.height / 2 * scale);
    if (placed != null) {
      for (final r in placed) {
        if (r.overlaps(rect.inflate(scale))) return false;
      }
      placed.add(rect);
    }
    canvas.save();
    canvas.translate(pos.dx + offset, pos.dy - tp.height / 2 * scale);
    canvas.scale(scale);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
    return true;
  }

  void _badgeLabel(Canvas canvas, String caption, Offset pos,
      {required Color background,
      Color text = const Color(0xffffffff),
      double scale = 1}) {
    /* shaped at 9 and painted under the local counter-scale, the line
       badges stay crisp like the labels ( lot 133 ) */
    final tp = _shapedBadge(caption, 9, text);
    final rect = Rect.fromCenter(
        center: pos,
        width: (tp.width + 8) * scale,
        height: (tp.height + 4) * scale);
    final radius = Radius.circular(rect.height / 2);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius), Paint()..color = background);
    canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white
          ..strokeWidth = scale);
    canvas.save();
    canvas.translate(rect.left + 4 * scale, rect.top + 2 * scale);
    canvas.scale(scale);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }
}

/* ---------------- the screen of a map ---------------- */

class MapScreen extends StatefulWidget {
  final String map;
  final Translator translator;
  const MapScreen(this.map, this.translator, {super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with WidgetsBindingObserver {
  final _transformation = TransformationController();
  Size? _lastCanvasSize; // the canvas of the last frame ( lot 295 )
  Map<String, db.GeoLayer>? _layers;
  Map<String, List<db.NamedPoint>>? _points;
  DateTime _time = DateTime.now();
  String? _frame; // chosen overseas frame
  Map<String, bool> _groups = {}; // visible layers, settings dialog
  /* the population of the towns by name: a prefecture or a
     sub-prefecture carries no population of its own, the bubble reads
     the one of the town of the same name */
  Map<String, int> _townPops = {};
  /* the status of the towns by name: a big city can be a prefecture
     too, the bubble of the plainest point still tells it */
  Map<String, String> _statusNames = {};
  /* the lines of a station, code -> colour and badge of the pill: the
     labels of the transport layers carry both ( m1|#FFBE00, the badge
     reads 1; xrena|#E30613|T1, the badge travels behind the second
     pipe ), the bubble of the station shows the pills of its lines */
  Map<String, ({Color color, String badge})> _transportLines = {};
  String _worldStyle = 'ocean'; // style of the world map
  double _worldCenter = 0; // center meridian of the world map
  Set<String> _hiddenCities = {}; // hidden marked cities of the world
  Map<String, String> _conflicts = {}; // choices of the disputed menu
  Timer? _ticker; // keeps the clock of the world on the current time
  bool _pinnedTime = false; // the user chose an other instant
  final _tapKey = GlobalKey(); // the box of the map for the taps

  bool get _equalEarth => _groups['equal-earth'] ?? true;

  static const _layerNames = <String, List<String>>{
    'france': [
      'neighbours',
      'departments',
      'outline',
      'regions',
      'eez',
      'rivers',
      'departmental-roads',
      'municipalities',
      'national-roads',
      'motorways',
      'lgv',
      'paris',
      'city-transports'
    ],
    'european-union': [
      'others-110m',
      'others-50m',
      'others-10m',
      'members-110m',
      'members-50m',
      'members-10m',
      'eez',
      'rivers',
      'main-rivers',
      'raw-neighbour-roads',
      'lgv'
    ],
    'world': worldLayers,
  };
  static const _pointNames = <String, List<String>>{
    'france': [
      'big-cities',
      'prefecture-seats',
      'cities',
      'lgv-stations',
      'stations',
      'paris-stations'
    ],
    /* lot 295: the road signs left the card, their points never
       load again */
    'european-union': [
      'capitals',
      'cities',
      'lgv-stations'
    ],
    'world': worldPoints,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    /* the tile store of the world borders opens in the background: a
       bundle without tiles.db leaves it inactive and the layers draw
       as before, a bundle with it wakes the screen on every built
       tile */
    tileStore.ensure();
    tileStore.addListener(_tilesChanged);
    _load();
    /* the clock of the world wakes exactly on the minute change of
       the user: the one-shot timer measures what separates now from
       the next boundary of the wall clock instead of counting a
       plain minute from the opening of the screen, the night zone
       switches when the clock of the user switches */
    _armMinute();
  }

  /* the minute of the world, only when something on the screen reads
     the current time: the night zone, the sun, the moon or the clocks
     of the marked cities; on the other maps and with everything
     switched off the machine sleeps, nothing wakes it for a redraw
     nobody sees */
  void _armMinute() {
    _ticker?.cancel();
    _ticker = null;
    if (widget.map != 'world' || _pinnedTime) return;
    final needed = (_groups['nuit'] ?? true) ||
        (_groups['soleil'] ?? true) ||
        (_groups['lune'] ?? true) ||
        (_groups['horloges'] ?? false);
    if (!needed) return;
    final left =
        60000 - (DateTime.now().millisecondsSinceEpoch % 60000);
    _ticker = Timer(Duration(milliseconds: left), _onMinute);
  }

  /* the tiles change: the first activation releases the cached
     geometry of before ( it still holds the huge merged path of the
     world borders ), every built tile repaints the map without the
     fallback */
  bool _tilesAnnounced = false;
  void _tilesChanged() {
    if (!mounted) return;
    if (!_tilesAnnounced && tileStore.active) {
      _tilesAnnounced = true;
      _geometryCache = null;
      _geometryCacheKey = null;
    }
    setState(() {});
  }

  void _onMinute() {
    if (!mounted) return;
    setState(() => _time = DateTime.now());
    _armMinute();
  }

  /* minimized pauses the map, a window unfocused but still on the
     screen keeps living: the observer reports the same states on
     Windows, macOS, Linux and Android, hidden or paused means
     minimized, inactive only means the window lost the focus */
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.map != 'world') return;
    final asleep = state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused;
    if (asleep) {
      _ticker?.cancel();
      _ticker = null;
    } else {
      if (!_pinnedTime) {
        setState(() => _time = DateTime.now());
      }
      _armMinute();
    }
  }

  Future<void> _load() async {
    /* the station icons decode once, side by side with the layers */
    await ensureStationIcons();
    /* every layer and every point group loads at once: the decodings
       run side by side in their isolates instead of waiting for one
       another, the map opens several times faster and the CPU goes
       back to idle sooner */
    final layerNames = _layerNames[widget.map] ?? const <String>[];
    final pointNames = _pointNames[widget.map] ?? const <String>[];
    final loadedLayers = await Future.wait(
        [for (final c in layerNames) db.layer(widget.map, c)]);
    final loadedPoints = await Future.wait(
        [for (final c in pointNames) db.points(widget.map, c)]);
    final layers = <String, db.GeoLayer>{
      for (var i = 0; i < layerNames.length; i++) layerNames[i]: loadedLayers[i]
    };
    final pts = <String, List<db.NamedPoint>>{
      for (var i = 0; i < pointNames.length; i++) pointNames[i]: loadedPoints[i]
    };
    if (widget.map == 'france') {
      /* lot 295: the precise OSM gel of the world card replaces the
         coarse line of the embedded base: the drawn track crosses
         its stations again ( Lorraine TGV sat eight kilometres
         away from its line ), the bar of the France card gates it
         as before */
      layers['lgv'] = await db.layer('world', 'lgv');
    }
    final groups = await readVisibility(widget.map);
    var style = _worldStyle;
    var center = _worldCenter;
    var hiddenCities = _hiddenCities;
    var conflicts = _conflicts;
    if (widget.map == 'world') {
      style = await readWorldStyle();
      center = await readWorldCenter();
      hiddenCities = await readHiddenCities();
      conflicts = await readDisputed();
      /* the marked cities of the world come from the web list
         ( WM_CITYLIST, 500 cities ), not from the database: the layer
         of the base held the European list by mistake */
      pts['cities'] = (worldCities.toList()
            ..sort((a, b) {
              final byCountry = a.country.compareTo(b.country);
              if (byCountry != 0) return byCountry;
              return a.name.compareTo(b.name);
            }))
          .map((c) => db.NamedPoint(c.name, c.lon, c.lat, c.cc))
          .toList();
      /* the rivers and the high-speed lines of the world now live in
         the base itself ( lot 153, monde/fleuves and monde/lgv ):
         the layers of the Union only cover Europe, the borrowed
         geometry of the lot 152 drew the fleuves and the LGV at
         every click of their chips and no river answered outside
         of the continent */
    }
    if (widget.map == 'european-union') {
      /* metropolitan France joins its neighbours ( lot 169 ): the
         outline, the regions, the departments and the towns borrow
         the France card of the embedded base, the geometry draws
         once for both cards, the keys of the styles above answer
         the borrowed layers, the French networks borrow the card
         as well and wait for the approach of the scale */
      layers['outline'] = await db.layer('france', 'outline');
      layers['regions'] = await db.layer('france', 'regions');
      layers['departments'] = await db.layer('france', 'departments');
      layers['municipalities'] = await db.layer('france', 'municipalities');
      layers['fr-rivers'] = await db.layer('france', 'rivers');
      layers['fr-motorways'] = await db.layer('france', 'motorways');
      layers['fr-national-roads'] = await db.layer('france', 'national-roads');
      layers['fr-departmental-roads'] =
          await db.layer('france', 'departmental-roads');
      /* the Metro button borrows the lines and the stations of the
         France card of the embedded base ( lot 152 ): the geometry
         draws once for both cards, the bar of the scale gates the
         display like on the France card */
      layers['paris'] = await db.layer('france', 'paris');
      layers['city-transports'] =
          await db.layer('france', 'city-transports');
      pts['stations'] = await db.points('france', 'stations');
      pts['paris-stations'] = await db.points('france', 'paris-stations');
      /* the lakes and the Channel Islands travel as Dart constants
         ( union_lakes.dart ), the embedded base holds the geometry of
         the web: two levels of detail answer the two switches of the
         dialog, Guernsey and Jersey join the neighbouring countries */
      layers['lakes'] = db.GeoLayer(plainFeatures(unionLakesStr));
      layers['fine-lakes'] =
          db.GeoLayer(plainFeatures(unionLakesFineStr));
      /* Guernsey and Jersey join the three scales of the grey
         neighbours ( lot 176 ): the tap of the finger reads the
         fine one */
      for (final scale in ['others-110m', 'others-50m', 'others-10m']) {
        final others = layers[scale];
        if (others == null) continue;
        final enriched = [...others.features];
        for (final ring in guernseyRings) {
          enriched.add(db.GeoFeature('GG', Float32List.fromList(ring)));
        }
        for (final ring in jerseyRings) {
          enriched.add(db.GeoFeature('JE', Float32List.fromList(ring)));
        }
        layers[scale] = db.GeoLayer(enriched);
      }
    }
    if (widget.map == 'france') {
      /* the sub-prefectures travel as a Dart constant
         ( france_points.dart ), the embedded base holds the
         prefectures only */
      pts['sub-prefectures'] = plainPoints(franceSubPrefsStr);
    }
    if (widget.map == 'france' || widget.map == 'european-union') {
      /* the colour and the badge of every transport line, read once
         from the labels of the two line layers: the codes of the
         stations ( the info field, comma separated ) find their pill
         here, a line without a badge derives it from its code */
      final lines = <String, ({Color color, String badge})>{};
      for (final key in ['paris', 'city-transports']) {
        final layer = layers[key];
        if (layer == null) continue;
        for (final f in layer.features) {
          final parts = f.label.split('|');
          if (parts.length < 2 || lines.containsKey(parts[0])) continue;
          lines[parts[0]] = (
            color: transportColorOf(f.label, const Color(0xff0b7285)),
            badge: parts.length >= 3 && parts[2].isNotEmpty
                ? parts[2]
                : transportBadgeOf(parts[0])
          );
        }
      }
      _transportLines = lines;
    }
    /* the bubble of a town reads the population and the status by
       name: the prefecture of a small department carries no population
       of its own, the town of the same name does; a big city can be a
       prefecture too, the plainest point still tells it */
    _townPops = {
      for (final v in [
        ...(pts['cities'] ?? const <db.NamedPoint>[]),
        ...(pts['big-cities'] ?? const <db.NamedPoint>[])
      ])
        if (v.info.startsWith('pop='))
          v.name: int.tryParse(v.info.substring(4)) ?? 0
    };
    _statusNames = {
      for (final v in pts['sub-prefectures'] ?? const <db.NamedPoint>[])
        v.name: 'status-sub-prefecture',
      for (final v in pts['prefecture-seats'] ?? const <db.NamedPoint>[])
        v.name: 'status-prefecture',
      for (final v in pts['capitals'] ?? const <db.NamedPoint>[])
        v.name: 'status-capital',
    };
    /* one town, one dot: the same prefecture sits in two point layers
       at two near positions ( the chef-lieu of Paris and the big city
       of Paris ), the two circles drew side by side at a deep zoom and
       the doubled label read twice. The layers of the lower rank give
       way, a same-name neighbour within five hundredths of a degree
       counts as the same town, the homonyms of another corner of the
       country keep their dot */
    bool sameTown(List<db.NamedPoint>? peers, db.NamedPoint v) {
      if (peers == null) return false;
      for (final p in peers) {
        if ((p.x - v.x).abs() < 0.05 && (p.y - v.y).abs() < 0.05) {
          return true;
        }
      }
      return false;
    }

    Map<String, List<db.NamedPoint>> byName(String layer) {
      final out = <String, List<db.NamedPoint>>{};
      for (final v in pts[layer] ?? const <db.NamedPoint>[]) {
        out.putIfAbsent(v.name, () => <db.NamedPoint>[]).add(v);
      }
      return out;
    }

    if (widget.map == 'france') {
      final big = byName('big-cities');
      final chefs = pts['prefecture-seats'];
      if (chefs != null) {
        pts['prefecture-seats'] = [
          for (final v in chefs)
            if (!sameTown(big[v.name], v)) v
        ];
      }
      final pref = byName('prefecture-seats');
      final towns = pts['cities'];
      if (towns != null) {
        pts['cities'] = [
          for (final v in towns)
            if (!sameTown(big[v.name], v) && !sameTown(pref[v.name], v)) v
        ];
      }
    }

    if (mounted) {
      setState(() {
        _layers = layers;
        _points = pts;
        _groups = groups;
        _worldStyle = style;
        _worldCenter = center;
        _hiddenCities = hiddenCities;
        _conflicts = conflicts;
        _armMinute();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    tileStore.removeListener(_tilesChanged);
    _hideBubble();
    _ticker?.cancel();
    _transformation.dispose();
    _countryScroll.dispose();
    super.dispose();
  }

  /* tooltip: the closest city, otherwise the polygon under the finger;
     the bubble floats above the pointer and follows the mouse like the
     tooltip of the web site, a tap pins it for three seconds */
  OverlayEntry? _bubble;
  Timer? _bubbleTimer;
  Widget? _bubbleChild;
  Offset? _bubbleAt;
  bool _bubbleLight = true;

  void _hideBubble() {
    _bubbleTimer?.cancel();
    _bubbleTimer = null;
    /* the field empties before the removal: the dispose, a later timer
       or the exit of the mouse can all pass here, an entry removed
       twice crashed the overlay */
    final b = _bubble;
    _bubble = null;
    _bubbleChild = null;
    b?.remove();
  }

  /* the text of a one-line bubble: the city of a french map, the
     coordinates, the name of a hovered ruler */
  Text _bubbleText(String s, bool light) => Text(s,
      style: TextStyle(
          fontSize: 13,
          color: light
              ? const Color(0xfff1f3f5)
              : const Color(0xff212529)));

  /* the view and the place live in the fields: the entry rebuilds at
     every move of the mouse, the bubble slides instead of blinking */
  void _showBubble(Offset global, Widget? child, bool light,
      {Duration? ttl}) {
    if (!mounted) return;
    _bubbleTimer?.cancel();
    _bubbleTimer = null;
    if (child == null) {
      _hideBubble();
      return;
    }
    final overlay = Overlay.of(context);
    final box = overlay.context.findRenderObject() as RenderBox;
    _bubbleAt = box.globalToLocal(global);
    _bubbleChild = child;
    _bubbleLight = light;
    if (_bubble == null) {
      /* the colours of the painter: a dark bubble on the light theme,
         a light bubble on the dark theme, rounded corners and a
         discreet shadow like the tooltip of the web; the Material
         wraps the text, without it the overlay falls back on its
         default style and underlines every bubble twice in yellow */
      _bubble = OverlayEntry(
          builder: (ctx) => Positioned(
                left: _bubbleAt!.dx,
                top: _bubbleAt!.dy,
                child: FractionalTranslation(
                  translation: const Offset(-0.5, -1.2),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _bubbleLight
                            ? const Color(0xff212529)
                            : const Color(0xfff1f3f5),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: const [
                          BoxShadow(
                              color: Color(0x33000000),
                              blurRadius: 6,
                              offset: Offset(0, 2)),
                        ],
                      ),
                      child: _bubbleChild!,
                    ),
                  ),
                ),
              ));
      overlay.insert(_bubble!);
    } else {
      _bubble!.markNeedsBuild();
    }
    if (ttl != null) {
      _bubbleTimer = Timer(ttl, _hideBubble);
    }
  }

  /* the real box of the map: the InteractiveViewer forces the tight
     constraints of the area on its child, the painted map stands
     centered inside a taller box, the empty parts around it answer
     the pointer too; every conversion of the pointer reads this real
     box and its size, never the theoretical height of the map, the
     equator used to sit under the finger and the coordinates read
     the latitude of another ocean */
  RenderBox? _tapBox() {
    final box =
        _tapKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.size.isFinite) return null;
    return box;
  }

  /* the view of the bubble at a position of the map: the closest city
     or the polygon under the pointer, nothing over the empty parts */
  Widget? _infoAt(Offset? scene, Size size, bool light) {
    if (scene == null) return null;
    final settings = _settings(light);
    final b = settings.bounds;
    /* the same fit as the painter: the map fills the box, the strips
       of the rulers overlay it, the pointer and the paint read the
       plane from the very same rectangle */
    final inverseScale = 1.0 / _transformation.value.getMaxScaleOnAxis();
    final rulers = widget.map == 'world' && (_groups['regles'] ?? true);
    final fit = mapFit(b, size);
    final scale = fit.scale;
    final px = (scene.dx - fit.dx) / scale;
    final py = (fit.dy - scene.dy) / scale;
    final shown = _visiblePoints();
    /* the stations out of the scale of the transports stay silent:
       the pointer names nothing the map does not show */
    if (widget.map != 'world') {
      final barKm = scaleDistance(kmPerPixel(
          widget.map, b, fit.scale,
          _transformation.value.getMaxScaleOnAxis()));
      if (barKm > kTransportScaleKm) {
        shown.removeWhere(
            (k, _) => publicTransportKeys.contains(k));
      }
    }
    if (widget.map == 'world') {
      /* the hover of a strip reads the coordinate of the map under the
         finger ( lot 153 ): the strips live in screen pixels at the
         edges of the window and never follow the zoom, the map under
         them answers through the same inversion as the bubble of the
         globe below, the empty parts of the window keep the plain
         name of the strip */
      if (rulers) {
        final screen =
            MatrixUtils.transformPoint(_transformation.value, scene);
        double? lonAt, latAt;
        if (_equalEarth) {
          final nx = px / eeAspect;
          if (nx.abs() <= 1 && py.abs() <= 1) {
            final inv = eeInv(nx, py);
            /* the corners of the oval answer nothing: the inversion
               reads longitudes beyond the very edge of the globe */
            if (nx.abs() <= ee(inv[1], 180.0).dx) {
              lonAt = ((inv[0] + _worldCenter + 540) % 360) - 180;
              latAt = inv[1];
            }
          }
        } else if (px.abs() <= 2 && py.abs() <= 1) {
          lonAt = ((px * 90.0 + _worldCenter + 540) % 360) - 180;
          latAt = py * 90.0;
        }
        if (screen.dy >= 0 && screen.dy < _rulerH) {
          return _bubbleText(
              lonAt == null
                  ? widget.translator('ruler-longitude')
                  : '${lonAt.toStringAsFixed(1)}°',
              light);
        }
        if (screen.dx >= 0 &&
            screen.dx < _rulerW &&
            screen.dy >= _rulerH) {
          return _bubbleText(
              latAt == null
                  ? widget.translator('ruler-latitude')
                  : '${latAt.toStringAsFixed(1)}°',
              light);
        }
      }
      /* the bubble lives on the globe itself: the inversion of the
         Equal Earth oval used to read nonsense in its corners and a
         NaN under the map, the empty parts of the window and the
         grey margins stay silent now */
      if (_equalEarth) {
        final nx = px / eeAspect;
        if (nx.abs() > 1 || py.abs() > 1) return null;
        final inv = eeInv(nx, py);
        final edge = ee(inv[1], 180.0).dx;
        if (nx.abs() > edge) return null;
      } else if (px.abs() > 2 || py.abs() > 1) {
        return null;
      }
      final cities = shown['cities'] ?? const <db.NamedPoint>[];
      final city = worldCityAt(px, py, cities, 20 * 20 / (scale * scale) * inverseScale * inverseScale,
          _worldCenter,
          equalEarth: _equalEarth);
      if (city != null) {
        /* the rich bubble of the marked cities, like the tooltip of
           the web: the city and its country in bold, the local clock
           with its zone, the sunrise and the sunset of the day */
        final clock = cityClock(city.name, city.info, city.x, _time);
        final sun = sunriseSunset(city.y, city.x, clock.time);
        return worldCityBubble(
            city: city.name,
            country: countryName(city.info,
                worldCountryNames[city.info] ?? '', widget.translator.language),
            clock: clock,
            sun: sun,
            light: light);
      }
      final inv = _equalEarth
          ? eeInv(px / eeAspect, py)
          : <double>[px * 90.0, py * 90.0];
      final lon = ((inv[0] + _worldCenter + 540) % 360) - 180;
      return _bubbleText(
          '${inv[1].toStringAsFixed(1)}°, ${lon.toStringAsFixed(1)}°',
          light);
    }
    /* the closest city within 14 px: several markers can sit inside
       the radius, the nearest one wins, the first of the list used
       to answer before the true city; a hidden group stays silent.
       The threshold lives in the coordinates of the painted canvas,
       one screen pixel weighs zoom of them: the plain 14 used to
       stretch with the zoom and a deep zoom named a station three
       hundred pixels away from the pointer */
    db.NamedPoint? city;
    String? cityLayer;
    var best = 14.0 * 14.0 * inverseScale * inverseScale;
    for (final e in shown.entries) {
      for (final v in e.value) {
        final dd = (v.x - px) * (v.x - px) + (v.y - py) * (v.y - py);
        if (dd * scale * scale < best) {
          best = dd * scale * scale;
          city = v;
          cityLayer = e.key;
        }
      }
    }
    if (city != null) {
      /* the bubble of a city, like the web: the name, the status of
         the point ( capital, prefecture, sub-prefecture ) when the
         data knows one, the population rounded to the thousand with
         the separators of the display language */
      final status = _statusOf(cityLayer!, city.name);
      final pop = _pointPop(city);
      if (status == null && pop == null) {
        /* the station of a transport network keeps a rich bubble: the
           name in bold, one pill per line, the colour of the pill is
           the colour of the line and the badge reads its number */
        if (city.info.isNotEmpty &&
            (cityLayer == 'stations' || cityLayer == 'paris-stations')) {
          return _stationBubble(city.name, city.info, light);
        }
        /* a plain point ( a station, a shield index ) keeps its
           one-line bubble */
        return _bubbleText(
            city.name + (city.info.isEmpty ? '' : ' · ${city.info}'),
            light);
      }
      return _cityBubble(city.name, status, pop, light);
    }
    String? text;
    /* polygon of the department or of the country under the finger;
       the frame of the feature answers first, the ray casting only
       runs inside it: the ring of Poland crosses itself and used to
       claim the Channel, the pointer over Guernsey read Poland or
       Slovakia */
    {
      final layer = _layers?[
          widget.map == 'france' ? 'departments' : 'members-10m'];
      if (layer != null) {
        for (final f in layer.features) {
          if (!f.bounds.contains(Offset(px, py)) ||
              !_pointInPolygon(px, py, f.points)) {
            continue;
          }
          if (widget.map == 'france') {
            final d = departments[f.label];
            text = d == null
                ? f.label
                : '${f.label} · ${d[0]}'
                    ' (${regionNames[d[1]] ?? d[1]})';
          } else {
            text = '${f.label} · ${euCountryNames[f.label] ?? ''}';
          }
          break;
        }
      }
    }
    if (text == null && widget.map == 'european-union') {
      /* the grey neighbours answer in their turn: Guernsey and Jersey
         sit between two members, the island under the finger names
         itself, not the country around */
      final layer = _layers?['others-10m'];
      if (layer != null) {
        for (final f in layer.features) {
          if (!f.bounds.contains(Offset(px, py)) ||
              !_pointInPolygon(px, py, f.points)) {
            continue;
          }
          final n = euCountryNames[f.label];
          text = n == null ? f.label : '${f.label} · $n';
          break;
        }
      }
    }
    return text == null ? null : _bubbleText(text, light);
  }

  /* a tap pins the bubble for three seconds */
  void _handleTap(Offset global, bool light) {
    final box = _tapBox();
    if (!mounted || box == null) return;
    final scene = box.globalToLocal(global);
    /* the cards of the Union and of the world answer the tap of a
       country: the country joins the table under the plan, a second
       tap on it takes it out; a city under the finger keeps its
       bubble, the empty parts stay silent */
    if (widget.map == 'european-union' || widget.map == 'world') {
      final cc = _countryAt(scene, box.size, light);
      if (cc != null) {
        _toggleCountry(cc);
        _hideBubble();
        return;
      }
    }
    _showBubble(global, _infoAt(scene, box.size, light), light,
        ttl: const Duration(seconds: 3));
  }

  /* the ISO code of the country under the finger of the Union and of
     the world cards, null over a city, over the sea or over the empty
     parts: the polygon answers only when no marked city sits within
     the radius of its own bubble */
  String? _countryAt(Offset scene, Size size, bool light) {
    final settings = _settings(light);
    final b = settings.bounds;
    final inverseScale = 1.0 / _transformation.value.getMaxScaleOnAxis();
    final fit = mapFit(b, size);
    final scale = fit.scale;
    final px = (scene.dx - fit.dx) / scale;
    final py = (fit.dy - scene.dy) / scale;
    if (widget.map == 'european-union') {
      final shown = _visiblePoints();
      for (final list in shown.values) {
        for (final v in list) {
          final dd = (v.x - px) * (v.x - px) + (v.y - py) * (v.y - py);
          /* the radius of a city keeps its screen size at any zoom:
             the plane unit weighs scale * zoom pixels */
          if (dd * scale * scale <
              14.0 * 14.0 * inverseScale * inverseScale) {
            return null;
          }
        }
      }
      for (final name in ['members-10m', 'others-10m']) {
        final layer = _layers?[name];
        if (layer == null) continue;
        for (final f in layer.features) {
          if (!f.bounds.contains(Offset(px, py)) ||
              !_pointInPolygon(px, py, f.points)) {
            continue;
          }
          if (f.label.length == 2) return f.label;
        }
      }
      return null;
    }
    /* the world: the inversion of the Equal Earth oval reads the
       longitude and the latitude under the finger, the rings of the
       country layer answer in raw degrees */
    if (_equalEarth) {
      final nx = px / eeAspect;
      if (nx.abs() > 1 || py.abs() > 1) return null;
      final inv = eeInv(nx, py);
      final edge = ee(inv[1], 180.0).dx;
      if (nx.abs() > edge) return null;
      return _worldCountryAt(
          ((inv[0] + _worldCenter + 540) % 360) - 180, inv[1]);
    }
    if (px.abs() > 2 || py.abs() > 1) return null;
    final cities = _visiblePoints()['cities'] ?? const <db.NamedPoint>[];
    if (worldCityAt(px, py, cities, 20 * 20 / (scale * scale) * inverseScale * inverseScale, _worldCenter,
            equalEarth: false) !=
        null) {
      return null;
    }
    return _worldCountryAt(
        ((px * 90.0 + _worldCenter + 540) % 360) - 180, py * 90.0);
  }

  /* the country ring of the world layer under a longitude and a
     latitude: the frame answers first, the ray casting only runs
     inside it */
  String? _worldCountryAt(double lon, double lat) {
    final layer = _layers?['countries'];
    if (layer == null) return null;
    for (final f in layer.features) {
      if (!f.bounds.contains(Offset(lon, lat)) ||
          !_pointInPolygon(lon, lat, f.points)) {
        continue;
      }
      if (f.label.length == 2) return f.label;
    }
    return null;
  }

  /* the countries of the table, loaded once: the click of a country
     never waits, the rows read this map */
  Map<String, db.Country>? _countryRows;
  Future<void> _ensureCountryRows() async {
    if (_countryRows != null) return;
    final list = await db.countries();
    if (!mounted) return;
    setState(() {
      _countryRows = {for (final c in list) c.code: c};
    });
  }

  /* the chosen countries in the order of their clicks, one column of
     the table each */
  final List<String> _selectedCountries = [];
  /* the thumb of the table of the chosen countries rides this
     controller, the wide table slides horizontally */
  final ScrollController _countryScroll = ScrollController();
  void _toggleCountry(String cc) {
    if (!_selectedCountries.contains(cc)) {
      _selectedCountries.add(cc);
      _ensureCountryRows();
    } else {
      _selectedCountries.remove(cc);
    }
    setState(() {});
  }

  /* the table of the chosen countries under the plan: one column per
     country, one row per field of the table countries of the base,
     the numbers follow the convention of the display language */
  Widget _countryTable() {
    final rows = _countryRows;
    final light = Theme.of(context).brightness == Brightness.light;
    final line = light ? const Color(0xffdee2e6) : const Color(0xff495057);
    final labelStyle = TextStyle(
        fontSize: 12,
        color: light ? const Color(0xff868e96) : const Color(0xffadb5bd));
    db.Country? country(String cc) => rows?[cc];
    String text(db.Country c) => countryName(c.code, c.name, widget.translator.language);
    String langs(db.Country c) => c.languages.join(', ');
    String currencies(db.Country c) => [
          for (final m in c.currencies)
            (m['nom'] ?? m['code'] ?? '').toString()
        ].join(', ');
    String area(db.Country c) => c.area == null
        ? '-'
        : '${formatInt(c.area!.round(), widget.translator.language)} km\u00b2';
    String callingCodes(db.Country c) => c.callingCodes.join(' ');
    final fields = <String, String Function(db.Country)>{
      'country-name': text,
      'country-population': (c) =>
          c.population == null ? '-' : formatInt(c.population!, widget.translator.language),
      'country-languages': langs,
      'country-currencies': currencies,
      'country-area': area,
      'country-calling-codes': callingCodes,
    };
    final known = [
      for (final cc in _selectedCountries)
        if (country(cc) != null) country(cc)!
    ];
    final bodyStyle = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      /* the thumb tells the part of the wide table out of the window:
         the bar slides the columns, without it a country added on the
         right looked cut with no way back */
      child: Scrollbar(
        controller: _countryScroll,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _countryScroll,
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.all(color: line, width: 0.5),
            children: [
              for (final e in fields.entries)
                TableRow(children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    child: Text(widget.translator(e.key), style: labelStyle),
                  ),
                  for (final c in known)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      child: Text(e.value(c), style: bodyStyle),
                    ),
                ]),
            ],
          ),
        ),
      ),
    );
  }


  /* the bubble follows the mouse like the tooltip of the web: the text
     recomputes under the pointer, nothing shows over the parts without
     information, leaving the map closes the bubble; a bubble pinned by
     a tap stays put until its timer ends */
  /* the type of the hover event lives in package:flutter/gestures,
     not exported by material.dart on every platform: the position
     arrives plain, without naming the event */
  void _handleHover(Offset global, bool light) {
    if (_bubbleTimer != null) return;
    final box = _tapBox();
    if (box == null) return;
    _showBubble(global, _infoAt(box.globalToLocal(global), box.size, light),
        light);
  }

  /* point in a polygon: classic ray casting */
  bool _pointInPolygon(double px, double py, Float32List pts) {
    var inside = false;
    var j = 0;
    for (var i = 0; i + 1 < pts.length; i += 2) {
      final xi = pts[i], yi = pts[i + 1];
      final xj = pts[j], yj = pts[j + 1];
      if (((yi > py) != (yj > py)) &&
          (px < (xj - xi) * (py - yi) / (yj - yi) + xi)) {
        inside = !inside;
      }
      j = i;
    }
    return inside;
  }

  /* the status word of a hovered point: the layer tells it first ( the
     capitals, the prefectures, the sub-prefectures ), the name of the
     town answers for the layers without a status */
  String? _statusOf(String layer, String name) {
    if (layer == 'capitals') return widget.translator('status-capital');
    if (layer == 'prefecture-seats') return widget.translator('status-prefecture');
    if (layer == 'sub-prefectures') {
      return widget.translator('status-sub-prefecture');
    }
    final byName = _statusNames[name];
    return byName == null ? null : widget.translator(byName);
  }

  /* the population of a hovered point: the point carries it ( pop= )
     or the town of the same name does */
  int? _pointPop(db.NamedPoint v) {
    if (v.info.startsWith('pop=')) {
      final n = int.tryParse(v.info.substring(4));
      if (n != null && n > 0) return n;
    }
    return _townPops[v.name];
  }

  /* the rich bubble of a city, like the tooltips of the web: the name
     in bold, the status of the point, the population rounded to the
     thousand and grouped the way of the display language */
  Widget _cityBubble(String name, String? status, int? pop, bool light) {
    final color = light ? const Color(0xfff1f3f5) : const Color(0xff212529);
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          if (status != null)
            Text(status, style: TextStyle(fontSize: 12, color: color)),
          if (pop != null)
            Text(populationLabel(pop, widget.translator.language),
                style: TextStyle(fontSize: 12, color: color)),
        ]);
  }

  /* the bubble of a station, like the tooltip of the web site: the
     name in bold and the pills of its lines, each pill wears the
     colour of its line and its badge, the text turns dark on the
     bright colours ( the yellow of the line 1 ) and stays white on
     the dark ones */
  Widget? _stationBubble(String name, String info, bool light) {
    final pills = <Widget>[];
    for (final raw in info.split(',')) {
      final line = _transportLines[raw.trim()];
      if (line == null) continue;
      final dark = line.color.computeLuminance() > 0.5;
      pills.add(Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
              color: line.color,
              borderRadius: BorderRadius.circular(9)),
          child: Text(line.badge,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: dark
                      ? const Color(0xff212529)
                      : Colors.white))));
    }
    if (pills.isEmpty) return null;
    final color = light ? const Color(0xfff1f3f5) : const Color(0xff212529);
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          const SizedBox(height: 4),
          Wrap(spacing: 4, runSpacing: 4, children: pills),
        ]);
  }

  MapSettings _settings(bool light) {
    final r = widget.map == 'france'
        ? franceSettings(light)
        : widget.map == 'european-union'
            ? unionSettings(light)
            : worldSettings(light, worldStyles[_worldStyle], _equalEarth);
    if (widget.map == 'france' &&
        _frame != null &&
        overseasFrames.containsKey(_frame)) {
      final c = overseasFrames[_frame]!;
      return MapSettings(r.layers, r.points, r.labelsMinZoom, c);
    }
    return r;
  }

  /* only the visible layers and points: the settings dialog hides a
     whole group, the map redraws */
  Map<String, db.GeoLayer> _visibleLayers() {
    final m = <String, db.GeoLayer>{};
    _layers?.forEach((key, layer) {
      if (!groupVisible(widget.map, key, _groups)) return;
      /* the four transport buttons of the France card share their
         layers, the Metro button of the Union card borrows them: a
         line stays only when the family of its code burns among the
         lit groups */
      if ((widget.map == 'france' || widget.map == 'european-union') &&
          (key == 'paris' || key == 'city-transports')) {
        final kept = <db.GeoFeature>[
          for (final f in layer.features)
            if (_transportOn(f.label)) f
        ];
        if (kept.isNotEmpty) m[key] = db.GeoLayer(kept);
        return;
      }
      m[key] = layer;
    });
    return m;
  }

  /* the layers of the painter: the lit ones alone; the world keeps
     its continents when the Frontières switch sleeps ( the stroke
     alone follows the switch ), its rivers and high-speed lines
     answer their buttons. The lot 152 passed every layer of the
     world to the painter: the borrowed fleuves and lgv drew at every
     click of their chips and the buttons changed nothing */
  Map<String, db.GeoLayer> _painterLayers() {
    final shown = _visibleLayers();
    if (widget.map == 'world') {
      final borders = _layers?['borders'];
      if (borders != null) shown['borders'] = borders;
    }
    /* lot 295: the states of the Union keep their outline when their
       buttons sleep: the painter draws the plain stroke of 2.2
       pixels, the tinted group lit draws as before */
    if (widget.map == 'european-union') {
      _layers?.forEach((key, layer) {
        if (key.startsWith('members-') || key.startsWith('others-')) {
          shown[key] = layer;
        }
      });
    }
    return shown;
  }

  /* a transport record answers when the family of its code burns:
     the code lives before the pipe of the label, the stations carry
     the codes of their lines behind the commas of the info */
  bool _transportOn(String label) {
    final k = label.indexOf('|');
    final family =
        transportGroupOf(k < 0 ? label : label.substring(0, k));
    /* the Union card borrows the layers of the France card for its
       Metro button alone: the other families have no button there */
    if (widget.map == 'european-union') return family == 'metro';
    return _groups[family] ?? true;
  }

  Map<String, List<db.NamedPoint>> _visiblePoints() {
    final m = <String, List<db.NamedPoint>>{};
    _points?.forEach((key, list) {
      if (!groupVisible(widget.map, key, _groups)) return;
      /* a station stays when one of the families of its lines burns
         ( the Metro button of the Union card keeps the metro ones ) */
      if ((widget.map == 'france' || widget.map == 'european-union') &&
          (key == 'stations' || key == 'paris-stations')) {
        final kept = <db.NamedPoint>[
          for (final v in list)
            if (v.info.split(',').any((c) => _transportOn(c.trim()))) v
        ];
        if (kept.isNotEmpty) m[key] = kept;
        return;
      }
      m[key] = list;
    });
    if (widget.map == 'world' && m.containsKey('cities')) {
      m['cities'] = m['cities']!
          .where((v) => !_hiddenCities.contains(v.name))
          .toList();
    }
    return m;
  }

  Widget _settingsButton() => IconButton(
        tooltip: widget.translator('settings-map'),
        icon: const Icon(Icons.tune),
        onPressed: _openSettings,
      );

  /* the chips of the legend of the web above the map: one toggle per
     group of layers, the very switches of the settings dialog, the
     pressed chip lights its group, everything persists at once */
  Widget _layerChips() => Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final e
              in (cardGroups[widget.map] ?? const <String, CardGroup>{})
                  .entries) ...[
            FilterChip(
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              showCheckmark: false,
              labelPadding: const EdgeInsets.symmetric(horizontal: 8),
              label: Text(widget.translator(e.value.title),
                  style: const TextStyle(fontSize: 12)),
              selected: _groups[e.key] ?? true,
              onSelected: (value) {
                writeVisibility(widget.map, e.key, value);
                setState(() => _groups[e.key] = value);
                /* a switched-on night, sun, moon or clocks brings
                   the minute back */
                _armMinute();
              },
            ),
            /* the line breaks of the legend: one block per line, the
               groups of cardGroupBreaks close theirs */
            if ((cardGroupBreaks[widget.map] ?? const <String>{})
                .contains(e.key))
              const SizedBox(width: double.infinity, height: 0),
          ],
        ],
      );

  /* the zoom of the buttons, like the ue-zoom-ui of the web: the
     scale grows and shrinks around the center of the box, the point
     under the eye stays under the eye; the InteractiveViewer keeps
     the value within its own bounds */
  void _zoomBy(double factor) {
    final box = _tapBox();
    if (box == null) return;
    final c = box.size.center(Offset.zero);
    final s = (_transformation.value.getMaxScaleOnAxis() * factor)
        .clamp(0.8, 200.0);
    _transformation.value = Matrix4.identity()
      ..translate(c.dx, c.dy)
      ..scale(s)
      ..translate(-c.dx, -c.dy);
  }

  /* lot 295: the window resized, the fit of the map moved with it:
     the point of the plane under the eye stays under the eye, the
     matrix re-anchors on the new fit instead of letting the drawing
     drift to a corner; the set of the controller waits for the end
     of the frame, the build never mutates it in flight */
  void _reanchor(Size oldSize, Size newSize, Rect b) {
    if (!mounted) return;
    final oldFit = mapFit(b, oldSize);
    final newFit = mapFit(b, newSize);
    final ratio = oldFit.scale / newFit.scale;
    if (ratio == 1.0 && oldFit.dx == newFit.dx && oldFit.dy == newFit.dy) {
      return;
    }
    final m = _transformation.value;
    final s0 = m.getMaxScaleOnAxis();
    final t0 = m.getTranslation();
    final s1 = (s0 * ratio).clamp(0.8, 200.0);
    /* screen = s * ( fit * point ) + t: the scale eats the ratio of
       the two fits, the translation keeps the origin of the plane
       under the same pixel */
    final next = Matrix4.identity()
      ..setEntry(0, 0, s1)
      ..setEntry(1, 1, s1)
      ..setEntry(0, 3, s0 * oldFit.dx + t0.x - s1 * newFit.dx)
      ..setEntry(1, 3, s0 * oldFit.dy + t0.y - s1 * newFit.dy);
    setState(() => _transformation.value = next);
  }

  /* the scale bar and the zoom level, bottom right of the three
     maps: the vertical degrees of the countries and the 360 degrees
     of the equator of the world give the kilometres of one screen
     pixel, the bar keeps a round distance within ninety pixels; the
     panel listens to the transformation alone, it rebuilds itself on
     the zoom and never wakes the painter of the map */
  Widget _mapScale(Size size, bool light, MapSettings settings) {
    /* the colours of the tap bubble: a dark panel on the light theme,
       a light panel on the dark theme, readable over every map */
    final panel = light ? const Color(0xd9212529) : const Color(0xd9f1f3f5);
    final fg = light ? const Color(0xfff1f3f5) : const Color(0xff212529);
    return AnimatedBuilder(
        animation: _transformation,
        builder: (context, _) {
          final zoom = _transformation.value.getMaxScaleOnAxis();
          final b = settings.bounds;
          final fit = mapFit(b, size);
          /* one plane unit: a degree of latitude on the countries, the
             whole equator spread over the width of the world; the
             bar and the gates of the layers read the same helper */
          final kmPerPx =
              kmPerPixel(widget.map, b, fit.scale, zoom);
          final dist = scaleDistance(kmPerPx);
          final px = (dist / kmPerPx).roundToDouble();
          final label = scaleLabel(dist);
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
                color: panel, borderRadius: BorderRadius.circular(6)),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('×${zoom.toStringAsFixed(1)}',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: fg)),
                  const SizedBox(height: 3),
                  Container(
                      height: 2, width: px.clamp(8.0, 120.0), color: fg),
                  const SizedBox(height: 2),
                  Text(label, style: TextStyle(fontSize: 9, color: fg)),
                ]),
          );
        });
  }

  /* the settings dialog of the map, like on the web: every switch
     lights or dims a group, the world picks its style; every change
     persists at once in the preferences */
  Future<void> _openSettings() async {
    await mapSettingsDialog(
        context, widget.map, _groups, _worldStyle, _worldCenter, _conflicts,
        onChanged: (group, value) {
      writeVisibility(widget.map, group, value);
      setState(() => _groups[group] = value);
      /* a switched-on night, sun, moon or clocks brings the minute
         back */
      _armMinute();
    }, onStyleChanged: (style) {
      writeWorldStyle(style);
      setState(() => _worldStyle = style);
    }, onCenterChanged: (center) {
      writeWorldCenter(center);
      setState(() => _worldCenter = center);
    }, onConflictsChanged: (conflicts) {
      writeDisputed(conflicts);
      setState(() => _conflicts = {...conflicts});
    }, onPickCities: () async {
      await worldCitiesDialog(context, worldCities, _hiddenCities,
          (updated) {
        writeHiddenCities(updated);
        setState(() => _hiddenCities = {...updated});
      });
    });
  }

  /* the clocks of the marked cities at the chosen instant, like the
     web table: the visible cities sorted west to east then north to
     south, the real IANA zone of each city, the longitude estimate as
     a fallback marked with a tilde; the row stops at fifty clocks,
     the rest counts itself in a last cell, the fifteen hundred
     widgets rebuilt every minute weighed on the weak machines */
  static const _maxClocks = 50;
  List<Widget> _cityClocks() {
    final cities = (_visiblePoints()['cities'] ?? const <db.NamedPoint>[])
        .toList()
      ..sort((a, b) {
        final ra = ((a.x - _worldCenter + 540) % 360) - 180;
        final rb = ((b.x - _worldCenter + 540) % 360) - 180;
        if ((ra - rb).abs() > 1e-9) return ra.compareTo(rb);
        return b.y.compareTo(a.y);
      });
    final rest = cities.length - _maxClocks;
    final shown = rest > 0 ? cities.sublist(0, _maxClocks) : cities;
    final nameColor =
        Theme.of(context).textTheme.bodySmall?.color ?? const Color(0xff495057);
    return [
      for (final v in shown)
        () {
          final c = cityClock(v.name, v.info, v.x, _time);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(v.name,
                  style: TextStyle(fontSize: 11, color: nameColor)),
              Text(
                  '${c.estimated ? '~' : ''}'
                  '${formatClock(c.time.hour, c.time.minute)}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              Text(gmtLabel(c.offset),
                  style: TextStyle(fontSize: 11, color: nameColor)),
            ],
          );
        }(),
      if (rest > 0)
        Text(widget.translator('clocks-plus').replaceFirst('{n}', '$rest'),
            style: TextStyle(fontSize: 11, color: nameColor)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_layers == null) {
      return const Center(child: MockSpinner(size: 28));
    }
    final light = Theme.of(context).brightness == Brightness.light;
    final settings = _settings(light);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (widget.map == 'france')
        Row(children: [
          Expanded(
              child: Wrap(spacing: 6, runSpacing: 4, children: [
            ChoiceChip(
              label: Text(widget.translator('metropolitan')),
              selected: _frame == null,
              onSelected: (_) => setState(() {
                _frame = null;
                _transformation.value = Matrix4.identity();
              }),
            ),
            for (final name in overseasFrames.keys)
              ChoiceChip(
                label: Text(name),
                selected: _frame == name,
                onSelected: (_) => setState(() {
                  _frame = name;
                  _transformation.value = Matrix4.identity();
                }),
              ),
          ])),
          _settingsButton(),
        ]),
      if (widget.map == 'france') const SizedBox(height: 8),
      if (widget.map == 'world') ...[
        Row(children: [
          Expanded(
            /* the sun slider says its name ( lot 151 ), the value
               already reads the hour */
            child: Semantics(
              label: widget.translator('time'),
              child: Slider(
              value:
                  (_time.hour * 2 + (_time.minute >= 30 ? 1 : 0)).toDouble(),
              min: 0,
              max: 47,
              divisions: 48,
              label:
                  '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}',
              onChanged: (double v) {
                final base = DateTime(_time.year, _time.month, _time.day);
                setState(() {
                  _pinnedTime = true;
                  _time = base.add(Duration(minutes: (v * 30).round()));
                });
                _armMinute();
              },
            ),
            ),
          ),
          /* the clock bar of the web: the half-hour slider, the time,
             the day one step back, the date alone, the day one step
             forward, the reset to now, the settings */
          Text(_time.toString().substring(11, 16)),
          IconButton(
            tooltip: widget.translator('day-prev'),
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() {
              _pinnedTime = true;
              _time = DateTime(_time.year, _time.month, _time.day - 1,
                  _time.hour, _time.minute);
              _armMinute();
            }),
          ),
          Text('${_time.day}/${_time.month}'),
          IconButton(
            tooltip: widget.translator('day-next'),
            icon: const Icon(Icons.chevron_right),
            onPressed: () => setState(() {
              _pinnedTime = true;
              _time = DateTime(_time.year, _time.month, _time.day + 1,
                  _time.hour, _time.minute);
              _armMinute();
            }),
          ),
          IconButton(
            tooltip: widget.translator('now'),
            icon: const Icon(Icons.restore),
            onPressed: () => setState(() {
              _pinnedTime = false;
              _time = DateTime.now();
              _armMinute();
            }),
          ),
          _settingsButton(),
        ]),
        if ((_groups['horloges'] ?? false))
          /* its own paint layer: the row redraws alone on its minute
             tick, the map above keeps its raster */
          RepaintBoundary(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
              /* the Wrap sizes itself to its content, the alignment
                 only centers the clocks inside that width: the Center
                 takes the whole width of the window instead, without
                 any widthFactor the block centers itself on the page
                 ( a widthFactor of one shrank the Center to its
                 child and the clocks sat on the left edge ) */
              child: Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 4,
                  children: [for (final cell in _cityClocks()) cell],
                ),
              ),
            ),
          ),
      ],
      if (widget.map == 'european-union')
        /* the buttons of the web above the map: the zoom in, the zoom
           out, the reset of the frame, then the settings; the full
           window button of the web lives in the title bar, the whole
           screen is one navigation away */
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          IconButton(
            tooltip: widget.translator('zoom-in'),
            icon: const Icon(Icons.zoom_in),
            onPressed: () => _zoomBy(1.6),
          ),
          IconButton(
            tooltip: widget.translator('zoom-out'),
            icon: const Icon(Icons.zoom_out),
            onPressed: () => _zoomBy(1 / 1.6),
          ),
          IconButton(
            tooltip: widget.translator('frame-reset'),
            icon: const Icon(Icons.filter_center_focus),
            onPressed: () =>
                setState(() => _transformation.value = Matrix4.identity()),
          ),
          _settingsButton(),
        ]),
      /* the legend chips of the web, right above the map of the three
         cards */
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _layerChips(),
      ),
      Expanded(
        child: LayoutBuilder(builder: (context, constraints) {
          final h = constraints.maxWidth /
              (widget.map == 'world' ? (_equalEarth ? eeAspect : 2.0) : 1.6);
          /* lot 295: a resize of the window changes the fit of the
             map: the frame ends, then the matrix re-anchors on the
             new fit so the zoomed view stays under the eye */
          final canvasSize = Size(constraints.maxWidth, h);
          final previousSize = _lastCanvasSize;
          if (previousSize != null &&
              (previousSize.width != canvasSize.width ||
                  previousSize.height != canvasSize.height)) {
            WidgetsBinding.instance.addPostFrameCallback(
                (_) => _reanchor(previousSize, canvasSize, settings.bounds));
          }
          _lastCanvasSize = canvasSize;
          return Stack(children: [
            Positioned.fill(
                child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: InteractiveViewer(
              transformationController: _transformation,
              minScale: 0.8,
              maxScale: 200,
              child: MouseRegion(
                /* the bubble follows the mouse and closes when the
                   pointer leaves the map, like the tooltip of the web */
                onHover: (e) => _handleHover(e.position, light),
                onExit: (_) => _hideBubble(),
                child: GestureDetector(
                  key: _tapKey,
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _handleTap(d.globalPosition, light),
                  child: RepaintBoundary(
                  /* the canvas tells its name to the screen readers
                     ( lot 151 ), the chips and the buttons around keep
                     their own voice */
                  child: Semantics(
                      /* lot 151: the map id monde keeps its historical
                         name, its glossary key reads world */
                      label: widget.translator(
                          'app-${widget.map == 'world' ? 'world' : widget.map}'),
                      image: true,
                      child: CustomPaint(
                  size: Size(constraints.maxWidth, h),
                  painter: MapPainter(
                      widget.map,
                      /* the lit layers alone reach the painter; the
                         world keeps its continents when the borders
                         are switched off ( the stroke alone follows
                         the switch ), its fleuves and lgv answer
                         their buttons ( lot 153 ) */
                      _painterLayers(),
                      _visiblePoints(),
                      settings,
                      _transformation,
                      light ? const Color(0xff212529) : const Color(0xfff1f3f5),
                      _time,
                      light,
                      worldStyle: worldStyles[_worldStyle],
                      worldNight: _groups['nuit'] ?? true,
                      worldSun: _groups['soleil'] ?? true,
                      worldMoon: _groups['lune'] ?? true,
                      worldGrid: _groups['grille'] ?? true,
                      worldTz: _groups['fuseaux'] ?? true,
                      worldEqualEarth: _equalEarth,
                      worldConflicts: _conflicts,
                      worldBorders: _groups['borders'] ?? true,
                      euMembers: _groups['members'] ?? true,
                      euOthers: _groups['others'] ?? true,
                      /* lot 296: the ring of a station answers the pills
                         its bubble shows, never a code no line owns */
                      transportCodes: _transportLines.isEmpty
                          ? null
                          : _transportLines.keys.toSet(),
                      center: _worldCenter),
                  ),
                  ),
                  ),
                ),
              ),
            ),
            )),
            /* the strips of the rulers pin themselves to the edges of
               the window ( lot 153 ): they used to live inside the
               rectangle of the globe and the first zoom threw them out
               of the frame; they overlay the map in screen pixels and
               never catch the pointer */
            if (widget.map == 'world' && (_groups['regles'] ?? true))
              Positioned.fill(
                  child: IgnorePointer(
                      child: CustomPaint(
                          painter: MapRulerPainter(
                              settings.bounds,
                              _transformation,
                              light
                                  ? const Color(0xff212529)
                                  : const Color(0xfff1f3f5),
                              light: light,
                              equalEarth: _equalEarth,
                              center: _worldCenter)))),
            Positioned(
              right: 10,
              bottom: 10,
              child: IgnorePointer(
                  child: _mapScale(
                      Size(constraints.maxWidth, h), light, settings)),
            ),
          ]);
        }),
      ),
      /* the table of the countries chosen by their clicks, under the
         plan of the cards of the Union and of the world */
      if ((widget.map == 'european-union' || widget.map == 'world') &&
          _selectedCountries.isNotEmpty)
        _countryTable(),
    ]);
  }
}