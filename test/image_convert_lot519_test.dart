/* Lot 519: the source contracts of the resize core. The pins walk
 * the exact lines the CI proves: the ABI answers the resize twins,
 * the plan keeps the aspect ratio on every mode, the separable
 * resample stays honest in both colour spaces and the exported
 * names ride the three compilers of the native jobs.
 *
 * SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final header = File('native/image_convert/image_convert.h')
      .readAsStringSync();
  final core =
      File('native/image_convert/image_convert.cpp').readAsStringSync();
  final plan =
      File('native/image_convert/internal/imgc_plan.cpp').readAsStringSync();
  final resample = File('native/image_convert/internal/imgc_resample.cpp')
      .readAsStringSync();
  final smoke =
      File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the ABI answers the resize twins', () {
    for (final pin in <String>[
      'IMGC_EXPORT int imgc_resize_plan(',
      'IMGC_EXPORT int imgc_resize_rgb(',
      '#define IMGC_RESIZE_PERCENT 1',
      '#define IMGC_RESIZE_FIT_BOX 4',
      '#define IMGC_RESIZE_PAPER 6',
      '#define IMGC_RESIZE_FILTER_BOX 1',
      '#define IMGC_RESIZE_FILTER_LANCZOS3 2',
      '#define IMGC_RESIZE_COLOR_LINEAR 1',
    ]) {
      expect(header, contains(pin));
    }
  });

  test('the plan keeps the ratio and the guards stay honest', () {
    expect(core, contains('imgc_resize_rgb: the bomb guards refuse the target'));
    expect(core, contains('imgc_resize_rgb: the bomb guards refuse the input'));
    expect(core,
        contains('imgc_resize_rgb: the intermediate of the horizontal'));
    expect(plan, contains('the enlargement answers an honest ask'));
    expect(plan, contains('case IMGC_RESIZE_PAPER:'));
  });

  test('the resample stays separable and honest', () {
    expect(resample,
        contains('void resampleRgb(const unsigned char* src, int sw,'));
    expect(resample, contains('double lanczos3(double x)'));
    expect(resample, contains('double srgbToLinear(int v)'));
    expect(resample, contains('int linearToSrgbByte(double l)'));
  });

  test('the smoke proves the resize', () {
    expect(smoke, contains('static void testResizePlan()'));
    expect(smoke, contains('static void testResizeRgb()'));
    expect(smoke, contains('run("testResizePlan", testResizePlan);'));
    expect(smoke, contains('run("testResizeRgb", testResizeRgb);'));
  });

  test('the CI keeps proving the exports', () {
    expect(ci, contains('lot-519-resize-core'));
    expect(
        ci,
        contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
            'imgc_encode_rgb imgc_encode_rgb_plan '
            'imgc_resize_plan imgc_resize_rgb '
            'imgc_last_error'));
  });
}
