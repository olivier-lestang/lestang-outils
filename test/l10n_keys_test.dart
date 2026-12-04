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
}

void _keysExist() {
  /* lot 199: the keys live in two sources, the app ( lib/core/l10n/ )
     and the PDF editor ( lib/pdf_editor/l10n/ ), the scan checks the
     union of the two */
  final glossaries = [
    'lib/core/l10n/fr.arb',
    'lib/pdf_editor/l10n/fr.arb',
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
