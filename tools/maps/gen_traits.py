#!/usr/bin/env python3
r"""Generate the Dart stroke table of the three maps from one spreadsheet.

Single source of truth for the stroke settings (widths, colours, dash
patterns, zoom gates, stacking order) of the France, Union and World
maps: tools/maps/map-traits.csv, edited in Excel and exported as
UTF-8 CSV (an .xlsx can be given instead, read with the standard
library only, no dependency). The spreadsheet is in ENGLISH: the
headers below are the contract and the keys (map ids, layer code keys,
legend buttons) are English code identifiers; the shipped geo.db keeps
legacy French keys, the app maps them at the db boundary
(legacyDbMapKeys / legacyDbLayerKeys in lib/core/database.dart).
Running this script rewrites:

  - tools/maps/map-traits.csv      the canonical CSV (text, diffable)
  - lib/features/maps/map_traits.g.dart  the const Dart table the app reads

Usage (from the repository root, Windows PowerShell or Linux):

  python tools\maps\gen_traits.py                 # read the canonical CSV
  python tools\maps\gen_traits.py --check         # CI: exit 1 if stale
  python tools\maps\gen_traits.py path.xlsx       # read an Excel workbook

The zoom gates are all expressed in barKm (the reading of the scale
bar): a row with gateKm = 45 draws only when the bar reads 45 km or
less; gateKm = null draws at every scale. The exact gate column (code)
wins over the zoom text when they disagree; keep the zoom text aligned
on it. The stacking order z: the highest z is drawn first, the lowest
z ends on top.
"""


import csv
import io
import os
import re
import sys
import zipfile
import xml.etree.ElementTree as ET

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_CSV = os.path.join(HERE, "map-traits.csv")
G_DART = os.path.normpath(os.path.join(HERE, "..", "..", "lib", "features", "maps", "map_traits.g.dart"))


HEADERS = [
    "map", "layer (code key)", "subject", "stroke kind",
    "zoom level (scale-bar reading that reveals the stroke)",
    "exact gate (code)", "dash pattern", "width (screen px)",
    "light theme color (AARRGGBB)", "dark theme color (AARRGGBB)",
    "light fill", "dark fill",
    "stacking level (draw order, 1 = first)",
    "stacking (above what)", "legend button", "notes",
    "object type",
]

MAPS = {"france", "european-union", "world"}
OBJECT_TYPES = {"cartography", "border", "route", "transport"}

# database layers expected in the table per map (a typo must not pass silently)
KNOWN_LAYERS = {
    "france": {"neighbours", "departments", "outline", "regions", "motorways",
               "national-roads", "departmental-roads", "municipalities", "rivers", "eez",
               "lgv", "paris", "city-transports"},
    "european-union": {"members-110m", "members-50m", "members-10m", "others-110m",
              "others-50m", "others-10m", "eez", "lakes", "fine-lakes", "outline",
              "regions", "departments", "municipalities", "fr-rivers",
              "fr-motorways", "fr-national-roads", "fr-departmental-roads", "rivers",
              "main-rivers", "raw-neighbour-roads", "lgv", "paris",
              "city-transports"},
    # "countries" stays out of the table: the country rings of the world map
    # never paint, the tap of the card reads them to name the country
    # under the finger
    "world": {"borders", "rivers", "lgv", "lgv-stations"},
}

# open polylines: never closed even when their objectType is border
OPEN_LAYERS = {"rivers", "fr-rivers", "main-rivers", "motorways",
               "fr-motorways", "national-roads", "fr-national-roads", "departmental-roads",
               "fr-departmental-roads", "raw-neighbour-roads", "lgv", "paris",
               "city-transports"}

NS = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"


def die(msg):
    raise SystemExit("gen_traits: ERROR: " + msg)


def num(s):
    s = str(s).strip().replace(",", ".").replace("\xa0", "")
    if s == "":
        return None
    return round(float(s), 2)


def num_str(x):
    """canonical CSV number: dot decimal, no trailing zero"""
    if x is None:
        return ""
    if float(x) == int(x):
        return str(int(x))
    return ("%.2f" % x).rstrip("0").rstrip(".")


def parse_color(s, default_field=None):
    """returns (value_int_or_None, style_field_or_None)"""
    s = str(s).strip()
    if s == "":
        return None, None
    m = re.search(r"style\.(\w+)", s)
    if m:
        return None, m.group(1)
    if "by style:" in s.lower():
        return None, default_field
    m = re.search(r"(?:#|0x)([0-9A-Fa-f]{8})\b", s)
    if m:
        return int(m.group(1), 16), None
    m = re.search(r"#([0-9A-Fa-f]{6})\b", s)
    if m:
        return 0xFF000000 | int(m.group(1), 16), None
    return None, None  # unrecognised text (e.g. "tinted by state"): no fixed colour


def parse_gate(zoom_text, gate_text):
    """returns (gate_km_or_None, lod_bool); the exact gate (code) wins over
    the zoom text, except that "always" in the zoom text means every scale"""
    z = str(zoom_text).lower()
    g = str(gate_text)
    if "always" in z:
        return None, False
    m = re.search(r"barKm\s*<=\s*([\d.,]+)", g)
    if m:
        return num(m.group(1)), False
    m = re.search(r"bar at ~?([\d.,]+)\s*km or less", z)
    if m:
        return num(m.group(1)), False
    if "lod" in g.lower():
        return None, True
    return None, False


def parse_width(stroke_kind, width_text):
    """returns (width, width_alt, point_radius, point_spacing)"""
    w = str(width_text).strip()
    if "invisible" in str(stroke_kind).lower():
        return 0.0, None, None, None
    m = re.search(r"([\d.,]+)\s*\(true outline\)\s*,\s*([\d.,]+)\s*\(square rim", w)
    if m:
        return num(m.group(1)), num(m.group(2)), None, None
    if w.startswith("("):
        # a pure point row: the radius and the spacing live in the stroke-kind cell
        pm = re.search(r"dots of ([\d.,]+)\s*px spaced ([\d.,]+)\s*px apart", str(stroke_kind))
        if pm:
            return None, None, num(pm.group(1)), num(pm.group(2))
        return None, None, None, None
    return num(w), None, None, None


def parse_dashes(pattern_text):
    """returns (dashes, dashes2): the "A px / B px" pairs in order"""
    pairs = re.findall(r"([\d.,]+)\s*px\s*/\s*([\d.,]+)\s*px", str(pattern_text))
    if not pairs:
        return None, None
    first = [num(pairs[0][0]), num(pairs[0][1])]
    second = [num(pairs[1][0]), num(pairs[1][1])] if len(pairs) > 1 else None
    return first, second


def parse_rule(row, lineno):
    def col(prefix):
        for k, v in row.items():
            if k.startswith(prefix):
                return v
        return ""

    r = {}
    r["map"] = str(col("map")).strip().lower()
    r["layer"] = str(col("layer")).strip()
    r["subject"] = str(col("subject")).strip()
    r["strokeKind"] = str(col("stroke kind")).strip()
    r["zoomText"] = str(col("zoom level")).strip()
    r["gateText"] = str(col("exact gate")).strip()
    r["patternText"] = str(col("dash pattern")).strip()
    r["widthText"] = str(col("width")).strip()
    r["colorLightText"] = str(col("light theme color")).strip()
    r["colorDarkText"] = str(col("dark theme color")).strip()
    r["fillLightText"] = str(col("light fill")).strip()
    r["fillDarkText"] = str(col("dark fill")).strip()
    r["z"] = int(num(col("stacking level")) or 0)
    r["above"] = str(col("stacking (above")).strip()
    r["group"] = str(col("legend button")).strip()
    r["notes"] = str(col("notes")).strip()
    r["objectType"] = str(col("object type")).strip()

    if r["map"] not in MAPS:
        die("line %d: unknown map %r" % (lineno, r["map"]))
    if r["objectType"] and r["objectType"] not in OBJECT_TYPES:
        die("line %d: unknown object type %r" % (lineno, r["objectType"]))
    if not r["layer"]:
        die("line %d: empty layer" % lineno)

    gate, lod = parse_gate(r["zoomText"], r["gateText"])
    r["gateKm"] = gate
    r["lod"] = lod

    width, width_alt, pr, ps = parse_width(r["strokeKind"], r["widthText"])
    r["width"], r["widthAlt"], r["pointRadius"], r["pointSpacing"] = width, width_alt, pr, ps

    dashes, dashes2 = parse_dashes(r["patternText"])
    r["dashes"], r["dashes2"] = dashes, dashes2

    cl, cs = parse_color(r["colorLightText"], default_field="border")
    cd, _ = parse_color(r["colorDarkText"])
    if str(r["colorDarkText"]).lower().startswith("same") or cd is None:
        cd = cl
    r["colorLight"], r["colorDark"], r["colorStyle"] = cl, cd, cs

    fl, fs = parse_color(r["fillLightText"], default_field="land")
    fd, _ = parse_color(r["fillDarkText"])
    if str(r["fillDarkText"]).lower().startswith("same") or fd is None:
        fd = fl
    if "eupalette" in r["fillLightText"].lower() or "tinted by state" in r["fillLightText"].lower():
        fs = "euPalette"
    r["fillLight"], r["fillDark"], r["fillStyle"] = fl, fd, fs

    sk = r["strokeKind"].lower()
    if "closed" in sk:
        r["closes"] = True
    elif "open" in sk:
        r["closes"] = False
    elif r["objectType"] in ("route", "transport", "cartography") or r["layer"] in OPEN_LAYERS:
        r["closes"] = False
    else:
        r["closes"] = True

    if not r["layer"].startswith("(") and r["layer"] not in KNOWN_LAYERS.get(r["map"], set()):
        die("line %d: layer %r unknown of map %s (typo?)" % (lineno, r["layer"], r["map"]))
    if not (1 <= r["z"] <= 99):
        die("line %d: stacking level %d out of 1..99" % (lineno, r["z"]))
    return r


# ---------- readers ----------

def read_csv(path):
    with io.open(path, "r", encoding="utf-8-sig", newline="") as f:
        rd = csv.reader(f, delimiter=";")
        rows = [r for r in rd if any(c.strip() for c in r)]
    if not rows:
        die("empty CSV: " + path)
    header = [h.strip() for h in rows[0]]
    if header[:2] != HEADERS[:2] or "object type" not in header:
        die("unexpected header: %r" % header)
    out = []
    for raw in rows[1:]:
        raw = (raw + [""] * len(header))[: len(header)]
        out.append(dict(zip(header, raw)))
    return out


def read_xlsx(path):
    z = zipfile.ZipFile(path)
    shared = []
    if "xl/sharedStrings.xml" in z.namelist():
        root = ET.fromstring(z.read("xl/sharedStrings.xml"))
        for si in root.findall(NS + "si"):
            shared.append("".join(t.text or "" for t in si.iter(NS + "t")))

    def col_idx(ref):
        m = re.match(r"([A-Z]+)", ref)
        c = 0
        for ch in m.group(1):
            c = c * 26 + (ord(ch) - 64)
        return c - 1

    sheets = sorted(n for n in z.namelist() if re.match(r"xl/worksheets/sheet\d+\.xml", n))
    if not sheets:
        die("no sheet in " + path)
    root = ET.fromstring(z.read(sheets[0]))
    grid = []
    for row in root.iter(NS + "row"):
        cells = {}
        for c in row.findall(NS + "c"):
            t = c.get("t")
            v = c.find(NS + "v")
            isv = c.find(NS + "is")
            if t == "s" and v is not None:
                val = shared[int(v.text)]
            elif t == "inlineStr" and isv is not None:
                val = "".join(x.text or "" for x in isv.iter(NS + "t"))
            elif v is not None:
                val = v.text
            else:
                val = ""
            cells[col_idx(c.get("r"))] = val
        if cells:
            grid.append([cells.get(i, "") for i in range(max(cells) + 1)])
    if not grid:
        die("empty sheet in " + path)
    header = [str(h).strip() for h in grid[0]]
    if header[:2] != HEADERS[:2] or "object type" not in header:
        die("unexpected header: %r" % header)
    out = []
    for raw in grid[1:]:
        raw = (raw + [""] * len(header))[: len(header)]
        # numeric cells: normalise the float artifacts of Excel (2.2000000000000002)
        norm = []
        for h, v in zip(header, raw):
            v = str(v)
            if re.fullmatch(r"-?\d+\.\d+", v):
                n = num(v)
                v = num_str(n)
            norm.append(v)
        out.append(dict(zip(header, norm)))
    return out


# ---------- writers ----------

def write_csv(path, header, raw_rows):
    buf = io.StringIO()
    w = csv.writer(buf, delimiter=";", lineterminator="\n", quoting=csv.QUOTE_MINIMAL)
    w.writerow(header)
    for row in raw_rows:
        w.writerow([row.get(h, "") for h in header])
    data = b"\xef\xbb\xbf" + buf.getvalue().encode("utf-8")
    with open(path, "wb") as f:
        f.write(data)


def esc(s):
    return str(s).replace("\\", "\\\\").replace("'", "\\'")


def fmt_dashes(d):
    if d is None:
        return "null"
    return "[" + ", ".join(fmt_num(x) for x in d) + "]"


def fmt_num(x):
    if x is None:
        return "null"
    if float(x) == int(x):
        return "%d.0" % int(x)
    return repr(round(float(x), 2))


def fmt_color(c):
    return "null" if c is None else "0x%08X" % c


def write_g_dart(path, rules):
    L = []
    L.append("// GENERATED FILE - do not edit by hand.")
    L.append("// Source of truth: tools/maps/map-traits.csv (edited in Excel, exported")
    L.append("// as UTF-8 CSV; an .xlsx works too). Regenerate with:")
    L.append("//   python tools/maps/gen_traits.py            (or gen_traits.py --check in CI)")
    L.append("// Fields: gateKm = the layer draws only when the scale bar reads gateKm or")
    L.append("// less (null = every scale); z = stacking level, the highest z is drawn")
    L.append("// first, the lowest z ends on top; colorStyle/fillStyle reference a field")
    L.append("// of WorldStyle on the world map (border, land, grid, outline...).")
    L.append("import 'map_styles.dart';")
    L.append("")
    L.append("const List<TraitRule> kTraitRules = <TraitRule>[")
    for r in rules:
        f = []
        f.append("map: '%s'" % esc(r["map"]))
        f.append("layer: '%s'" % esc(r["layer"]))
        f.append("subject: '%s'" % esc(r["subject"]))
        f.append("objectType: '%s'" % esc(r["objectType"]))
        f.append("strokeKind: '%s'" % esc(r["strokeKind"]))
        f.append("gateKm: %s" % fmt_num(r["gateKm"]))
        f.append("width: %s" % fmt_num(r["width"]))
        f.append("widthAlt: %s" % fmt_num(r["widthAlt"]))
        f.append("dashes: %s" % fmt_dashes(r["dashes"]))
        f.append("dashes2: %s" % fmt_dashes(r["dashes2"]))
        f.append("pointRadius: %s" % fmt_num(r["pointRadius"]))
        f.append("pointSpacing: %s" % fmt_num(r["pointSpacing"]))
        f.append("colorLight: %s" % fmt_color(r["colorLight"]))
        f.append("colorDark: %s" % fmt_color(r["colorDark"]))
        f.append("colorStyle: %s" % ("null" if r["colorStyle"] is None else "'%s'" % esc(r["colorStyle"])))
        f.append("fillLight: %s" % fmt_color(r["fillLight"]))
        f.append("fillDark: %s" % fmt_color(r["fillDark"]))
        f.append("fillStyle: %s" % ("null" if r["fillStyle"] is None else "'%s'" % esc(r["fillStyle"])))
        f.append("lod: %s" % ("true" if r["lod"] else "false"))
        f.append("closes: %s" % ("true" if r["closes"] else "false"))
        f.append("z: %d" % r["z"])
        f.append("group: %s" % ("null" if not r["group"] else "'%s'" % esc(r["group"])))
        f.append("notes: '%s'" % esc(r["notes"]))
        L.append("  TraitRule(%s)," % ", ".join(f))
    L.append("];")
    L.append("")
    text = "\n".join(L)
    # the generated file follows the LF storage of the other generated files
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    check = "--check" in sys.argv
    src = args[0] if args else DEFAULT_CSV
    if not os.path.exists(src):
        die("file not found: " + src)
    raw_rows = read_xlsx(src) if src.lower().endswith(".xlsx") else read_csv(src)

    rules = []
    seen = set()
    for i, row in enumerate(raw_rows, start=2):
        r = parse_rule(row, i)
        key = (r["map"], r["layer"])
        if key in seen:
            die("line %d: duplicate map/layer %r" % (i, key))
        seen.add(key)
        rules.append(r)

    for m, layers in KNOWN_LAYERS.items():
        for lay in sorted(layers):
            if (m, lay) not in seen:
                sys.stderr.write("gen_traits: warning: %s/%s missing from the table\n" % (m, lay))

    header = HEADERS
    csv_path = DEFAULT_CSV
    write_csv(csv_path, header, raw_rows)
    write_g_dart(G_DART, rules)
    print("gen_traits: %d rules -> %s and %s" % (len(rules), csv_path, G_DART))

    if check:
        # recompute in memory and compare with what is on disk
        import tempfile
        ok = True
        with tempfile.TemporaryDirectory() as td:
            c2 = os.path.join(td, "t.csv")
            g2 = os.path.join(td, "t.g.dart")
            write_csv(c2, header, raw_rows)
            write_g_dart(g2, rules)
            for a, b in ((csv_path, c2), (G_DART, g2)):
                with open(a, "rb") as f:
                    da = f.read()
                with open(b, "rb") as f:
                    db = f.read()
                if da != db:
                    ok = False
                    print("gen_traits: STALE: %s (rerun gen_traits.py)" % a)
        if not ok:
            sys.exit(1)
        print("gen_traits: --check OK")


if __name__ == "__main__":
    main()
