import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_format/pdf_image_page.dart';

void main() {
  test('A4 fit preserves the image ratio', () {
    final g = fitPdfImagePage(2000, 1000);
    expect(g.pageWidth, greaterThan(g.pageHeight));
    expect(g.drawWidth / g.drawHeight, closeTo(2.0, 0.01));
    expect(g.x, greaterThan(0));
    expect(g.y, greaterThan(0));
  });

  test('one page PDF embeds the JPEG as DCTDecode', () {
    final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
    final pdf = buildPdfImagePage(jpeg, 2, 1);
    final text = latin1.decode(pdf);
    expect(text, contains('%PDF-1.4'));
    expect(text, contains('/Filter /DCTDecode'));
    expect(text, contains('/Width 2 /Height 1'));
    expect(text, contains('%%EOF'));
  });

  test('invalid dimensions are refused', () {
    expect(() => fitPdfImagePage(0, 10), throwsArgumentError);
  });
}
