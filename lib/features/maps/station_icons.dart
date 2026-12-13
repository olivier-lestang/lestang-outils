/* The station icons of the transport maps (lot 294).

   The 18 icons are the vector SVG files committed under
   tools/maps/station-icons/ (English file names, one per icon key) and
   listed as assets in pubspec.yaml. They are loaded once per run by
   ensureStationIcons() and rendered as vectors by the small built-in
   reader below (circle / rect / path with M L H V C Z, one
   translate+scale group), so the antialiasing is native at every zoom:
   every paint carries isAntiAlias and a vector picture stays crisp at
   any scale. No PNG, no rasterisation step, nothing generated. */

import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

import 'map_settings.dart' show transportGroupOf;

/// Folder of the svg assets (listed under flutter assets in pubspec.yaml).
const String stationIconAssetDir = 'tools/maps/station-icons';

/// Side of the viewBox every icon is drawn on ("0 0 24 24").
const double stationIconViewBox = 24.0;

/// The 18 icon keys: metro, transilien, tramway, cable, funicular, lgv,
/// each with a -dark variant; metro / transilien / tramway also carry a
/// -transfer variant (double ring). Keep in sync with
/// tools/maps/station-icons/ (the CI --check of extract_station_icons.py
/// enforces it).
const List<String> kStationIconKeys = <String>[
  'cable',
  'cable-dark',
  'funicular',
  'funicular-dark',
  'lgv',
  'lgv-dark',
  'metro',
  'metro-dark',
  'metro-transfer',
  'metro-transfer-dark',
  'transilien',
  'transilien-dark',
  'transilien-transfer',
  'transilien-transfer-dark',
  'tramway',
  'tramway-dark',
  'tramway-transfer',
  'tramway-transfer-dark',
];

/// Screen side of a station icon, in px at any zoom.
const double stationIconSizePx = 16.0;

/// The point layers drawn as icons instead of dots. They appear at the
/// same distance as the lines they belong to (their gates are the ones
/// of the matching line layers).
const Set<String> stationIconPointKeys = <String>{'stations', 'paris-stations', 'lgv-stations'};

/// The types that own a transfer variant (double ring).
const Set<String> _transferTypes = <String>{'metro', 'transilien', 'tramway'};

/// The icon key of a station from the codes of its lines: the info field,
/// comma separated, each code stops at the pipe. Priority metro >
/// transilien > tramway > cable > funicular; a station served by at
/// least two distinct lines gets the transfer variant when its type
/// owns one ( two families or two lines of the same one: Republique
/// and Chatelet own the ring as much as a RER crossing ). Inside "others", a code starting with 'f' is a funicular,
/// the rest walks with the cables. When [knownCodes] is given, only
/// the codes of drawn lines count ( the pills the bubble of the
/// station shows, lot 296 ): a code no line layer owns never builds
/// a phantom correspondence. Returns null when there is no code
/// (the painter then falls back on the plain dot).
String? stationIconKey(String info, bool light, {Set<String>? knownCodes}) {
  const rank = <String, int>{
    'metro': 0,
    'transilien': 1,
    'tramway': 2,
    'cable': 3,
    'funicular': 4,
  };
  String? best;
  final families = <String>{};
  final codes = <String>{};
  for (final raw in info.split(',')) {
    var code = raw.trim();
    final k = code.indexOf('|');
    if (k >= 0) code = code.substring(0, k);
    if (code.isEmpty) continue;
    if (knownCodes != null && knownCodes.isNotEmpty && !knownCodes.contains(code)) {
      continue;
    }
    codes.add(code.toLowerCase());
    var family = transportGroupOf(code);
    if (family == 'others') {
      family = code.toLowerCase().startsWith('f') ? 'funicular' : 'cable';
    }
    families.add(family);
    if (best == null || rank[family]! < rank[best]!) best = family;
  }
  if (best == null) return null;
  var key = best;
  if (codes.length >= 2 && _transferTypes.contains(best)) key += '-transfer';
  if (!light) key += '-dark';
  return key;
}

/// The icon key of an lgv-stations point (the layer carries no line codes).
String lgvStationIconKey(bool light) => light ? 'lgv' : 'lgv-dark';

final Map<String, ui.Picture> _stationIconPictures = <String, ui.Picture>{};

/// Loads and renders every icon once; called when a map loads. An icon
/// that fails to parse is skipped, the painter then falls back on the
/// plain dot for it.
Future<void> ensureStationIcons() async {
  if (_stationIconPictures.length == kStationIconKeys.length) return;
  await Future.wait(<Future<void>>[
    for (final key in kStationIconKeys)
      rootBundle.loadString('$stationIconAssetDir/$key.svg').then((String svg) {
        try {
          _stationIconPictures[key] = renderStationIconSvg(svg);
        } catch (_) {
          // unreadable icon: keep the dot fallback for this key
        }
      }),
  ]);
}

/// Draws the icon [key] centered at [center] (plane units) with the half
/// side [halfSide]. The picture is vector, so it stays antialiased at
/// any zoom. Returns false when the icon is not rendered yet, so the
/// painter can fall back on the dot.
bool drawStationIcon(ui.Canvas canvas, String key, ui.Offset center, double halfSide) {
  final ui.Picture? picture = _stationIconPictures[key];
  if (picture == null) return false;
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(halfSide * 2 / stationIconViewBox);
  canvas.drawPicture(picture);
  canvas.restore();
  return true;
}

// ---------- the tiny svg reader ----------

final RegExp _tagRe = RegExp(r'<(/?)([a-zA-Z]+)([^>]*)>');
final RegExp _attrRe = RegExp(r'([a-zA-Z-]+)="([^"]*)"');
final RegExp _numRe = RegExp(r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');
final RegExp _tokenRe = RegExp(r'[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?|[a-zA-Z]');
final RegExp _transformRe = RegExp(r'([a-zA-Z]+)\(([^)]*)\)');
final RegExp _letterRe = RegExp(r'[a-zA-Z]');

Map<String, String> _attrs(String tag) {
  final out = <String, String>{};
  for (final m in _attrRe.allMatches(tag)) {
    out[m[1]!] = m[2]!;
  }
  return out;
}

ui.Color _svgColor(String s) {
  if (s.length == 4) {
    final v = int.parse(s.substring(1), radix: 16);
    final r = (v >> 8) & 0xF, g = (v >> 4) & 0xF, b = v & 0xF;
    return ui.Color.fromARGB(0xFF, r * 0x11, g * 0x11, b * 0x11);
  }
  final v = int.parse(s.substring(1), radix: 16);
  return ui.Color.fromARGB(0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF);
}

/// Parses the path data of the icons: absolute and relative M L H V C Z.
/// Any other command fails loud (the CI --check rejects such a file).
ui.Path _svgPath(String d) {
  final path = ui.Path();
  final tokens = _tokenRe.allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  double x = 0, y = 0;
  String? cmd;
  double num() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    final t = tokens[i];
    if (_letterRe.hasMatch(t)) {
      cmd = t;
      i++;
      if (cmd == 'Z' || cmd == 'z') {
        path.close();
        cmd = null;
        continue;
      }
    }
    if (cmd == null) throw ArgumentError('path starts with a coordinate: $d');
    final rel = cmd.toLowerCase() == cmd;
    switch (cmd.toUpperCase()) {
      case 'M':
      case 'L':
        final nx = num(), ny = num();
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        if (cmd.toUpperCase() == 'M') {
          path.moveTo(x, y);
          cmd = rel ? 'l' : 'L'; // the pairs after a moveto are lineto
        } else {
          path.lineTo(x, y);
        }
        break;
      case 'H':
        final nx = num();
        x = rel ? x + nx : nx;
        path.lineTo(x, y);
        break;
      case 'V':
        final ny = num();
        y = rel ? y + ny : ny;
        path.lineTo(x, y);
        break;
      case 'C':
        final x1 = num(), y1 = num(), x2 = num(), y2 = num(), nx = num(), ny = num();
        path.cubicTo(
          rel ? x + x1 : x1,
          rel ? y + y1 : y1,
          rel ? x + x2 : x2,
          rel ? y + y2 : y2,
          rel ? x + nx : nx,
          rel ? y + ny : ny,
        );
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        break;
      default:
        throw ArgumentError('unsupported path command $cmd in $d');
    }
  }
  return path;
}

/// Draws one shape: fill first, then the stroke. Every paint carries
/// isAntiAlias, that is the antialiasing of the icons.
void _drawShape(ui.Canvas canvas, ui.Path path, Map<String, String> at) {
  final fill = at['fill'];
  if (fill != null && fill != 'none') {
    canvas.drawPath(
      path,
      ui.Paint()
        ..isAntiAlias = true
        ..style = ui.PaintingStyle.fill
        ..color = _svgColor(fill),
    );
  }
  final stroke = at['stroke'];
  if (stroke != null && stroke != 'none') {
    final cap = at['stroke-linecap'];
    final join = at['stroke-linejoin'];
    canvas.drawPath(
      path,
      ui.Paint()
        ..isAntiAlias = true
        ..style = ui.PaintingStyle.stroke
        ..color = _svgColor(stroke)
        ..strokeWidth = double.tryParse(at['stroke-width'] ?? '') ?? 1.0
        ..strokeCap = cap == 'round'
            ? ui.StrokeCap.round
            : cap == 'square'
                ? ui.StrokeCap.square
                : ui.StrokeCap.butt
        ..strokeJoin = join == 'round'
            ? ui.StrokeJoin.round
            : join == 'bevel'
                ? ui.StrokeJoin.bevel
                : ui.StrokeJoin.miter,
    );
  }
}

/// Renders one icon svg (viewBox 0 0 24 24) into a vector picture.
/// Supported elements: svg, g (one translate+scale transform), title,
/// circle, rect (with rx), path (M L H V C Z, absolute or relative).
ui.Picture renderStationIconSvg(String svg) {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  for (final m in _tagRe.allMatches(svg)) {
    final closing = m[1] == '/';
    final tag = m[2]!;
    final rest = m[3]!;
    if (tag == 'svg' || tag == 'title' || tag == 'desc') continue;
    if (tag == 'g') {
      if (closing) {
        canvas.restore();
        continue;
      }
      canvas.save();
      final t = _attrs(rest)['transform'] ?? '';
      for (final tm in _transformRe.allMatches(t)) {
        final name = tm[1]!;
        final args = _numRe.allMatches(tm[2]!).map((a) => double.parse(a[0]!)).toList();
        if (name == 'translate') {
          canvas.translate(args.isNotEmpty ? args[0] : 0.0, args.length > 1 ? args[1] : 0.0);
        } else if (name == 'scale') {
          final s = args.isNotEmpty ? args[0] : 1.0;
          canvas.scale(s, args.length > 1 ? args[1] : s);
        } else {
          throw ArgumentError('unsupported transform $name');
        }
      }
      continue;
    }
    if (closing) continue;
    final at = _attrs(rest);
    if (tag == 'circle') {
      final path = ui.Path()
        ..addOval(ui.Rect.fromCircle(
          center: ui.Offset(double.parse(at['cx'] ?? '0'), double.parse(at['cy'] ?? '0')),
          radius: double.parse(at['r'] ?? '0'),
        ));
      _drawShape(canvas, path, at);
    } else if (tag == 'rect') {
      final x = double.parse(at['x'] ?? '0');
      final y = double.parse(at['y'] ?? '0');
      final w = double.parse(at['width'] ?? '0');
      final h = double.parse(at['height'] ?? '0');
      final rx = double.tryParse(at['rx'] ?? '') ?? 0.0;
      final rect = ui.Rect.fromLTWH(x, y, w, h);
      final path = ui.Path()
        ..addRRect(rx > 0 ? ui.RRect.fromRectAndRadius(rect, ui.Radius.circular(rx)) : ui.RRect.fromRectXY(rect, 0, 0));
      _drawShape(canvas, path, at);
    } else if (tag == 'path') {
      _drawShape(canvas, _svgPath(at['d'] ?? ''), at);
    } else {
      throw ArgumentError('unsupported element <$tag>');
    }
  }
  return recorder.endRecording();
}