/* Lot 629 WP1: FFI binding for the native PDF unit conversions. Every
   conversion stays in the C++ core; this class only looks the symbols up. */
import 'dart:ffi' as ffi;

typedef _UnitsBinaryC = ffi.Double Function(ffi.Double, ffi.Double);
typedef _UnitsBinaryD = double Function(double, double);
typedef _UnitsUnaryC = ffi.Double Function(ffi.Double);
typedef _UnitsUnaryD = double Function(double);

class PdfUnitsNative {
  PdfUnitsNative._(
    this._userUnitsToPoints,
    this._pointsToMillimeters,
    this._userUnitsToMillimeters,
    this._millimetersToPoints,
    this._pixelsToMillimeters,
  );

  final _UnitsBinaryD _userUnitsToPoints;
  final _UnitsUnaryD _pointsToMillimeters;
  final _UnitsBinaryD _userUnitsToMillimeters;
  final _UnitsUnaryD _millimetersToPoints;
  final _UnitsBinaryD _pixelsToMillimeters;

  static PdfUnitsNative open() {
    final lib = ffi.DynamicLibrary.process();
    return PdfUnitsNative._(
      lib.lookupFunction<_UnitsBinaryC, _UnitsBinaryD>(
          'pdfo_units_user_units_to_points'),
      lib.lookupFunction<_UnitsUnaryC, _UnitsUnaryD>(
          'pdfo_units_points_to_mm'),
      lib.lookupFunction<_UnitsBinaryC, _UnitsBinaryD>(
          'pdfo_units_user_units_to_mm'),
      lib.lookupFunction<_UnitsUnaryC, _UnitsUnaryD>(
          'pdfo_units_mm_to_points'),
      lib.lookupFunction<_UnitsBinaryC, _UnitsBinaryD>(
          'pdfo_units_pixels_to_mm'),
    );
  }

  /// Raw PDF user units to points, with the optional /UserUnit scale.
  double userUnitsToPoints(double value, [double userUnit = 1.0]) =>
      _userUnitsToPoints(value, userUnit);

  /// Points to millimetres; the points already include /UserUnit.
  double pointsToMillimeters(double points) => _pointsToMillimeters(points);

  /// Raw PDF user units directly to millimetres.
  double userUnitsToMillimeters(double value, [double userUnit = 1.0]) =>
      _userUnitsToMillimeters(value, userUnit);

  /// Millimetres to PDF points.
  double millimetersToPoints(double millimeters) =>
      _millimetersToPoints(millimeters);

  /// Pixels to millimetres for a known render DPI.
  double pixelsToMillimeters(double pixels, double dpi) =>
      _pixelsToMillimeters(pixels, dpi);
}

PdfUnitsNative? _pdfUnitsCache;
bool _pdfUnitsDone = false;

/// Null when the runner does not export the units boundary, notably on the
/// pure Dart CI runner and on the web target.
PdfUnitsNative? pdfUnitsNative() {
  if (!_pdfUnitsDone) {
    _pdfUnitsDone = true;
    try {
      _pdfUnitsCache = PdfUnitsNative.open();
    } catch (_) {
      _pdfUnitsCache = null;
    }
  }
  return _pdfUnitsCache;
}

/// Formats a page size already converted to millimetres. This is display
/// only: the conversion itself stays in the native C++ core.
String pdfPageSizeMmLabel(double widthMm, double heightMm) {
  if (!widthMm.isFinite ||
      !heightMm.isFinite ||
      widthMm <= 0 ||
      heightMm <= 0) {
    return '';
  }
  return '${widthMm.toStringAsFixed(2)} × ${heightMm.toStringAsFixed(2)} mm';
}

/// Page size in PDF points to the status bar label, in millimetres with two
/// decimals. An unavailable native core or an invalid size hides the label.
String pdfPageSizePtLabelMm(List<double> sizePt, PdfUnitsNative? units) {
  if (units == null || sizePt.length < 2) return '';
  return pdfPageSizeMmLabel(
      units.pointsToMillimeters(sizePt[0]), units.pointsToMillimeters(sizePt[1]));
}
