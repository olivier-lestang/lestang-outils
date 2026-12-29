/* SPDX-License-Identifier: MIT. */
#ifndef LESTANG_OUTILS_PDF_UNITS_H_
#define LESTANG_OUTILS_PDF_UNITS_H_

/* Shared conversions between PDF user units, points, millimetres and
   pixels, in the native core. PDF user units are normally 1/72 inch. A
   page or a content stream can scale them with /UserUnit. Functions
   return a quiet NaN for non-finite input or an invalid scale or DPI,
   so callers can distinguish an invalid conversion from zero. */
namespace pdf_units {

inline constexpr double kPointsPerInch = 72.0;
inline constexpr double kMillimetersPerInch = 25.4;

/* Raw PDF user units to points, applying an optional /UserUnit. */
double userUnitsToPoints(double value, double userUnit = 1.0);

/* Points to millimetres. The points must already include /UserUnit. */
double pointsToMillimeters(double points);

/* Raw PDF user units directly to millimetres. */
double userUnitsToMillimeters(double value, double userUnit = 1.0);

/* Millimetres to PDF points. */
double millimetersToPoints(double millimeters);

/* Pixels to millimetres when the render DPI is known. */
double pixelsToMillimeters(double pixels, double dpi);

/* Points to pixels when the render DPI is known. */
double pointsToPixels(double points, double dpi);

/* Pixels to points when the render DPI is known. */
double pixelsToPoints(double pixels, double dpi);

}  // namespace pdf_units

#endif  // LESTANG_OUTILS_PDF_UNITS_H_
