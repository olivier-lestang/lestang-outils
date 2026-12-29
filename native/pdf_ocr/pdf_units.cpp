/* SPDX-License-Identifier: MIT. */
#include "pdf_units.h"

#include <cmath>
#include <limits>

namespace pdf_units {
namespace {

double kNaN() { return std::numeric_limits<double>::quiet_NaN(); }

bool kInvalid(double value) { return !std::isfinite(value); }

}  // namespace

double userUnitsToPoints(double value, double userUnit) {
  if (kInvalid(value) || kInvalid(userUnit) || userUnit <= 0.0) {
    return kNaN();
  }
  return value * userUnit;
}

double pointsToMillimeters(double points) {
  if (kInvalid(points)) {
    return kNaN();
  }
  return points * kMillimetersPerInch / kPointsPerInch;
}

double userUnitsToMillimeters(double value, double userUnit) {
  return pointsToMillimeters(userUnitsToPoints(value, userUnit));
}

double millimetersToPoints(double millimeters) {
  if (kInvalid(millimeters)) {
    return kNaN();
  }
  return millimeters * kPointsPerInch / kMillimetersPerInch;
}

double pixelsToMillimeters(double pixels, double dpi) {
  if (kInvalid(pixels) || kInvalid(dpi) || dpi <= 0.0) {
    return kNaN();
  }
  return pixels * kMillimetersPerInch / dpi;
}

double pointsToPixels(double points, double dpi) {
  if (kInvalid(points) || kInvalid(dpi) || dpi <= 0.0) {
    return kNaN();
  }
  return points * dpi / kPointsPerInch;
}

double pixelsToPoints(double pixels, double dpi) {
  if (kInvalid(pixels) || kInvalid(dpi) || dpi <= 0.0) {
    return kNaN();
  }
  return pixels * kPointsPerInch / dpi;
}

}  // namespace pdf_units
