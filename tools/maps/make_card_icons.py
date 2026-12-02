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
   The Europe icon then strokes the sea shores alone: an edge that
   two rings share runs between two drawn countries and vanishes, an
   edge that only one ring claims is a coast ( or the cut of the box
   at the eastern edge, which stays ). The landlocked countries
   contribute nothing, the continent reads as one land. What the
   unmatched ends of a land border leave behind — an enclave the two
   sides draw apart ( Bosnia, Andorra, Liechtenstein ) or a sliver
   of a border the two neighbours never digitised alike — sits
   inside the landmass: the chains another chain surrounds go. The
   islands smaller than Corsica go too, so the shores of the icon
   stay readable at panel scale.
   The rings are simplified with a Douglas-Peucker pass, projected on
   a flat chart ( x scaled by the cosine of the middle latitude, like
   the France map of the application ) then fitted into a 24x24
   viewport, ready to stroke. The same geometry is written to
   lib/cards_icons.dart for the panel and to assets/icon/france.svg,
   europe.svg and monde.svg, the editable work documents of the
   three icons ( the folder ships with no bundle, assets/db alone
   sits in pubspec ).
   Usage: python3 tools/maps/make_card_icons.py  (idempotent)
   SPDX-License-Identifier: MIT."""
import math
import os
import sqlite3
import struct

HERE = os.path.dirname(os.path.abspath(__file__))
DB = os.path.join(HERE, '..', '..', 'assets', 'db', 'geo.db')
OUT = os.path.join(HERE, '..', '..', 'lib', 'core', 'cards_icons.dart')
SVG = os.path.join(HERE, '..', '..', 'assets', 'icon', '%s.svg')

# the viewport of the icons, with a margin for the stroke
VP = 24.0
PAD = 2.0  # margin of the frame rings
EDGE = 1.0  # margin of the rings that hang outside the frame
EPS = 0.002  # a sliver nearer than this to a shore counts as surrounded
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


def area(ring):
    """the surface of a ring, square degrees with x shrunk by the
       cosine of the middle latitude: a Danish island and a Balearic
       island of the same extent measure the same, the comparison
       against Corsica stays fair across the latitudes of the box"""
    c = math.cos(math.radians(sum(p[1] for p in ring) / len(ring)))
    s = 0.0
    for i in range(len(ring)):
        ax, ay = ring[i][0] * c, ring[i][1]
        bx, by = ring[(i + 1) % len(ring)][0] * c, ring[(i + 1) % len(ring)][1]
        s += ax * by - bx * ay
    return abs(s) / 2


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


def europe_rings(all_rings, smallest):
    """the rings fully inside the box of the continent, none smaller
       than [smallest] — the islands below Corsica stay out, the icon
       keeps the shores that read at panel scale"""
    return [r for r in all_rings
            if inside(r, -10.7, 28.5, 35.9, 61.0) and len(r) > 25
            and area(r) >= smallest]


def coast_chains(rings):
    """the sea shores of a set of rings: an edge that two rings share
       runs between two drawn countries and goes, an edge that one
       ring alone claims stays ( a coast, or the cut of the box ).
       The kept edges are stitched into chains, closed when the walk
       comes back to its start ( an island ), open when it ends
       stranded ( the cut at the eastern edge of the box )"""
    edges = {}
    for r in rings:
        for i in range(len(r)):
            a, b = r[i], r[(i + 1) % len(r)]
            ka = (round(a[0], 6), round(a[1], 6))
            kb = (round(b[0], 6), round(b[1], 6))
            key = (ka, kb) if ka <= kb else (kb, ka)
            edges[key] = edges.get(key, 0) + 1
    adj = {}
    for (ka, kb), n in edges.items():
        if n == 1:
            adj.setdefault(ka, []).append(kb)
            adj.setdefault(kb, []).append(ka)
    chains = []
    for start in list(adj):
        while adj.get(start):
            chain = [start]
            cur = start
            while adj.get(cur):
                nxt = adj[cur].pop()
                adj[nxt].remove(cur)
                chain.append(nxt)
                cur = nxt
                if cur == start:
                    break
            """ a dangling edge stitches into a chain that walks back
                and forth ( two or three points, no shape at icon
                scale ): it goes, a real chain keeps three different
                points at least """
            if len(chain) >= 3 and len(set(chain)) >= 3:
                chains.append([(x, y) for x, y in chain])
    return chains


def enclosed(chain, poly, eps):
    """True when every point of [chain] sits inside [poly] or within
       eps of its outline: the eps keeps a sliver pasted along a land
       border enclosed, an island resting in a bay stays out"""
    eps2 = eps * eps
    for x, y in chain:
        hit = False
        winding = False
        j = len(poly) - 1
        for i in range(len(poly)):
            xi, yi = poly[i]
            xj, yj = poly[j]
            if (yi > y) != (yj > y) and \
                    x < (xj - xi) * (y - yi) / (yj - yi) + xi:
                winding = not winding
            """ the distance of the point to the segment, only when the
                segment even comes near: most segments sit far away """
            dx, dy = xj - xi, yj - yi
            if min(xi, xj) - eps <= x <= max(xi, xj) + eps and \
                    min(yi, yj) - eps <= y <= max(yi, yj) + eps:
                t = 0.0 if dx == dy == 0 else \
                    ((x - xi) * dx + (y - yi) * dy) / (dx * dx + dy * dy)
                t = max(0.0, min(1.0, t))
                px, py = xi + t * dx, yi + t * dy
                if (x - px) ** 2 + (y - py) ** 2 < eps2:
                    hit = True
            j = i
        if not (winding or hit):
            return False
    return True


def drop_nested(chains):
    """the chains another chain surrounds go: what sits inside a
       landmass is not a shore, it is the unmatched end of a land
       border ( an enclave the two sides draw apart, a sliver the two
       neighbours never digitised alike ); EPS is the reach that
       still counts a border-pasted sliver as surrounded"""
    kept = []
    for chain in sorted(chains, key=area, reverse=True):
        poly = chain[:-1] if chain[0] == chain[-1] else chain
        if any(enclosed(chain, k[:-1] if k[0] == k[-1] else k, EPS)
               for k in kept):
            continue
        kept.append(chain)
    return kept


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
    """ the simplification can fold a small island into a dash of two
        different points: it goes, a drawn chain keeps three """
    rings = [r for r in rings if len(set(r)) >= 3]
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


def svg_body(chains):
    """the paths of the SVG document, one path per chain, Z on the
       closed ones"""
    parts = []
    for chain in chains:
        d = 'M%.2f %.2f' % (chain[0][0], chain[0][1])
        for x, y in chain[1:]:
            d += 'L%.2f %.2f' % (x, y)
        if chain[0] == chain[-1]:
            d += 'Z'
        parts.append('    <path d="%s"/>' % d)
    return ''.join(p + '\n' for p in parts)


def svg_doc(comment, body):
    """one work document: a 24x24 stroke drawing, the panel blue of
       the application, the same stroke width as the painter"""
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            '<!-- %s -->\n'
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"'
            ' width="96" height="96">\n'
            '  <g fill="none" stroke="#2563eb" stroke-width="1.4"'
            ' stroke-linejoin="round" stroke-linecap="round">\n'
            '%s  </g>\n'
            '</svg>\n' % (comment, body))


GLOBE_SVG = ('    <circle cx="12" cy="12" r="10.8"/>\n'
             '    <ellipse cx="12" cy="12" rx="5.4" ry="10.8"/>\n'
             '    <ellipse cx="12" cy="12" rx="2.7" ry="10.8"/>\n'
             '    <path d="M1.2 8.4H22.8"/>\n'
             '    <path d="M1.2 15.6H22.8"/>\n')


def main():
    all_rings = rings('monde', 'frontieres')
    fr_rings, fr_frame = france_rings(all_rings)
    """ a closed chain repeats its first point at its end: the painter
        strokes without closing, the open chains stay open """
    fr_chains = [r + [r[0]] for r in fr_rings]
    france = fit(fr_chains, X_FRANCE, 0.03,
                 frame=[fr_frame[0] + [fr_frame[0][0]]])
    europe = fit(drop_nested(coast_chains(
        europe_rings(all_rings, area(fr_rings[1])))), X_EUROPE, 0.12)
    src = '''/* The map icons of the side panel, generated by
   tools/maps/make_card_icons.py from the world borders of the embedded
   geo.db ( France and Europe ) and from plain geometry ( the globe ).
   The chains sit in a 24x24 viewport, y pointing down like the
   screen. A closed chain repeats its first point at its end, an open
   chain ( the eastern cut of the Europe box ) stays open. The same
   geometry lives in the SVG work documents of assets/icon.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/* France: metropolitan outline plus Corsica, two closed chains of
   the world borders, drawn in a frame centred on the metropolitan
   outline alone. */
const _franceChains = <List<double>>[
%(france)s
];

/* Europe: the sea shores of the continent box, longitude -10.7 to
   28.5, latitude 35.9 to 61 — the land borders between the drawn
   countries vanish, the cut at the eastern edge of the box stays
   open, the islands smaller than Corsica and the unmatched ends of
   land borders that sit inside a landmass stay out. */
const _europeChains = <List<double>>[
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
      ..strokeCap = StrokeCap.round
      ..color = color;
    if (name == 'monde') {{
      _globe(canvas, paint, size.width / 24);
      return;
    }}
    final chains = name == 'france' ? _franceChains : _europeChains;
    final k = size.width / 24;
    /* the closed chains carry their first point at their end, the
       open ones ( the eastern cut of the Europe box ) stay open:
       no close() call, the coast reads as the land does */
    for (final chain in chains) {{
      final path = Path();
      for (var i = 0; i + 1 < chain.length; i += 2) {{
        final x = chain[i] * k, y = chain[i + 1] * k;
        if (i == 0) {{
          path.moveTo(x, y);
        }} else {{
          path.lineTo(x, y);
        }}
      }}
      canvas.drawPath(path, paint);
    }}
  }}

  /* the globe: the circle of the sphere, two meridians as ellipses
     and two parallels as straight lines, the grid of a world map
     icon — the same numbers as assets/icon/monde.svg */
  void _globe(Canvas canvas, Paint paint, double k) {{
    final c = Offset(12 * k, 12 * k);
    final r = 10.8 * k;
    canvas.drawCircle(c, r, paint);
    canvas.drawOval(Rect.fromCenter(center: c, width: r, height: 2 * r),
        paint);
    canvas.drawOval(Rect.fromCenter(center: c, width: r * .5, height: 2 * r),
        paint);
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
    bodies = [('france', svg_body(france)),
              ('europe', svg_body(europe)),
              ('monde', GLOBE_SVG)]
    for name, body in bodies:
        comment = ('%s map icon, generated by tools/maps/make_card_icons.py '
                   'from assets/db/geo.db: edit the generator, not this '
                   'file. Same geometry as lib/cards_icons.dart, viewBox '
                   '0 0 24 24, y pointing down like the screen.'
                   % name.capitalize())
        with open(SVG % name, 'w', encoding='utf-8', newline='\n') as f:
            f.write(svg_doc(comment, body))
    print('lib/cards_icons.dart genere : France %d chaines, Europe %d'
          % (len(france), len(europe)))
    print('assets/icon/france.svg, europe.svg et monde.svg generes')


if __name__ == '__main__':
    main()
