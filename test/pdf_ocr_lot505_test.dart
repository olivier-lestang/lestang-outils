/* Lot 505: the expanded deskew raster and cache share the existing 4000-pixel
   budget. Pure scale tests run everywhere; the worker guard is a source
   contract because the confined native engine is not spawned by the CI.
   SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_raster.dart';

void main() {
  test('an ordinary A4 keeps its historical raster scale', () {
    const width = 595.0;
    const height = 842.0;
    final ordinary = ocrRasterScale(width, height);
    expect(ocrRealignRasterScale(width, height), ordinary);
  });

  test('the expanded bounding box counts in the 4000-pixel budget', () {
    const side = 1000.0;
    final ordinary = ocrRasterScale(side, side);
    final asked = ocrRealignRasterScale(side, side);
    final angle = 5.0 * math.pi / 180.0;
    final expandedLong = side * (math.cos(angle) + math.sin(angle));
    expect(asked, lessThan(ordinary));
    expect(asked * expandedLong, closeTo(kOcrRasterMaxSide, 1e-6));
  });

  test('the render profile multiplier stays outside the asked scale', () {
    const side = 1000.0;
    const factor = 1.25;
    final asked = ocrRealignRasterScale(side, side,
        renderScaleFactor: factor);
    final angle = 5.0 * math.pi / 180.0;
    final expandedLong = side * (math.cos(angle) + math.sin(angle));
    expect(asked * factor * expandedLong,
        closeTo(kOcrRasterMaxSide, 1e-6));
  });

  test('invalid optional inputs leave the ordinary policy untouched', () {
    const width = 595.0;
    const height = 842.0;
    final ordinary = ocrRasterScale(width, height);
    expect(ocrRealignRasterScale(width, height, renderScaleFactor: 0),
        ordinary);
    expect(ocrRealignRasterScale(width, height, maxAngleDeg: 0), ordinary);
    expect(ocrRealignRasterScale(0, height), kOcrRasterDpi / 72.0);
  });

  test('the worker refuses an expanded cache outside the same budget', () {
    final source = File('lib/pdf_editor/ocr/ocr_worker_main.dart')
        .readAsStringSync();
    expect(source, contains("import 'ocr_raster.dart' show kOcrRasterMaxSide;"));
    expect(source, contains('if (created.width > kOcrRasterMaxSide ||'));
    expect(source, contains('created.height > kOcrRasterMaxSide) {'));
    expect(source, contains('cache = created;'));
    expect(source.indexOf('cache = created;'),
        lessThan(source.indexOf('if (created.width > kOcrRasterMaxSide ||')));
    expect(source, contains('cache?.dispose();'));
  });
}
