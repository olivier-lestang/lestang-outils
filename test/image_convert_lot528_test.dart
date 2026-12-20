/* Lot 528: the source contracts of the vendored libavif AVIF and
   libjxl JPEG XL codecs. The pins keep the vendors honest: the AVIF
   and JPEG XL encode and decode answer through the codec registry
   behind the vendored libaom, the vendor of libaom reads its own
   cmake in every job of the CI, the files of libavif compile as
   plain C everywhere, the vendor of libjxl reads its own cmake too
   and the runner links the static libraries of the four vendors.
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
  final jxlHeader = File('native/image_convert/internal/imgc_codec_jxl.h')
      .readAsStringSync();
  final jxlCodec = File('native/image_convert/internal/imgc_codec_jxl.cpp')
      .readAsStringSync();
  final jxlLicense =
      File('native/image_convert/vendor/libjxl/LICENSE').readAsStringSync();
  final jxlPatents =
      File('native/image_convert/vendor/libjxl/PATENTS').readAsStringSync();
  final brotliLicense = File(
          'native/image_convert/vendor/libjxl/third_party/brotli/LICENSE')
      .readAsStringSync();
  final highwayLicense = File(
          'native/image_convert/vendor/libjxl/third_party/highway/LICENSE')
      .readAsStringSync();
  final skcmsLicense = File(
          'native/image_convert/vendor/libjxl/third_party/skcms/LICENSE')
      .readAsStringSync();
  final jxlCmake = File('native/image_convert/vendor/libjxl/CMakeLists.txt')
      .readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
  final readme = File('native/image_convert/README.md').readAsStringSync();

  test('the vendored libavif, libaom, libyuv and libjxl stay licensed', () {
    expect(avifLicense, contains('Copyright 2019 Joe Drago'));
    expect(aomLicense, contains('Alliance for Open Media'));
    expect(aomPatents, contains('Alliance for Open Media Patent License 1.0'));
    expect(yuvLicense, contains('Copyright 2011 The LibYuv Project Authors'));
    expect(jxlLicense, contains('Copyright (c) the JPEG XL Project Authors'));
    expect(jxlPatents, contains('Additional IP Rights Grant'));
    expect(brotliLicense, contains('Brotli Authors'));
    expect(highwayLicense, contains('Apache License'));
    expect(skcmsLicense, contains('Google Inc.'));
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
    // the lot 528 moved the AVIF and the JPEG XL lines to their
    // vendored codecs, only the TIFF line keeps its refusal
    expect(core, contains('the TIFF decoder lands with its library'));
    expect(core,
        contains('every encodable format answers its vendored encoder'));
    expect(core, contains('the vendored libavif answers AVIF'));
    expect(core, contains('the vendored libjxl answers JPEG XL'));
    expect(core, contains('the TIFF library follows'));
    // the dimensions of the AVIF ride the SHORT_BUFFER probe of its
    // codec, the decode reads them BEFORE any allocation
    expect(core, contains('the dimensions of AVIF ride inside its codec'));
  });

  test('the JPEG XL codec table answers through the registry', () {
    expect(jxlHeader, contains('const Codec* jxlTable()'));
    expect(jxlHeader, contains('int jxlCount()'));
    expect(jxlCodec, contains('IMGC_FMT_JXL'));
    expect(jxlCodec, contains('libjxl JPEG XL ( vendored )'));
    expect(jxlCodec, contains('JxlDecoderSetImageOutBuffer'));
    expect(jxlCodec, contains('JxlEncoderProcessOutput'));
    expect(jxlCodec, contains('JxlEncoderSetFrameLossless'));
    expect(jxlCodec, contains('JxlColorEncodingSetToSRGB'));
    expect(registry, contains('jxlTable()'));
    expect(registry, contains('jxlCount()'));
  });

  test('the smoke proves the real AVIF pipeline', () {
    expect(smoke, contains('testAvifCodec'));
    expect(smoke, contains("avif[4] == 'f' && avif[5] == 't'"));
    expect(smoke, contains('params.targetFormat = IMGC_FMT_JXL;'));
    expect(smoke, contains('params.targetFormat = IMGC_FMT_AVIF;'));
    expect(smoke, contains('IMGC_ERR_DECODE'));
  });

  test('the smoke proves the real JPEG XL pipeline', () {
    expect(smoke, contains('testJxlCodec'));
    expect(smoke, contains("jxl[0] == 0xFF && jxl[1] == 0x0A"));
    expect(smoke, contains('params.targetFormat = IMGC_FMT_JXL;'));
    expect(smoke, contains('run("testJxlCodec", testJxlCodec);'));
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
      'libaom.lib jxl_build\\lib\\jxl.lib jxl_build\\lib\\jxl_cms.lib',
      'jxl_build\\third_party\\highway\\hwy.lib jxl_build\\third_party\\brotli\\brotlienc.lib',
      '/Fe:imgc_smoke.exe',
      '/Fe:imgc_check.dll',
      '-DCMAKE_CXX_COMPILER=x86_64-w64-mingw32-g++',
      '@avif.rsp',
      'AOM_TARGET_CPU=generic',
      'CMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded',
      'CONFIG_LIBYUV=0',
      'yuv_obj/*.o',
      'yuv_win_obj/*.o',
      'yuv_san_obj/*.o',
      '@yuv.rsp',
      'cmake -S native/image_convert/vendor/libjxl -B jxl_build',
      'jxl_win_build',
      'jxl_san_build',
      'jxl_build/lib/libjxl.a',
      'libhwy.a',
      '--target jxl',
      'JPEGXL_ENABLE_SKCMS=ON',
      'native/image_convert/internal/imgc_codec_jxl.cpp',
      'jxl_build\\lib\\jxl.lib',
      'brotlienc.lib',
      '--parallel 2 --target jxl',
      '/DJXL_STATIC_DEFINE',
      '-DJXL_STATIC_DEFINE',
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
    expect(cmake,
        contains('add_subdirectory("\${CMAKE_SOURCE_DIR}/../native/image_convert/vendor/libjxl"'));
    expect(cmake, contains('imgc_codec_jxl.cpp'));
    expect(cmake,
        contains('jxl jxl_cms hwy brotlienc brotlidec brotlicommon'));
    expect(cmake, contains('JPEGXL_ENABLE_SKCMS ON'));
    expect(jxlCmake,
        contains('if(EXISTS "\${CMAKE_CURRENT_SOURCE_DIR}/tools/CMakeLists.txt")'));
    expect(readme, contains('libavif v1.4.2'));
    expect(readme, contains('libyuv 1994'));
    expect(readme, contains('libjxl 0.13.0'));
    expect(readme, contains('The JPEG XL route of the lot 528'));
    expect(readme, contains('lots 512, 513, 527, 528 and 530'));
  });
}
