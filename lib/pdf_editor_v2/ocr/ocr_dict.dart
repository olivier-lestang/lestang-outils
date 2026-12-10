/* Lot 335: the character dictionary of the recognition model,
   one character per line, class 0 stays the CTC blank so the
   class c of the model reads dict[c - 1].
   SPDX-License-Identifier: MIT. */

/// Parses the dictionary asset, the empty lines drop.
List<String> parseOcrDict(String text) {
  final out = <String>[];
  for (final line in text.split('\n')) {
    final t = line.endsWith('\r')
        ? line.substring(0, line.length - 1)
        : line;
    if (t.isEmpty) continue;
    out.add(t);
  }
  return out;
}
