/* The French meanings of the HSK words that the human-curated CFDICT
   of Chine Informations covers ( 10633 of the 10969 words ): they
   live in the database ( table hsk_francais, filled by
   tools/hsk_to_db.py from tools/hsk_francais.tsv ), one entry per
   word, up to three French senses joined by semicolons. The dictionary
   is distributed under the Creative Commons Attribution - Share Alike
   licence; the Information tab cites it, the words without an entry
   fall back to the English meaning.
   SPDX-License-Identifier: MIT. */
import 'package:sqlite3/sqlite3.dart'
    show Database, SqliteException;

/* the French senses once loaded, one cache for the whole run */
Map<String, String>? _frenchCache;

/* loads the French table of the database, an empty cache when the
   base is too old to carry it: every word then falls back to the
   English meaning */
Future<void> hskLoadFrench(Database db) async {
  final out = <String, String>{};
  try {
    final rows = db.select('SELECT hanzi, sens FROM hsk_francais');
    for (final row in rows) {
      out[row['hanzi'] as String] = row['sens'] as String;
    }
  } on SqliteException {
    /* an old base without the table: the English fallback answers */
  }
  _frenchCache = out;
}

/* the French senses of a word, null when the dictionary does not
   cover it */
String? hskFrench(String hanzi) => _frenchCache?[hanzi];
