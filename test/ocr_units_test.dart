import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_units.dart';

void main() {
  test('page size label uses millimetres with two decimals', () {
    expect(pdfPageSizeMmLabel(210.0, 297.0), '210.00 × 297.00 mm');
    expect(pdfPageSizeMmLabel(210.126, 297.0), '210.13 × 297.00 mm');
  });

  test('invalid page size label is empty', () {
    expect(pdfPageSizeMmLabel(double.nan, 297.0), isEmpty);
    expect(pdfPageSizeMmLabel(0.0, 297.0), isEmpty);
    expect(pdfPageSizeMmLabel(210.0, double.infinity), isEmpty);
    expect(pdfPageSizePtLabelMm(const <double>[210.0], null), isEmpty);
  });
}
