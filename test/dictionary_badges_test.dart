/* The badges of the dictionaries ( lot 164 ): one badge per
   dictionary that holds the verb, read in the chronological order
   of publication with the Wiktionary closing the line. The verbs
   of test/data.json walk the eight languages that draw tables and
   the produced lines are checked: the years never go backwards,
   no dictionary appears twice, the Wiktionary sits last when it
   sits at all, and the labels that are not dictionaries ( the
   glossaries of the project ) carry no badge.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/conjugation/dictionary_badges.dart';
import 'package:lestang_outils/features/conjugation/engines.dart';

void main() {
  test('the badges read in chronological order', _order);
  test('the verbs of every language meet their badges', _every);
}

void _check(String l, String v, List<DictionaryRef> refs) {
  final labels = [for (final r in refs) r.label];
  expect(labels.toSet().length, labels.length,
      reason: '$l $v : a dictionary appears once');
  for (var i = 1; i < refs.length; i++) {
    expect(refs[i].year, greaterThanOrEqualTo(refs[i - 1].year),
        reason: '$l $v : the years never go backwards ($labels)');
  }
  for (var i = 0; i < labels.length; i++) {
    if (labels[i] == 'Wiktionary') {
      expect(i, labels.length - 1,
          reason: '$l $v : the Wiktionary closes the line ($labels)');
    }
  }
  expect(labels.any((x) => x.contains('Glossaire') || x.contains('projet')),
      isFalse,
      reason: '$l $v : a glossary of the project carries no badge');
}

void _order() {
  final data =
      jsonDecode(File('test/data.json').readAsStringSync()) as Map<String, dynamic>;
  final langs = ['fr', 'es', 'it', 'pt', 'de', 'pl', 'cs', 'ro'];
  var count = 0;
  for (final l in langs) {
    final d = data[l] as Map<String, dynamic>;
    final j = ConjugTables.from(l, d['tpl'] as String, d['verbs'] as String,
        d['defs'] as String, d['vsrc'] as String);
    for (final v in j.set.verbs.take(5)) {
      _check(l, v, verbDictionaries(j, v));
      count++;
    }
  }
  expect(count, 8 * 5, reason: 'every language lent its verbs');
}

void _every() {
  /* a verb the payload reads from the Wiktionary ( the conjugation
     itself or a definition of it ) always meets the Wiktionary
     badge, exactly once. The French edition names its definitions
     "Wiktionnaire", the family check of _isWikt in
     dictionary_badges.dart reads both spellings */
  final data =
      jsonDecode(File('test/data.json').readAsStringSync()) as Map<String, dynamic>;
  var met = 0;
  for (final l in ['fr', 'es', 'it', 'pt', 'de', 'pl', 'cs', 'ro']) {
    final d = data[l] as Map<String, dynamic>;
    final j = ConjugTables.from(l, d['tpl'] as String, d['verbs'] as String,
        d['defs'] as String, d['vsrc'] as String);
    for (final v in j.set.verbs) {
      final refs = verbDictionaries(j, v);
      final wikt =
          refs.where((r) => r.label == 'Wiktionary').map((r) => r.year);
      if (j.verbSource(v) == 'w' ||
          j.definition(v).any((m) =>
              m.label.contains('Wiktionary') ||
              m.label.contains('Wiktionnaire'))) {
        expect(wikt, [2002],
            reason: '$l $v : the Wiktionary badge, exactly once');
        met++;
      } else {
        expect(wikt, isEmpty, reason: '$l $v : no Wiktionary badge');
      }
    }
  }
  expect(met, greaterThan(0), reason: 'the walk really met the Wiktionary');
}
