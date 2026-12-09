# Builds the Dart const strings of the European lakes and of the Channel
# Islands, from Natural Earth (public domain), in the plane of the Union map:
# x = lon * cos(46.245 deg), y = lat, rounded to the thousandth of degree.
import json
import math

COS = math.cos(math.radians(46.245))
LON0, LON1, LAT0, LAT1 = -32.0, 60.0, 30.0, 76.0


def rings(geom):
    if geom['type'] == 'Polygon':
        # outer ring only, holes are rare in lakes
        return [geom['coordinates'][0]]
    return [poly[0] for poly in geom['coordinates']]


def bbox(ring):
    xs = [p[0] for p in ring]
    ys = [p[1] for p in ring]
    return min(xs), min(ys), max(xs), max(ys)


def inside(ring):
    x0, y0, x1, y1 = bbox(ring)
    return x1 >= LON0 and x0 <= LON1 and y1 >= LAT0 and y0 <= LAT1


def dp(ring, tol):
    """Douglas-Peucker on lon/lat pairs."""
    sq = tol * tol
    keep = [False] * len(ring)

    def seg(i, j):
        if j <= i + 1:
            return
        ax, ay = ring[i]
        bx, by = ring[j]
        best, bi = -1.0, -1
        for k in range(i + 1, j):
            px, py = ring[k]
            dx, dy = bx - ax, by - ay
            d = dx * dx + dy * dy
            if d < 1e-12:
                dist = (px - ax) ** 2 + (py - ay) ** 2
            else:
                t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / d))
                dist = (px - ax - t * dx) ** 2 + (py - ay - t * dy) ** 2
            if dist > best:
                best, bi = dist, k
        if best > sq:
            keep[bi] = True
            seg(i, bi)
            seg(bi, j)

    keep[0] = keep[-1] = True
    seg(0, len(ring) - 1)
    return [p for p, k in zip(ring, keep) if k]


def plane(ring):
    return [(round(x * COS, 3), round(y, 3)) for x, y in ring]


def encode(ring):
    return ','.join(f'{x} {y}' for x, y in plane(ring))


def lakes(path, tol, minpts):
    d = json.load(open(path))
    feats = []
    for f in d['features']:
        name = (f['properties'].get('name') or '').strip()
        for ring in rings(f['geometry']):
            if len(ring) < minpts or not inside(ring):
                continue
            r = dp(ring, tol)
            if len(r) < minpts:
                continue
            feats.append((name, r))
    return feats


def dump(feats):
    out = []
    for name, r in feats:
        out.append((name + '|' if name else '|') + encode(r))
    return ';'.join(out)


fine = lakes('lakes10.geojson', 0.002, 5)
coarse = lakes('lakes50.geojson', 0.004, 5)
sf, sc = dump(fine), dump(coarse)
print('fine:', len(fine), 'lakes,', len(sf), 'chars')
print('coarse:', len(coarse), 'lakes,', len(sc), 'chars')
open('lacs_fins.txt', 'w').write(sf)
open('lacs.txt', 'w').write(sc)

# Guernsey and Jersey, real coastlines of Natural Earth 1:10M
d = json.load(open('admin0.geojson'))
for f in d['features']:
    p = f['properties']
    iso = p.get('ISO_A2')
    if iso not in ('GG', 'JE'):
        continue
    gs = []
    if f['geometry']['type'] == 'Polygon':
        gs = [f['geometry']['coordinates']]
    else:
        gs = [c for c in f['geometry']['coordinates']]
    for poly in gs:
        r = dp(poly[0], 0.002)
        if len(r) < 4:
            continue
        print(iso, encode(r))
