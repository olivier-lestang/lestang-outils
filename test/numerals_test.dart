/* The shared numbers module ( lib/numerals.dart, lot 136 ): the
   separator of the thousands follows the display language and
   leaves when the caller asks ( the years ), the temperature
   welds its degree sign and the clock keeps its two digits.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/l10n.dart' show appLanguage;
import 'package:lestang_outils/core/numerals.dart';

void main() {
  test('the thousands follow the display language', () {
    appLanguage = 'fr';
    expect(formatInt(57795), '57\u00a0795');
    appLanguage = 'en';
    expect(formatInt(57795), '57,795');
    appLanguage = 'de';
    expect(formatInt(57795), '57.795');
  });

  test('the years read without the separator', () {
    for (final l in ['fr', 'en', 'de', 'zh-Hans']) {
      appLanguage = l;
      expect(formatInt(1878, grouped: false), '1878');
      expect(formatInt(1878), isNot('1878'));
    }
    appLanguage = 'fr';
  });

  test('the temperature welds its degree and its unit', () {
    expect(formatTemp(12.4), '12°');
    expect(formatTemp(-0.4), '0°');
    expect(formatTemp(-5.6), '-6°');
    expect(formatTemp(21.0, unit: 'C'), '21°C');
  });

  test('the clock reads two digits whatever the hour', () {
    expect(formatClock(9, 5), '09:05');
    expect(formatClock(23, 59), '23:59');
    expect(formatClock(0, 0), '00:00');
  });
}
