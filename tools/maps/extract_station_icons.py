#!/usr/bin/env python3
r"""Validate and import the station icons of the maps (tools/maps/station-icons/*.svg).

Lot 294: the app loads the committed SVGs as assets and renders them as
vectors (lib/features/maps/station_icons.dart), so nothing is generated
anymore: --check validates the SVG set against the Dart keys, --import
refreshes the SVGs from a web gallery, --png-out keeps the legacy PNG
rasterisation for reference.

Source of truth committed in the repo: the 18 SVG files under
tools/maps/station-icons/ (extracted once from the web gallery, see
--import). The app renders them as vectors straight from the assets.

Icon keys: metro, transilien, tramway, cable, funicular, lgv, each with
a -dark variant; metro/transilien/tramway also carry -transfer
(double ring).

Usage (from the repository root):

  python tools\maps\extract_station_icons.py            # rewrite the .g.dart
  python tools\maps\extract_station_icons.py --check    # CI: exit 1 if stale
  python tools\maps\extract_station_icons.py --import gallery.html
      # one-time import: dedupe the inline SVGs of a web gallery into
      # tools/maps/station-icons/<key>.svg, then rewrite the .g.dart

Standard library only.
"""

import base64
import math
import os
import re
import struct
import sys
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
GALLERY = os.path.join(HERE, "station-icons-gallery.html")
SVG_DIR = os.path.join(HERE, "station-icons")
# no more generated .g.dart since lot 294: the app renders the SVG assets

SIZE = 96          # output PNG side, px
SS = 4             # supersampling factor
VIEWBOX = 24.0     # the gallery draws on a 0 0 24 24 box

# the dot colour of the gallery identifies the transport type
COLOR_TYPE = {
    "#6F2DA8": "metro",
    "#1B5FA8": "transilien",
    "#1E8A4C": "tramway",
    "#D2601A": "cable",
    "#7A4E24": "funicular",
    "#C2182F": "lgv",
}
# types that own a transfer variant (double ring)
TRANSFER_TYPES = {"metro", "transilien", "tramway"}
# title words of the gallery -> type (cross-check of the colour)
TITLE_TYPE = [
    ("métro", "metro"), ("metre", "metro"),
    ("transilien", "transilien"), ("tramway", "tramway"),
    ("câble", "cable"), ("cable", "cable"),
    ("funiculaire", "funicular"), ("lgv", "lgv"), ("tgv", "lgv"),
]


def die(msg):
    raise SystemExit("extract_station_icons: ERROR: " + msg)


def parse_gallery(path):
    """returns the 18 unique icons as (key, svg_body) in gallery order"""
    html = open(path, encoding="utf-8").read()
    token = re.compile(
        r'<div class="panel (\w+)">'
        r'|<span class="dot" style="background:(#[0-9A-Fa-f]{6})">'
        r'|<div class="name">(\w+)'
        r'|<svg[^>]*>(.*?)</svg>', re.S)
    panel = color = None
    out = []
    seen = set()
    for m in token.finditer(html):
        p, c, name, body = m.groups()
        if p:
            panel = p
            color = None
            continue
        if c:
            color = c.upper()
            continue
        if name is not None or body is None:
            continue
        body = re.sub(r"\s+", " ", body).strip()
        title = re.search(r"<title>([^<]*)</title>", body)
        title = title.group(1).lower() if title else ""
        t = None
        for word, typ in TITLE_TYPE:
            if word in title:
                t = typ
                break
        if t is None and color in COLOR_TYPE:
            t = COLOR_TYPE[color]
        if t is None:
            die("cannot classify an icon (title %r, colour %r)" % (title, color))
        if color and COLOR_TYPE.get(color) != t:
            die("colour/type mismatch: %r says %s, title says %s" % (color, COLOR_TYPE.get(color), t))
        transfer = "correspondance" in title or "transfer" in title
        dark = panel == "fonce" or "foncé" in title
        if transfer and t not in TRANSFER_TYPES:
            die("unexpected transfer variant for %s" % t)
        key = t + ("-transfer" if transfer else "") + ("-dark" if dark else "")
        if key in seen:
            continue
        seen.add(key)
        out.append((key, body))
    if len(out) != 18:
        die("expected 18 unique icons, got %d" % len(out))
    return out


# ---------- tiny SVG reader (circles, stroked paths, one translate+scale group) ----------

def _attrs(tag):
    return dict(re.findall(r'([\w-]+)="([^"]*)"', tag))


def _color(s):
    s = s.strip()
    if not s or s == "none":
        return None
    m = re.fullmatch(r"#([0-9A-Fa-f]{6})", s)
    if not m:
        die("unsupported colour %r" % s)
    v = int(m.group(1), 16)
    return ((v >> 16) & 255, (v >> 8) & 255, v & 255)


def _path_points(d):
    """absolute M/L/H/V/Z only (the gallery glyphs use nothing else)"""
    toks = re.findall(r"[MLHVZmlhvz]|[-+]?[\d.]+", d)
    pts = []
    x = y = 0.0
    i = 0
    cmd = None
    while i < len(toks):
        t = toks[i]
        if re.fullmatch(r"[MLHVZmlhvz]", t):
            cmd = t
            i += 1
            if cmd in "Zz":
                if pts:
                    pts.append(pts[0])
                continue
        if cmd is None:
            die("path starts with a coordinate: %r" % d)
        if cmd in "Mm":
            x = float(toks[i]); y = float(toks[i + 1]); i += 2
            pts.append((x, y))
        elif cmd in "Ll":
            x = float(toks[i]); y = float(toks[i + 1]); i += 2
            pts.append((x, y))
        elif cmd in "Hh":
            x = float(toks[i]); i += 1
            pts.append((x, y))
        elif cmd in "Vv":
            y = float(toks[i]); i += 1
            pts.append((x, y))
        else:
            die("unsupported path command %r" % cmd)
    return pts


def svg_shapes(body):
    """returns a list of shapes: ('disk', cx, cy, r, rgb) |
    ('ring', cx, cy, r, sw, rgb) | ('poly', pts, rgb) |
    ('caps', (x0,y0), (x1,y1), w, rgb)"""
    shapes = []
    # a single optional <g transform="translate(a b) scale(s)">
    g = re.search(r'<g transform="([^"]*)"\s*>', body)
    tx = ty = 0.0
    gs = 1.0
    if g:
        t = g.group(1)
        m = re.search(r"translate\(\s*([-\d.]+)[\s,]+([-\d.]+)\s*\)", t)
        if m:
            tx, ty = float(m.group(1)), float(m.group(2))
        m = re.search(r"scale\(\s*([-\d.]+)\s*\)", t)
        if m:
            gs = float(m.group(1))
    inner = re.sub(r"</?g[^>]*>", "", body)
    inner = re.sub(r"<title>.*?</title>|<desc>.*?</desc>", "", inner, flags=re.S)

    def xf(x, y):
        return (tx + gs * x, ty + gs * y)

    for m in re.finditer(r"<(circle|path)\b([^>]*)>(?:</\1>)?", inner):
        tag, at = m.group(1), _attrs(m.group(2))
        if tag == "circle":
            cx, cy, r = float(at["cx"]), float(at["cy"]), float(at["r"])
            sw = float(at.get("stroke-width", "0")) * gs
            fill = _color(at.get("fill", "none"))
            stroke = _color(at.get("stroke", "none"))
            cx, cy = xf(cx, cy)
            r *= gs
            if fill:
                shapes.append(("disk", cx, cy, r, fill))
            if stroke and sw > 0:
                shapes.append(("ring", cx, cy, r, sw, stroke))
        else:
            d = at.get("d", "")
            sw = float(at.get("stroke-width", "0")) * gs
            fill = _color(at.get("fill", "none"))
            stroke = _color(at.get("stroke", "none"))
            pts = [xf(x, y) for x, y in _path_points(d)]
            if fill and len(pts) >= 3:
                shapes.append(("poly", pts, fill))
            if stroke and sw > 0:
                for i in range(len(pts) - 1):
                    shapes.append(("caps", pts[i], pts[i + 1], sw, stroke))
    return shapes


# ---------- rasterisation (supersampled scanline + box filter, lot 292) ----------

def _coverage_band(poly, R, y0, y1):
    band = bytearray(R * (y1 - y0))
    segs = [[] for _ in range(y0, y1)]
    n = len(poly)
    for i in range(n):
        x0, y0p = poly[i]
        x1, y1p = poly[(i + 1) % n]
        if y0p == y1p:
            continue
        if y0p > y1p:
            x0, y0p, x1, y1p = x1, y1p, x0, y0p
        r0 = max(y0, int(math.floor(y0p)))
        r1 = min(y1, int(math.ceil(y1p)))
        for row in range(r0, r1):
            yy = row + 0.5
            if y0p <= yy < y1p:
                segs[row - y0].append(x0 + (yy - y0p) * (x1 - x0) / (y1p - y0p))
    for row in range(y0, y1):
        xs = sorted(segs[row - y0])
        base = (row - y0) * R
        for i in range(0, len(xs) - 1, 2):
            a = max(0, int(math.floor(xs[i] + 0.5)))
            b = min(R, int(math.ceil(xs[i + 1] - 0.5)))
            for x in range(a, b):
                band[base + x] = 255
    return band


def coverage(poly, R):
    return _coverage_band(poly, R, 0, R)


def disk_poly(cx, cy, r, n=48):
    return [(cx + r * math.cos(2 * math.pi * i / n),
             cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def caps_poly(a, b, w, n=10):
    """round-capped stroke segment as one polygon"""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    ln = math.hypot(dx, dy)
    if ln == 0:
        return disk_poly(ax, ay, w / 2, n)
    px, py = -dy / ln * w / 2, dx / ln * w / 2
    poly = [(ax + px, ay + py), (bx + px, by + py)]
    ang0 = math.atan2(py, px)
    for i in range(1, n):
        t = ang0 + math.pi * i / n
        poly.append((bx + w / 2 * math.cos(t), by + w / 2 * math.sin(t)))
    poly.append((bx - px, by - py))
    poly.append((ax - px, ay - py))
    for i in range(1, n):
        t = ang0 + math.pi + math.pi * i / n
        poly.append((ax + w / 2 * math.cos(t), ay + w / 2 * math.sin(t)))
    return poly


def render_png(shapes):
    """96x96 RGBA PNG bytes of the icon, supersampled SS x then box-filtered"""
    R = SIZE * SS
    k = R / VIEWBOX
    acc_a = [0.0] * (R * R)
    acc_r = [0.0] * (R * R)
    acc_g = [0.0] * (R * R)
    acc_b = [0.0] * (R * R)
    for shape in shapes:
        kind = shape[0]
        if kind == "disk":
            _, cx, cy, r, col = shape
            poly = disk_poly(cx * k, cy * k, r * k)
        elif kind == "ring":
            _, cx, cy, r, sw, col = shape
            outer = coverage(disk_poly(cx * k, cy * k, (r + sw / 2) * k), R)
            inner = coverage(disk_poly(cx * k, cy * k, max(0.0, r - sw / 2) * k), R)
            mask = bytes(min(255, o - i) for o, i in zip(outer, inner))
            cr, cg, cb = col
            for i in range(R * R):
                m = mask[i]
                if not m:
                    continue
                sa = m / 255.0
                da = acc_a[i]
                na = sa + da * (1 - sa)
                if na <= 0:
                    continue
                acc_r[i] = cr * sa + acc_r[i] * (1 - sa)
                acc_g[i] = cg * sa + (acc_g[i] / (da if da else 1)) * da * (1 - sa)
                acc_b[i] = cb * sa + (acc_b[i] / (da if da else 1)) * da * (1 - sa)
                acc_a[i] = na
            continue
        elif kind == "poly":
            _, pts, col = shape
            poly = [(x * k, y * k) for x, y in pts]
        elif kind == "caps":
            _, a, b, w, col = shape
            poly = caps_poly((a[0] * k, a[1] * k), (b[0] * k, b[1] * k), w * k)
        else:
            die("unknown shape %r" % (kind,))
        mask = coverage(poly, R)
        cr, cg, cb = col
        for i in range(R * R):
            m = mask[i]
            if not m:
                continue
            sa = m / 255.0
            da = acc_a[i]
            na = sa + da * (1 - sa)
            if na <= 0:
                continue
            acc_r[i] = cr * sa + (acc_r[i] / da if da else 0) * da * (1 - sa)
            acc_g[i] = cg * sa + (acc_g[i] / da if da else 0) * da * (1 - sa)
            acc_b[i] = cb * sa + (acc_b[i] / da if da else 0) * da * (1 - sa)
            acc_a[i] = na
    # box filter SS x SS, unpremultiply
    out = bytearray(SIZE * SIZE * 4)
    for y in range(SIZE):
        for x in range(SIZE):
            sa = sr = sg = sb = 0.0
            for dy in range(SS):
                base = ((y * SS + dy) * R + x * SS) * 1
                for dx in range(SS):
                    i = base + dx
                    sa += acc_a[i]
                    sr += acc_r[i]
                    sg += acc_g[i]
                    sb += acc_b[i]
            n = SS * SS
            a = sa / n
            o = (y * SIZE + x) * 4
            out[o + 3] = min(255, int(a * 255 + 0.5))
            if a > 0:
                out[o] = min(255, int(sr / n / a + 0.5))
                out[o + 1] = min(255, int(sg / n / a + 0.5))
                out[o + 2] = min(255, int(sb / n / a + 0.5))
    return png_encode(SIZE, SIZE, bytes(out))


def png_encode(width, height, rgba):
    def chunk(tag, data):
        return (struct.pack(">I", len(data)) + tag + data +
                struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff))
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw += rgba[y * stride:(y + 1) * stride]
    return (b"\x89PNG\r\n\x1a\n" +
            chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)) +
            chunk(b"IDAT", zlib.compress(bytes(raw), 9)) +
            chunk(b"IEND", b""))


# ---------- outputs ----------

def svg_source(key, body):
    title = re.search(r"<title>([^<]*)</title>", body)
    title = title.group(1) if title else key
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
            'width="24" height="24">\n  <title>%s</title>\n  %s\n</svg>\n'
            % (title, re.sub(r"<title>.*?</title>\s*|<desc>.*?</desc>\s*", "", body, flags=re.S).strip()))


def write_g_dart(path, icons):
    L = []
    L.append("// GENERATED FILE - do not edit by hand.")
    L.append("// Source: tools/maps/station-icons-gallery.html, extracted and rasterised by")
    L.append("//   python tools/maps/extract_station_icons.py     (--check in CI)")
    L.append("// 18 icons: metro, transilien, tramway, cable, funicular, lgv, each light")
    L.append("// and dark (-dark); metro/transilien/tramway also carry -transfer (double")
    L.append("// ring). PNG 96x96 RGBA (supersampled x4, antialiased), base64.")
    L.append("const Map<String, String> kStationIconPng = <String, String>{")
    for key, b64 in icons:
        L.append("  '%s':" % key)
        for i in range(0, len(b64), 100):
            L.append("      '%s'" % b64[i:i + 100])
        L[-1] += ","
    L.append("};")
    L.append("")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L))


def load_svg_icons():
    """the committed SVGs are the source of truth: (key, file content)"""
    out = []
    for fn in sorted(os.listdir(SVG_DIR)):
        if fn.endswith(".svg"):
            with open(os.path.join(SVG_DIR, fn), encoding="utf-8") as f:
                out.append((fn[:-4], f.read()))
    if len(out) != 18:
        die("expected 18 SVG icons in %s, got %d" % (SVG_DIR, len(out)))
    return out


def check_svg_icons(icons):
    """CI gate of lot 294: the committed SVGs are the source of truth and
    the app renders them as vectors from the assets, so --check validates
    the icon set itself: 18 keys, each a 0 0 24 24 svg with a title and
    only the elements the Dart reader understands (circle, rect, path
    with M L H V C Z, one translate+scale group), and the same keys
    listed in lib/features/maps/station_icons.dart."""
    expected = set()
    for t in ("metro", "transilien", "tramway", "cable", "funicular", "lgv"):
        expected.add(t)
        expected.add(t + "-dark")
        if t in TRANSFER_TYPES:
            expected.add(t + "-transfer")
            expected.add(t + "-transfer-dark")
    keys = set(k for k, _ in icons)
    if keys != expected:
        die("icon set mismatch: missing %s, unexpected %s"
            % (sorted(expected - keys), sorted(keys - expected)))
    allowed_tags = {"svg", "g", "title", "circle", "rect", "path"}
    allowed_cmds = set("MLHVCZmlhvcz")
    for key, body in icons:
        if 'viewBox="0 0 24 24"' not in body:
            die("%s: missing the 0 0 24 24 viewBox" % key)
        if "<title>" not in body:
            die("%s: missing <title>" % key)
        for tag in re.findall(r"<([a-zA-Z]+)", body):
            if tag not in allowed_tags:
                die("%s: unsupported element <%s>" % (key, tag))
        for d in re.findall(r'd="([^"]*)"', body):
            bad = set(re.findall(r"[A-Za-z]", d)) - allowed_cmds
            if bad:
                die("%s: unsupported path command %s" % (key, sorted(bad)))
        if "<circle" not in body:
            die("%s: no circle (every icon carries a disc or a ring)" % key)
    dart_path = os.path.normpath(os.path.join(
        HERE, "..", "..", "lib", "features", "maps", "station_icons.dart"))
    with open(dart_path, encoding="utf-8") as f:
        dart = f.read()
    for key in sorted(expected):
        if "'%s'" % key not in dart:
            die("station_icons.dart does not list the icon key %s" % key)


def main():
    check = "--check" in sys.argv or len(sys.argv) == 1
    importing = None
    if "--import" in sys.argv:
        i = sys.argv.index("--import")
        if i + 1 >= len(sys.argv):
            die("--import needs the path of the web gallery html")
        importing = sys.argv[i + 1]
    if importing:
        icons = parse_gallery(importing)
        os.makedirs(SVG_DIR, exist_ok=True)
        for key, body in icons:
            with open(os.path.join(SVG_DIR, key + ".svg"), "w", encoding="utf-8", newline="\n") as f:
                f.write(svg_source(key, body))
        print("extract_station_icons: imported %d icons from %s into %s"
              % (len(icons), importing, SVG_DIR))
    else:
        icons = load_svg_icons()
    if check:
        check_svg_icons(icons)
        print("extract_station_icons: --check OK")
    png_out = None
    if "--png-out" in sys.argv:
        i = sys.argv.index("--png-out")
        if i + 1 >= len(sys.argv):
            die("--png-out needs the path of the .g.dart to write")
        png_out = sys.argv[i + 1]
    if png_out:
        # legacy path kept for reference (the lot 292 PNG pipeline)
        rendered = []
        for key, body in icons:
            png = render_png(svg_shapes(body))
            rendered.append((key, base64.b64encode(png).decode("ascii")))
        write_g_dart(png_out, rendered)
        print("extract_station_icons: %d icons -> %s (legacy PNG path)"
              % (len(rendered), png_out))


if __name__ == "__main__":
    main()
