# Writes lib/features/maps/france_points.dart from the sub-prefectures of
# tools/raw.json ( FR_SUBPREFS_STR ), the same points as the web.
# SPDX-License-Identifier: MIT.
import json
import math
import sys

TR = chr(39) * 3  # the Dart raw string delimiter '''
COS = math.cos(math.radians(46.245))

brut = json.load(open('tools/raw.json'))
lines = []
for entry in brut['FR_SUBPREFS_STR'].split(';'):
    parts = entry.split('|')
    if len(parts) < 2:
        continue
    # one town per comma: Name|lon|lat
    for town in '|'.join(parts[1:]).split(','):
        f = town.split('|')
        if len(f) < 3:
            continue
        lon, lat = float(f[1]), float(f[2])
        lines.append('%s|%.3f %.3f' % (f[0], lon * COS, lat))

head = """/* The sub-prefectures of France, the points of the web
   ( FR_SUBPREFS_STR ), the prefectures stay in the embedded base: the
   towns travel here as a Dart constant, the binary base cannot ride
   along a commit.
   One town per line: name, a bar, then the position in the plane of
   the map, x = lon * cos(46.245 deg), y = lat, thousandth of degree.
   The string grows again with tools/maps/make_france_points.py.
   SPDX-License-Identifier: MIT. */
import '../database.dart' show NamedPoint;

/* the %d sub-prefectures of the departments */
const String franceSubPrefsStr = r"""

parse = """
/* the parsed points of the string above, built once at the load of
   the map */
List<NamedPoint> plainPoints(String raw) {
  final out = <NamedPoint>[];
  for (final line in raw.trim().split('\\n')) {
    if (line.isEmpty) continue;
    final bar = line.indexOf('|');
    final space = line.indexOf(' ', bar);
    out.add(NamedPoint(
        line.substring(0, bar),
        double.parse(line.substring(bar + 1, space)),
        double.parse(line.substring(space + 1)),
        ''));
  }
  return out;
}
"""

text = (head % len(lines) + TR + '\n'
        + '\n'.join(lines) + '\n' + TR + ';\n' + parse)
open(sys.argv[1], 'w').write(text)
print('written', len(text), 'bytes,', len(lines), 'sub-prefectures')
