/* Lot 629 WP1: C ABI of the native PDF unit conversions. No exception
   crosses extern "C"; invalid input returns a quiet NaN. */
#include "pdf_units_ex.h"

#include "pdf_units.h"

PDFO_EXPORT double pdfo_units_user_units_to_points(double value, double user_unit) {
  return pdf_units::userUnitsToPoints(value, user_unit);
}

PDFO_EXPORT double pdfo_units_points_to_mm(double points) {
  return pdf_units::pointsToMillimeters(points);
}

PDFO_EXPORT double pdfo_units_user_units_to_mm(double value, double user_unit) {
  return pdf_units::userUnitsToMillimeters(value, user_unit);
}

PDFO_EXPORT double pdfo_units_mm_to_points(double millimeters) {
  return pdf_units::millimetersToPoints(millimeters);
}

PDFO_EXPORT double pdfo_units_pixels_to_mm(double pixels, double dpi) {
  return pdf_units::pixelsToMillimeters(pixels, dpi);
}

PDFO_EXPORT double pdfo_units_points_to_pixels(double points, double dpi) {
  return pdf_units::pointsToPixels(points, dpi);
}

PDFO_EXPORT double pdfo_units_pixels_to_points(double pixels, double dpi) {
  return pdf_units::pixelsToPoints(pixels, dpi);
}
