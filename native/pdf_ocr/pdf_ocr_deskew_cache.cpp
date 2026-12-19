/* Lot 502: single-resampling RGB page cache and inverse word geometry.
   SPDX-License-Identifier: MIT. */
#include "pdf_ocr_deskew.h"

#include <algorithm>
#include <climits>
#include <cmath>
#include <limits>
#include <new>

namespace pdfo_deskew {
namespace {

const double kPi = 3.141592653589793238462643383279502884;

Affine identity() {
  Affine result = {{1.0, 0.0, 0.0, 0.0, 1.0, 0.0}};
  return result;
}

bool finiteAffine(const Affine& transform) {
  for (int i = 0; i < 6; ++i) {
    if (!std::isfinite(transform.m[i])) return false;
  }
  return true;
}

bool multiplySize(std::size_t a, std::size_t b, std::size_t* out) {
  if (a != 0 && b > std::numeric_limits<std::size_t>::max() / a) {
    return false;
  }
  *out = a * b;
  return true;
}

int clampByte(double value) {
  if (value <= 0.0) return 0;
  if (value >= 255.0) return 255;
  return static_cast<int>(value + 0.5);
}

double sourceChannel(const unsigned char* rgb, int width, int height,
                     int stride, int x, int y, int channel) {
  if (x < 0 || y < 0 || x >= width || y >= height) return 255.0;
  return rgb[static_cast<std::size_t>(y) * stride +
             static_cast<std::size_t>(x) * 3 + channel];
}

void sampleRgb(const unsigned char* rgb, int width, int height, int stride,
               double x, double y, unsigned char* out) {
  const int x0 = static_cast<int>(std::floor(x));
  const int y0 = static_cast<int>(std::floor(y));
  const double fx = x - x0;
  const double fy = y - y0;
  for (int channel = 0; channel < 3; ++channel) {
    const double top =
        sourceChannel(rgb, width, height, stride, x0, y0, channel) * (1.0 - fx) +
        sourceChannel(rgb, width, height, stride, x0 + 1, y0, channel) * fx;
    const double bottom =
        sourceChannel(rgb, width, height, stride, x0, y0 + 1, channel) *
            (1.0 - fx) +
        sourceChannel(rgb, width, height, stride, x0 + 1, y0 + 1, channel) * fx;
    out[channel] = static_cast<unsigned char>(
        clampByte(top * (1.0 - fy) + bottom * fy));
  }
}

}  // namespace

void PageCache::clear() {
  width = 0;
  height = 0;
  stride = 0;
  correctionDeg = 0.0;
  toDeskewed = identity();
  toOriginal = identity();
  std::vector<unsigned char>().swap(rgb);
}

int makePageCache(const unsigned char* rgb, int width, int height,
                  int stride, double correctionDeg,
                  std::size_t maxCacheBytes, PageCache* out) {
  if (!out) return PDFO_DESKEW_INVALID_ARGUMENT;
  out->clear();
  if (!rgb || width <= 0 || height <= 0 ||
      static_cast<long long>(stride) < static_cast<long long>(width) * 3 ||
      !std::isfinite(correctionDeg) || std::fabs(correctionDeg) >= 89.0 ||
      maxCacheBytes == 0) {
    return PDFO_DESKEW_INVALID_ARGUMENT;
  }
  try {
    const double angle = correctionDeg * kPi / 180.0;
    const double cosine = std::cos(angle);
    const double sine = std::sin(angle);
    const double centerX = (width - 1) / 2.0;
    const double centerY = (height - 1) / 2.0;
    const int cornerX[4] = {0, width - 1, 0, width - 1};
    const int cornerY[4] = {0, 0, height - 1, height - 1};
    double minX = std::numeric_limits<double>::infinity();
    double minY = std::numeric_limits<double>::infinity();
    double maxX = -std::numeric_limits<double>::infinity();
    double maxY = -std::numeric_limits<double>::infinity();
    for (int i = 0; i < 4; ++i) {
      const double dx = cornerX[i] - centerX;
      const double dy = cornerY[i] - centerY;
      const double x = cosine * dx - sine * dy;
      const double y = sine * dx + cosine * dy;
      minX = std::min(minX, x);
      minY = std::min(minY, y);
      maxX = std::max(maxX, x);
      maxY = std::max(maxY, y);
    }
    const double rangeX = maxX - minX;
    const double rangeY = maxY - minY;
    const double wantedW = std::ceil(rangeX) + 1.0;
    const double wantedH = std::ceil(rangeY) + 1.0;
    if (!std::isfinite(wantedW) || !std::isfinite(wantedH) || wantedW < 1.0 ||
        wantedH < 1.0 || wantedW > static_cast<double>(INT_MAX) ||
        wantedH > static_cast<double>(INT_MAX)) {
      return PDFO_DESKEW_INVALID_ARGUMENT;
    }
    const int outputWidth = static_cast<int>(wantedW);
    const int outputHeight = static_cast<int>(wantedH);
    const long long wantedStride = static_cast<long long>(outputWidth) * 3;
    if (wantedStride > INT_MAX) return PDFO_DESKEW_MEMORY_LIMIT;
    const int outputStride = static_cast<int>(wantedStride);
    std::size_t bytes = 0;
    if (!multiplySize(static_cast<std::size_t>(outputStride),
                      static_cast<std::size_t>(outputHeight), &bytes)) {
      return PDFO_DESKEW_MEMORY_LIMIT;
    }
    if (bytes > maxCacheBytes) return PDFO_DESKEW_MEMORY_LIMIT;

    Affine forward;
    forward.m[0] = cosine;
    forward.m[1] = -sine;
    forward.m[2] = -cosine * centerX + sine * centerY - minX;
    forward.m[3] = sine;
    forward.m[4] = cosine;
    forward.m[5] = -sine * centerX - cosine * centerY - minY;
    Affine inverse;
    inverse.m[0] = cosine;
    inverse.m[1] = sine;
    inverse.m[2] = cosine * minX + sine * minY + centerX;
    inverse.m[3] = -sine;
    inverse.m[4] = cosine;
    inverse.m[5] = -sine * minX + cosine * minY + centerY;
    if (!finiteAffine(forward) || !finiteAffine(inverse)) {
      return PDFO_DESKEW_INTERNAL_ERROR;
    }

    out->rgb.resize(bytes);
    for (int y = 0; y < outputHeight; ++y) {
      for (int x = 0; x < outputWidth; ++x) {
        double sourceX = 0.0;
        double sourceY = 0.0;
        transformPoint(inverse, x, y, &sourceX, &sourceY);
        sampleRgb(rgb, width, height, stride, sourceX, sourceY,
                  &out->rgb[static_cast<std::size_t>(y) * outputStride +
                             static_cast<std::size_t>(x) * 3]);
      }
    }
    out->width = outputWidth;
    out->height = outputHeight;
    out->stride = outputStride;
    out->correctionDeg = correctionDeg;
    out->toDeskewed = forward;
    out->toOriginal = inverse;
    return PDFO_DESKEW_OK;
  } catch (const std::bad_alloc&) {
    out->clear();
    return PDFO_DESKEW_MEMORY_LIMIT;
  } catch (...) {
    out->clear();
    return PDFO_DESKEW_INTERNAL_ERROR;
  }
}

void transformPoint(const Affine& transform, double x, double y,
                    double* outX, double* outY) {
  if (!outX || !outY) return;
  const double transformedX = transform.m[0] * x + transform.m[1] * y +
                              transform.m[2];
  const double transformedY = transform.m[3] * x + transform.m[4] * y +
                              transform.m[5];
  *outX = transformedX;
  *outY = transformedY;
}

int transformWords(const Affine& toOriginal, const PdfoWord* words,
                   int count, PdfoQuadWord* out) {
  if (count < 0 || !finiteAffine(toOriginal) ||
      (count > 0 && (!words || !out))) {
    return PDFO_DESKEW_INVALID_ARGUMENT;
  }
  for (int i = 0; i < count; ++i) {
    const PdfoWord& word = words[i];
    const double x = word.x;
    const double y = word.y;
    const double right = x + word.w;
    const double bottom = y + word.h;
    transformPoint(toOriginal, x, y, &out[i].x0, &out[i].y0);
    transformPoint(toOriginal, right, y, &out[i].x1, &out[i].y1);
    transformPoint(toOriginal, right, bottom, &out[i].x2, &out[i].y2);
    transformPoint(toOriginal, x, bottom, &out[i].x3, &out[i].y3);
    out[i].score = word.score;
    out[i].textOff = word.textOff;
    out[i].textLen = word.textLen;
  }
  return count;
}

}  // namespace pdfo_deskew
