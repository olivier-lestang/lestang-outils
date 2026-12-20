/* Lot 520: the source contracts of the resize road of the
 * worker. The facade answers the resize twins of the core, the
 * protocol carries the resize request on its options, the argv
 * hands the six entries to the confined worker and the worker
 * chains decode, resize and encode in process. The PDF editor
 * rides the same facade.
 *
 * SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final facade =
      File('lib/image_convert/image_convert_client.dart').readAsStringSync();
  final protocol =
      File('lib/core/os_sandbox/image_worker_protocol.dart')
          .readAsStringSync();
  final workerClient =
      File('lib/core/os_sandbox/image_worker_client.dart').readAsStringSync();
  final worker =
      File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the facade answers the resize twins', () {
    for (final pin in <String>[
      'const int imgcResizePercent = 1;',
      'const int imgcResizePaper = 6;',
      'const int imgcResizeFilterLanczos3 = 2;',
      'const int imgcResizeColorLinear = 1;',
      'final class ImgcResizeParamsNative extends ffi.Struct {',
      '@ffi.Array(2)',
      'class ImageResizeRequest {',
      'class ImageResizePlan {',
      "lookupFunction<_ResizePlanC, _ResizePlanD>('imgc_resize_plan')",
      "lookupFunction<_ResizeC, _ResizeD>('imgc_resize_rgb')",
    ]) {
      expect(facade, contains(pin));
    }
  });

  test('the facade keeps the resize honest', () {
    expect(facade, contains('ImageResizePlan resizePlan('));
    expect(facade, contains('ImageConvertPixels resizeRgb('));
    expect(facade, contains('the capacity probe and the resize disagreed'));
    expect(facade, contains('p.mode = request.mode;'));
    expect(facade, contains('the native resize answered'));
  });

  test('the protocol carries the resize request', () {
    for (final pin in <String>[
      'this.resizeMode = 0,',
      'final int resizeMode;',
      "throw ArgumentError.value(resizeMode, 'resizeMode');",
      'this.resizeFilter = 0,',
      'this.resizeColorSpace = 0,',
      'final int resizeColorSpace;',
    ]) {
      expect(protocol, contains(pin));
    }
  });

  test('the argv hands the resize to the worker', () {
    final targetAt = workerClient.indexOf(r'${options.targetFormat}');
    final modeAt = workerClient.indexOf(r'${options.resizeMode}');
    final colorAt = workerClient.indexOf(r'${options.resizeColorSpace}');
    expect(targetAt, greaterThanOrEqualTo(0));
    expect(modeAt, greaterThan(targetAt));
    expect(colorAt, greaterThan(modeAt));
  });

  test('the worker chains decode, resize and encode', () {
    for (final pin in <String>[
      'final resizeMode = option(9, 0);',
      "throw ArgumentError.value(resizeMode, 'image worker resizeMode');",
      'client.decodeRgb(bytes)',
      'client.resizeRgb(',
      'client.encodeRgb(',
      'resized image exceeds the pixel budget',
      'maxSide: convertMaxSide',
    ]) {
      expect(worker, contains(pin));
    }
  });

  test('the CI keeps the lot proven', () {
    expect(ci, contains('lot-520-resize-worker'));
    expect(
        ci,
        contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
            'imgc_encode_rgb imgc_encode_rgb_plan '
            'imgc_resize_plan imgc_resize_rgb '
            'imgc_last_error'));
  });
}
