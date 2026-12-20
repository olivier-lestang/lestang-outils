/* Lot 518: the source contracts of the realignment road through the
   shared image core. The cahier des charges names imgc_convert on the
   output, but the deskewed pixels are already decoded RGB: the ABI
   gains its encode twin, imgc_encode_rgb, and these pins prove the
   fifth export, the facade that binds it, the confined worker that
   rides it, and the retirement of the pure Dart twins of the old road.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final header =
      File('native/image_convert/image_convert.h').readAsStringSync();
  final core =
      File('native/image_convert/image_convert.cpp').readAsStringSync();
  final smoke =
      File('native/image_convert/image_convert_smoke.cpp').readAsStringSync();
  final facade =
      File('lib/image_convert/image_convert_client.dart').readAsStringSync();
  final worker =
      File('lib/pdf_editor/ocr/ocr_worker_main.dart').readAsStringSync();
  final engine =
      File('lib/pdf_editor/ocr/ocr_engine.dart').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the ABI answers the encode of packed RGB', () {
    expect(header, contains('IMGC_EXPORT int imgc_encode_rgb('));
    expect(core,
        contains('imgc_encode_rgb: the bomb guards refuse the pixels'));
    expect(core,
        contains('imgc_encode_rgb: the raw encode keeps the native size'));
  });

  test('the smoke proves the encode road', () {
    expect(smoke, contains('static void testEncodeRgb()'));
    expect(smoke, contains('run("testEncodeRgb", testEncodeRgb);'));
  });

  test('the facade binds the fifth export', () {
    expect(
        facade,
        contains(
            "lib.lookupFunction<_EncodeC, _EncodeD>('imgc_encode_rgb')"));
    expect(facade,
        contains('Uint8List encodeRgb(Uint8List rgb, int width, int height,'));
    expect(
        facade,
        contains(
            'the realignment output: the deskewed pixels ride the one encoder'));
  });

  test('the confined worker rides the shared core', () {
    expect(worker, contains('final page = core.decodeRgb(bytes);'));
    expect(worker, contains('final rgb = page.rgb;'));
    expect(worker, contains('core.encodeRgb(created.rgb, outputWidth,'));
    expect(worker, contains('ImageConvertRequest(quality: quality)'));
    expect(worker, isNot(contains('ocrRgbToJpeg')));
    expect(engine, isNot(contains('ocrRgbToJpeg')));
  });

  test('the CI keeps proving the fifth export', () {
    expect(ci, contains('lot-518-realign-image-core'));
    expect(
        ci,
        // lot 519: the resize twins join the exported names
        contains('imgc_probe imgc_decode_rgb imgc_convert imgc_convert_plan '
            'imgc_encode_rgb imgc_encode_rgb_plan '
            'imgc_resize_plan imgc_resize_rgb '
            'imgc_last_error'));
  });
}
