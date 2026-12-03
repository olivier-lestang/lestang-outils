/* The notes of the tenses ( lot 164 ): every tense the engines
   render for the verbs of test/data.json must carry a note, so no
   tooltip can go missing when a mood or a tense is renamed or
   added. The engines walk the eight languages that draw tables;
   English draws a grid without tenses. A key the map does not
   know answers with the empty string, which the screen reads as
   "no tooltip".
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/conjugation/engines.dart';
import 'package:lestang_outils/features/conjugation/tense_notes.dart';

void main() {
  test('every rendered tense carries a note', _walk);
  test('the unknown tense answers with no note', _unknown);
}

void _walk() {
  final data =
      jsonDecode(File('test/data.json').readAsStringSync()) as Map<String, dynamic>;
  final langs = ['fr', 'es', 'it', 'pt', 'de', 'pl', 'cs', 'ro'];
  var count = 0;
  for (final l in langs) {
    final d = data[l] as Map<String, dynamic>;
    final j = ConjugTables.from(l, d['tpl'] as String, d['verbs'] as String,
        d['defs'] as String, d['vsrc'] as String);
    for (final v in j.set.verbs) {
      for (final m in j.render(v)) {
        for (final tp in m.tenses) {
          final note = tenseNote(l, m.name, tp.name);
          expect(note, isNotEmpty,
              reason: '$l $v ${m.name}|${tp.name} : the note of the tense');
          count++;
        }
      }
    }
  }
  expect(count, greaterThan(300), reason: 'the walk really met the tenses');
}

void _unknown() {
  expect(tenseNote('fr', 'Indicatif', 'inconnu'), '');
  expect(tenseNote('zz', 'Indicatif', 'présent'), '');
  expect(tenseNote('fr', 'Inconnu', 'présent'), '');
}
