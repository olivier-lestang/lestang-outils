/* Lot 502: deterministic native smoke for deskew, consensus and cache.
    */
#include "pdf_ocr_deskew.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <vector>

static int g_fails = 0;

#define PDFO_DESKEW_CHECK(condition)                                      \
  do {                                                                    \
    if (!(condition)) {                                                   \
      std::printf("NOT OK %d: %s\n", __LINE__, #condition);              \
      ++g_fails;                                                          \
    }                                                                     \
  } while (0)

static void checkNear(int line, double got, double want, double tolerance,
                      const char* what) {
  if (!std::isfinite(got) || std::fabs(got - want) > tolerance) {
    std::printf("NOT OK %d: %s %.12f != %.12f ( tolerance %.12f )\n", line,
                what, got, want, tolerance);
    ++g_fails;
  }
}

static pdfo_deskew::Zone zone(int row, int column, double angle,
                              double variance) {
  pdfo_deskew::Zone result;
  result.valid = 1;
  result.row = row;
  result.column = column;
  result.lineCount = 4;
  result.angleDeg = angle;
  result.varianceDeg2 = variance;
  result.weight = 1.0 / variance;
  result.score = 1.0;
  return result;
}

static void emptyZones(pdfo_deskew::Zone* zones) {
  for (int row = 0; row < 3; ++row) {
    for (int column = 0; column < 2; ++column) {
      zones[row * 2 + column] = pdfo_deskew::Zone();
      zones[row * 2 + column].row = row;
      zones[row * 2 + column].column = column;
    }
  }
}

static void testConsensus() {
  const pdfo_deskew::Options options = pdfo_deskew::defaultOptions();
  pdfo_deskew::Zone zones[6];
  pdfo_deskew::Estimate out;

  emptyZones(zones);
  zones[0] = zone(0, 0, 1.10, 0.001);
  zones[1] = zone(0, 1, 1.12, 0.001);
  zones[2] = zone(1, 0, 1.08, 0.001);
  zones[3] = zone(1, 1, 1.11, 0.001);
  zones[4] = zone(2, 0, 1.09, 0.001);
  zones[5] = zone(2, 1, 1.10, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, 1.10, 0.02, "six-zone mean");
  PDFO_DESKEW_CHECK(out.inlierZones == 6);
  checkNear(__LINE__, out.correctionDeg, -out.angleDeg, 1e-12,
            "correction sign");

  zones[5] = zone(2, 1, 4.50, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  PDFO_DESKEW_CHECK(out.inlierZones == 5);
  PDFO_DESKEW_CHECK(out.zones[5].inlier == 0);
  checkNear(__LINE__, out.angleDeg, 1.10, 0.02, "outlier rejected");

  emptyZones(zones);
  zones[0] = zone(0, 0, -2.0, 0.001);
  zones[2] = zone(1, 0, -2.0, 0.001);
  zones[4] = zone(2, 0, -2.0, 0.001);
  zones[1] = zone(0, 1, 2.0, 0.001);
  zones[3] = zone(1, 1, 2.0, 0.001);
  zones[5] = zone(2, 1, 2.0, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_CONFLICTING_ZONES);
  checkNear(__LINE__, out.correctionDeg, 0.0, 1e-12,
            "conflict never rotates");

  emptyZones(zones);
  zones[0] = zone(0, 0, 2.0, 0.001);
  zones[2] = zone(1, 0, 2.0, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_INSUFFICIENT_EVIDENCE);
  checkNear(__LINE__, out.angleDeg, 0.0, 1e-12,
            "invalid zones are not zero angles");

  emptyZones(zones);
  zones[0] = zone(0, 0, 1.0, 1.0);
  zones[2] = zone(1, 0, 1.0, 1.0);
  zones[4] = zone(2, 0, 1.0, 1.0);
  zones[5] = zone(2, 1, 4.0, 0.01);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_CONFLICTING_ZONES);

  emptyZones(zones);
  zones[0] = zone(0, 0, 1.00, 0.001);
  zones[1] = zone(0, 1, 1.15, 0.001);
  zones[2] = zone(1, 0, 1.00, 0.001);
  zones[3] = zone(1, 1, 1.15, 0.001);
  zones[4] = zone(2, 0, 1.00, 0.001);
  zones[5] = zone(2, 1, 1.15, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_SPATIAL_GRADIENT);
  checkNear(__LINE__, out.correctionDeg, 0.0, 1e-12,
            "gradient never rotates");

  emptyZones(zones);
  zones[0] = zone(0, 0, 1.00, 0.01);
  zones[2] = zone(1, 0, 1.10, 0.001);
  zones[4] = zone(2, 0, 1.20, 0.01);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, 1.10, 1e-12,
            "inverse-variance weighted mean");

  emptyZones(zones);
  for (int i = 0; i < 6; ++i) zones[i] = zone(i / 2, i % 2, 0.20, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, 0.0, 1e-12, "deadband zeroes angle");
  checkNear(__LINE__, out.correctionDeg, 0.0, 1e-12,
            "deadband zeroes correction");

  emptyZones(zones);
  for (int i = 0; i < 6; ++i) zones[i] = zone(i / 2, i % 2, 0.30, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, 0.0, 1e-12,
            "positive deadband boundary is inclusive");
  checkNear(__LINE__, out.correctionDeg, 0.0, 1e-12,
            "positive deadband boundary has no correction");

  emptyZones(zones);
  for (int i = 0; i < 6; ++i) zones[i] = zone(i / 2, i % 2, 0.304, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, 0.0, 1e-12,
            "rounded angle enters the same deadband");
  checkNear(__LINE__, out.correctionDeg, 0.0, 1e-12,
            "rounded correction enters the same deadband");

  emptyZones(zones);
  for (int i = 0; i < 6; ++i) zones[i] = zone(i / 2, i % 2, -0.30, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, 0.0, 1e-12,
            "negative deadband boundary is inclusive");

  emptyZones(zones);
  for (int i = 0; i < 6; ++i) zones[i] = zone(i / 2, i % 2, 0.31, 0.001);
  PDFO_DESKEW_CHECK(pdfo_deskew::consensus(zones, 6, options, &out) ==
                    PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, 0.31, 1e-12,
            "angle outside deadband is retained");
  checkNear(__LINE__, out.correctionDeg, -0.31, 1e-12,
            "angle outside deadband is corrected");
}

static void setPixel(std::vector<unsigned char>* page, int width, int height,
                     int x, int y, unsigned char value) {
  if (x < 0 || y < 0 || x >= width || y >= height) return;
  const std::size_t offset =
      (static_cast<std::size_t>(y) * width + x) * 3;
  (*page)[offset] = value;
  (*page)[offset + 1] = value;
  (*page)[offset + 2] = value;
}

static std::vector<unsigned char> syntheticPage(int width, int height,
                                                 double angleDeg) {
  std::vector<unsigned char> page(
      static_cast<std::size_t>(width) * height * 3, 255);
  const double slope = std::tan(angleDeg * 3.14159265358979323846 / 180.0);
  for (int base = 60; base < height - 40; base += 45) {
    for (int x = 20; x < width - 20; ++x) {
      const double exactY = base + slope * (x - width / 2.0);
      const int center = static_cast<int>(std::floor(exactY + 0.5));
      for (int dy = -1; dy <= 1; ++dy) {
        setPixel(&page, width, height, x, center + dy, 0);
      }
    }
  }
  return page;
}

static void checkSyntheticAngle(double angleDeg) {
  const int width = 720;
  const int height = 960;
  const std::vector<unsigned char> page = syntheticPage(width, height, angleDeg);
  const pdfo_deskew::Estimate out = pdfo_deskew::estimateRgb(
      page.data(), width, height, width * 3, pdfo_deskew::defaultOptions());
  PDFO_DESKEW_CHECK(out.status == PDFO_DESKEW_OK);
  checkNear(__LINE__, out.angleDeg, angleDeg, 0.25, "synthetic page angle");
  checkNear(__LINE__, out.correctionDeg, -out.angleDeg, 1e-12,
            "synthetic correction sign");
  PDFO_DESKEW_CHECK(out.validZones >= 3);
  PDFO_DESKEW_CHECK(out.inlierZones >= 3);
  PDFO_DESKEW_CHECK(out.angleEvaluations >= 96);
  /* Central stage plus both outer stages, when the fallback is needed. */
  PDFO_DESKEW_CHECK(out.angleEvaluations <= 576);
  PDFO_DESKEW_CHECK(out.analysisWidth == width);
  PDFO_DESKEW_CHECK(out.analysisHeight == height);
}

static void testSyntheticPages() {
  checkSyntheticAngle(1.2);
  checkSyntheticAngle(-1.7);
  checkSyntheticAngle(10.0);
  checkSyntheticAngle(-10.0);

  const int width = 720;
  const int height = 960;
  const std::vector<unsigned char> blank(
      static_cast<std::size_t>(width) * height * 3, 255);
  pdfo_deskew::Estimate out = pdfo_deskew::estimateRgb(
      blank.data(), width, height, width * 3, pdfo_deskew::defaultOptions());
  PDFO_DESKEW_CHECK(out.status == PDFO_DESKEW_INSUFFICIENT_EVIDENCE);
  checkNear(__LINE__, out.correctionDeg, 0.0, 1e-12, "blank page");

  const std::vector<unsigned char> page = syntheticPage(width, height, 1.2);
  pdfo_deskew::Options limited = pdfo_deskew::defaultOptions();
  limited.minAngleDeg = -1.0;
  limited.maxAngleDeg = 1.0;
  limited.coarseStepDeg = 0.5;
  out = pdfo_deskew::estimateRgb(page.data(), width, height, width * 3, limited);
  PDFO_DESKEW_CHECK(out.status == PDFO_DESKEW_ANGLE_OUT_OF_RANGE);
  checkNear(__LINE__, out.correctionDeg, 0.0, 1e-12,
            "outside angle is never clamped");
}

static void testCache() {
  const int width = 4;
  const int height = 3;
  std::vector<unsigned char> page(static_cast<std::size_t>(width) * height * 3);
  for (std::size_t i = 0; i < page.size(); ++i) {
    page[i] = static_cast<unsigned char>(i * 7 % 251);
  }
  pdfo_deskew::PageCache cache;
  PDFO_DESKEW_CHECK(pdfo_deskew::makePageCache(
                        page.data(), width, height, width * 3, 0.0,
                        1024u * 1024u, &cache) == PDFO_DESKEW_OK);
  PDFO_DESKEW_CHECK(cache.width == width && cache.height == height);
  PDFO_DESKEW_CHECK(cache.stride == width * 3);
  PDFO_DESKEW_CHECK(cache.bytes() == page.size());
  PDFO_DESKEW_CHECK(std::memcmp(cache.rgb.data(), page.data(), page.size()) == 0);
  for (int i = 0; i < 6; ++i) {
    const double expected = (i == 0 || i == 4) ? 1.0 : 0.0;
    checkNear(__LINE__, cache.toDeskewed.m[i], expected, 1e-12,
              "identity forward");
    checkNear(__LINE__, cache.toOriginal.m[i], expected, 1e-12,
              "identity inverse");
  }

  PdfoWord word;
  word.x = 1;
  word.y = 1;
  word.w = 2;
  word.h = 1;
  word.score = 0.9;
  word.textOff = 4;
  word.textLen = 3;
  PdfoQuadWord quad;
  PDFO_DESKEW_CHECK(pdfo_deskew::transformWords(cache.toOriginal, &word, 1,
                                                 &quad) == 1);
  checkNear(__LINE__, quad.x0, 1.0, 1e-12, "quad x0");
  checkNear(__LINE__, quad.y0, 1.0, 1e-12, "quad y0");
  checkNear(__LINE__, quad.x1, 3.0, 1e-12, "quad x1");
  checkNear(__LINE__, quad.y2, 2.0, 1e-12, "quad y2");
  checkNear(__LINE__, quad.x3, 1.0, 1e-12, "quad x3");
  PDFO_DESKEW_CHECK(quad.textOff == 4 && quad.textLen == 3);
  checkNear(__LINE__, quad.score, 0.9, 1e-12, "quad score");

  const int rotatedW = 32;
  const int rotatedH = 24;
  const std::vector<unsigned char> rotatedPage(
      static_cast<std::size_t>(rotatedW) * rotatedH * 3, 255);
  PDFO_DESKEW_CHECK(pdfo_deskew::makePageCache(
                        rotatedPage.data(), rotatedW, rotatedH, rotatedW * 3,
                        10.0, 1024u * 1024u, &cache) == PDFO_DESKEW_OK);
  PDFO_DESKEW_CHECK(cache.width >= rotatedW && cache.height >= rotatedH);
  PDFO_DESKEW_CHECK(cache.width > rotatedW || cache.height > rotatedH);
  const double points[5][2] = {{0.0, 0.0},
                               {31.0, 0.0},
                               {31.0, 23.0},
                               {0.0, 23.0},
                               {15.5, 11.5}};
  for (int i = 0; i < 5; ++i) {
    double x = 0.0;
    double y = 0.0;
    double backX = 0.0;
    double backY = 0.0;
    pdfo_deskew::transformPoint(cache.toDeskewed, points[i][0], points[i][1],
                                &x, &y);
    PDFO_DESKEW_CHECK(x >= -1e-9 && x <= cache.width - 1 + 1e-9);
    PDFO_DESKEW_CHECK(y >= -1e-9 && y <= cache.height - 1 + 1e-9);
    pdfo_deskew::transformPoint(cache.toOriginal, x, y, &backX, &backY);
    checkNear(__LINE__, backX, points[i][0], 1e-9, "corner round trip x");
    checkNear(__LINE__, backY, points[i][1], 1e-9, "corner round trip y");
  }
  pdfo_deskew::PageCache limited;
  PDFO_DESKEW_CHECK(pdfo_deskew::makePageCache(
                        rotatedPage.data(), rotatedW, rotatedH, rotatedW * 3,
                        10.0, 16, &limited) == PDFO_DESKEW_MEMORY_LIMIT);
  PDFO_DESKEW_CHECK(limited.bytes() == 0);
  cache.clear();
  PDFO_DESKEW_CHECK(cache.bytes() == 0 && cache.rgb.capacity() == 0);
  PDFO_DESKEW_CHECK(cache.width == 0 && cache.height == 0);
}

static void testFFI() {
  PdfoDeskewOptions options;
  PDFO_DESKEW_CHECK(pdfo_deskew_default_options(&options) == PDFO_DESKEW_OK);
  checkNear(__LINE__, options.minAngleDeg, -5.0, 1e-12, "FFI min angle");
  checkNear(__LINE__, options.maxAngleDeg, 5.0, 1e-12, "FFI max angle");
  checkNear(__LINE__, options.coarseStepDeg, 1.0, 1e-12, "FFI coarse step");
  checkNear(__LINE__, options.fineStepDeg, 0.1, 1e-12, "FFI fine step");
  checkNear(__LINE__, options.marginFraction, 0.05, 1e-12, "FFI margin");
  PDFO_DESKEW_CHECK(options.luminanceThreshold == 140);
  PDFO_DESKEW_CHECK(options.analysisMaxSide == 1100);
  PDFO_DESKEW_CHECK(options.minInlierZones == 3);
  PDFO_DESKEW_CHECK(options.maxAnalysisMb == 16);

  const int width = 720;
  const int height = 960;
  const std::vector<unsigned char> page = syntheticPage(width, height, 1.2);
  PdfoDeskewResult result;
  PDFO_DESKEW_CHECK(pdfo_deskew_estimate_rgb_ex(
                        page.data(), width, height, width * 3,
                        static_cast<int>(page.size()), &options,
                        &result) == PDFO_DESKEW_OK);
  PDFO_DESKEW_CHECK(result.status == PDFO_DESKEW_OK);
  checkNear(__LINE__, result.angleDeg, 1.2, 0.25, "FFI synthetic angle");
  checkNear(__LINE__, result.angleDeg,
            std::round(result.angleDeg * 100.0) / 100.0, 1e-12,
            "FFI angle uses two decimals");
  checkNear(__LINE__, result.correctionDeg,
            std::round(result.correctionDeg * 100.0) / 100.0, 1e-12,
            "FFI correction uses two decimals");
  for (int i = 0; i < 6; ++i) {
    checkNear(__LINE__, result.zoneAngleDeg[i],
              std::round(result.zoneAngleDeg[i] * 100.0) / 100.0, 1e-12,
              "FFI zone angle uses two decimals");
  }
  PDFO_DESKEW_CHECK(result.angleEvaluations >= 96);
  PDFO_DESKEW_CHECK(std::strlen(pdfo_deskew_last_error()) == 0);

  unsigned char* cache = nullptr;
  void* cacheOwner = nullptr;
  int cacheW = 0;
  int cacheH = 0;
  int cacheStride = 0;
  int cacheCap = 0;
  double forward[6] = {0.0, 0.0, 0.0, 0.0, 0.0, 0.0};
  double inverse[6] = {0.0, 0.0, 0.0, 0.0, 0.0, 0.0};
  PDFO_DESKEW_CHECK(pdfo_deskew_cache_rgb_ex(
                        page.data(), width, height, width * 3,
                        static_cast<int>(page.size()), 0.0, 8, &cache,
                        &cacheOwner, &cacheW, &cacheH, &cacheStride, &cacheCap,
                        forward, inverse) == PDFO_DESKEW_OK);
  PDFO_DESKEW_CHECK(cache != nullptr);
  PDFO_DESKEW_CHECK(cacheOwner != nullptr);
  PDFO_DESKEW_CHECK(cacheOwner &&
                    cache == static_cast<pdfo_deskew::PageCache*>(cacheOwner)
                                 ->rgb.data());
  PDFO_DESKEW_CHECK(cacheW == width && cacheH == height);
  PDFO_DESKEW_CHECK(cacheCap == static_cast<int>(page.size()));
  PDFO_DESKEW_CHECK(cache &&
                    std::memcmp(cache, page.data(), page.size()) == 0);

  PdfoWord word;
  word.x = 10;
  word.y = 20;
  word.w = 30;
  word.h = 12;
  word.score = 0.8;
  word.textOff = 0;
  word.textLen = 2;
  PdfoQuadWord quad;
  PDFO_DESKEW_CHECK(pdfo_deskew_transform_words(inverse, &word, 1, 1, &quad,
                                                 1) == 1);
  checkNear(__LINE__, quad.x0, 10.0, 1e-12, "FFI quad x0");
  checkNear(__LINE__, quad.y2, 32.0, 1e-12, "FFI quad y2");
  PDFO_DESKEW_CHECK(pdfo_deskew_transform_words(inverse, &word, 1, 1, &quad,
                                                 0) == -1);
  PDFO_DESKEW_CHECK(pdfo_deskew_estimate_rgb_ex(
                        page.data(), width, height, width * 3,
                        static_cast<int>(page.size()) - 1, &options,
                        &result) == PDFO_DESKEW_INVALID_ARGUMENT);
  pdfo_deskew_free(cacheOwner);
  cacheOwner = nullptr;
  cache = nullptr;
}

int main() {
  testConsensus();
  testSyntheticPages();
  testCache();
  testFFI();
  if (g_fails == 0) {
    std::puts("pdfocr deskew smoke OK");
    return 0;
  }
  std::printf("pdfocr deskew smoke NOT OK: %d failures\n", g_fails);
  return 1;
}
