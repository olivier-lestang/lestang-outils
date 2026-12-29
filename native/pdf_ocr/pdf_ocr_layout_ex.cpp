/* Lot 620: FFI boundary of the layout module. Every export answers
   a status, fills a thread local error message and never lets an
   exception cross extern "C". The callers size their buffers with
   the needed count returned by parse and plan when the capacity is
   too small. */
#include "pdf_ocr_layout.h"

#include <cstdarg>
#include <cstddef>
#include <cstdio>
#include <exception>
#include <limits>

namespace {

thread_local char g_error[512] = {0};

void setError(const char* format, ...) {
  va_list args;
  va_start(args, format);
  vsnprintf(g_error, sizeof(g_error), format, args);
  va_end(args);
}

void clearError() { g_error[0] = 0; }

pdfo_layout::Options toPureOptions(const PdfoLayoutOptions* options,
                                   pdfo_layout::Options* pure) {
  if (options == NULL) {
    *pure = pdfo_layout::defaultOptions();
    return *pure;
  }
  pure->scoreThreshold = options->scoreThreshold;
  pure->keepTopK = options->keepTopK;
  pure->minRegionWidth = options->minRegionWidth;
  pure->minRegionHeight = options->minRegionHeight;
  return *pure;
}

}  // namespace

PDFO_EXPORT int pdfo_layout_default_options(PdfoLayoutOptions* out) {
  clearError();
  if (out == NULL) {
    setError("pdfo_layout_default_options: out is null");
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  try {
    const pdfo_layout::Options pure = pdfo_layout::defaultOptions();
    out->scoreThreshold = pure.scoreThreshold;
    out->keepTopK = pure.keepTopK;
    out->minRegionWidth = pure.minRegionWidth;
    out->minRegionHeight = pure.minRegionHeight;
    return PDFO_LAYOUT_OK;
  } catch (const std::exception& e) {
    setError("pdfo_layout_default_options: %s", e.what());
    return PDFO_LAYOUT_INTERNAL_ERROR;
  } catch (...) {
    setError("pdfo_layout_default_options: unknown exception");
    return PDFO_LAYOUT_INTERNAL_ERROR;
  }
}

PDFO_EXPORT int pdfo_layout_preprocess_rgb(
    const unsigned char* rgb, int width, int height, int channels, int rgbCap,
    float* outChw, int outChwCap, float* outScaleFactor) {
  clearError();
  if (rgb == NULL || outChw == NULL || outScaleFactor == NULL) {
    setError("pdfo_layout_preprocess_rgb: a buffer is null");
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  if (width <= 0 || height <= 0 || (channels != 3 && channels != 4) ||
      rgbCap < 0) {
    setError("pdfo_layout_preprocess_rgb: invalid dimensions or capacity");
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  const std::size_t w = static_cast<std::size_t>(width);
  const std::size_t h = static_cast<std::size_t>(height);
  const std::size_t c = static_cast<std::size_t>(channels);
  const std::size_t maxSize = std::numeric_limits<std::size_t>::max();
  if (w > maxSize / h || w * h > maxSize / c) {
    setError("pdfo_layout_preprocess_rgb: image dimensions overflow");
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  const std::size_t rgbNeeded = w * h * c;
  if (rgbNeeded > static_cast<std::size_t>(rgbCap)) {
    setError("pdfo_layout_preprocess_rgb: rgbCap is too small");
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  if (outChwCap < 3 * pdfo_layout::kSide * pdfo_layout::kSide) {
    setError("pdfo_layout_preprocess_rgb: outChwCap %d too small", outChwCap);
    return PDFO_LAYOUT_INVALID_ARGUMENT;
  }
  try {
    return pdfo_layout::preprocessRgb(rgb, width, height, channels, outChw,
                                      outScaleFactor);
  } catch (const std::exception& e) {
    setError("pdfo_layout_preprocess_rgb: %s", e.what());
    return PDFO_LAYOUT_INTERNAL_ERROR;
  } catch (...) {
    setError("pdfo_layout_preprocess_rgb: unknown exception");
    return PDFO_LAYOUT_INTERNAL_ERROR;
  }
}

PDFO_EXPORT int pdfo_layout_parse_boxes(
    const float* data, int length, int pageWidth, int pageHeight,
    const PdfoLayoutOptions* options, PdfoLayoutBlock* out, int outCap) {
  clearError();
  try {
    pdfo_layout::Options pure;
    toPureOptions(options, &pure);
    if (!pdfo_layout::validOptions(pure)) {
      setError("pdfo_layout_parse_boxes: invalid options");
      return PDFO_LAYOUT_INVALID_ARGUMENT;
    }
    const int needed = pdfo_layout::parseBoxes(
        data, length, pageWidth, pageHeight, pure, out, outCap);
    if (needed < 0) {
      setError("pdfo_layout_parse_boxes: status %d", needed);
      return needed;
    }
    if (needed > outCap && out != NULL && outCap > 0) {
      setError("pdfo_layout_parse_boxes: outCap %d < %d needed", outCap,
               needed);
    }
    /* A short buffer is a sizing answer, never a truncation: the
       caller reads the needed count and allocates again. */
    return needed;
  } catch (const std::exception& e) {
    setError("pdfo_layout_parse_boxes: %s", e.what());
    return PDFO_LAYOUT_INTERNAL_ERROR;
  } catch (...) {
    setError("pdfo_layout_parse_boxes: unknown exception");
    return PDFO_LAYOUT_INTERNAL_ERROR;
  }
}

PDFO_EXPORT int pdfo_layout_plan_bands(
    int pageWidth, int pageHeight, const PdfoLayoutBlock* blocks,
    int blockCount, int layoutOk, const PdfoLayoutOptions* options,
    PdfoLayoutRegion* out, int outCap) {
  clearError();
  try {
    pdfo_layout::Options pure;
    toPureOptions(options, &pure);
    if (!pdfo_layout::validOptions(pure)) {
      setError("pdfo_layout_plan_bands: invalid options");
      return PDFO_LAYOUT_INVALID_ARGUMENT;
    }
    /* A null buffer or a null capacity answers the needed count only:
       the pure plan writes nothing when the capacity is too small. */
    const int needed = pdfo_layout::planBands(
        pageWidth, pageHeight, blocks, blockCount, layoutOk, pure, out,
        outCap);
    if (needed < 0) {
      setError("pdfo_layout_plan_bands: status %d", needed);
      return needed;
    }
    if (needed > outCap && out != NULL && outCap > 0) {
      setError("pdfo_layout_plan_bands: outCap %d < %d needed", outCap,
               needed);
    }
    /* As for parse_boxes, the needed count answers a short buffer. */
    return needed;
  } catch (const std::exception& e) {
    setError("pdfo_layout_plan_bands: %s", e.what());
    return PDFO_LAYOUT_INTERNAL_ERROR;
  } catch (...) {
    setError("pdfo_layout_plan_bands: unknown exception");
    return PDFO_LAYOUT_INTERNAL_ERROR;
  }
}

PDFO_EXPORT int pdfo_layout_owner_of_point(
    const PdfoLayoutBlock* blocks, int count, double x, double y) {
  clearError();
  try {
    return pdfo_layout::ownerOfPoint(blocks, count, x, y);
  } catch (...) {
    setError("pdfo_layout_owner_of_point: unknown exception");
    return PDFO_LAYOUT_INTERNAL_ERROR;
  }
}

PDFO_EXPORT const char* pdfo_layout_last_error(void) { return g_error; }
