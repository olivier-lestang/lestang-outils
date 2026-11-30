#!/usr/bin/env python3
"""Generates lib/cards_icons.dart: the three map icons of the side
   panel, France and Europe drawn from the world borders of the
   embedded geo.db ( map 'monde', layer 'frontieres', the same 1:10M
   outlines the world map of the application draws ), the world button
   as a globe with its meridians and parallels.
   The France icon keeps metropolitan France and Corsica, drawn inside
   a frame centred on the metropolitan outline alone ( Corsica hangs
   under the box and does not shift the centring ) ; the Europe icon
   keeps the rings that fall inside the box of the continent,
   longitude -10.7 to 28.5, latitude 35.9 to 61 : the west of
   Portugal and of Ireland, the north of Shetland, the south of
   Spain, and an eastern edge from the Baltic states to the Aegean
   that leaves Belarus, Ukraine, Romania and Turkey out ( so do
   Scandinavia, Iceland and Crete, outside the frame the box asks
   for ).
   The rings are simplified with a Douglas-Peucker pass, projected on
   a flat chart ( x scaled by the cosine of the middle latitude, like
   the France map of the application ) then fitted into a 24x24
   viewport, ready to stroke.
   Usage: python3 tools/make_card_icons.py  (idempotent)
   SPDX-License-Identifier: MIT."""
import os
import sqlite3
import struct

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, '..', 'assets', 'db', 'geo.db')
OUT = os.path.join(HERE, '..', 'lib', 'cards_icons.dart')

# the viewport of the icons, with a margin for the stroke
VP = 24.0
PAD = 2.0  # margin of the frame rings
EDGE = 1.0  # margin of the rings that hang outside the frame
X_FRANCE = 0.6917  # cos(46.245), the x scale of the France map
X_EUROPE = 0.6634  # cos(48.45), the middle latitude of the continent box


def rings(map_name, layer):
    """the geometry of one layer, as lists of (lon, lat) pairs"""
    db = sqlite3.connect(DB)
    out = []
    for n, g in db.execute(
            'SELECT n, geom FROM features WHERE map=? AND layer=?',
            (map_name, layer)):
        f = struct.unpack('<%df' % (2 * n), g[4:4 + 8 * n])
        out.append([(f[i], f[i + 1]) for i in range(0, 2 * n, 2)])
    db.close()
    return out


def bbox(pts):
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    return min(xs), max(xs), min(ys), max(ys)


def inside(pts, x0, x1, y0, y1):
    return all(x0 <= x <= x1 and y0 <= y <= y1 for x, y in pts)


def france_rings(all_rings):
    """metropolitan France ( the ring that reaches the Atlantic west of
       Brittany ) plus Corsica ( the ring east of longitude 8.4 );
       returns the rings to draw, then the rings that frame the fit:
       the metropolitan outline alone, so the icon is centred on
       France without its island"""
    metro = [r for r in all_rings
             if inside(r, -5.2, 9.7, 41.2, 51.4)
             and bbox(r)[0] < -4.5 and len(r) > 100]
    corsica = [r for r in all_rings if inside(r, 8.4, 9.7, 41.0, 43.4)
               and len(r) > 50]
    assert len(metro) == 1 and len(corsica) == 1, \
        (len(metro), len(corsica))
    return metro + corsica, metro


def europe_rings(all_rings):
    """the rings fully inside the box of the continent, the small
       islands of twenty-five points or less stay out"""
    return [r for r in all_rings
            if inside(r, -10.7, 28.5, 35.9, 61.0) and len(r) > 25]


def simplify(pts, eps):
    """Douglas-Peucker, the tolerance in degrees"""
    if len(pts) < 3:
        return pts
    keep = [False] * len(pts)
    keep[0] = keep[-1] = True

    def run(a, b):
        if b <= a + 1:
            return
        ax, ay = pts[a]
        bx, by = pts[b]
        dx, dy = bx - ax, by - ay
        far, dist = -1.0, eps
        for i in range(a + 1, b):
            t = 0.0 if dx == dy == 0 else \
                ((pts[i][0] - ax) * dx + (pts[i][1] - ay) * dy) / \
                (dx * dx + dy * dy)
            t = max(0.0, min(1.0, t))
            px, py = ax + t * dx, ay + t * dy
            d = ((pts[i][0] - px) ** 2 + (pts[i][1] - py) ** 2) ** .5
            if d > dist:
                far, dist = i, d
        if far < 0:
            return
        keep[far] = True
        run(a, far)
        run(far, b)

    run(0, len(pts) - 1)
    return [p for p, k in zip(pts, keep) if k]


def fit(rings, xscale, eps, frame=None):
    """simplify, project ( x by the cosine, y flipped for the screen )
       and fit the rings into the 24x24 viewport of the icons. Without
       [frame] every ring drives the fit; with it only the frame
       rings do: the icon centres on the frame ( metropolitan France
       without Corsica ) and the scale shrinks until every drawn
       ring, Corsica hanging under the frame, still clears the EDGE
       margin of the viewport"""
    rings = [simplify(r, eps) for r in rings]
    if frame is None:
        frame = rings
    else:
        frame = [simplify(r, eps) for r in frame]
    flat = [p for r in frame for p in r]
    x0, x1, y0, y1 = bbox(flat)
    span = max((x1 - x0) * xscale, y1 - y0)
    k = (VP - 2 * PAD) / span
    ox = (VP - (x1 - x0) * xscale * k) / 2
    oy = (VP - (y1 - y0) * k) / 2
    if frame is not rings:
        cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
        dx = max(abs((x - cx) * xscale) for r in rings for x, _ in r)
        dy = max(abs(cy - y) for r in rings for _, y in r)
        k = min(k, (VP / 2 - EDGE) / dx, (VP / 2 - EDGE) / dy)
        return [[[round(VP / 2 + (x - cx) * xscale * k, 2),
                  round(VP / 2 + (cy - y) * k, 2)] for x, y in r]
                for r in rings]
    return [[[round(ox + (x - x0) * xscale * k, 2),
              round(oy + (y1 - y) * k, 2)] for x, y in r]
            for r in rings]


def dart(rings):
    """one ring list as a Dart const literal"""
    parts = []
    for r in rings:
        pts = ', '.join('%.2f, %.2f' % (x, y) for x, y in r)
        parts.append('  <double>[%s]' % pts)
    return ',\n'.join(parts)


def main():
    all_rings = rings('monde', 'frontieres')
    fr_rings, fr_frame = france_rings(all_rings)
    france = fit(fr_rings, X_FRANCE, 0.03, frame=fr_frame)
    europe = fit(europe_rings(all_rings), X_EUROPE, 0.12)
    src = '''/* The map icons of the side panel, generated by
   tools/make_card_icons.py from the world borders of the embedded
   geo.db ( France and Europe ) and from plain geometry ( the globe ).
   The rings sit in a 24x24 viewport, y pointing down like the screen.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/* France: metropolitan outline plus Corsica, the two rings of the
   world borders, drawn in a frame centred on the metropolitan
   outline alone. */
const _franceRings = <List<double>>[
%(france)s
];

/* Europe: every ring of the continent box, longitude -10.7 to 28.5,
   latitude 35.9 to 61, simplified to a stroke of a 24 px icon. */
const _europeRings = <List<double>>[
%(europe)s
];

/* The three icons of the panel: 'france', 'europe' or 'monde'. The
   colour comes from the IconTheme, like every other icon of the
   buttons, so the selected button tints them like the Material
   icons. */
class CardIcon extends StatelessWidget {
  const CardIcon(this.name, {{super.key}});

  final String name;

  @override
  Widget build(BuildContext context) {{
    final color = IconTheme.of(context).color ?? const Color(0xff2563eb);
    return SizedBox(
      width: 30,
      height: 30,
      child: CustomPaint(
        painter: _CardIconPainter(name, color),
      ),
    );
  }}
}}

class _CardIconPainter extends CustomPainter {
  const _CardIconPainter(this.name, this.color);

  final String name;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {{
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    if (name == 'monde') {{
      _globe(canvas, paint, size);
      return;
    }}
    final rings = name == 'france' ? _franceRings : _europeRings;
    final k = size.width / 24;
    for (final ring in rings) {{
      final path = Path();
      for (var i = 0; i + 1 < ring.length; i += 2) {{
        final x = ring[i] * k, y = ring[i + 1] * k;
        if (i == 0) {{
          path.moveTo(x, y);
        }} else {{
          path.lineTo(x, y);
        }}
      }}
      path.close();
      canvas.drawPath(path, paint);
    }}
  }}

  /* the globe: the circle of the sphere, two meridians as ellipses and
     two parallels as straight lines, the grid of a world map icon */
  void _globe(Canvas canvas, Paint paint, Size size) {{
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 1.5;
    canvas.drawCircle(c, r, paint);
    canvas.drawOval(Rect.fromCenter(
        center: c, width: r * 1.0, height: 2 * r), paint);
    canvas.drawOval(Rect.fromCenter(
        center: c, width: r * .5, height: 2 * r), paint);
    final y1 = c.dy - r / 3, y2 = c.dy + r / 3;
    canvas.drawLine(Offset(c.dx - r, y1), Offset(c.dx + r, y1), paint);
    canvas.drawLine(Offset(c.dx - r, y2), Offset(c.dx + r, y2), paint);
  }}

  @override
  bool shouldRepaint(_CardIconPainter oldDelegate) =>
      oldDelegate.name != name || oldDelegate.color != color;
}}
''' % {'france': dart(france), 'europe': dart(europe)}
    src = src.replace('{{', '{').replace('}}', '}')
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(src)
    print('lib/cards_icons.dart genere : France %d anneaux, Europe %d'
          % (len(france), len(europe)))


if __name__ == '__main__':
    main()
