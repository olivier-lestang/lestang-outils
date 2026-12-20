/* Lot 528: the source contracts of the vendored libavif AVIF codec.
   The pins keep the vendor honest: the AVIF encode and decode answer
   through the codec registry behind the vendored libaom, the vendor
   of libaom reads its own cmake in every job of the CI, the files of
   libavif compile as plain C everywhere, the runner links the two
   static libraries and the JPEG XL format keeps its honest
   IMGC_ERR_NO_CODEC refusal until its own wave.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final header = File('native/image_convert/internal/imgc_codec_avif.h')
      .readAsStringSync();
  final codec = File('native/image_convert/internal/imgc_codec_avif.cpp')
      .readAsStringSync();
  final registry =
      File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
  final core =
      File('native/image_convert/image_convert.cpp').readAsStringSync();
  final smoke =
      File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
  final avifLicense =
      File('native/image_convert/vendor/libavif/LICENSE').readAsStringSync();
  final aomLicense =
      File('native/image_convert/vendor/libaom/LICENSE').readAsStringSync();
  final aomPatents =
      File('native/image_convert/vendor/libaom/PATENTS').readAsStringSync();
  final aomCmake =
      File('native/image_convert/vendor/libaom/CMakeLists.txt')
          .readAsStringSync();
  final yuvLicense =
      File('native/image_convert/vendor/libyuv/LICENSE').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
  final readme = File('native/image_convert/README.md').readAsStringSync();

  test('the vendored libavif and libaom stay pinned and licensed', () {
    expect(avifLicense, contains('Copyright 2019 Joe Drago'));
    expect(aomLicense, contains('Alliance for Open Media'));
    expect(aomPatents, contains('Alliance for Open Media Patent License 1.0'));
    expect(yuvLicense, contains('Copyright 2011 The LibYuv Project Authors'));
  });

  test('the codec table answers through the registry', () {
    expect(header, contains('const Codec* avifTable()'));
    expect(header, contains('int avifCount()'));
    expect(codec, contains('IMGC_FMT_AVIF'));
    expect(codec, contains('libavif AVIF ( vendored )'));
    expect(codec, contains('avifDecoderSetIOMemory'));
    expect(codec, contains('avifEncoderWrite'));
    expect(codec, contains('AVIF_MATRIX_COEFFICIENTS_IDENTITY'));
    expect(registry, contains('avifTable()'));
    expect(registry, contains('avifCount()'));
    // the TIFF and the JPEG XL lines keep their honest refusals, the
    // messages name what landed and what still waits
    expect(core, contains('the TIFF and JPEG XL decoders land with their'));
    expect(core, contains('the JPEG XL encoder lands with its library in a'));
    expect(core, contains('the vendored libavif answers AVIF'));
    // the dimensions of the AVIF ride the SHORT_BUFFER probe of its
    // codec, the decode reads them BEFORE any allocation
    expect(core, contains('the dimensions of AVIF ride inside its codec'));
  });

  test('the smoke proves the real AVIF pipeline', () {
    expect(smoke, contains('testAvifCodec'));
    expect(smoke, contains("avif[4] == 'f' && avif[5] == 't'"));
    expect(smoke, contains('params.targetFormat = IMGC_FMT_JXL;'));
    expect(smoke, contains('params.targetFormat = IMGC_FMT_AVIF;'));
    expect(smoke, contains('IMGC_ERR_DECODE'));
  });

  test('the CI and the runner keep the vendor proven', () {
    expect(ci, contains('lot-528-avif-jxl-codec'));
    for (final pin in <String>[
      'cmake -S native/image_convert/vendor/libaom -B aom_build',
      'aom_win_build',
      'aom_san_build',
      'native/image_convert/internal/imgc_codec_avif.cpp',
      '-DAVIF_CODEC_AOM_ENCODE=1',
      'avif_obj/*.o',
      'avif_win_obj/*.o',
      'avif_san_obj/*.o',
      'aom_build/libaom.a',
      'AVIF_CODEC_AOM=1',
      'if not exist aom_build\\aom.lib',
      'copy /y aom_build\\aom.lib libaom.lib',
      'libaom.lib /Fe:imgc_smoke.exe',
      'libaom.lib /Fe:imgc_check.dll',
      '-DCMAKE_CXX_COMPILER=x86_64-w64-mingw32-g++',
      '@avif.rsp',
      'AOM_TARGET_CPU=generic',
      'CMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded',
      'CONFIG_LIBYUV=0',
      'yuv_obj/*.o',
      'yuv_win_obj/*.o',
      'yuv_san_obj/*.o',
      '@yuv.rsp',
    ]) {
      expect(ci, contains(pin));
    }
    expect(cmake, contains('imgc_avif_vendor'));
    expect(cmake, contains('vendor/libavif/src/*.c'));
    expect(cmake, contains('AOM_TARGET_CPU "generic"'));
    expect(cmake, contains('CONFIG_LIBYUV "0"'));
    expect(cmake, contains('AVIF_CODEC_AOM=1'));
    expect(aomCmake,
        contains('if(EXISTS "\${AOM_ROOT}/test/test.cmake")'));
    expect(cmake, contains('imgc_yuv_vendor'));
    expect(cmake, contains('vendor/libyuv/source/*.cc'));
    expect(cmake,
        contains('add_subdirectory("\${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libaom"'));
    expect(readme, contains('libavif v1.4.2'));
    expect(readme, contains('libyuv 1994'));
    expect(readme, contains('lots 512, 513, 527 and 528'));
  });
}
