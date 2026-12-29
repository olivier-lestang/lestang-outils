/* Lot 620: deterministic native smoke for the layout module. The
   inference rides a fake callback, the geometry runs for real. */
#include "pdf_ocr_layout.h"

#include <cmath>
#include <cstdio>
#include <vector>

static int g_fails = 0;

#define PDFO_LAYOUT_CHECK(condition)                                \
  do {                                                              \
    if (!(condition)) {                                             \
      std::printf("NOT OK %d: %s\n", __LINE__, #condition);         \
      ++g_fails;                                                    \
    }                                                               \
  } while (0)

static void checkNear(int line, double got, double want, double tolerance,
                      const char* what) {
  if (!std::isfinite(got) || std::fabs(got - want) > tolerance) {
    std::printf("NOT OK %d: %s %.12f != %.12f ( tolerance %.12f )\n", line,
                what, got, want, tolerance);
    ++g_fails;
  }
}

static void testCubic() {
  checkNear(__LINE__, pdfo_layout::cubicWeight(0.0), 1.0, 1e-12, "w(0)");
  checkNear(__LINE__, pdfo_layout::cubicWeight(1.0), 0.0, 1e-12, "w(1)");
  checkNear(__LINE__, pdfo_layout::cubicWeight(2.0), 0.0, 1e-12, "w(2)");
  checkNear(__LINE__, pdfo_layout::cubicWeight(-0.5),
            pdfo_layout::cubicWeight(0.5), 1e-12, "even");
  for (int i = 1; i < 10; ++i) {
    const double f = i / 10.0;
    double sum = 0.0;
    for (int k = 0; k < 4; ++k) {
      sum += pdfo_layout::cubicWeight(f - (k - 1));
    }
    checkNear(__LINE__, sum, 1.0, 1e-9, "partition of unity");
  }
}

static void testPreprocess() {
  const int side = pdfo_layout::kSide;
  std::vector<unsigned char> rgb(side * side * 3);
  for (int i = 0; i < side * side; ++i) {
    rgb[i * 3 + 0] = 255;
    rgb[i * 3 + 1] = 0;
    rgb[i * 3 + 2] = 0;
  }
  std::vector<float> chw(3 * side * side);
  float scaleFactor[2] = {0.0f, 0.0f};
  PDFO_LAYOUT_CHECK(pdfo_layout::preprocessRgb(rgb.data(), side, side, 3,
                                               chw.data(), scaleFactor) ==
                    PDFO_LAYOUT_OK);
  checkNear(__LINE__, scaleFactor[0], 1.0, 1e-6, "scale y");
  checkNear(__LINE__, scaleFactor[1], 1.0, 1e-6, "scale x");
  checkNear(__LINE__, chw[0], (1.0 - 0.485) / 0.229, 1e-4, "norm R");
  checkNear(__LINE__, chw[side * side], (0.0 - 0.456) / 0.224, 1e-4,
            "norm G");
  checkNear(__LINE__, chw[2 * side * side], (0.0 - 0.406) / 0.225, 1e-4,
            "norm B");

  std::vector<unsigned char> wide(960 * 480 * 3, 128);
  PDFO_LAYOUT_CHECK(pdfo_layout::preprocessRgb(wide.data(), 960, 480, 3,
                                               chw.data(), scaleFactor) ==
                    PDFO_LAYOUT_OK);
  checkNear(__LINE__, scaleFactor[0], 1.0, 1e-6, "wide scale y");
  checkNear(__LINE__, scaleFactor[1], 0.5, 1e-6, "wide scale x");

  PDFO_LAYOUT_CHECK(pdfo_layout::preprocessRgb(NULL, side, side, 3,
                                               chw.data(), scaleFactor) ==
                    PDFO_LAYOUT_INVALID_ARGUMENT);
}

static void testParse() {
  const float rows[3 * 6] = {
      2, 0.9f, 10, 20, 110, 220,   // kept, best score
      5, 0.1f, 0, 0, 50, 50,       // under the threshold
      7, 0.8f, -5, -5, 500, 600    // clamped to the page
  };
  PdfoLayoutBlock blocks[8];
  const pdfo_layout::Options options = pdfo_layout::defaultOptions();
  const int n = pdfo_layout::parseBoxes(rows, 18, 200, 300, options, blocks,
                                        8);
  PDFO_LAYOUT_CHECK(n == 2);
  PDFO_LAYOUT_CHECK(blocks[0].classId == 2);
  checkNear(__LINE__, blocks[0].score, 0.9, 1e-6, "best first");
  PDFO_LAYOUT_CHECK(blocks[1].classId == 7);
  checkNear(__LINE__, blocks[1].left, 0.0, 1e-9, "clamp left");
  checkNear(__LINE__, blocks[1].top, 0.0, 1e-9, "clamp top");
  checkNear(__LINE__, blocks[1].right, 200.0, 1e-9, "clamp right");
  checkNear(__LINE__, blocks[1].bottom, 300.0, 1e-9, "clamp bottom");

  PdfoLayoutBlock one[1];
  one[0].classId = -1;
  const int needed = pdfo_layout::parseBoxes(rows, 18, 200, 300, options,
                                             one, 1);
  PDFO_LAYOUT_CHECK(needed == 2);
  PDFO_LAYOUT_CHECK(one[0].classId == -1);  // nothing written
}

static void testSubtract() {
  PdfoLayoutRegion rect;
  rect.left = 0;
  rect.top = 0;
  rect.right = 100;
  rect.bottom = 100;
  rect.fromLayout = 0;
  PdfoLayoutBlock block;
  block.classId = 2;
  block.score = 0.9;
  block.left = 20;
  block.top = 20;
  block.right = 40;
  block.bottom = 60;
  PdfoLayoutRegion pieces[4];
  const int n = pdfo_layout::subtract(rect, block, pieces, 4);
  PDFO_LAYOUT_CHECK(n == 4);
  checkNear(__LINE__, pieces[0].bottom, 20.0, 1e-9, "top strip");
  checkNear(__LINE__, pieces[1].top, 60.0, 1e-9, "bottom strip");
  checkNear(__LINE__, pieces[2].right, 20.0, 1e-9, "left strip");
  checkNear(__LINE__, pieces[3].left, 40.0, 1e-9, "right strip");

  block.left = 200;
  block.top = 200;
  block.right = 300;
  block.bottom = 300;
  const int outside = pdfo_layout::subtract(rect, block, pieces, 4);
  PDFO_LAYOUT_CHECK(outside == 1);
  checkNear(__LINE__, pieces[0].right, 100.0, 1e-9, "outside unchanged");
}

static void testPlan() {
  const pdfo_layout::Options options = pdfo_layout::defaultOptions();
  PdfoLayoutRegion regions[16];
  int n = pdfo_layout::planBands(100, 100, NULL, 0, 1, options, regions, 16);
  PDFO_LAYOUT_CHECK(n == 1);
  PDFO_LAYOUT_CHECK(regions[0].fromLayout == 0);
  checkNear(__LINE__, regions[0].right, 100.0, 1e-9, "whole page");

  n = pdfo_layout::planBands(100, 100, NULL, 0, 0, options, regions, 16);
  PDFO_LAYOUT_CHECK(n == 1);
  PDFO_LAYOUT_CHECK(regions[0].fromLayout == 0);

  PdfoLayoutBlock block;
  block.classId = 2;
  block.score = 0.9;
  block.left = 0;
  block.top = 0;
  block.right = 50;
  block.bottom = 100;
  n = pdfo_layout::planBands(100, 100, &block, 1, 1, options, regions, 16);
  PDFO_LAYOUT_CHECK(n == 2);
  PDFO_LAYOUT_CHECK(regions[0].fromLayout == 1);
  PDFO_LAYOUT_CHECK(regions[1].fromLayout == 0);
  checkNear(__LINE__, regions[1].left, 50.0, 1e-9, "leftover kept");

  block.right = 90;
  n = pdfo_layout::planBands(100, 100, &block, 1, 1, options, regions, 16);
  PDFO_LAYOUT_CHECK(n == 1);  // 10 px leftover below the minimum
  PDFO_LAYOUT_CHECK(regions[0].fromLayout == 1);

  const int needed = pdfo_layout::planBands(100, 100, &block, 1, 1, options,
                                            NULL, 0);
  PDFO_LAYOUT_CHECK(needed == 1);
}

static void testOwner() {
  PdfoLayoutBlock blocks[2];
  blocks[0].left = 0;
  blocks[0].top = 0;
  blocks[0].right = 100;
  blocks[0].bottom = 100;
  blocks[0].score = 0.8;
  blocks[1] = blocks[0];
  blocks[1].score = 0.95;
  PDFO_LAYOUT_CHECK(pdfo_layout::ownerOfPoint(blocks, 2, 50, 50) == 1);
  PDFO_LAYOUT_CHECK(pdfo_layout::ownerOfPoint(blocks, 2, 150, 50) == -1);
  PDFO_LAYOUT_CHECK(pdfo_layout::ownerOfPoint(NULL, 0, 50, 50) == -1);
}

static int fakeInfer(void* ctx, const float* chw, int side,
                     const float* scaleFactor, const float** out,
                     int* outLength) {
  int* calls = static_cast<int*>(ctx);
  ++*calls;
  if (chw == NULL || side != pdfo_layout::kSide || scaleFactor == NULL) {
    return 1;
  }
  static const float boxes[6] = {3, 0.95f, 0, 0, 50, 50};
  *out = boxes;
  *outLength = 6;
  return 0;
}

static int failingInfer(void* ctx, const float* chw, int side,
                        const float* scaleFactor, const float** out,
                        int* outLength) {
  return 1;
}

static void testDetect() {
  const int side = pdfo_layout::kSide;
  std::vector<unsigned char> rgb(side * side * 3, 200);
  int calls = 0;
  const pdfo_layout::Options options = pdfo_layout::defaultOptions();
  pdfo_layout::Result result = pdfo_layout::detectRgb(
      &calls, fakeInfer, rgb.data(), side, side, 3, options);
  PDFO_LAYOUT_CHECK(result.status == PDFO_LAYOUT_OK);
  PDFO_LAYOUT_CHECK(calls == 1);
  PDFO_LAYOUT_CHECK(result.blockCount == 1);
  PDFO_LAYOUT_CHECK(result.blocks[0].classId == 3);
  PDFO_LAYOUT_CHECK(result.timing.preprocessMs >= 0.0);
  PDFO_LAYOUT_CHECK(result.timing.inferenceMs >= 0.0);
  PDFO_LAYOUT_CHECK(result.timing.parseMs >= 0.0);

  result = pdfo_layout::detectRgb(NULL, failingInfer, rgb.data(), side, side,
                                  3, options);
  PDFO_LAYOUT_CHECK(result.status == PDFO_LAYOUT_FAILED);
  PDFO_LAYOUT_CHECK(result.blockCount == 0);

  result = pdfo_layout::detectRgb(NULL, NULL, rgb.data(), side, side, 3,
                                  options);
  PDFO_LAYOUT_CHECK(result.status == PDFO_LAYOUT_INVALID_ARGUMENT);
}

static void testFfi() {
  PdfoLayoutOptions options;
  PDFO_LAYOUT_CHECK(pdfo_layout_default_options(&options) ==
                    PDFO_LAYOUT_OK);
  checkNear(__LINE__, options.scoreThreshold, 0.3, 1e-12, "ffi threshold");
  PDFO_LAYOUT_CHECK(options.keepTopK == pdfo_layout::kKeepTopK);
  PDFO_LAYOUT_CHECK(pdfo_layout_default_options(NULL) ==
                    PDFO_LAYOUT_INVALID_ARGUMENT);
  PDFO_LAYOUT_CHECK(pdfo_layout_last_error() != NULL);

  const float row[6] = {2, 0.9f, 10, 20, 110, 220};
  PdfoLayoutBlock block;
  block.classId = -1;
  PDFO_LAYOUT_CHECK(pdfo_layout_parse_boxes(row, 6, 200, 300, &options,
                                            &block, 0) == 1);
  PDFO_LAYOUT_CHECK(block.classId == -1);  // sizing writes nothing

  const int needed = pdfo_layout_plan_bands(100, 100, NULL, 0, 1, &options,
                                            NULL, 0);
  PDFO_LAYOUT_CHECK(needed == 1);
  PdfoLayoutRegion region;
  const int n = pdfo_layout_plan_bands(100, 100, NULL, 0, 1, &options,
                                       &region, 1);
  PDFO_LAYOUT_CHECK(n == 1);
  PDFO_LAYOUT_CHECK(region.fromLayout == 0);
}

int main() {
  testCubic();
  testPreprocess();
  testParse();
  testSubtract();
  testPlan();
  testOwner();
  testDetect();
  testFfi();
  if (g_fails != 0) {
    std::printf("layout smoke: %d failure(s)\n", g_fails);
    return 1;
  }
  std::printf("layout smoke: OK\n");
  return 0;
}
