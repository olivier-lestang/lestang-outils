/* Lot 512: the source contracts of the native image conversion
   core. After the codecs of the lot 513 landed, this file pins what must
   never drift silently: the ABI surface, the bomb guards, the HEIC
   royalty refusal, the never-upscale plan, the honest refusals and
   the CI lines that keep the export table proven on every push.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final header =
      File('native/image_convert/image_convert.h').readAsStringSync();
  final core =
      File('native/image_convert/image_convert.cpp').readAsStringSync();
  final detect =
      File('native/image_convert/internal/imgc_detect.cpp').readAsStringSync();
  final jpegScan = File('native/image_convert/internal/imgc_jpeg_scan.cpp')
      .readAsStringSync();
  final plan =
      File('native/image_convert/internal/imgc_plan.cpp').readAsStringSync();
  final guards =
      File('native/image_convert/internal/imgc_guards.h').readAsStringSync();
  final codec =
      File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
  final smoke =
      File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the ABI answers the export macro and the minimal surface', () {
    expect(
        header,
        contains(
            '#define IMGC_EXPORT extern "C" __declspec(dllexport)'));
    expect(header,
        contains('__attribute__((visibility("default")))'));
    for (final pin in <String>[
      'IMGC_EXPORT int imgc_probe(',
      'IMGC_EXPORT int imgc_decode_rgb(',
      'IMGC_EXPORT int imgc_convert(',
      'IMGC_EXPORT const char* imgc_last_error(void) noexcept;',
      '#define IMGC_ERR_UNSUPPORTED -3',
      '#define IMGC_ERR_BOMB -4',
      '#define IMGC_ERR_NO_CODEC -7',
      '#define IMGC_PROBE_FLAG_OVERSIZE 2',
      '#define IMGC_PROBE_FLAG_NO_EOI 8',
      'IMGC_FMT_JXL',
      'IMGC_FMT_HEIC',
    ]) {
      expect(header, contains(pin));
    }
  });

  test('the bomb guards stay pinned', () {
    for (final pin in <String>[
      'const int kImgcMaxSidePx = 32768;',
      'const long long kImgcMaxAreaPx = 268435456;',
      'return w * h <= kImgcMaxAreaPx;',
    ]) {
      expect(guards, contains(pin));
    }
  });

  test('the HEIC refusal and the honest refusals stay pinned', () {
    expect(detect, contains('IMGC_FMT_HEIC'));
    expect(detect, contains('IMGC_PROBE_FLAG_NO_EOI'));
    expect(detect, contains('TRUEVISION-XFILE.'));
    expect(core, contains('HEVC'));
    expect(core, contains('imgc::guardsPass'));
    expect(core, contains('no codec answers this format yet'));
  });

  test('the JPEG walk keeps the EOI measurement', () {
    for (final pin in <String>[
      'int jpegTrailingAfterEoi(',
      'int jpegDimensions(',
      'marker == 0xD9',
    ]) {
      expect(jpegScan, contains(pin));
    }
  });

  test('the plan never upscales', () {
    for (final pin in <String>[
      'params.quality < 1 || params.quality > 100',
      'if (scale > 1.0) scale = 1.0;',
      'IMGC_FMT_JXL',
    ]) {
      expect(plan, contains(pin));
    }
  });

  test('the codec registry stays extensible', () {
    for (final pin in <String>[
      'void registerCodec(const Codec* codec) {',
      'const Codec* findDecoder(int format) {',
      'const Codec* findEncoder(int format) {',
    ]) {
      expect(codec, contains(pin));
    }
  });

  test('the smoke and the CI keep proving the core', () {
    expect(smoke, contains('imgc smoke: OK'));
    expect(smoke, contains('IMGC_ERR_BOMB'));
    expect(smoke, contains('30000, 30000'));
    for (final pin in <String>[
      'lot-512-image-convert-core',
      'imgc_check.dll',
      // lot 518: imgc_encode_rgb joins the exported names, lot 519
      // answers the resize twins
      'imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
      'imgc_encode_rgb imgc_encode_rgb_plan '
      'imgc_resize_plan imgc_resize_rgb '
      'imgc_last_error',
      'native/image_convert/image_convert_smoke.cpp',
    ]) {
      expect(ci, contains(pin));
    }
  });
}
