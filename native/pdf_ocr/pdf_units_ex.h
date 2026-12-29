/* Lot 629 WP1: C ABI of the native PDF unit conversions. */
#ifndef PDF_OCR_UNITS_EX_H
#define PDF_OCR_UNITS_EX_H

#include "pdf_ocr_native.h"

PDFO_EXPORT double pdfo_units_user_units_to_points(double value, double user_unit);
PDFO_EXPORT double pdfo_units_points_to_mm(double points);
PDFO_EXPORT double pdfo_units_user_units_to_mm(double value, double user_unit);
PDFO_EXPORT double pdfo_units_mm_to_points(double millimeters);
PDFO_EXPORT double pdfo_units_pixels_to_mm(double pixels, double dpi);
PDFO_EXPORT double pdfo_units_points_to_pixels(double points, double dpi);
PDFO_EXPORT double pdfo_units_pixels_to_points(double pixels, double dpi);

#endif  // PDF_OCR_UNITS_EX_H
