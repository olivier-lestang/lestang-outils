/* Rasterizer of SVG documents to PNG, written for the favicons of
   the shortcuts: a Dart port of the renderer of tools/make_icon.py
   ( the icon of the application ), widened for the documents of the
   web — every command of a path ( the arcs included ), rects,
   circles, ellipses and polygons, the transforms of the groups,
   solid fills with both fill rules, 4x supersampling, and a PNG
   writer with the standard library alone ( dart:io carries the
   deflate, the crc32 lives here ).
   A favicon is a simple document: what the renderer does not know
   ( text, css, filters ) is skipped; when nothing paints,
   rasterizeSvg answers null and the caller falls back on the
   initial of the name.
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show utf8;
import 'dart:io' show zlib;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset;

/* ---------------- the png writer ---------------- */

/* the crc32 of the PNG chunks, with the standard table */
int _crc32(List<int> data) {
  var c = 0xffffffff;
  for (final b in data) {
    c ^= b;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xedb88320 ^ (c >> 1) : c >> 1;
    }
  }
  return (c ^ 0xffffffff) & 0xffffffff;
}

Uint8List _chunk(String tag, List<int> data) {
  final out = BytesBuilder();
  final t = utf8.encode(tag);
  out.add((ByteData(4)..setUint32(0, data.length, Endian.big)).buffer.asUint8List());
  out.add(t);
  out.add(data);
  final c = _crc32([...t, ...data]);
  out.add((ByteData(4)..setUint32(0, c, Endian.big)).buffer.asUint8List());
  return out.toBytes();
}

/* the PNG of straight RGBA bytes, like the png() of make_icon.py */
/// Encodes raw RGBA pixels as a PNG file.
Uint8List pngBytes(int width, int height, Uint8List rgba) {
  final raw = BytesBuilder();
  final stride = width * 4;
  for (var y = 0; y < height; y++) {
    raw.addByte(0);
    raw.add(rgba.sublist(y * stride, math.min((y + 1) * stride, rgba.length)));
  }
  final ihdr = (ByteData(13)
        ..setUint32(0, width, Endian.big)
        ..setUint32(4, height, Endian.big)
        ..setUint8(8, 8)
        ..setUint8(9, 6))
      .buffer
      .asUint8List();
  final out = BytesBuilder();
  out.add([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  out.add(_chunk('IHDR', ihdr));
  out.add(_chunk('IDAT', zlib.encode(raw.toBytes())));
  out.add(_chunk('IEND', const []));
  return out.toBytes();
}

/* ---------------- colours ---------------- */

/* the handful of named colours a favicon really uses, the format
   defaults to black and none means the element does not paint */
const _named = <String, int>{
  'black': 0xff000000,
  'white': 0xffffffff,
  'silver': 0xffc0c0c0,
  'gray': 0xff808080,
  'grey': 0xff808080,
  'red': 0xffff0000,
  'maroon': 0xff800000,
  'lime': 0xff00ff00,
  'green': 0xff008000,
  'yellow': 0xffffff00,
  'olive': 0xff808000,
  'blue': 0xff0000ff,
  'navy': 0xff000080,
  'teal': 0xff008080,
  'aqua': 0xff00ffff,
  'cyan': 0xff00ffff,
  'magenta': 0xffff00ff,
  'fuchsia': 0xffff00ff,
  'purple': 0xff800080,
  'orange': 0xffffa500,
  'darkred': 0xff8b0000,
  'darkblue': 0xff00008b,
  'darkgreen': 0xff006400,
  'crimson': 0xffdc143c,
  'gold': 0xffffd700,
  'indigo': 0xff4b0082,
  'pink': 0xffffc0cb,
  'salmon': 0xfffa8072,
  'tan': 0xffd2b48c,
  'violet': 0xffee82ee,
  'wheat': 0xfff5deb3,
};

/* the colour of a fill attribute: null means skip the element */
int? _fillColor(String? raw) {
  if (raw == null) return 0xff000000;
  var s = raw.trim().toLowerCase();
  if (s.isEmpty || s == 'none' || s == 'transparent') return null;
  if (s == 'currentcolor') s = 'black';
  if (_named.containsKey(s)) return _named[s];
  double? part(String v) => v.endsWith('%')
      ? 2.55 * (double.tryParse(v.substring(0, v.length - 1)) ?? 0)
      : double.tryParse(v);
  if (s.startsWith('#')) {
    var h = s.substring(1);
    if (h.length == 3 || h.length == 4) {
      h = h.split('').map((c) => c + c).join();
    }
    if (h.length == 6) h += 'ff';
    if (h.length != 8) return null;
    final v = int.tryParse(h, radix: 16);
    if (v == null) return null;
    /* the digits read rrggbbaa, the shape answers aarrggbb */
    return ((v & 0xff) << 24) | (v >> 8);
  }
  final rgb = RegExp(r'^rgba?\(([^)]*)\)$').firstMatch(s);
  if (rgb != null) {
    final a = rgb
        .group(1)!
        .replaceAll('/', ',')
        .split(',')
        .map((v) => v.trim())
        .where((v) => v.isNotEmpty)
        .toList();
    if (a.length < 3) return null;
    final r = part(a[0]), g = part(a[1]), b = part(a[2]);
    var alpha = 255.0;
    if (a.length > 3) {
      final al = part(a[3]) ?? 255;
      alpha = al <= 1 ? al * 255 : al;
    }
    if (r == null || g == null || b == null) return null;
    int c(double v) => math.max(0, math.min(255, v.round()));
    return (c(alpha) << 24) |
        (c(r) << 16) |
        (c(g) << 8) |
        c(b);
  }
  return null;
}

/* ---------------- paths ---------------- */

class _Edge {
  final double y0, y1, x0, x1;
  final int dir;
  const _Edge(this.y0, this.y1, this.x0, this.x1, this.dir);
}

/* the subpaths of one element, each a list of points */
class _Shape {
  final List<List<Offset>> subpaths;
  final int color; /* 0xaarrggbb */
  final double opacity;
  final bool evenOdd;
  const _Shape(this.subpaths, this.color, this.opacity, this.evenOdd);
}

/* a pen walks the commands of a path, the curves become polylines
   ( 32 steps each, like make_icon.py ) */
class _Pen {
  final List<List<Offset>> subpaths = [];
  final List<Offset> _cur = [];
  Offset? _pos, _start, _c1, _q1;

  void _emit(Offset p) {
    _cur.add(p);
    _pos = p;
  }

  void move(Offset p) {
    _flush();
    _cur.add(p);
    _pos = p;
    _start = p;
    _c1 = _q1 = null;
  }

  void line(Offset p) {
    if (_cur.isEmpty) move(p);
    _c1 = _q1 = null;
    _emit(p);
  }

  void cubic(Offset c1, Offset c2, Offset p) {
    if (_cur.isEmpty) move(c1);
    final a = _pos!;
    for (var i = 1; i <= 32; i++) {
      final t = i / 32, u = 1 - t;
      _emit(Offset(
          u * u * u * a.dx + 3 * u * u * t * c1.dx + 3 * u * t * t * c2.dx + t * t * t * p.dx,
          u * u * u * a.dy + 3 * u * u * t * c1.dy + 3 * u * t * t * c2.dy + t * t * t * p.dy));
    }
    _c1 = c2;
    _q1 = null;
  }

  void quad(Offset c, Offset p) {
    if (_cur.isEmpty) move(c);
    final a = _pos!;
    for (var i = 1; i <= 32; i++) {
      final t = i / 32, u = 1 - t;
      _emit(Offset(
          u * u * a.dx + 2 * u * t * c.dx + t * t * p.dx,
          u * u * a.dy + 2 * u * t * c.dy + t * t * p.dy));
    }
    _q1 = c;
    _c1 = null;
  }

  /* the elliptical arc of the A command, sampled on the center
     parametrization ( the standard endpoint to center walk ) */
  void arc(double rx, double ry, double deg, bool large, bool sweep,
      Offset end) {
    if (_cur.isEmpty) move(end);
    final a = _pos!;
    if (rx == 0 || ry == 0 || (a.dx == end.dx && a.dy == end.dy)) {
      line(end);
      return;
    }
    final phi = deg * math.pi / 180;
    final cosP = math.cos(phi), sinP = math.sin(phi);
    final dx = (a.dx - end.dx) / 2, dy = (a.dy - end.dy) / 2;
    final x1p = cosP * dx + sinP * dy;
    final y1p = -sinP * dx + cosP * dy;
    rx = rx.abs();
    ry = ry.abs();
    final lam = x1p * x1p / (rx * rx) + y1p * y1p / (ry * ry);
    if (lam > 1) {
      final s = math.sqrt(lam);
      rx *= s;
      ry *= s;
    }
    final num = rx * rx * ry * ry -
        rx * rx * y1p * y1p -
        ry * ry * x1p * x1p;
    var den = rx * rx * y1p * y1p + ry * ry * x1p * x1p;
    den = den == 0 ? 1 : den;
    var co = math.sqrt(math.max(0, num) / den);
    if (large == sweep) co = -co;
    final cxp = co * rx * y1p / ry;
    final cyp = -co * ry * x1p / rx;
    final cx = cosP * cxp - sinP * cyp + (a.dx + end.dx) / 2;
    final cy = sinP * cxp + cosP * cyp + (a.dy + end.dy) / 2;
    double ang(double ux, double uy, double vx, double vy) {
      final dot = ux * vx + uy * vy;
      final len = math.sqrt((ux * ux + uy * uy) * (vx * vx + vy * vy));
      var t = len == 0 ? 1.0 : dot / len;
      t = math.max(-1.0, math.min(1.0, t));
      var r = math.acos(t);
      if (ux * vy - uy * vx < 0) r = -r;
      return r;
    }

    final th1 = ang(1, 0, (x1p - cxp) / rx, (y1p - cyp) / ry);
    var dth = ang((x1p - cxp) / rx, (y1p - cyp) / ry,
        (-x1p - cxp) / rx, (-y1p - cyp) / ry);
    if (!sweep && dth > 0) dth -= 2 * math.pi;
    if (sweep && dth < 0) dth += 2 * math.pi;
    for (var i = 1; i <= 32; i++) {
      final t = th1 + dth * i / 32;
      _emit(Offset(cx + rx * math.cos(t) * cosP - ry * math.sin(t) * sinP,
          cy + rx * math.cos(t) * sinP + ry * math.sin(t) * cosP));
    }
    _c1 = _q1 = null;
  }

  void close() {
    _flush();
    _pos = _start;
  }

  void _flush() {
    if (_cur.isNotEmpty) {
      subpaths.add(List<Offset>.of(_cur));
      _cur.clear();
    }
  }

  List<List<Offset>> done() {
    _flush();
    return subpaths;
  }
}

/* the commands of a d attribute walked into the pen */
void _walkPath(String d, _Pen pen) {
  final tokens = RegExp(r'([MmLlHhVvCcSsQqTtAaZz])|(-?[\d.]+(?:e[-+]?\d+)?)')
      .allMatches(d.replaceAll(',', ' '));
  String? cmd;
  final args = <double>[];
  Offset pos() => pen._pos ?? Offset.zero;
  Offset rel(double x, double y) => Offset(pos().dx + x, pos().dy + y);
  void run() {
    final a = args;
    if (cmd == null || a.isEmpty) return;
    switch (cmd) {
      case 'M':
        pen.move(Offset(a[0], a[1]));
        break;
      case 'm':
        pen.move(rel(a[0], a[1]));
        break;
      case 'L':
        pen.line(Offset(a[0], a[1]));
        break;
      case 'l':
        pen.line(rel(a[0], a[1]));
        break;
      case 'H':
        pen.line(Offset(a[0], pos().dy));
        break;
      case 'h':
        pen.line(Offset(pos().dx + a[0], pos().dy));
        break;
      case 'V':
        pen.line(Offset(pos().dx, a[0]));
        break;
      case 'v':
        pen.line(Offset(pos().dx, pos().dy + a[0]));
        break;
      case 'C':
        pen.cubic(Offset(a[0], a[1]), Offset(a[2], a[3]), Offset(a[4], a[5]));
        break;
      case 'c':
        pen.cubic(rel(a[0], a[1]), rel(a[2], a[3]), rel(a[4], a[5]));
        break;
      case 'S':
        {
          final c1 = Offset(2 * pos().dx - (pen._c1?.dx ?? pos().dx),
              2 * pos().dy - (pen._c1?.dy ?? pos().dy));
          pen.cubic(c1, Offset(a[0], a[1]), Offset(a[2], a[3]));
          break;
        }
      case 's':
        {
          final c1 = Offset(2 * pos().dx - (pen._c1?.dx ?? pos().dx),
              2 * pos().dy - (pen._c1?.dy ?? pos().dy));
          pen.cubic(c1, rel(a[0], a[1]), rel(a[2], a[3]));
          break;
        }
      case 'Q':
        pen.quad(Offset(a[0], a[1]), Offset(a[2], a[3]));
        break;
      case 'q':
        pen.quad(rel(a[0], a[1]), rel(a[2], a[3]));
        break;
      case 'T':
        {
          final c = Offset(2 * pos().dx - (pen._q1?.dx ?? pos().dx),
              2 * pos().dy - (pen._q1?.dy ?? pos().dy));
          pen.quad(c, Offset(a[0], a[1]));
          break;
        }
      case 't':
        {
          final c = Offset(2 * pos().dx - (pen._q1?.dx ?? pos().dx),
              2 * pos().dy - (pen._q1?.dy ?? pos().dy));
          pen.quad(c, rel(a[0], a[1]));
          break;
        }
      case 'A':
        pen.arc(a[0], a[1], a[2], a[3] != 0, a[4] != 0, Offset(a[5], a[6]));
        break;
      case 'a':
        pen.arc(a[0], a[1], a[2], a[3] != 0, a[4] != 0, rel(a[5], a[6]));
        break;
      case 'Z':
      case 'z':
        pen.close();
        break;
    }
  }

  for (final t in tokens) {
    final letter = t.group(1), number = t.group(2);
    if (letter != null) {
      run();
      cmd = letter;
      args.clear();
    } else if (number != null) {
      args.add(double.parse(number));
    }
  }
  run();
}

/* ---------------- transforms ---------------- */

/* ( a, b, c, d, e, f ) like the matrix of the format */
typedef _Mat = List<double>;

const _ident = <double>[1, 0, 0, 1, 0, 0];

_Mat _mul(_Mat m, _Mat t) => [
      m[0] * t[0] + m[2] * t[1],
      m[1] * t[0] + m[3] * t[1],
      m[0] * t[2] + m[2] * t[3],
      m[1] * t[2] + m[3] * t[3],
      m[0] * t[4] + m[2] * t[5] + m[4],
      m[1] * t[4] + m[3] * t[5] + m[5],
    ];

_Mat _parseTransform(String text) {
  var m = _ident;
  for (final t
      in RegExp(r'(matrix|translate|scale|rotate)\(([^)]*)\)').allMatches(text)) {
    final v = t
        .group(2)!
        .replaceAll(',', ' ')
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .map(double.parse)
        .toList();
    _Mat k;
    if (t.group(1) == 'matrix' && v.length >= 6) {
      k = [v[0], v[1], v[2], v[3], v[4], v[5]];
    } else if (t.group(1) == 'translate' && v.length >= 2) {
      k = [1, 0, 0, 1, v[0], v[1]];
    } else if (t.group(1) == 'translate' && v.isNotEmpty) {
      k = [1, 0, 0, 1, v[0], 0];
    } else if (t.group(1) == 'scale' && v.length >= 2) {
      k = [v[0], 0, 0, v[1], 0, 0];
    } else if (t.group(1) == 'scale' && v.isNotEmpty) {
      k = [v[0], 0, 0, v[0], 0, 0];
    } else if (t.group(1) == 'rotate' && v.isNotEmpty) {
      final a = v[0] * math.pi / 180;
      final co = math.cos(a), si = math.sin(a);
      if (v.length >= 3) {
        final cx = v[1], cy = v[2];
        k = [co, si, -si, co, cx - co * cx + si * cy, cy - si * cx - co * cy];
      } else {
        k = [co, si, -si, co, 0, 0];
      }
    } else {
      continue;
    }
    m = _mul(m, k);
  }
  return m;
}

Offset _apply(_Mat m, Offset p) => Offset(
    m[0] * p.dx + m[2] * p.dy + m[4], m[1] * p.dx + m[3] * p.dy + m[5]);

/* ---------------- parsing ---------------- */

/* the attributes of one tag, lower cased names */
Map<String, String> _attrs(String raw) {
  final out = <String, String>{};
  for (final m
      in RegExp(r'''([\w:.-]+)\s*=\s*(?:"([^"]*)"|'([^']*)')''').allMatches(raw)) {
    out[m.group(1)!.toLowerCase()] = m.group(2) ?? m.group(3) ?? '';
  }
  return out;
}

/* the number of an attribute, with the units stripped */
double? _num(String? raw) {
  if (raw == null) return null;
  final v = double.tryParse(RegExp(r'-?[\d.]+').firstMatch(raw)?.group(0) ?? '');
  return v;
}

/* the elements the subtree walker ignores: their children would
   paint twice or carry metadata, not shapes */
const _ignored = <String>{
  'defs', 'style', 'text', 'title', 'desc', 'script', 'clippath',
  'mask', 'lineargradient', 'radialgradient', 'pattern', 'symbol',
  'metadata',
};

class _Doc {
  final List<_Shape> shapes = [];
  double vx = 0, vy = 0, vw = 24, vh = 24;
}

_Doc _parseDoc(String doc) {
  final d = _Doc();
  final text = doc.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
  final tagRe = RegExp(
      r'''<(/?)([a-zA-Z][\w:.-]*)((?:"[^"]*"|'[^']*'|[^>"\'])*)(/?)>''');
  var ignore = 0;
  final stack = <String>[];
  final mats = <_Mat>[_ident];
  final fills = <String?>[null]; /* the fill of the parent groups */
  final rules = <bool>[false];
  final opacs = <double>[1];

  void addShape(List<List<Offset>> subpaths, int? fill, double opacity,
      bool evenOdd) {
    if (subpaths.isEmpty || fill == null || opacity <= 0) return;
    final m = mats.last;
    d.shapes.add(_Shape(
        subpaths
            .map((sp) => sp.map((p) => _apply(m, p)).toList())
            .where((sp) => sp.length > 2)
            .toList(),
        fill,
        opacity,
        evenOdd));
  }

  for (final t in tagRe.allMatches(text)) {
    final closing = t.group(1) == '/';
    final name = t.group(2)!.toLowerCase();
    final selfClosing = t.group(4) == '/';
    if (ignore > 0) {
      if (closing) {
        ignore--;
      } else if (!selfClosing) {
        ignore++;
      }
      continue;
    }
    if (closing) {
      if (stack.isNotEmpty && stack.last == name) {
        stack.removeLast();
        mats.removeLast();
        fills.removeLast();
        rules.removeLast();
        opacs.removeLast();
      }
      continue;
    }
    final a = _attrs(t.group(3) ?? '');
    if (_ignored.contains(name)) {
      if (!selfClosing) ignore = 1;
      continue;
    }
    switch (name) {
      case 'svg':
        final vb = a['viewbox'];
        if (vb != null) {
          final v = vb
              .split(RegExp(r'[\s,]+'))
              .map(double.tryParse)
              .whereType<double>()
              .toList();
          if (v.length >= 4) {
            d.vx = v[0];
            d.vy = v[1];
            d.vw = v[2] == 0 ? 1 : v[2];
            d.vh = v[3] == 0 ? 1 : v[3];
          }
        } else {
          final w = _num(a['width']), h = _num(a['height']);
          if (w != null && h != null && w > 0 && h > 0) {
            d.vw = w;
            d.vh = h;
          }
        }
        break;
      case 'g':
        stack.add(name);
        mats.add(_mul(mats.last, a['transform'] == null
            ? _ident
            : _parseTransform(a['transform']!)));
        fills.add(a['fill'] ?? fills.last);
        rules.add(a['fill-rule']?.trim().toLowerCase() == 'evenodd');
        final o = _num(a['opacity']) ?? 1;
        opacs.add(opacs.last * o);
        break;
      case 'path':
        {
          final style = _style(a['style']);
          final pen = _Pen();
          _walkPath(a['d'] ?? '', pen);
          addShape(
              pen.done(),
              _fillColor(style['fill'] ?? a['fill'] ?? fills.last),
              (opacs.last) *
                  (_num(style['fill-opacity'] ?? a['fill-opacity']) ?? 1),
              (style['fill-rule'] ?? a['fill-rule'] ?? '')
                      .trim()
                      .toLowerCase() ==
                  'evenodd');
          break;
        }
      case 'rect':
        {
          final style = _style(a['style']);
          final x = _num(a['x']) ?? 0, y = _num(a['y']) ?? 0;
          var w = _num(a['width']) ?? 0, h = _num(a['height']) ?? 0;
          if (w <= 0 || h <= 0) break;
          var rx = _num(a['rx']) ?? _num(a['ry']) ?? 0;
          if (rx * 2 > w) rx = w / 2;
          final k = 0.5523 * rx;
          final pen = _Pen();
          if (rx <= 0) {
            pen.move(Offset(x, y));
            pen.line(Offset(x + w, y));
            pen.line(Offset(x + w, y + h));
            pen.line(Offset(x, y + h));
          } else {
            pen.move(Offset(x + rx, y));
            pen.line(Offset(x + w - rx, y));
            pen.cubic(Offset(x + w - rx + k, y), Offset(x + w, y + rx - k),
                Offset(x + w, y + rx));
            pen.line(Offset(x + w, y + h - rx));
            pen.cubic(Offset(x + w, y + h - rx + k),
                Offset(x + w - rx + k, y + h), Offset(x + w - rx, y + h));
            pen.line(Offset(x + rx, y + h));
            pen.cubic(Offset(x + rx - k, y + h), Offset(x, y + h - rx + k),
                Offset(x, y + h - rx));
            pen.line(Offset(x, y + rx));
            pen.cubic(Offset(x, y + rx - k), Offset(x + rx - k, y),
                Offset(x + rx, y));
          }
          pen.close();
          addShape(
              pen.done(),
              _fillColor(style['fill'] ?? a['fill'] ?? fills.last),
              (opacs.last) *
                  (_num(style['fill-opacity'] ?? a['fill-opacity']) ?? 1),
              (style['fill-rule'] ?? a['fill-rule'] ?? '')
                      .trim()
                      .toLowerCase() ==
                  'evenodd');
          break;
        }
      case 'circle':
      case 'ellipse':
        {
          final style = _style(a['style']);
          final cx = _num(a['cx']) ?? 0, cy = _num(a['cy']) ?? 0;
          final rx = name == 'circle'
              ? (_num(a['r']) ?? 0)
              : (_num(a['rx']) ?? _num(a['ry']) ?? 0);
          final ry = name == 'circle'
              ? rx
              : (_num(a['ry']) ?? _num(a['rx']) ?? 0);
          if (rx <= 0 || ry <= 0) break;
          final pen = _Pen();
          for (var i = 0; i <= 64; i++) {
            final t = 2 * math.pi * i / 64;
            final p = Offset(cx + rx * math.cos(t), cy + ry * math.sin(t));
            if (i == 0) {
              pen.move(p);
            } else {
              pen._emit(p);
            }
          }
          addShape(
              pen.done(),
              _fillColor(style['fill'] ?? a['fill'] ?? fills.last),
              (opacs.last) *
                  (_num(style['fill-opacity'] ?? a['fill-opacity']) ?? 1),
              (style['fill-rule'] ?? a['fill-rule'] ?? '')
                      .trim()
                      .toLowerCase() ==
                  'evenodd');
          break;
        }
      case 'polygon':
      case 'polyline':
        {
          final style = _style(a['style']);
          final pts = (a['points'] ?? '')
              .trim()
              .split(RegExp(r'[\s,]+'))
              .where((s) => s.isNotEmpty)
              .map(double.tryParse)
              .whereType<double>()
              .toList();
          if (pts.length < 6) break;
          final pen = _Pen();
          for (var i = 0; i + 1 < pts.length; i += 2) {
            final p = Offset(pts[i], pts[i + 1]);
            if (i == 0) {
              pen.move(p);
            } else {
              pen._emit(p);
            }
          }
          if (name == 'polygon') pen.close();
          addShape(
              pen.done(),
              _fillColor(style['fill'] ?? a['fill'] ?? fills.last),
              (opacs.last) *
                  (_num(style['fill-opacity'] ?? a['fill-opacity']) ?? 1),
              (style['fill-rule'] ?? a['fill-rule'] ?? '')
                      .trim()
                      .toLowerCase() ==
                  'evenodd');
          break;
        }
    }
  }
  return d;
}

/* the fill of a style attribute, parsed like the css of an icon */
Map<String, String> _style(String? raw) {
  if (raw == null) return const {};
  final out = <String, String>{};
  for (final decl in raw.split(';')) {
    final i = decl.indexOf(':');
    if (i > 0) {
      out[decl.substring(0, i).trim().toLowerCase()] =
          decl.substring(i + 1).trim();
    }
  }
  return out;
}

/* ---------------- rasterization ---------------- */

/* the coverage of one shape at size n, a 0/255 byte mask: the
   scanline fill of make_icon.py, widened with the winding of the
   nonzero rule */
Uint8List _coverage(List<List<Offset>> subpaths, int n, bool evenOdd) {
  final edges = <_Edge>[];
  for (final sp in subpaths) {
    for (var i = 0; i < sp.length; i++) {
      final a = sp[i], b = sp[(i + 1) % sp.length];
      if (a.dy == b.dy) continue;
      edges.add(_Edge(
          math.min(a.dy, b.dy),
          math.max(a.dy, b.dy),
          a.dx,
          b.dx,
          b.dy > a.dy ? 1 : -1));
    }
  }
  final mask = Uint8List(n * n);
  if (edges.isEmpty) return mask;
  final xs = List<double>.filled(edges.length, 0);
  final dirs = List<int>.filled(edges.length, 0);
  for (var row = 0; row < n; row++) {
    final y = row + 0.5;
    var count = 0;
    for (final e in edges) {
      if (e.y0 <= y && y < e.y1) {
        xs[count] = e.x0 + (y - e.y0) * (e.x1 - e.x0) / (e.y1 - e.y0);
        dirs[count] = e.dir;
        count++;
      }
    }
    if (count < 2) continue;
    /* sort the crossings with their direction */
    final order = List<int>.generate(count, (i) => i);
    order.sort((i, j) => xs[i].compareTo(xs[j]));
    final base = row * n;
    if (evenOdd) {
      for (var i = 0; i + 1 < count; i += 2) {
        final a = order[i], b = order[i + 1];
        final lo = math.max(0, (xs[a] + 0.5).toInt());
        final hi = math.min(n, (xs[b] + 0.5).toInt());
        if (hi > lo) mask.fillRange(base + lo, base + hi, 255);
      }
    } else {
      var wind = 0;
      for (var i = 0; i < count; i++) {
        final k = order[i];
        wind += dirs[k];
        if (wind != 0 && i + 1 < count) {
          final lo = math.max(0, (xs[k] + 0.5).toInt());
          final hi = math.min(n, (xs[order[i + 1]] + 0.5).toInt());
          if (hi > lo) mask.fillRange(base + lo, base + hi, 255);
        }
      }
    }
  }
  return mask;
}

/* the answer of the renderer: the png of the document at size ×
   size, null when nothing paints */
/// Rasterizes an SVG document to PNG bytes at [size], null when it
/// fails, when nothing paints or when the document carries more
/// than [maxShapes] shapes ( lot 257 ).
Uint8List? rasterizeSvgToPng(String doc,
    {int size = 64, int maxShapes = 4096}) {
  final d = _parseDoc(doc);
  if (d.shapes.isEmpty) return null;
  /* lot 257: a favicon of a thousand shapes is already a drawing, a
     document that piles more only wants the render to burn the
     machine: it pays its parse, never the render */
  if (d.shapes.length > maxShapes) return null;
  const ss = 4;
  final n = size * ss;
  final scale = n / math.max(d.vw, d.vh);
  final ox = (n - d.vw * scale) / 2 - d.vx * scale;
  final oy = (n - d.vh * scale) / 2 - d.vy * scale;
  final px = Float32List(n * n * 4);
  var painted = false;
  for (final s in d.shapes) {
    final moved = s.subpaths
        .map((sp) => sp.map((p) => Offset(p.dx * scale + ox, p.dy * scale + oy)).toList())
        .toList();
    final mask = _coverage(moved, n, s.evenOdd);
    final alpha = (s.color >> 24) / 255 * s.opacity;
    if (alpha <= 0) continue;
    final r = (s.color >> 16) & 0xff, g = (s.color >> 8) & 0xff, b = s.color & 0xff;
    for (var i = 0; i < mask.length; i++) {
      if (mask[i] == 0) continue;
      painted = true;
      final sa = alpha * mask[i] / 255;
      final o = i * 4;
      final da = px[o + 3];
      final na = sa + da * (1 - sa);
      if (na <= 0) continue;
      px[o] = (r * sa + px[o] * da * (1 - sa)) / na;
      px[o + 1] = (g * sa + px[o + 1] * da * (1 - sa)) / na;
      px[o + 2] = (b * sa + px[o + 2] * da * (1 - sa)) / na;
      px[o + 3] = na;
    }
  }
  if (!painted) return null;
  /* the area average of the supersample, ss is an integer ratio */
  final out = Uint8List(size * size * 4);
  const area = ss * ss;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      var r = 0.0, g = 0.0, b = 0.0, a = 0.0;
      for (var sy = 0; sy < ss; sy++) {
        final rowBase = (y * ss + sy) * n;
        for (var sx = 0; sx < ss; sx++) {
          final o = (rowBase + x * ss + sx) * 4;
          r += px[o];
          g += px[o + 1];
          b += px[o + 2];
          a += px[o + 3];
        }
      }
      final o = (y * size + x) * 4;
      out[o] = (r / area + .5).toInt().clamp(0, 255);
      out[o + 1] = (g / area + .5).toInt().clamp(0, 255);
      out[o + 2] = (b / area + .5).toInt().clamp(0, 255);
      /* the alpha lives normalised in the buffer, the colours in
         bytes */
      out[o + 3] = (a * 255 / area + .5).toInt().clamp(0, 255);
    }
  }
  return pngBytes(size, size, out);
}
