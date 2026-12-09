# Writes lib/features/maps/union_lakes.dart from the lakes_prepare.py payloads.
# SPDX-License-Identifier: MIT.
import sys

TR = chr(39) * 3  # the Dart raw string delimiter '''

coarse = open(sys.argv[2]).read().strip()
fine = open(sys.argv[3]).read().strip()


def wrap(s):
    """one feature per line, hard-wrapped at column 96 on the commas"""
    out = []
    for ln in s.split(';'):
        while len(ln) > 96:
            cut = ln.rfind(',', 0, 96)
            out.append(ln[:cut + 1])
            ln = ln[cut + 1:]
        out.append(ln)
    return '\n'.join(out)


gg = [
    [-1.784, 49.494, -1.742, 49.516, -1.73, 49.507, -1.733, 49.498,
     -1.744, 49.48, -1.752, 49.439, -1.758, 49.431, -1.765, 49.427,
     -1.78, 49.431, -1.846, 49.431, -1.849, 49.433, -1.842, 49.444,
     -1.834, 49.445, -1.837, 49.459, -1.833, 49.464, -1.815, 49.466,
     -1.784, 49.494],
    [-1.635, 49.447, -1.63, 49.44, -1.628, 49.428, -1.641, 49.412,
     -1.645, 49.413, -1.641, 49.424, -1.643, 49.435, -1.635, 49.447],
    [-1.504, 49.731, -1.501, 49.729, -1.501, 49.723, -1.513, 49.711,
     -1.533, 49.703, -1.54, 49.708, -1.534, 49.719, -1.504, 49.731],
    [-1.697, 49.482, -1.693, 49.484, -1.691, 49.475, -1.697, 49.462,
     -1.697, 49.482],
]
je = [
    [-1.44, 49.26, -1.43, 49.251, -1.397, 49.235, -1.398, 49.225,
     -1.389, 49.212, -1.395, 49.207, -1.398, 49.201, -1.4, 49.171,
     -1.417, 49.178, -1.438, 49.179, -1.45, 49.184, -1.466, 49.199,
     -1.479, 49.206, -1.483, 49.206, -1.489, 49.2, -1.5, 49.178,
     -1.522, 49.192, -1.538, 49.185, -1.545, 49.185, -1.54, 49.206,
     -1.551, 49.248, -1.55, 49.26, -1.542, 49.263, -1.519, 49.253,
     -1.502, 49.256, -1.488, 49.267, -1.483, 49.262, -1.46, 49.253,
     -1.455, 49.258, -1.44, 49.26],
]


def rings_const(name, rings):
    parts = []
    for r in rings:
        chunk = ',\n    '.join(
            ', '.join('%g' % v for v in r[i:i + 8]) for i in range(0, len(r), 8))
        parts.append('  [\n    ' + chunk + ',\n  ],')
    return ('const List<List<double>> ' + name + ' = [\n'
            + '\n'.join(parts) + '\n];\n')


head = """/* The European lakes and the Channel Islands of the Union map, drawn
   from Natural Earth ( public domain ): the coarse level keeps the
   lakes of the 1:50M sheet ( the "lacs" layer ), the fine level the
   ones of the 1:10M sheet ( the "lacs-fins" layer ), both simplified
   with a Douglas-Peucker pass; Guernsey and Jersey join the
   neighbouring countries with their real 1:10M coastlines.
   The points live in the plane of the map, x = lon * cos(46.245 deg),
   y = lat, rounded to the thousandth of degree; one feature per line:
   an optional label, a bar, then the "x y" pairs. The strings grow
   again with tools/maps/lakes_prepare.py.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import '../database.dart' show GeoFeature;

"""

parse = """
/* the parsed features of one of the strings above, built once at the
   load of the map; a long feature wraps over several lines, only the
   first one carries the label */
List<GeoFeature> plainFeatures(String raw) {
  final out = <GeoFeature>[];
  var label = '';
  var current = <double>[];
  void flush() {
    if (current.isNotEmpty) {
      out.add(GeoFeature(label, Float32List.fromList(current)));
    }
    current = <double>[];
  }

  for (final line in raw.trim().split('\\n')) {
    if (line.isEmpty) continue;
    final bar = line.indexOf('|');
    if (bar >= 0) {
      flush(); // a new feature brings its label
      label = line.substring(0, bar);
    }
    for (final pair in line.substring(bar + 1).split(',')) {
      if (pair.isEmpty) continue; // the wrapped lines end with a comma
      final space = pair.indexOf(' ');
      current.add(double.parse(pair.substring(0, space)));
      current.add(double.parse(pair.substring(space + 1)));
    }
  }
  flush();
  return out;
}

/* the Channel Islands: Guernsey with its satellites ( Herm, Sark and
   Alderney ), then Jersey */
"""

n_c = len(coarse.split(';'))
n_f = len(fine.split(';'))
text = (head
        + '/* the coarse level: %d lakes of the 1:50M sheet */\n' % n_c
        + 'const String unionLakesStr = r' + TR + '\n'
        + wrap(coarse) + '\n' + TR + ';\n\n'
        + '/* the fine level: %d lakes of the 1:10M sheet */\n' % n_f
        + 'const String unionLakesFineStr = r' + TR + '\n'
        + wrap(fine) + '\n' + TR + ';\n'
        + parse
        + rings_const('guernseyRings', gg) + '\n'
        + rings_const('jerseyRings', je))

open(sys.argv[1], 'w').write(text)
print('written', len(text), 'bytes,', n_c, 'coarse,', n_f, 'fine')
