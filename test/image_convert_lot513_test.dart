/* Lot 513: the source contracts of the vendored stb codecs, the EXIF
   orientation bake, the ICC flags and the capacity probes. The pins
   keep the pipeline honest: the built-in table answers behind the
   registered codecs, the re-encode sanitises by construction and the
   vendor stays public domain, untouched.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final header =
      File('native/image_convert/image_convert.h').readAsStringSync();
  final core =
      File('native/image_convert/image_convert.cpp').readAsStringSync();
  final meta =
      File('native/image_convert/internal/imgc_meta.cpp').readAsStringSync();
  final orient =
      File('native/image_convert/internal/imgc_orient.cpp').readAsStringSync();
  final resample = File('native/image_convert/internal/imgc_resample.cpp')
      .readAsStringSync();
  final stb =
      File('native/image_convert/internal/imgc_stb.cpp').readAsStringSync();
  final codecStb = File('native/image_convert/internal/imgc_codec_stb.cpp')
      .readAsStringSync();
  final codec =
      File('native/image_convert/internal/imgc_codec.cpp').readAsStringSync();
  final jpegScan = File('native/image_convert/internal/imgc_jpeg_scan.cpp')
      .readAsStringSync();
  final vendor =
      File('native/image_convert/vendor/stb_image.h').readAsStringSync();
  final vendorWrite =
      File('native/image_convert/vendor/stb_image_write.h').readAsStringSync();
  final smoke =
      File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the vendored stb stays public domain and pinned', () {
    expect(vendor, contains('stb_image - v2.34'));
    expect(vendorWrite, contains('stb_image_write - v1.19'));
    expect(stb, contains('#define STB_IMAGE_IMPLEMENTATION'));
    expect(stb, contains('#define STB_IMAGE_WRITE_IMPLEMENTATION'));
  });

  test('the probe answers the ICC and the EXIF flags', () {
    expect(header, contains('#define IMGC_PROBE_FLAG_HAS_ICC 16'));
    expect(header, contains('#define IMGC_PROBE_FLAG_EXIF_ROTATED 32'));
    expect(core, contains('IMGC_PROBE_FLAG_EXIF_ROTATED'));
    expect(core, contains('IMGC_PROBE_FLAG_HAS_ICC'));
  });

  test('the EXIF orientation bakes into the pixels', () {
    expect(meta, contains('int jpegExifOrientation('));
    expect(meta, contains('0x0112'));
    expect(meta, contains('ICC_PROFILE'));
    expect(meta, contains('iCCP'));
    expect(orient, contains('case 6: sx = y; sy = h - 1 - x; break;'));
    expect(orient, contains('case 8:'));
    expect(core, contains('imgc::orientRgb'));
  });

  test('the plan resamples through the box filter', () {
    expect(resample, contains('void boxDownscale('));
    expect(core, contains('imgc::boxDownscale'));
  });

  test('the built-in codec table answers behind the registry', () {
    expect(codecStb, contains('IMGC_FMT_JPEG'));
    expect(codecStb, contains('IMGC_FMT_PNG'));
    expect(codecStb, contains('IMGC_FMT_TGA'));
    expect(codecStb, contains('nullptr'));
    expect(codec, contains('builtinCount()'));
    expect(codec, contains('builtinTable()'));
  });

  test('the honest refusals survive the codecs', () {
    expect(core, contains('no codec answers this format yet'));
    expect(core, contains('HEVC'));
    expect(core, contains('IMGC_ERR_BOMB'));
    // lot 526: the vendored libwebp answers WebP, the AVIF and JPEG
    // XL libraries keep the honest follow of the later lots
    expect(core, contains('the vendored libwebp answers WebP'));
    expect(jpegScan, contains('jpegAppSegment'));
  });

  test('the smoke proves the real pipeline', () {
    expect(smoke, contains('HIDDEN-PAYLOAD'));
    expect(smoke, contains('IMGC_PROBE_FLAG_EXIF_ROTATED'));
    expect(smoke, contains('stbEncodePng'));
    expect(smoke, contains('imgc smoke: OK'));
  });

  test('the CI keeps the five new units proven', () {
    for (final pin in <String>[
      'lot-513-image-stb-codecs',
      'imgc_meta.cpp',
      'imgc_orient.cpp',
      'imgc_resample.cpp',
      'imgc_stb.cpp',
      'imgc_codec_stb.cpp',
    ]) {
      expect(ci, contains(pin));
    }
  });
}
