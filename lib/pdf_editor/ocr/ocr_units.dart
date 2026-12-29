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
