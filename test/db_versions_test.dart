/* The stamped versions of the bundled databases: every database of
   assets/db carries in its meta table the content fingerprint that
   assets/db/versions.json lists ( openAssetDb compares the two, the
   installed copy of a rebuilt database always refreshes on the
   user's machine ), every language whose definitions cite a
   historical dictionary keeps a non-empty historic pool for the
   random verb button, and the Czech Kott attestations of kott.db
   feed the badge of the conjugation screen and the historic pool
   of the Czech draw. A host without the sqlite3 native library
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
    final names = Directory('assets/db')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.db'))
        .toSet();
    expect(names, manifest.keys.toSet(),
        reason: 'the manifest must list every database and nothing else');
    for (final name in names) {
      final db = sqlite3.open('assets/db/$name', mode: OpenMode.readOnly);
      final rs = db.select("SELECT value FROM meta WHERE key='version'");
      expect(rs, isNotEmpty,
          reason: '$name carries no stamped version: run the build chain '
              '( tools/workbench.py export, tools/build_db.py )');
      expect(rs.first['value'], manifest[name],
          reason: '$name: the meta stamp differs from versions.json, the '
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
       Wiktionary in its definitions, its pool widens with the Kott
       attestations of kott.db ( next test ) */
    const languages = ['fr', 'en', 'es', 'it', 'pt', 'de', 'pl', 'ro'];
    for (final lg in languages) {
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

  test('the Czech pool of the draw reads the Kott attestations', () {
    /* kott.db holds the attestations of the Czech dictionary of Kott
       ( 1878-1893 ): the badge of the conjugation screen reads the
       attested headword, the draw adds the attested verbs to the
       historic pool of the Czech language; every attestation must
       cite a verb of the Czech conjugation database, otherwise the
       badge and the pool would speak of a verb the app cannot show */
    final db = sqlite3.open('assets/db/kott.db', mode: OpenMode.readOnly);
    final rs = db.select('SELECT verb FROM kott');
    expect(rs, isNotEmpty, reason: 'kott.db carries no attestation');
    expect(rs.length, greaterThan(3000),
        reason: 'kott.db carries only ${rs.length} attestations, the '
            'extraction chain of tools/kott_extract.py produces about '
            '3 600');
    final cs = sqlite3.open('assets/db/conjugation_cs.db',
        mode: OpenMode.readOnly);
    final verbs = {
      for (final r in cs.select('SELECT DISTINCT verb FROM verbs'))
        r['verb'] as String
    };
    cs.dispose();
    for (final r in rs) {
      expect(verbs.contains(r['verb'] as String), isTrue,
          reason: 'the attestation of ${r['verb']} cites a verb absent '
              'from the Czech conjugation database');
    }
    db.dispose();
  });
}
