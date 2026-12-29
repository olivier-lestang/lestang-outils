import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/shared/pdf_units.dart';

void main() {
  test('PDF points and user units convert to millimetres', () {
    expect(pdfPointsToMm(72), closeTo(25.4, 1e-9));
    expect(pdfUserUnitsToMm(72), closeTo(25.4, 1e-9));
    expect(pdfUserUnitsToMm(72, userUnit: 2), closeTo(50.8, 1e-9));
  });

  test('millimetres convert back to PDF points', () {
    expect(pdfMmToPoints(25.4), closeTo(72, 1e-9));
    expect(pdfMmToPoints(210), closeTo(595.2755905511811, 1e-9));
  });

  test('pixels need a known positive DPI', () {
    expect(pdfPixelsToMm(300, 300), closeTo(25.4, 1e-9));
    expect(pdfPixelsToMm(300, 0).isNaN, isTrue);
    expect(pdfPixelsToMm(300, double.nan).isNaN, isTrue);
  });

  test('invalid conversion inputs stay invalid', () {
    expect(pdfPointsToMm(double.nan).isNaN, isTrue);
    expect(pdfUserUnitsToPoints(72, userUnit: 0).isNaN, isTrue);
    expect(pdfMmToPoints(double.infinity).isNaN, isTrue);
  });
}
