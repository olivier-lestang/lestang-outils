#!/usr/bin/env python3
"""Builds the application icon of every platform from the vector source
   assets/icon/app-icon.svg, with the standard library alone: the SVG
   of the icon is deliberately simple ( one rounded square with a
   diagonal sky gradient, one white path on top ), the renderer parses
   its two shapes and rasterizes them itself, no external dependency.
   Outputs ( none of them goes to the repository, they are binaries:
   the runner folders of the platforms live on the machine of the
   author ) :
   - build/icon/icon-1024.png : the master render, for the stores ;
   - build/icon/icon.ico : the Windows icon, sizes 16 to 256 ;
   - build/icon/mipmap-*/ic_launcher.png : the Android launchers.
   Usage: python3 tools/make_icon.py
   SPDX-License-Identifier: MIT."""
import math
import os
import re
import struct
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
SVG = os.path.join(HERE, '..', 'assets', 'icon', 'app-icon.svg')
OUT = os.path.join(HERE, '..', 'build', 'icon')
SS = 2  # supersampling of the master render
MASTER = 1024
ICO_SIZES = [16, 24, 32, 48, 64, 128, 256]
MIPMAP_SIZES = [48, 72, 96, 144, 192]


# ---------------- SVG parsing ----------------

def parse_path(d):
    """the commands of a path, as a list of (letter, numbers)"""
    tokens = re.findall(r'([MmLlCcZz])|(-?\d*\.?\d+(?:e[-+]?\d+)?)',
                        d.replace(',', ' '))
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
    return cmds


def flatten(cmds, steps=32):
    """the subpaths of the path as lists of (x, y) vertices, the cubic
       Bezier segments become polylines"""
    subpaths, cur, pos, start = [], [], None, None
    for cmd, args in cmds:
        i = 0
        if cmd == 'M':
            if cur:
                subpaths.append(cur)
            pos = (args[0], args[1])
            start, cur = pos, [pos]
            i = 2
        elif cmd == 'm':
            if cur:
                subpaths.append(cur)
            pos = (pos[0] + args[0], pos[1] + args[1]) if pos \
                else (args[0], args[1])
            start, cur = pos, [pos]
            i = 2
        elif cmd in 'Zz':
            if cur:
                subpaths.append(cur)
                cur = []
            pos = start
            continue
        while i < len(args):
            if cmd in 'LlCcsS' and pos is None:
                raise SystemExit('path starts without a move')
            if cmd == 'L':
                pos = (args[i], args[i + 1])
                cur.append(pos)
                i += 2
            elif cmd == 'l':
                pos = (pos[0] + args[i], pos[1] + args[i + 1])
                cur.append(pos)
                i += 2
            elif cmd in 'Cc':
                if cmd == 'c':
                    p1 = (pos[0] + args[i], pos[1] + args[i + 1])
                    p2 = (pos[0] + args[i + 2], pos[1] + args[i + 3])
                    p3 = (pos[0] + args[i + 4], pos[1] + args[i + 5])
                else:
                    p1 = (args[i], args[i + 1])
                    p2 = (args[i + 2], args[i + 3])
                    p3 = (args[i + 4], args[i + 5])
                for s in range(1, steps + 1):
                    t = s / steps
                    u = 1 - t
                    cur.append((u ** 3 * pos[0] + 3 * u ** 2 * t * p1[0]
                                + 3 * u * t ** 2 * p2[0] + t ** 3 * p3[0],
                                u ** 3 * pos[1] + 3 * u ** 2 * t * p1[1]
                                + 3 * u * t ** 2 * p2[1] + t ** 3 * p3[1]))
                pos = p3
                i += 6
            else:
                raise SystemExit('path command not handled: %s' % cmd)
    if cur:
        subpaths.append(cur)
    return subpaths


def parse_transform(text):
    """translate, scale and rotate of the transform attribute, composed
       into one matrix ( a, b, c, d, e, f )"""
    m = (1.0, 0.0, 0.0, 1.0, 0.0, 0.0)
    for name, argstr in re.findall(r'(translate|scale|rotate)\(([^)]*)\)',
                                   text):
        v = [float(x) for x in argstr.replace(',', ' ').split()]
        if name == 'translate':
            t = (1, 0, 0, 1, v[0], v[1])
        elif name == 'scale':
            s = (v[0], v[1] if len(v) > 1 else v[0])
            t = (s[0], 0, 0, s[1], 0, 0)
        else:
            ang = math.radians(v[0])
            cx, cy = (v[1], v[2]) if len(v) > 2 else (0.0, 0.0)
            co, si = math.cos(ang), math.sin(ang)
            t = (co, si, -si, co,
                 cx - co * cx + si * cy, cy - si * cx - co * cy)
        m = (m[0] * t[0] + m[2] * t[1],
             m[1] * t[0] + m[3] * t[1],
             m[0] * t[2] + m[2] * t[3],
             m[1] * t[2] + m[3] * t[3],
             m[0] * t[4] + m[2] * t[5] + m[4],
             m[1] * t[4] + m[3] * t[5] + m[5])
    return m


def apply(m, p):
    return (m[0] * p[0] + m[2] * p[1] + m[4],
            m[1] * p[0] + m[3] * p[1] + m[5])


# ---------------- rasterization ----------------

def gradient_diagonal(stops, size):
    """the RGB bytes of the gradient along the diagonal: the linear
       gradient runs from corner (0,0) to corner (1,1) of the square,
       its parameter of the pixel (x, y) is ((x + y) / size) / 2"""
    out = bytearray((2 * size + 1) * 3)
    for s in range(2 * size + 1):
        t = max(0.0, min(1.0, (s / size) / 2))
        lo, hi = stops[0], stops[-1]
        for a, b in zip(stops, stops[1:]):
            if a[0] <= t <= b[0]:
                lo, hi = a, b
                break
        span = (hi[0] - lo[0]) or 1.0
        u = max(0.0, min(1.0, (t - lo[0]) / span))
        for c in range(3):
            out[s * 3 + c] = int(round(
                lo[1][c] + (hi[1][c] - lo[1][c]) * u))
    return out


def shape_mask(subpaths, size):
    """the coverage of the filled shape, a 0/255 byte mask at the given
       size, even-odd scanline fill of the polygon rings"""
    edges = []
    for sp in subpaths:
        if len(sp) < 3:
            continue
        for a, b in zip(sp, sp[1:] + [sp[0]]):
            if a[1] != b[1]:
                edges.append((min(a[1], b[1]), max(a[1], b[1]),
                             a[0], b[0]))
    mask = bytearray(size * size)
    for row in range(size):
        y = row + 0.5
        crossings = []
        for y0, y1, x0, x1 in edges:
            if y0 <= y < y1:
                crossings.append(x0 + (y - y0) * (x1 - x0) / (y1 - y0))
        if not crossings:
            continue
        crossings.sort()
        base = row * size
        for i in range(0, len(crossings) - 1, 2):
            a = max(0, int(crossings[i] + 0.5))
            b = min(size, int(crossings[i + 1] + 0.5))
            if b > a:
                mask[base + a:base + b] = b'\xff' * (b - a)
    return mask


def render(subpaths, size, stops, radius):
    """the RGBA render at one size: the rounded gradient square with
       the white shape on top"""
    diag = gradient_diagonal(stops, size)
    r2 = radius ** 2
    px = bytearray(size * size * 4)
    for y in range(size):
        cy = min(max(y + 0.5, radius), size - radius)
        row = bytearray()
        yrow = y * size * 4
        inside_row = []
        for x in range(size):
            cx = min(max(x + 0.5, radius), size - radius)
            inside_row.append(
                (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r2)
        for x in range(size):
            o = yrow + x * 4
            if inside_row[x]:
                s = (x + y) * 3
                px[o] = diag[s]
                px[o + 1] = diag[s + 1]
                px[o + 2] = diag[s + 2]
                px[o + 3] = 255
    scale = size / 1024.0
    scaled = [[(x * scale, y * scale) for x, y in sp]
              for sp in subpaths]
    mask = shape_mask(scaled, size)
    for i in range(size * size):
        if mask[i]:
            a = mask[i] / 255.0
            o = i * 4
            for c in range(3):
                px[o + c] = int(px[o + c] + (255 - px[o + c]) * a)
    return px


def resize(px, size, n):
    """the area average of a render, from size to n ( size % n == 0 )"""
    k = size // n
    out = bytearray(n * n * 4)
    for y in range(n):
        for x in range(n):
            r = g = b = a = count = 0
            for dy in range(k):
                base = ((y * k + dy) * size + x * k) * 4
                for dx in range(k):
                    r += px[base]; g += px[base + 1]
                    b += px[base + 2]; a += px[base + 3]
                    base += 4
                    count += 1
            o = (y * n + x) * 4
            out[o] = r // count
            out[o + 1] = g // count
            out[o + 2] = b // count
            out[o + 3] = a // count
    return out


def png(width, height, px):
    """the PNG of an RGBA render, with the standard library alone"""
    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw += px[y * stride:(y + 1) * stride]

    def chunk(tag, data):
        return struct.pack('>I', len(data)) + tag + data + \
            struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff)

    ihdr = struct.pack('>IIBBBBB', width, height, 8, 6, 0, 0, 0)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', ihdr) +
            chunk(b'IDAT', zlib.compress(bytes(raw), 9)) +
            chunk(b'IEND', b''))


def ico(entries):
    """the Windows icon: every size as an embedded PNG entry"""
    out = struct.pack('<HHH', 0, 1, len(entries))
    offset = 6 + 16 * len(entries)
    for size, data in entries:
        w = 0 if size >= 256 else size
        out += struct.pack('<BBBBHHII', w, w, 0, 0, 1, 32,
                           len(data), offset)
        offset += len(data)
    for _, data in entries:
        out += data
    return out


def main():
    src = open(SVG, encoding='utf-8').read()
    stops = [(float(m[0]), (int(m[1][1:3], 16), int(m[1][3:5], 16),
                            int(m[1][5:7], 16)))
             for m in re.findall(
                 r'<stop offset="([^"]+)" stop-color="(#[0-9a-fA-F]{6})"',
                 src)]
    m = re.search(r'<path[^>]*fill="#FFFFFF"[^>]*?d="([^"]+)"', src)
    attrs = m.string[m.start():m.start(1)]
    d = m.group(1)
    transform = re.search(r'transform="([^"]+)"', attrs)
    subpaths = flatten(parse_path(d))
    if transform:
        tm = parse_transform(transform.group(1))
        subpaths = [[apply(tm, p) for p in sp] for sp in subpaths]
    radius = float(re.search(r'rx="([^"]+)"', src).group(1))
    os.makedirs(OUT, exist_ok=True)
    big = render(subpaths, MASTER * SS, stops, radius * SS)
    master = resize(big, MASTER * SS, MASTER)
    with open(os.path.join(OUT, 'icon-1024.png'), 'wb') as f:
        f.write(png(MASTER, MASTER, master))
    entries = []
    for size in ICO_SIZES:
        entries.append((size, png(size, size,
                                  resize(master, MASTER, size))))
    with open(os.path.join(OUT, 'icon.ico'), 'wb') as f:
        f.write(ico(entries))
    for size in MIPMAP_SIZES:
        d = os.path.join(OUT, 'mipmap-%dx' % (size * 4 // 3))
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, 'ic_launcher.png'), 'wb') as f:
            f.write(png(size, size, resize(master, MASTER, size)))
    print('icones generees dans build/icon :')
    print('  icon-1024.png, icon.ico, mipmap-*/ic_launcher.png')
    print('Windows : remplacer windows/runner/resources/app_icon.ico')
    print('Android : copier les mipmap-*/ic_launcher.png dans '
          'android/app/src/main/res/')


if __name__ == '__main__':
    main()
