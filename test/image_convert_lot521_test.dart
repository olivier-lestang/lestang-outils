/* Lot 521: the source contracts of the resize card of the image
 * conversion tool. The resize rides the options of the tool, no
 * second tool, the words answer in the seventeen languages of the
 * app and the CI keeps the lot proven.
 *
 * SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final screen =
      File('lib/features/tools/image_convert.dart').readAsStringSync();
  final frArb = File('lib/core/l10n/fr.arb').readAsStringSync();
  final frGen = File('lib/core/l10n_gen/fr.dart').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the resize answers on the conversion card', () {
    for (final pin in <String>[
      'Lot 521: the\n   resize answers on the same card',
      "(imgcResizeNone, 'imgc-resize-none')",
      "(imgcResizePercent, 'imgc-resize-percent')",
      "(imgcResizeFitBox, 'imgc-resize-fit')",
      "(imgcResizePaper, 'imgc-resize-paper')",
      "(imgcResizeFilterLanczos3, 'imgc-resize-lanczos')",
      "(imgcResizeColorLinear, 'imgc-resize-linear')",
      'resizeMode: _resizeMode,',
      'resizeValue: _resizeMode == imgcResizeNone',
      'resizeColorSpace: _resizeColor));',
      'row.w = answer.width;',
      'final dims = r.w > 0',
      'Widget _resizeField(',
      "t('imgc-resize')",
      'final TextEditingController',
    ]) {
      expect(screen, contains(pin));
    }
  });

  test('the resize words answer in every language', () {
    for (final lang in <String>[
      'fr',
      'en',
      'es',
      'pt',
      'it',
      'de',
      'nl',
      'da',
      'nb',
      'sv',
      'fi',
      'pl',
      'cs',
      'el',
      'zh-Hans',
      'zh-Hant',
      'ja',
    ]) {
      final arb = File('lib/core/l10n/$lang.arb')
          .readAsStringSync();
      expect(arb, contains('"imgc-resize":'));
      expect(arb, contains('"imgc-resize-linear":'));
    }
    expect(frArb, contains('"imgc-resize": "Redimensionnement"'));
    expect(frArb, contains('"imgc-resize-linear": "Lumière linéaire"'));
    expect(frGen, contains("'imgc-resize': 'Redimensionnement',"));
  });

  test('the CI keeps the lot proven', () {
    expect(ci, contains('lot-521-resize-card'));
    expect(
        ci,
        contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
            'imgc_encode_rgb imgc_encode_rgb_plan '
            'imgc_resize_plan imgc_resize_rgb '
            'imgc_last_error'));
  });
}
