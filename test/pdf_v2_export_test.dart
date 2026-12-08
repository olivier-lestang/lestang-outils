/* Lot 289: the export tasks of the v2 editor: the compressed PDF
   and the PDF/A archive assemble their bytes from the JPEGs of the
   worker and the point sizes of the pages. Pure Dart, no engine.
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lestang_outils/pdf_editor_v2/export/export_tasks.dart';

Uint8List tinyJpeg() {
  final im = img.Image(width: 4, height: 4);
  img.fill(im, color: img.ColorRgb8(255, 255, 255));
  return Uint8List.fromList(img.encodeJpg(im, quality: 80));
}

void main() {
  test('compressTask assembles a PDF from jpegs and point sizes',
      () async {
    final bytes = await compressTask((
      [tinyJpeg(), tinyJpeg()],
      [
        [595.0, 842.0],
        [842.0, 595.0],
      ],
    ));
    expect(bytes.sublist(0, 5), [0x25, 0x50, 0x44, 0x46, 0x2d]); // %PDF-
    expect(bytes.length, greaterThan(500));
    final text = String.fromCharCodes(bytes);
    expect(text.contains('/Type /Page') || text.contains('/Type/Page'), true);
  });

  test('compressTask tolerates a missing size ( A4 fallback )', () async {
    final bytes = await compressTask(([tinyJpeg()], const []));
    expect(bytes.sublist(0, 5), [0x25, 0x50, 0x44, 0x46, 0x2d]);
  });

  test('pdfaTask assembles a PDF/A archive with its title', () async {
    final bytes = await pdfaTask((
      [tinyJpeg()],
      [
        [595.0, 842.0]
      ],
      'rapport',
    ));
    expect(bytes.sublist(0, 5), [0x25, 0x50, 0x44, 0x46, 0x2d]);
    final text = String.fromCharCodes(bytes, onUnmappable: (c) => 0x3f);
    expect(text.contains('rapport'), true);
    expect(text.contains('/DCTDecode'), true);
  });
}
