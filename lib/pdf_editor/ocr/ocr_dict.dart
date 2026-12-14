/* Lot 337: the character dictionaries of the recognition models,
   the character_dict section of the PaddleOCR yml configs parses
   to the class table: class 0 stays the CTC blank, the trailing
   space of use_space_char closes it, so the class c of a model
   reads entry c - 1. SPDX-License-Identifier: MIT. */

/// Parses the character_dict of a PaddleOCR yml config: the
/// "  - x" lines under the key, until the next key walks in. A
/// single-quoted entry strips its quotes and folds its doubled
/// quotes, the way YAML reads it. The walk never throws, a
/// config without the section answers empty.
List<String> parseOcrYmlDict(String yml) {
  final out = <String>[];
  var inDict = false;
  for (final raw in yml.split('\n')) {
    final line = raw.endsWith('\r')
        ? raw.substring(0, raw.length - 1)
        : raw;
    if (inDict) {
      if (line.startsWith('  - ')) {
        var c = line.substring(4);
        /* lot 399: the yml quotes its digits and punctuation
           ( a plain 0 reads as a number to YAML ) and doubles the
           quote inside; the raw parser rode the decode, every
           digit read wrapped in quotes ( '0''0''1''8''7''0' of a
           clean 001870 ) while the bare letters decoded fine */
        if (c.length >= 2 && c.startsWith("'") && c.endsWith("'")) {
          c = c.substring(1, c.length - 1).replaceAll("''", "'");
        }
        out.add(c);
      } else if (line.isNotEmpty) {
        break;
      }
      continue;
    }
    if (line == '  character_dict:') inDict = true;
  }
  return out;
}

/// The dictionary a recognition model decodes with: the yml
/// characters, then the trailing space of use_space_char. Class 0
/// stays the CTC blank, the class c reads entry c - 1, the last
/// class reads the space.
List<String> loadRecDict(String yml) =>
    <String>[...parseOcrYmlDict(yml), ' '];
