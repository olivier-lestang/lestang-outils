/* The stamped versions of the bundled databases: every database of
   assets/db carries in its meta table the content fingerprint that
   assets/db/versions.json lists ( openAssetDb compares the two, the
   installed copy of a rebuilt database always refreshes on the
   user's machine ), and every language whose definitions cite a
   historical dictionary keeps a non-empty historic pool for the
   random verb button. A host without the sqlite3 native library
   skips silently.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  try {
    sqlite3.openInMemory().dispose();
  } catch (_) {
    /* no sqlite3 native library on this host: nothing to test */
    return;
  }
  final manifest = jsonDecode(
          File('assets/db/versions.json').readAsStringSync())
      as Map<String, dynamic>;

  test('every bundled database matches versions.json', () {
    final noms = Directory('assets/db')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments!.last)
        .where((n) => n.endsWith('.db'))
        .toSet();
    expect(noms, manifest.keys.toSet(),
        reason: 'the manifest must list every database and nothing else');
    for (final nom in noms) {
      final db = sqlite3.open('assets/db/$nom', mode: OpenMode.readOnly);
      final rs = db.select("SELECT value FROM meta WHERE key='version'");
      expect(rs, isNotEmpty,
          reason: '$nom carries no stamped version: run the build chain '
              '( tools/workbench.py export, tools/build_db.py )');
      expect(rs.first['value'], manifest[nom],
          reason: '$nom: the meta stamp differs from versions.json, the '
              'installed copy would be recopied forever: re-run the chain');
      db.dispose();
    }
  });

  test('the historic pool of the random draw is never empty', () {
    /* the languages whose definitions cite a historical dictionary (
       French Académie and Littré, English Webster, Spanish Real
       Academia, Italian Petrocchi, Portuguese Figueiredo, German
       Sanders, Polish Słownik warszawski, Romanian Academia ) draw
       their random verbs from that pool first; Czech only knows the
       Wiktionary, its pool stays empty and the draw falls back on
       the defined pool */
    const langues = ['fr', 'en', 'es', 'it', 'pt', 'de', 'pl', 'ro'];
    for (final lg in langues) {
      final db = sqlite3.open('assets/db/conjugation_$lg.db',
          mode: OpenMode.readOnly);
      final rs = db.select(
          'SELECT DISTINCT d.verb FROM definitions d JOIN sources s'
          ' ON s.id = d.source_id WHERE s.name NOT LIKE \'%Wiktionary%\''
          ' AND s.name NOT LIKE \'%Wiktionnaire%\'');
      expect(rs, isNotEmpty,
          reason: 'the historic pool of $lg is empty: the random verb '
              'button would draw Wiktionary-only verbs');
      db.dispose();
    }
  });
}
