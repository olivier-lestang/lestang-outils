/* Lot 502: capacity-checked FFI boundary for page deskew.
   No exception crosses extern "C"; every returned cache has one owner.
    */
#include "pdf_ocr_deskew.h"

#include <climits>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <exception>
#include <limits>
#include <memory>
#include <new>

namespace {

thread_local char gDeskewError[256] = {0};

void clearError() { gDeskewError[0] = '\0'; }

void setError(const char* function, const char* reason) {
  std::snprintf(gDeskewError, sizeof(gDeskewError), "%s: %s", function,
                reason ? reason : "unknown error");
}

const char* statusMessage(int status) {
  switch (status) {
    case PDFO_DESKEW_INSUFFICIENT_EVIDENCE:
      return "fewer independent zones than the consensus minimum";
    case PDFO_DESKEW_CONFLICTING_ZONES:
      return "no strict weighted majority within the angle tolerance";
    case PDFO_DESKEW_SPATIAL_GRADIENT:
      return "left/right or top/bottom estimates have a spatial gradient";
    case PDFO_DESKEW_ANGLE_OUT_OF_RANGE:
      return "a zone reached the search boundary; the angle was not clamped";
    case PDFO_DESKEW_UNSTABLE_ESTIMATE:
      return "the fine pass reached its local window edge";
    case PDFO_DESKEW_INVALID_ARGUMENT:
      return "invalid dimension, option, pointer or buffer capacity";
    case PDFO_DESKEW_MEMORY_LIMIT:
      return "the analysis or cache byte budget was refused";
    default:
      return "internal deskew error";
  }
}

bool multiplySize(std::size_t a, std::size_t b, std::size_t* out) {
  if (a != 0 && b > std::numeric_limits<std::size_t>::max() / a) {
    return false;
  }
  *out = a * b;
  return true;
}

bool addSize(std::size_t a, std::size_t b, std::size_t* out) {
  if (a > std::numeric_limits<std::size_t>::max() - b) return false;
  *out = a + b;
  return true;
}

bool rgbLength(int width, int height, int stride, int rgbCap,
               std::size_t* needed) {
  if (width <= 0 || height <= 0 || rgbCap < 0 ||
      static_cast<long long>(stride) < static_cast<long long>(width) * 3) {
    return false;
  }
  std::size_t rowBytes = 0;
  std::size_t previousRows = 0;
  std::size_t total = 0;
  if (!multiplySize(static_cast<std::size_t>(width), 3u, &rowBytes) ||
      !multiplySize(static_cast<std::size_t>(height - 1),
                    static_cast<std::size_t>(stride), &previousRows) ||
      !addSize(previousRows, rowBytes, &total) ||
      total > static_cast<std::size_t>(rgbCap)) {
    return false;
  }
  *needed = total;
  return true;
}

bool megabytesToBytes(int megabytes, std::size_t* bytes) {
  if (megabytes <= 0 || megabytes > 1024) return false;
  return multiplySize(static_cast<std::size_t>(megabytes),
                      1024u * 1024u, bytes);
}

bool toPureOptions(const PdfoDeskewOptions& source,
                   pdfo_deskew::Options* out) {
  std::size_t bytes = 0;
  if (!megabytesToBytes(source.maxAnalysisMb, &bytes)) return false;
  out->minAngleDeg = source.minAngleDeg;
  out->maxAngleDeg = source.maxAngleDeg;
  out->coarseStepDeg = source.coarseStepDeg;
  out->fineStepDeg = source.fineStepDeg;
  out->marginFraction = source.marginFraction;
  out->consensusToleranceDeg = source.consensusToleranceDeg;
  out->luminanceThreshold = source.luminanceThreshold;
  out->analysisMaxSide = source.analysisMaxSide;
  out->minInlierZones = source.minInlierZones;
  out->maxAnalysisBytes = bytes;
  return pdfo_deskew::validOptions(*out);
}

void fromPureEstimate(const pdfo_deskew::Estimate& source,
                      PdfoDeskewResult* out) {
  std::memset(out, 0, sizeof(*out));
  out->status = source.status;
  out->validZones = source.validZones;
  out->inlierZones = source.inlierZones;
  out->analysisWidth = source.analysisWidth;
  out->analysisHeight = source.analysisHeight;
  out->angleEvaluations = source.angleEvaluations;
  out->angleDeg = pdfo_deskew::roundDegrees(source.angleDeg);
  out->correctionDeg = pdfo_deskew::roundDegrees(source.correctionDeg);
  out->varianceDeg2 = source.varianceDeg2;
  out->dispersionDeg = source.dispersionDeg;
  out->inlierWeightRatio = source.inlierWeightRatio;
  for (int i = 0; i < pdfo_deskew::kZoneCount; ++i) {
    out->zoneAngleDeg[i] =
        pdfo_deskew::roundDegrees(source.zones[i].angleDeg);
    out->zoneVarianceDeg2[i] = source.zones[i].varianceDeg2;
    out->zoneWeight[i] = source.zones[i].weight;
    out->zoneScore[i] = source.zones[i].score;
    out->zoneLineCount[i] = source.zones[i].lineCount;
    out->zoneValid[i] = source.zones[i].valid;
    out->zoneInlier[i] = source.zones[i].inlier;
  }
}

void clearCacheOutputs(unsigned char** outRgb, void** outOwner, int* outWidth,
                       int* outHeight, int* outStride, int* outCap,
                       double* outToDeskewed, double* outToOriginal) {
  if (outRgb) *outRgb = nullptr;
  if (outOwner) *outOwner = nullptr;
  if (outWidth) *outWidth = 0;
  if (outHeight) *outHeight = 0;
  if (outStride) *outStride = 0;
  if (outCap) *outCap = 0;
  if (outToDeskewed) {
    for (int i = 0; i < 6; ++i) outToDeskewed[i] = 0.0;
  }
  if (outToOriginal) {
    for (int i = 0; i < 6; ++i) outToOriginal[i] = 0.0;
  }
}

}  // namespace

PDFO_EXPORT int pdfo_deskew_default_options(PdfoDeskewOptions* out) {
  clearError();
  try {
    if (!out) {
      setError("pdfo_deskew_default_options", "null output");
      return PDFO_DESKEW_INVALID_ARGUMENT;
    }
    const pdfo_deskew::Options source = pdfo_deskew::defaultOptions();
    out->minAngleDeg = source.minAngleDeg;
    out->maxAngleDeg = source.maxAngleDeg;
    out->coarseStepDeg = source.coarseStepDeg;
    out->fineStepDeg = source.fineStepDeg;
    out->marginFraction = source.marginFraction;
    out->consensusToleranceDeg = source.consensusToleranceDeg;
    out->luminanceThreshold = source.luminanceThreshold;
    out->analysisMaxSide = source.analysisMaxSide;
    out->minInlierZones = source.minInlierZones;
    out->maxAnalysisMb = static_cast<int>(source.maxAnalysisBytes /
                                          (1024u * 1024u));
    return PDFO_DESKEW_OK;
  } catch (const std::exception& e) {
    setError("pdfo_deskew_default_options", e.what());
    return PDFO_DESKEW_INTERNAL_ERROR;
  } catch (...) {
    setError("pdfo_deskew_default_options", "unknown exception");
    return PDFO_DESKEW_INTERNAL_ERROR;
  }
}

PDFO_EXPORT int pdfo_deskew_estimate_rgb_ex(
    const unsigned char* rgb, int width, int height, int stride, int rgbCap,
    const PdfoDeskewOptions* options, PdfoDeskewResult* out) {
  clearError();
  if (out) std::memset(out, 0, sizeof(*out));
  try {
    std::size_t needed = 0;
    pdfo_deskew::Options pureOptions;
    if (!out || !options || !rgbLength(width, height, stride, rgbCap, &needed) ||
        !rgb || !toPureOptions(*options, &pureOptions)) {
      if (out) out->status = PDFO_DESKEW_INVALID_ARGUMENT;
      setError("pdfo_deskew_estimate_rgb_ex", statusMessage(
                                               PDFO_DESKEW_INVALID_ARGUMENT));
      return PDFO_DESKEW_INVALID_ARGUMENT;
    }
    const pdfo_deskew::Estimate estimate =
        pdfo_deskew::estimateRgb(rgb, width, height, stride, pureOptions);
    fromPureEstimate(estimate, out);
    if (estimate.status != PDFO_DESKEW_OK) {
      setError("pdfo_deskew_estimate_rgb_ex", statusMessage(estimate.status));
    }
    return estimate.status;
  } catch (const std::exception& e) {
    if (out) out->status = PDFO_DESKEW_INTERNAL_ERROR;
    setError("pdfo_deskew_estimate_rgb_ex", e.what());
    return PDFO_DESKEW_INTERNAL_ERROR;
  } catch (...) {
    if (out) out->status = PDFO_DESKEW_INTERNAL_ERROR;
    setError("pdfo_deskew_estimate_rgb_ex", "unknown exception");
    return PDFO_DESKEW_INTERNAL_ERROR;
  }
}

PDFO_EXPORT int pdfo_deskew_cache_rgb_ex(
    const unsigned char* rgb, int width, int height, int stride, int rgbCap,
    double correctionDeg, int maxCacheMb, unsigned char** outRgb,
    void** outOwner, int* outWidth, int* outHeight, int* outStride, int* outCap,
    double* outToDeskewed, double* outToOriginal) {
  clearError();
  clearCacheOutputs(outRgb, outOwner, outWidth, outHeight, outStride, outCap,
                    outToDeskewed, outToOriginal);
  try {
    std::size_t needed = 0;
    std::size_t budget = 0;
    if (!outRgb || !outOwner || !outWidth || !outHeight || !outStride ||
        !outCap || !outToDeskewed || !outToOriginal || !rgb ||
        !rgbLength(width, height, stride, rgbCap, &needed) ||
        !megabytesToBytes(maxCacheMb, &budget)) {
      setError("pdfo_deskew_cache_rgb_ex", statusMessage(
                                               PDFO_DESKEW_INVALID_ARGUMENT));
      return PDFO_DESKEW_INVALID_ARGUMENT;
    }
    std::unique_ptr<pdfo_deskew::PageCache> cache(
        new (std::nothrow) pdfo_deskew::PageCache());
    if (!cache) {
      setError("pdfo_deskew_cache_rgb_ex", "the page cache owner was refused");
      return PDFO_DESKEW_MEMORY_LIMIT;
    }
    const int status = pdfo_deskew::makePageCache(
        rgb, width, height, stride, correctionDeg, budget, cache.get());
    if (status != PDFO_DESKEW_OK) {
      setError("pdfo_deskew_cache_rgb_ex", statusMessage(status));
      return status;
    }
    if (cache->bytes() > static_cast<std::size_t>(INT_MAX)) {
      setError("pdfo_deskew_cache_rgb_ex", "cache exceeds the int capacity");
      return PDFO_DESKEW_MEMORY_LIMIT;
    }
    *outRgb = cache->rgb.data();
    *outWidth = cache->width;
    *outHeight = cache->height;
    *outStride = cache->stride;
    *outCap = static_cast<int>(cache->bytes());
    for (int i = 0; i < 6; ++i) {
      outToDeskewed[i] = cache->toDeskewed.m[i];
      outToOriginal[i] = cache->toOriginal.m[i];
    }
    *outOwner = cache.release();
    return PDFO_DESKEW_OK;
  } catch (const std::exception& e) {
    setError("pdfo_deskew_cache_rgb_ex", e.what());
    return PDFO_DESKEW_INTERNAL_ERROR;
  } catch (...) {
    setError("pdfo_deskew_cache_rgb_ex", "unknown exception");
    return PDFO_DESKEW_INTERNAL_ERROR;
  }
}

PDFO_EXPORT int pdfo_deskew_transform_words(
    const double* toOriginal, const PdfoWord* words, int wordsCap, int count,
    PdfoQuadWord* out, int outCap) {
  clearError();
  try {
    bool finite = toOriginal != nullptr;
    for (int i = 0; finite && i < 6; ++i) {
      finite = std::isfinite(toOriginal[i]);
    }
    if (!finite || wordsCap < 0 || count < 0 || count > wordsCap ||
        outCap < 0 || (count > 0 && (!words || !out))) {
      setError("pdfo_deskew_transform_words", statusMessage(
                                                 PDFO_DESKEW_INVALID_ARGUMENT));
      return PDFO_DESKEW_INVALID_ARGUMENT;
    }
    if (outCap < count) {
      setError("pdfo_deskew_transform_words", "short quadrilateral buffer");
      return -1;
    }
    pdfo_deskew::Affine transform;
    for (int i = 0; i < 6; ++i) transform.m[i] = toOriginal[i];
    return pdfo_deskew::transformWords(transform, words, count, out);
  } catch (const std::exception& e) {
    setError("pdfo_deskew_transform_words", e.what());
    return PDFO_DESKEW_INTERNAL_ERROR;
  } catch (...) {
    setError("pdfo_deskew_transform_words", "unknown exception");
    return PDFO_DESKEW_INTERNAL_ERROR;
  }
}

PDFO_EXPORT void pdfo_deskew_free(void* pointer) {
  clearError();
  try {
    delete static_cast<pdfo_deskew::PageCache*>(pointer);
  } catch (...) {
    setError("pdfo_deskew_free", "unknown exception");
  }
}

PDFO_EXPORT const char* pdfo_deskew_last_error(void) { return gDeskewError; }
