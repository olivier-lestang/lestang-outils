/* Lot 527: the source contracts of the vendored libwebp WebP codec.
   The pins keep the vendor honest: the WebP encode and decode answer
   through the codec registry, the vendor compiles as C in every job
   of the CI, the runner links its static library and the AVIF and
   JPEG XL format keeps its honest IMGC_ERR_NO_CODEC refusal, the
   lot 528 moves the AVIF line to the vendored libavif.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final header = File('native/image_convert/internal/imgc_codec_webp.h')
      .readAsStringSync();
  final codec = File('native/image_convert/internal/imgc_codec_webp.cpp')
      .readAsStringSync();
  final registry =
      File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
  final core =
      File('native/image_convert/image_convert.cpp').readAsStringSync();
  final detect =
      File('native/image_convert/internal/imgc_detect.cpp').readAsStringSync();
  final smoke =
      File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
  final copying =
      File('native/image_convert/vendor/libwebp/COPYING').readAsStringSync();
  final encodeHeader =
      File('native/image_convert/vendor/libwebp/src/webp/encode.h')
          .readAsStringSync();
  final decodeHeader =
      File('native/image_convert/vendor/libwebp/src/webp/decode.h')
          .readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();
  final readme = File('native/image_convert/README.md').readAsStringSync();

  test('the vendored libwebp stays pinned and licensed', () {
    expect(copying, contains('Google Inc.'));
    expect(codec, contains('WebPEncodeRGB'));
    expect(codec, contains('WebPEncodeLosslessRGB'));
    expect(codec, contains('WebPDecodeRGB'));
    expect(codec, contains('WebPFree'));
    expect(encodeHeader, contains('WebPEncodeRGB'));
    expect(decodeHeader, contains('WebPDecodeRGB'));
  });

  test('the codec table answers through the registry', () {
    expect(header, contains('const Codec* webpTable()'));
    expect(header, contains('int webpCount()'));
    expect(codec, contains('IMGC_FMT_WEBP'));
    expect(codec, contains('libwebp WebP ( vendored )'));
    expect(registry, contains('webpTable()'));
    expect(registry, contains('webpCount()'));
    // the AVIF and JPEG XL lines of the cahier des charges keep their
    // honest refusals, the messages name what landed and what follows
    expect(core, contains('the TIFF and JPEG XL decoders land with their'));
    expect(core, contains('the JPEG XL encoder lands with its library in a'));
    expect(core, contains('the vendored libwebp answers WebP'));
  });

  test('the smoke proves the real WebP pipeline', () {
    expect(smoke, contains('testWebpCodec'));
    expect(smoke, contains('webpEncodeLosslessRgb'));
    expect(smoke, contains("webp[0] == 'R' && webp[1] == 'I'"));
    expect(smoke, contains('IMGC_ERR_DECODE'));
    expect(smoke, contains('params.targetFormat = IMGC_FMT_JXL;'));
    // lot 527: the real VP8L signature of the spec, the synthetic
    // 0x2E of the lot 512 mirror answered no real encoder
    expect(detect, contains('data[20] == 0x2F'));
    expect(smoke, contains('put8(payload, 0x2F)'));
  });

  test('the CI and the runner keep the vendor proven', () {
    expect(ci, contains('lot-527-webp-codec'));
    for (final pin in <String>[
      'native/image_convert/internal/imgc_codec_webp.cpp',
      'gcc -O1 -I native/image_convert/vendor/libwebp',
      'x86_64-w64-mingw32-gcc -O1 -I native/image_convert/vendor/libwebp',
      '@webp.rsp',
      'webp_san_obj',
      'vendor\\libwebp\\*.c',
    ]) {
      expect(ci, contains(pin));
    }
    expect(cmake, contains('imgc_webp_vendor'));
    expect(cmake, contains('vendor/libwebp/*.c'));
    expect(readme, contains('libwebp v1.6.0'));
    expect(readme, contains('lots 512, 513, 527 and 528'));
  });
}
