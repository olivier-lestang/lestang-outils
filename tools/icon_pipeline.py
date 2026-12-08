#!/usr/bin/env python3
"""Icon pipeline of Lestang Outils ( lot 287 ).

Regenerates every launcher icon of the application from the two vector
sources assets/icon/app-icon.svg ( toolbox, flat blue ) and
assets/icon/app-icon-editor.svg ( editor, flat red ), with the standard
library alone, so the script runs anywhere Python 3 runs, including
low-end machines and CI runners.

Why a new pipeline: the rasterizer of lot 282 antialiased only the outer
rounded square; the white glyph was composited as a hard 0/255 mask, so
at 24 px ( the size the Windows taskbar shows at 100 % scaling ) the
letter edges were staircases, visible next to the smooth icons of other
applications. This pipeline computes a real per-pixel coverage for EVERY
shape and composites them with source-over alpha blending, then
downsamples with an exact integer box filter, so every edge of every
entry carries a smooth alpha ramp.

Outputs ( the same contract as lot 282 ):
  windows/runner/resources/app_icon.ico      7 entries: DIB 16/24/32/48 + PNG 64/128/256
  windows/runner/editor_icon_data.cpp/.h     hex dump of the red .ico ( runner resource )
  assets/icon/app-icon.icns.b64              base64 CRLF 76 cols of the blue .icns
  assets/icon/app-icon-editor.icns.b64       base64 CRLF 76 cols of the red .icns
  macos/.../AppIcon.appiconset/icon_*.png    the 7 PNGs of the macOS set ( red, the app = the editor )
  linux/icons/hicolor/scalable/apps/*.svg    exact copies of the two sources

Usage:
  python3 tools/icon_pipeline.py                 # generate everything under --root
  python3 tools/icon_pipeline.py --check         # verify the installed files match a fresh render
  python3 tools/icon_pipeline.py --verbose       # DEBUG logs ( design-time only, never in release builds )

SPDX-License-Identifier: MIT.
"""

import argparse
import base64
import logging
import math
import multiprocessing
import os
import re
import struct
import sys
import zlib

LOG = logging.getLogger("icon_pipeline")

# ---------------------------------------------------------------- SVG model

_NUMBER = r"-?\d*\.?\d+(?:e[-+]?\d+)?"


def parse_transform(text):
    """translate(tx,ty) scale(s) -> affine (a, b, c, d, e, f), applied as
    x' = a*x + c*y + e ; y' = b*x + d*y + f."""
    a, b, c, d, e, f = 1.0, 0.0, 0.0, 1.0, 0.0, 0.0
    if not text:
        return (a, b, c, d, e, f)
    for name, args in re.findall(r"(\w+)\s*\(([^)]*)\)", text):
        v = [float(x) for x in re.findall(_NUMBER, args.replace(",", " "))]
        if name == "translate":
            e += v[0]
            f += v[1] if len(v) > 1 else 0.0
        elif name == "scale":
            sx = v[0]
            sy = v[1] if len(v) > 1 else v[0]
            a, b, c, d = a * sx, b * sx, c * sy, d * sy
    return (a, b, c, d, e, f)


def apply(m, p):
    a, b, c, d, e, f = m
    x, y = p
    return (a * x + c * y + e, b * x + d * y + f)


def parse_path(d):
    """SVG path data -> list of (letter, numbers), absolute coordinates."""
    tokens = re.findall(r"([MmLlHhVvCcSsQqTtAaZz])|(" + _NUMBER + r")",
                        d.replace(",", " "))
    cmds, cmd, args = [], None, []
    for letter, number in tokens:
        if letter:
            if cmd is not None:
                cmds.append((cmd, args))
            cmd, args = letter, []
        else:
            args.append(float(number))
    if cmd is not None:
        cmds.append((cmd, args))
    out, x, y, sx, sy = [], 0.0, 0.0, 0.0, 0.0
    for letter, v in cmds:
        L = letter.upper()
        rel = letter.islower()
        if L == "M":
            if rel:
                x += v[0]; y += v[1]
            else:
                x, y = v[0], v[1]
            sx, sy = x, y
            out.append(("M", [x, y]))
            for i in range(2, len(v), 2):
                if rel:
                    x += v[i]; y += v[i + 1]
                else:
                    x, y = v[i], v[i + 1]
                out.append(("L", [x, y]))
        elif L == "L":
            for i in range(0, len(v), 2):
                if rel:
                    x += v[i]; y += v[i + 1]
                else:
                    x, y = v[i], v[i + 1]
                out.append(("L", [x, y]))
        elif L == "H":
            for t in v:
                x = x + t if rel else t
                out.append(("L", [x, y]))
        elif L == "V":
            for t in v:
                y = y + t if rel else t
                out.append(("L", [x, y]))
        elif L == "C":
            for i in range(0, len(v), 6):
                if rel:
                    c1 = (x + v[i], y + v[i + 1]); c2 = (x + v[i + 2], y + v[i + 3]); p = (x + v[i + 4], y + v[i + 5])
                else:
                    c1 = (v[i], v[i + 1]); c2 = (v[i + 2], v[i + 3]); p = (v[i + 4], v[i + 5])
                out.append(("C", [c1[0], c1[1], c2[0], c2[1], p[0], p[1]]))
                x, y = p
        elif L == "Z":
            out.append(("Z", []))
            x, y = sx, sy
        else:
            raise ValueError("unsupported path command %r" % letter)
    return out


def flatten(cmds, steps=48):
    """curve commands -> polygon points (list of (x, y))."""
    pts, x, y = [], 0.0, 0.0
    for letter, v in cmds:
        if letter == "M":
            x, y = v
            pts.append((x, y))
        elif letter == "L":
            x, y = v
            pts.append((x, y))
        elif letter == "C":
            x0, y0 = x, y
            c1 = (v[0], v[1]); c2 = (v[2], v[3]); p = (v[4], v[5])
            for k in range(1, steps + 1):
                t = k / steps
                mt = 1.0 - t
                px = mt**3 * x0 + 3 * mt * mt * t * c1[0] + 3 * mt * t * t * c2[0] + t**3 * p[0]
                py = mt**3 * y0 + 3 * mt * mt * t * c1[1] + 3 * mt * t * t * c2[1] + t**3 * p[1]
                pts.append((px, py))
            x, y = p
        elif letter == "Z":
            pass
    return pts


def rounded_rect(x, y, w, h, rx, ry, steps=24):
    """polygon of a rounded rectangle."""
    pts = []
    corners = [
        (x + w - rx, y + ry, -90.0),
        (x + w - rx, y + h - ry, 0.0),
        (x + rx, y + h - ry, 90.0),
        (x + rx, y + ry, 180.0),
    ]
    pts.append((x + rx, y))
    for cx, cy, a0 in corners:
        for k in range(steps + 1):
            a = math.radians(a0 + 90.0 * k / steps)
            pts.append((cx + rx * math.cos(a), cy + ry * math.sin(a)))
    return pts


def parse_svg(path):
    """the deliberately simple icon SVG -> (size, [(polygon, fill), ...])."""
    with open(path, "r", encoding="utf-8") as f:
        text = f.read()
    size = int(re.search(r'viewBox="0 0 (\d+) (\d+)"', text).group(1))
    shapes = []
    rect = re.search(r'<rect ([^>]*)/>', text)
    if rect:
        at = dict(re.findall(r'(\w+)="([^"]*)"', rect.group(1)))
        x, y = float(at.get("x", 0)), float(at.get("y", 0))
        w, h = float(at["width"]), float(at["height"])
        rx = float(at.get("rx", 0)); ry = float(at.get("ry", rx))
        shapes.append((rounded_rect(x, y, w, h, rx, ry), at.get("fill", "#000000")))
    for m in re.finditer(r'<path ([^>]*)/>', text):
        at = dict(re.findall(r'([\w-]+)="([^"]*)"', m.group(1)))
        poly = flatten(parse_path(at["d"]))
        mtx = parse_transform(at.get("transform", ""))
        poly = [apply(mtx, p) for p in poly]
        shapes.append((poly, at.get("fill", "#000000")))
    return size, shapes


def hex_rgb(color):
    color = color.lstrip("#")
    return tuple(int(color[i:i + 2], 16) for i in (0, 2, 4))


# ------------------------------------------------------------- rasterization

def _coverage_band(args):
    """nonzero-winding coverage of one polygon for rows [y0, y1) at
    resolution R. Runs in a worker process; returns (y0, bytes)."""
    poly, R, y0, y1 = args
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
    return y0, bytes(band)


def coverage(poly, R, jobs):
    """full coverage mask (R x R bytes) of a polygon, rows in parallel."""
    if jobs <= 1 or R < 64:
        _, band = _coverage_band((poly, R, 0, R))
        return band
    band_rows = max(1, R // (jobs * 4))
    tasks = [(poly, R, y0, min(R, y0 + band_rows))
             for y0 in range(0, R, band_rows)]
    out = bytearray(R * R)
    with multiprocessing.Pool(jobs) as pool:
        for y0, chunk in pool.imap_unordered(_coverage_band, tasks):
            out[y0 * R:(y0 + len(chunk) // R) * R] = chunk
    return bytes(out)


def render(size, shapes, jobs):
    """RGBA bytes of the icon at size x size. Each shape is rasterized at
    R = size * ss ( exact area coverage ), composited source-over, then
    box-filtered down by the integer factor ss."""
    ss = min(64, max(4, 2048 // size))
    R = size * ss
    k = R / 1024.0  # viewBox is 1024: scale the polygons to the render grid
    shapes = [([(x * k, y * k) for x, y in poly], color) for poly, color in shapes]
    acc_a = bytearray(R * R)          # accumulated alpha 0..255
    acc_r = bytearray(R * R)          # premultiplied color
    acc_g = bytearray(R * R)
    acc_b = bytearray(R * R)
    for poly, color in shapes:
        cov = coverage(poly, R, jobs)
        cr, cg, cb = color
        for i in range(R * R):
            c = cov[i]
            if not c:
                continue
            sa = c  # source alpha 0..255
            da = acc_a[i]
            oa = sa + (da * (255 - sa)) // 255
            if oa == 0:
                continue
            # premultiplied source-over: out_p = src_p + dst_p * (1 - sa)
            acc_r[i] = (cr * sa) // 255 + (acc_r[i] * (255 - sa)) // 255
            acc_g[i] = (cg * sa) // 255 + (acc_g[i] * (255 - sa)) // 255
            acc_b[i] = (cb * sa) // 255 + (acc_b[i] * (255 - sa)) // 255
            acc_a[i] = oa
    out = bytearray(size * size * 4)
    inv = 1.0 / (ss * ss)
    for y in range(size):
        for x in range(size):
            a = r = g = b = 0
            for dy in range(ss):
                row = ((y * ss + dy) * R + x * ss)
                for dx in range(ss):
                    i = row + dx
                    a += acc_a[i]; r += acc_r[i]; g += acc_g[i]; b += acc_b[i]
            a = int(a * inv + 0.5)
            if a == 0:
                continue
            n = ss * ss
            out[(y * size + x) * 4 + 0] = min(255, int(r / n * 255 / a + 0.5))
            out[(y * size + x) * 4 + 1] = min(255, int(g / n * 255 / a + 0.5))
            out[(y * size + x) * 4 + 2] = min(255, int(b / n * 255 / a + 0.5))
            out[(y * size + x) * 4 + 3] = a
    return bytes(out), ss


# ----------------------------------------------------------------- encoders

def png(width, height, rgba):
    """minimal PNG encoder, filter 0, zlib level 9."""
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


ICO_DIB_SIZES = (16, 24, 32, 48)
ICO_PNG_SIZES = (64, 128, 256)


def ico_entry_dib(size, rgba):
    """one 32 bpp DIB entry ( doubled height + AND mask )."""
    stride = size * 4
    px = bytearray()
    for y in range(size - 1, -1, -1):          # bottom-up
        row = y * stride
        for x in range(size):
            r, g, b, a = rgba[(y * size + x) * 4:(y * size + x) * 4 + 4]
            px += bytes((b, g, r, a))
    mask_stride = ((size + 31) // 32) * 4
    mask = bytearray()
    for y in range(size - 1, -1, -1):
        row = bytearray(mask_stride)
        for x in range(size):
            if rgba[(y * size + x) * 4 + 3] == 0:
                row[x // 8] |= 0x80 >> (x % 8)
        mask += row
    header = struct.pack("<IiiHHIIiiII", 40, size, size * 2, 1, 32, 0,
                         len(px) + len(mask), 0, 0, 0, 0)
    return header + bytes(px) + bytes(mask)


def ico(images):
    """images: list of (size, rgba). DIB for <= 48, PNG above."""
    entries, blobs = [], []
    offset = 6 + 16 * len(images)
    for size, rgba in images:
        if size in ICO_DIB_SIZES:
            blob = ico_entry_dib(size, rgba)
            bc = 32
        else:
            blob = png(size, size, rgba)
            bc = 0
        entries.append(struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0,
                                   1, bc, len(blob), offset))
        blobs.append(blob)
        offset += len(blob)
    return struct.pack("<HHH", 0, 1, len(images)) + b"".join(entries) + b"".join(blobs)


ICNS_PNG = (("ic11", 32), ("ic12", 64), ("ic07", 128),
            ("ic08", 256), ("ic09", 512), ("ic10", 1024))


def icns(images_by_size):
    body = b""
    for tag, size in ICNS_PNG:
        blob = png(size, size, images_by_size[size])
        body += tag.encode() + struct.pack(">I", len(blob) + 8) + blob
    return b"icns" + struct.pack(">I", 8 + len(body)) + body


def probe_icns(data):
    """Walk the entries the way a reader does ( tag, size incl. header )."""
    announced = struct.unpack_from(">I", data, 4)[0]
    tags = []
    off = 8
    while off + 8 <= len(data):
        tag = data[off:off + 4].decode("latin-1")
        size = struct.unpack_from(">I", data, off + 4)[0]
        if size < 8:
            break
        tags.append(tag)
        off += size
    return {"announced": announced, "length": len(data), "tags": tags,
            "ok": announced == len(data) and off == len(data)
            and tags == [t for t, _ in ICNS_PNG]}


def b64_crlf(data, cols=76):
    text = base64.b64encode(data).decode("ascii")
    return "\r\n".join(text[i:i + cols] for i in range(0, len(text), cols)) + "\r\n"


def cpp_hex(data, per_line=16):
    lines = []
    for i in range(0, len(data), per_line):
        lines.append("    " + ", ".join("0x%02x" % b for b in data[i:i + per_line]) + ",")
    return "\r\n".join(lines) + "\r\n"


# ------------------------------------------------------------------- probes

def probe_ico(data):
    """sanity checks on a generated .ico; returns a dict for the logs."""
    count = struct.unpack_from("<H", data, 4)[0]
    res = {"entries": count, "sizes": [], "alpha_levels": {}}
    for e in range(count):
        base = 6 + e * 16
        w = data[base] or 256
        off = struct.unpack_from("<I", data, base + 12)[0]
        res["sizes"].append(w)
        if w <= 48:  # DIB: alpha histogram of the entry
            hdr = off + 40
            H = struct.unpack_from("<i", data, off + 8)[0] // 2
            stride = w * 4
            levels = set()
            for y in range(H):
                row = hdr + (H - 1 - y) * stride
                for x in range(w):
                    levels.add(data[row + x * 4 + 3])
            res["alpha_levels"][w] = len(levels)
    return res


def probe_rgba(rgba, size, role_color):
    c = (size // 2 * size + size // 2) * 4
    return {"center": tuple(rgba[c:c + 3]), "corner_alpha": rgba[3],
            "ok": tuple(rgba[c:c + 3]) == role_color and rgba[3] == 0}


# ------------------------------------------------------------------ pipeline

ROLES = {
    "tools": {"svg": "assets/icon/app-icon.svg", "color": (0x4F, 0xB3, 0xF5)},
    "editor": {"svg": "assets/icon/app-icon-editor.svg", "color": (0xD2, 0x13, 0x39)},
}

MAC_PNGS = (16, 32, 64, 128, 256, 512, 1024)
LINUX = {
    "assets/icon/app-icon.svg": "linux/icons/hicolor/scalable/apps/com.example.lestangOutils.Tools.svg",
    "assets/icon/app-icon-editor.svg": "linux/icons/hicolor/scalable/apps/com.example.lestangOutils.PdfEditor.svg",
}


def generate(root, jobs):
    renders = {}   # role -> {size: rgba}
    for role, info in ROLES.items():
        size, shapes = parse_svg(os.path.join(root, info["svg"]))
        shapes = [(p, hex_rgb(c)) for p, c in shapes]
        LOG.info("role %s: %d shapes, viewBox %d", role, len(shapes), size)
        by_size = {}
        for s in (16, 24, 32, 48, 64, 128, 256, 512, 1024):
            rgba, ss = render(s, shapes, jobs)
            by_size[s] = rgba
            p = probe_rgba(rgba, s, info["color"])
            LOG.debug("role %s %dpx ss=%d probe=%s", role, s, ss, p)
            if not p["ok"]:
                raise RuntimeError("probe failed for %s %dpx: %s" % (role, s, p))
        renders[role] = by_size
        LOG.info("role %s rendered 9 sizes", role)

    written = {}
    blue_ico = ico([(s, renders["tools"][s]) for s in ICO_DIB_SIZES + ICO_PNG_SIZES])
    red_ico = ico([(s, renders["editor"][s]) for s in ICO_DIB_SIZES + ICO_PNG_SIZES])
    written["windows/runner/resources/app_icon.ico"] = blue_ico
    LOG.info("app_icon.ico %d bytes, probe=%s", len(blue_ico), probe_ico(blue_ico))

    cpp = ("/* The ico bytes of the editor icon ( lots 212, 282 and 287 ),\r\n"
           "   the definition of the pair of editor_icon_data.h.\r\n"
           "   Generated from\r\n"
           "   assets/icon/app-icon-editor.svg by the icon pipeline of the\r\n"
           "   repository, never edited by hand. */\r\n"
           '#include "editor_icon_data.h"\r\n\r\n'
           "namespace app_identity {\r\n\r\n"
           "const unsigned char kEditorIconIco[] = {\r\n")
    cpp += cpp_hex(red_ico)
    cpp += ("};\r\n\r\n"
            "const unsigned long kEditorIconIcoSize = sizeof(kEditorIconIco);\r\n\r\n"
            "}  // namespace app_identity\r\n")
    written["windows/runner/editor_icon_data.cpp"] = cpp.encode("ascii")

    hdr = ("/* The ico bytes of the editor icon ( lots 212, 282 and 287 ): generated from\r\n"
           "   assets/icon/app-icon-editor.svg by the icon pipeline of the\r\n"
           "   repository ( rasterize, ico ), never edited by hand. The runner\r\n"
           "   writes them once into the roaming folder of the user, the\r\n"
           "   window, the pin and the jump list of the taskbar read the same\r\n"
           "   file ( app_identity.cpp ). */\r\n"
           "#ifndef RUNNER_EDITOR_ICON_DATA_H_\r\n"
           "#define RUNNER_EDITOR_ICON_DATA_H_\r\n\r\n"
           "#include <cstddef>\r\n\r\n"
           "namespace app_identity {\r\n\r\n"
           "extern const unsigned char kEditorIconIco[];\r\n"
           "extern const unsigned long kEditorIconIcoSize;\r\n\r\n"
           "}  // namespace app_identity\r\n\r\n"
           "#endif  // RUNNER_EDITOR_ICON_DATA_H_\r\n")
    written["windows/runner/editor_icon_data.h"] = hdr.encode("ascii")

    for role in ROLES:
        ic = icns({s: renders[role][s] for s in (32, 64, 128, 256, 512, 1024)})
        pr = probe_icns(ic)
        LOG.info("icns %s: %d bytes, probe=%s", role, len(ic), pr)
        if not pr["ok"]:
            raise RuntimeError("icns probe failed for %s: %s" % (role, pr))
        written["assets/icon/app-icon%s.icns.b64" % ("-editor" if role == "editor" else "")] = \
            b64_crlf(ic).encode("ascii")

    for s in MAC_PNGS:
        written["macos/Runner/Assets.xcassets/AppIcon.appiconset/icon_%d.png" % s] = \
            png(s, s, renders["editor"][s])

    for src, dst in LINUX.items():
        with open(os.path.join(root, src), "rb") as f:
            written[dst] = f.read()
    return written


def write_all(root, written):
    for rel, data in sorted(written.items()):
        path = os.path.join(root, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(data)
        LOG.info("wrote %s (%d bytes)", rel, len(data))


def check(root, written):
    bad = []
    for rel, data in sorted(written.items()):
        path = os.path.join(root, rel)
        if not os.path.exists(path):
            bad.append(rel + " (missing)")
            continue
        with open(path, "rb") as f:
            if f.read() != data:
                bad.append(rel + " (differs)")
    return bad


def main():
    ap = argparse.ArgumentParser(description="icon pipeline ( lot 287 )")
    ap.add_argument("--root", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    ap.add_argument("--jobs", type=int, default=min(8, multiprocessing.cpu_count()))
    ap.add_argument("--verbose", action="store_true", help="DEBUG logs ( design time only )")
    ap.add_argument("--check", action="store_true", help="verify installed files, write nothing")
    args = ap.parse_args()

    level = logging.DEBUG if (args.verbose or os.environ.get("ICON_PIPELINE_DEBUG")) else logging.WARNING
    logging.basicConfig(level=level, format="%(levelname)s %(name)s: %(message)s")
    LOG.debug("jobs=%d root=%s", args.jobs, args.root)

    root = os.path.abspath(args.root)
    written = generate(root, max(1, args.jobs))
    if args.check:
        bad = check(root, written)
        if bad:
            LOG.error("check FAILED: %s", "; ".join(bad))
            return 1
        LOG.warning("check OK: %d files match a fresh render", len(written))
        return 0
    write_all(root, written)
    LOG.warning("generated %d files", len(written))
    return 0


if __name__ == "__main__":
    sys.exit(main())
