#!/usr/bin/env python3
"""Builds and installs the application icon of every platform from the
   vector source assets/icon/app-icon.svg, with the standard library
   alone: the SVG of the icon is deliberately simple ( one rounded
   square with a diagonal sky gradient, one white path on top ), the
   renderer parses its two shapes and rasterizes them itself, no
   external dependency.
   The platform folders ( windows/, android/, ios/, macos/ ) are not
   committed to the repository, they live on the machine of the
   author: the script installs the icon in every one of them it finds
   next to the repository, and reports the platforms it did not see:
   - windows/runner/resources/app_icon.ico ( the .ico of the runner ) ;
   - android/app/src/main/res/mipmap-*/ic_launcher.png ( densities
     mdpi to xxxhdpi ) ;
   - macos/Runner/Resources/app_icon.icns ( the .icns the AppInfo
     configuration of the runner references ) ;
   - ios/Runner/Assets.xcassets/AppIcon.appiconset/ ( the whole classic
     set of the Xcode template, Contents.json included ) ;
   - linux/ has no icon of its own, the session does: the launchers
     go to the hicolor theme of the user, the runner asks GTK for the
     window icon by name ( idempotent patch of my_application.cc ) and
     a .desktop entry names the same icon for the menus of the
     desktop environments ;
   - build/icon/ keeps the master render for the stores.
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

# the classic AppIcon set of the Xcode template of Flutter, for the
# runners whose folder arrived without it
_IOS_APPICON_JSON = '''{
  "images" : [
    {"size" : "20x20", "idiom" : "iphone", "filename" : "Icon-App-20x20@2x.png", "scale" : "2x"},
    {"size" : "20x20", "idiom" : "iphone", "filename" : "Icon-App-20x20@3x.png", "scale" : "3x"},
    {"size" : "29x29", "idiom" : "iphone", "filename" : "Icon-App-29x29@1x.png", "scale" : "1x"},
    {"size" : "29x29", "idiom" : "iphone", "filename" : "Icon-App-29x29@3x.png", "scale" : "3x"},
    {"size" : "40x40", "idiom" : "iphone", "filename" : "Icon-App-40x40@2x.png", "scale" : "2x"},
    {"size" : "40x40", "idiom" : "iphone", "filename" : "Icon-App-40x40@3x.png", "scale" : "3x"},
    {"size" : "60x60", "idiom" : "iphone", "filename" : "Icon-App-60x60@2x.png", "scale" : "2x"},
    {"size" : "60x60", "idiom" : "iphone", "filename" : "Icon-App-60x60@3x.png", "scale" : "3x"},
    {"size" : "20x20", "idiom" : "ipad", "filename" : "Icon-App-20x20@1x.png", "scale" : "1x"},
    {"size" : "20x20", "idiom" : "ipad", "filename" : "Icon-App-20x20@2x.png", "scale" : "2x"},
    {"size" : "29x29", "idiom" : "ipad", "filename" : "Icon-App-29x29@1x.png", "scale" : "1x"},
    {"size" : "29x29", "idiom" : "ipad", "filename" : "Icon-App-29x29@2x.png", "scale" : "2x"},
    {"size" : "40x40", "idiom" : "ipad", "filename" : "Icon-App-40x40@1x.png", "scale" : "1x"},
    {"size" : "40x40", "idiom" : "ipad", "filename" : "Icon-App-40x40@2x.png", "scale" : "2x"},
    {"size" : "76x76", "idiom" : "ipad", "filename" : "Icon-App-76x76@1x.png", "scale" : "1x"},
    {"size" : "76x76", "idiom" : "ipad", "filename" : "Icon-App-76x76@2x.png", "scale" : "2x"},
    {"size" : "83.5x83.5", "idiom" : "ipad", "filename" : "Icon-App-83.5x83.5@2x.png", "scale" : "2x"},
    {"size" : "1024x1024", "idiom" : "ios-marketing", "filename" : "Icon-App-1024x1024@1x.png", "scale" : "1x"}
  ],
  "info" : {"version" : 1, "author" : "xcode"}
}
'''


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
    """the area average of a render, from size to n, any ratio"""
    out = bytearray(n * n * 4)
    inv = size / n
    for ty in range(n):
        sy0, sy1 = ty * inv, (ty + 1) * inv
        iy0, iy1 = int(sy0), math.ceil(sy1)
        for tx in range(n):
            sx0, sx1 = tx * inv, (tx + 1) * inv
            jx0, jx1 = int(sx0), math.ceil(sx1)
            r = g = b = a = wsum = 0.0
            for sy in range(iy0, iy1):
                wy = min(sy1, sy + 1) - max(sy0, sy)
                if wy <= 0:
                    continue
                base = sy * size
                for sx in range(jx0, jx1):
                    wx = min(sx1, sx + 1) - max(sx0, sx)
                    if wx <= 0:
                        continue
                    wgt = wx * wy
                    o = (base + sx) * 4
                    r += px[o] * wgt
                    g += px[o + 1] * wgt
                    b += px[o + 2] * wgt
                    a += px[o + 3] * wgt
                    wsum += wgt
            o = (ty * n + tx) * 4
            out[o] = int(r / wsum + .5)
            out[o + 1] = int(g / wsum + .5)
            out[o + 2] = int(b / wsum + .5)
            out[o + 3] = int(a / wsum + .5)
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
    installs = []

    # Windows: the .ico of the runner, the template names it
    # app_icon.ico and the resource file compiles it in
    ico_target = os.path.join(HERE, '..', 'windows', 'runner', 'resources',
                              'app_icon.ico')
    if os.path.isdir(os.path.dirname(ico_target)):
        with open(ico_target, 'wb') as f:
            f.write(ico(entries))
        installs.append('windows/runner/resources/app_icon.ico')

    # Android: the launcher of every density, mdpi to xxxhdpi
    densities = [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                 ('xxhdpi', 144), ('xxxhdpi', 192)]
    res = os.path.join(HERE, '..', 'android', 'app', 'src', 'main', 'res')
    if os.path.isdir(res):
        for name, size in densities:
            folder = os.path.join(res, 'mipmap-' + name)
            os.makedirs(folder, exist_ok=True)
            data = png(size, size, resize(master, MASTER, size))
            for launcher in ('ic_launcher.png', 'ic_launcher_round.png'):
                with open(os.path.join(folder, launcher), 'wb') as f:
                    f.write(data)
        installs.append('android/.../res/mipmap-*/ic_launcher*.png')

    # macOS: the .icns the AppInfo.xcconfig of the runner references,
    # the container holds the sizes 16 to 1024 as embedded PNG entries
    macos = os.path.join(HERE, '..', 'macos', 'Runner', 'Resources')
    if os.path.isdir(macos):
        with open(os.path.join(macos, 'app_icon.icns'), 'wb') as f:
            body = b''
            for tag, size in ((b'icp4', 16), (b'icp5', 32), (b'ic07', 128),
                              (b'ic08', 256), (b'ic09', 512), (b'ic10', 1024)):
                data = png(size, size, resize(master, MASTER, size))
                body += tag + struct.pack('>I', len(data) + 8) + data
            f.write(b'icns' + struct.pack('>I', len(body) + 8) + body)
        installs.append('macos/Runner/Resources/app_icon.icns')

    # iOS: the classic set of the Xcode template, Contents.json included
    appicon = os.path.join(HERE, '..', 'ios', 'Runner', 'Assets.xcassets',
                           'AppIcon.appiconset')
    if os.path.isdir(os.path.dirname(appicon)):
        os.makedirs(appicon, exist_ok=True)
        path_json = os.path.join(appicon, 'Contents.json')
        if os.path.exists(path_json):
            json = open(path_json, encoding='utf-8').read()
        else:
            json = _IOS_APPICON_JSON
            with open(path_json, 'w', encoding='utf-8', newline='\n') as f:
                f.write(json)
        # every file the Contents.json names: the pixel size of a file
        # is the size of its entry times its scale ( 20x20 at 3x = 60 )
        wanted = {}
        for entry in re.findall(r'\{[^{}]*"filename"[^{}]*\}', json):
            mm = re.search(r'"size"\s*:\s*"([\d.]+)x[\d.]+', entry)
            sc = re.search(r'"scale"\s*:\s*"(\d+)x', entry)
            fn = re.search(r'"filename"\s*:\s*"([^"]+)"', entry)
            if mm and sc and fn:
                wanted[fn.group(1)] = int(
                    round(float(mm.group(1)) * int(sc.group(1))))
        for fn, n in wanted.items():
            with open(os.path.join(appicon, fn), 'wb') as f:
                f.write(png(n, n, resize(master, MASTER, n)))
        installs.append('ios/Runner/Assets.xcassets/AppIcon.appiconset/')

    # Linux: no runner folder carries the icon, the session does. The
    # launcher of every size goes to the hicolor theme of the user
    # ( ~/.local/share/icons ), GTK picks it for the window by its name
    # once my_application.cc of the runner asks for it ( the patch is
    # idempotent, it only fires once ), and the desktop environments
    # read a .desktop entry that points to the same name
    linux = os.path.join(HERE, '..', 'linux')
    if os.path.isdir(linux):
        home = os.path.expanduser('~')
        for size in (16, 24, 32, 48, 64, 96, 128, 256, 512):
            folder = os.path.join(home, '.local', 'share', 'icons', 'hicolor',
                                  '%dx%d' % (size, size), 'apps')
            os.makedirs(folder, exist_ok=True)
            with open(os.path.join(folder, 'lestang_outils.png'), 'wb') as f:
                f.write(png(size, size, resize(master, MASTER, size)))
        runner = os.path.join(linux, 'runner', 'my_application.cc')
        if os.path.exists(runner):
            src = open(runner, encoding='utf-8').read()
            if 'gtk_window_set_icon_name' not in src:
                patched = re.sub(
                    r'([ \t]*)(gtk_window_set_title\(window,)',
                    r'\1gtk_window_set_icon_name(window, "lestang_outils");'
                    r'\n\1\2', src, count=1)
                if patched != src:
                    with open(runner, 'w', encoding='utf-8',
                              newline='\n') as f:
                        f.write(patched)
        bundle = os.path.join(HERE, '..', 'build', 'linux', 'x64', 'release',
                              'bundle', 'lestang_outils')
        desktop = os.path.join(home, '.local', 'share', 'applications',
                               'lestang_outils.desktop')
        os.makedirs(os.path.dirname(desktop), exist_ok=True)
        entry = ('[Desktop Entry]\nType=Application\nName=Lestang Outils\n'
                 'Exec=%s\nIcon=lestang_outils\n'
                 'Categories=Utility;\n'
                 % (bundle if os.path.exists(bundle) else 'lestang_outils'))
        with open(desktop, 'w', encoding='utf-8', newline='\n') as f:
            f.write(entry)
        installs.append('linux : ~/.local/share/icons/hicolor/ '
                        '( + my_application.cc, + .desktop )')

    print('icones generees dans build/icon ( icon-1024.png, icon.ico )')
    if installs:
        for i in installs:
            print('installe :', i)
    else:
        print('aucun dossier de plateforme a cote du depot '
              '( windows, android, ios, macos ) : lancez le script '
              'dans une copie de travail avec les runners generes')


if __name__ == '__main__':
    main()
