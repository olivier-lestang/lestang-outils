/* The stroke order of every character of the HSK 3.0 vocabulary
   ( 2970 characters, 0 of them without a median table: they render as
   plain text ): the medians live in their own database
   ( assets/db/hsk.db, table hsk_strokes, written by
   tools/migrate_dbs.py and tools/build_db.py ), one
   group of four base-36 digits per point, two digits per coordinate
   on the 1024 canvas, the strokes separated by points; the medians of
   Make Me a Hanzi ( skishore/makemeahanzi ), simplified by a
   Douglas-Peucker pass of epsilon 4. The glyph outlines come from
   the Arphic PL KaitiM GB and UKai fonts, released by Arphic
   Technology under the Arphic Public License; the license travels
   with the source of the app and the Information tab cites it.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' show Offset;

import 'package:sqlite3/sqlite3.dart'
    show Database, SqliteException;

const _b36 = '0123456789abcdefghijklmnopqrstuvwxyz';

/* the medians once loaded, one cache for the whole run */
Map<String, List<List<Offset>>>? _strokesCache;

/* loads the medians table of the database, an empty cache when the
   base is too old to carry it: the characters then render as plain
   text */
Future<void> hskLoadStrokes(Database db) async {
  final out = <String, List<List<Offset>>>{};
  try {
    final rows = db.select('SELECT character, strokes FROM hsk_strokes');
    for (final row in rows) {
      final strokes = _parseStrokes(row['strokes'] as String);
      if (strokes.isNotEmpty) out[row['character'] as String] = strokes;
    }
  } on SqliteException {
    /* an old base without the table: plain text characters */
  }
  _strokesCache = out;
}

/* the medians of one character, null when the table does not cover
   it */
List<List<Offset>>? hanziStrokes(String character) =>
    _strokesCache?[character];

/* the idle trim ( lot 140 ): the stroke medians leave the memory on
   the other screens, the base answers them again on the return */
void hanziUnloadStrokes() => _strokesCache = null;

/* the medians of one character: every stroke decodes as one group of
   four base-36 digits per point */
List<List<Offset>> _parseStrokes(String body) {
  final strokes = <List<Offset>>[];
  for (final s in body.split('.')) {
    if (s.isEmpty) continue;
    final pts = <Offset>[];
    for (var i = 0; i < s.length; i += 4) {
      final x = _b36.indexOf(s[i]) * 36 + _b36.indexOf(s[i + 1]);
      final y = _b36.indexOf(s[i + 2]) * 36 + _b36.indexOf(s[i + 3]);
      /* the y axis of the source points up: the flip of the
      reference rendering, the glyph sits on its baseline */
      pts.add(Offset(x.toDouble(), (900 - y).toDouble()));
    }
    if (pts.length > 1) strokes.add(pts);
  }
  return strokes;
}
