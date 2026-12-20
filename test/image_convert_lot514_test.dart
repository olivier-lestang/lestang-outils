/* Lot 514: the source contracts of the Dart facade and of the native
   worker reroute. The pins keep the boundary honest: the ordinals of
   the ABI never drift, every buffer the native side sizes walks the
   guards of native_buffer.dart, the worker decodes through the core
   only ( no package:image anymore ) and the runner links the ten
   units of the image core into the executable.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final client =
      File('lib/image_convert/image_convert_client.dart').readAsStringSync();
  final worker =
      File('lib/core/os_sandbox/image_worker_main.dart').readAsStringSync();
  final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the ordinals of the ABI stay pinned', () {
    for (final pin in <String>[
      'imgcFmtUnknown = 0',
      'imgcFmtJpeg = 1',
      'imgcFmtJxl = 10',
      'imgcFmtHeic = 11',
      'imgcOk = 0',
      'imgcErrShortBuffer = -1',
      'imgcErrBomb = -4',
      'imgcErrNoCodec = -7',
      'imgcProbeFlagAnimated = 1',
      'imgcProbeFlagHasIcc = 16',
      'imgcProbeFlagExifRotated = 32',
      'imgcOrientPortrait = 1',
    ]) {
      expect(client, contains(pin));
    }
  });

  test('the structs mirror the C layouts field by field', () {
    for (final pin in <String>[
      'final class ImgcProbeResultNative extends ffi.Struct {',
      'final class ImgcConvertParamsNative extends ffi.Struct {',
      'external int trailingBytes;',
      'external int trailingAllZero;',
      '@ffi.Array(4)',
      'external ffi.Array<ffi.Int32> reserved;',
    ]) {
      expect(client, contains(pin));
    }
  });

  test('the facade resolves the four exports on the process', () {
    expect(client, contains('DynamicLibrary.process()'));
    for (final pin in <String>[
      "('imgc_probe')",
      "('imgc_decode_rgb')",
      "('imgc_convert')",
      "('imgc_last_error')",
    ]) {
      expect(client, contains(pin));
    }
    expect(client, contains('the runner exports no image conversion core'));
    expect(client, contains('nativeCapacity'));
    expect(client, contains('nativeCount'));
    expect(client, contains('NativeBufferScope'));
    expect(client, contains('ImageConvertException'));
  });

  test('the worker decodes through the native core only', () {
    expect(worker, isNot(contains('package:image')));
    expect(worker, isNot(contains('image_edge')));
    expect(worker, contains('ImageConvertClient.open()'));
    expect(worker, contains('exceed the budget before decoding'));
    // Lot 516: the payload name carries the target format now.
    expect(worker, contains(r'img-$token.$ext'));
    expect(worker, contains(r'res-$token.json'));
    expect(worker, contains('kImageWorkerArg'));
    // Lot 516: the target format rides the argv, the worker validates it.
    expect(worker, contains('kImageWorkerTargets'));
    expect(worker, contains('targetFormat: targetFormat'));
  });

  test('the runner links the image core into the executable', () {
    for (final unit in <String>[
      'native/image_convert/image_convert.cpp',
      'native/image_convert/internal/imgc_codec.cpp',
      'native/image_convert/internal/imgc_codec_stb.cpp',
      'native/image_convert/internal/imgc_detect.cpp',
      'native/image_convert/internal/imgc_jpeg_scan.cpp',
      'native/image_convert/internal/imgc_meta.cpp',
      'native/image_convert/internal/imgc_orient.cpp',
      'native/image_convert/internal/imgc_plan.cpp',
      'native/image_convert/internal/imgc_resample.cpp',
      'native/image_convert/internal/imgc_stb.cpp',
    ]) {
      expect(cmake, contains(unit));
    }
    expect(cmake, contains('lot 514'));
  });

  test('the CI keeps the lot proven', () {
    expect(ci, contains('lot-514-image-native-worker'));
  });
}
