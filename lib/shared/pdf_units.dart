/// Shared conversions between PDF user units, points, millimetres and pixels.
///
/// PDF user units are normally 1/72 inch. A page or content stream can scale
/// them with /UserUnit. Functions return NaN for non-finite input or an invalid
/// scale or DPI, so callers can distinguish an invalid conversion from zero.
library pdf_units;

const double pdfPointsPerInch = 72.0;
const double pdfMillimetersPerInch = 25.4;

/// Converts raw PDF user units to points, applying an optional /UserUnit.
double pdfUserUnitsToPoints(double value, {double userUnit = 1.0}) {
  if (!value.isFinite || !userUnit.isFinite || userUnit <= 0) {
    return double.nan;
  }
  return value * userUnit;
}

/// Converts points to millimetres. The points must already include /UserUnit.
double pdfPointsToMm(double points) {
  if (!points.isFinite) return double.nan;
  return points * pdfMillimetersPerInch / pdfPointsPerInch;
}

/// Converts raw PDF user units directly to millimetres.
double pdfUserUnitsToMm(double value, {double userUnit = 1.0}) {
  return pdfPointsToMm(pdfUserUnitsToPoints(value, userUnit: userUnit));
}

/// Converts millimetres to PDF points.
double pdfMmToPoints(double mm) {
  if (!mm.isFinite) return double.nan;
  return mm * pdfPointsPerInch / pdfMillimetersPerInch;
}

/// Converts pixels to millimetres when the render DPI is known.
double pdfPixelsToMm(double pixels, double dpi) {
  if (!pixels.isFinite || !dpi.isFinite || dpi <= 0) return double.nan;
  return pixels * pdfMillimetersPerInch / dpi;
}
