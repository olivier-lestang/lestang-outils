/* Lot 160: the compression screen called t('pdf-apres') while the
   glossary only knows the accented key "pdf-après", so the app
   printed the raw key. This test scans every literal t('...') call
   of lib/ and checks the key exists in the glossary, so no key can
   go missing again. Only pure literals are collected: a key built
   with interpolation or concatenation is not a glossary entry.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every literal translation key used in lib exists in the glossary',
      _keysExist);
  /* lot 222: the four partial languages walk complete, the nine
     glossaries answer the same key set and the generated blocks of
     lib/core/l10n.dart mirror the ARB files ( keys, values and
     order ), so a key added by hand on one side alone dies here */
  test('the nine languages own the same key set', _parity);
  test('the dart blocks mirror the ARB files', _mirror);
}

void _keysExist() {
  /* lot 199: the keys live in two sources, the app ( lib/core/l10n/ )
     and the PDF editor ( lib/pdf_editor_v2/l10n/ ), the scan checks the
     union of the two */
  final glossaries = [
    'lib/core/l10n/fr.arb',
    'lib/pdf_editor_v2/l10n/fr.arb',
  ].map((p) => jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>);
  final known = <String>{};
  for (final g in glossaries) {
    known.addAll(g.keys.where((k) => !k.startsWith('@')));
  }

  final used = <String>{};
  final single = RegExp(r"\bt\(\s*'([^'\\\n\$]+)'(?!\s*\+)");
  final double = RegExp(r'\bt\(\s*"([^"\\\n\$]+)"(?!\s*\+)');
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    final src = entity.readAsStringSync();
    for (final pattern in [single, double]) {
      for (final match in pattern.allMatches(src)) {
        used.add(match.group(1)!);
      }
    }
  }

  expect(used, isNotEmpty, reason: 'no t() call found, the scan is broken');
  final missing = used.where((k) => !known.contains(k)).toList()..sort();
  expect(missing, isEmpty,
      reason: 'keys used in lib/ but absent from the glossary: $missing');
}

/* lot 222: the nine interface languages, the order of the blocks
   of lib/core/l10n.dart */
const _langs = [
  'fr',
  'en',
  'es',
  'pt',
  'it',
  'de',
  'zh-Hans',
  'zh-Hant',
  'ja',
];

Map<String, String> _arb(String path) {
  final g = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final e in g.entries)
      if (!e.key.startsWith('@') && e.value is String)
        e.key: e.value as String,
  };
}

/* The fusion the generator writes: the core ARB then the editor
   ARB, the @ metadata keys walk by, the order of the JSON walks
   along */
Map<String, String> _fusion(String lang) => {}
  ..addAll(_arb('lib/core/l10n/$lang.arb'))
  ..addAll(_arb('lib/pdf_editor_v2/l10n/$lang.arb'));

void _parity() {
  final fr = _fusion('fr').keys.toSet();
  for (final lang in _langs) {
    final keys = _fusion(lang).keys.toSet();
    expect(keys.difference(fr), isEmpty,
        reason: '$lang carries keys unknown to fr');
    expect(fr.difference(keys), isEmpty,
        reason: '$lang misses keys: ${fr.difference(keys).toList()..sort()}');
  }
}

void _mirror() {
  /* the hand walk of the generated blocks: one entry per line, the
     escapes of the dart literals walk back to their raw text */
  final entry = RegExp(r"^    '((?:\\.|[^'\\])*)': '((?:\\.|[^'\\])*)',$");
  final open = RegExp(r"^  '([^']+)': \{$");
  String unescape(String s) =>
      s.replaceAllMapped(RegExp(r'\\(.)'), (m) => m.group(1)!);
  final blocks = <String, Map<String, String>>{};
  String? current;
  final src = File('lib/core/l10n.dart').readAsStringSync();
  for (final rawLine in src.split('\n')) {
    final line = rawLine.trimRight();
    final o = open.firstMatch(line);
    if (o != null && _langs.contains(o.group(1))) {
      current = o.group(1);
      blocks[current!] = {};
      continue;
    }
    if (current == null) continue;
    if (line == '  },') {
      current = null;
      continue;
    }
    final m = entry.firstMatch(line);
    if (m != null) {
      blocks[current]![unescape(m.group(1)!)] = unescape(m.group(2)!);
    }
  }
  expect(blocks.length, _langs.length,
      reason: 'the walk found ${blocks.length} blocks, not ${_langs.length}');
  for (final lang in _langs) {
    final expected = _fusion(lang);
    final actual = blocks[lang]!;
    expect(actual.keys.toList(), expected.keys.toList(),
        reason: '$lang: the dart block diverges from the ARB fusion');
    for (final e in expected.entries) {
      expect(actual[e.key], e.value,
          reason: '$lang: ${e.key} diverges between the block and the ARB');
    }
  }
}
