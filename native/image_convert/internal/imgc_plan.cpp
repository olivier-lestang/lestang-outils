/* Lot 512: the conversion plan. The rule of the cahier des charges:
   the reduction only, never an enlargement, the import ceiling takes
   the largest side of the existing pages and an image already inside
   keeps its native size. The scale reads the LONGEST side, so a
   portrait page and a landscape page under the same ceiling land
   under it together, and the orientation follows the proportions
   of the target, the automatic portrait or landscape of the import.
   Lot 519: resizeTarget answers the resize tool on the same page:
   the aspect ratio survives every mode, and
   the enlargement answers an honest ask, the caller bounds the
   answer with the guards.
   SPDX-License-Identifier: MIT. */
#include "imgc_plan.h"

#include "imgc_detect.h"

namespace imgc {

int buildPlan(const ImgcProbeResult& info,
              const ImgcConvertParams& params, Plan* out) {
  *out = Plan();
  const bool encodable = params.targetFormat == IMGC_FMT_JPEG ||
                         params.targetFormat == IMGC_FMT_PNG ||
                         params.targetFormat == IMGC_FMT_WEBP ||
                         params.targetFormat == IMGC_FMT_AVIF ||
                         params.targetFormat == IMGC_FMT_JXL;
  if (!encodable || params.quality < 1 || params.quality > 100 ||
      params.maxSide < 0) {
    return IMGC_ERR_BAD_ARGS;
  }
  if (info.width <= 0 || info.height <= 0) {
    return IMGC_ERR_NO_CODEC;  /* the dims land with the codec */
  }
  const long long w = info.width;
  const long long h = info.height;
  const long long side = w > h ? w : h;
  double scale = 1.0;
  if (params.maxSide > 0 && side > (long long)params.maxSide) {
    scale = (double)params.maxSide / (double)side;
  }
  if (scale > 1.0) scale = 1.0;  /* the core never upscales */
  long long tw = (long long)((double)w * scale + 0.5);
  long long th = (long long)((double)h * scale + 0.5);
  if (tw < 1) tw = 1;
  if (th < 1) th = 1;
  out->targetW = (int)tw;
  out->targetH = (int)th;
  out->scale = scale;
  out->orientation = orientationOf(out->targetW, out->targetH);
  return IMGC_OK;
}


int resizeTarget(int srcW, int srcH, const ImgcResizeParams& params,
                 long long* outW, long long* outH) {
  if (srcW <= 0 || srcH <= 0 || !outW || !outH) {
    return IMGC_ERR_BAD_ARGS;
  }
  double scale = 1.0;
  switch (params.mode) {
    case IMGC_RESIZE_NONE:
      *outW = srcW;
      *outH = srcH;
      return IMGC_OK;
    case IMGC_RESIZE_PERCENT:
      if (params.value < 1 || params.value > 1000) {
        return IMGC_ERR_BAD_ARGS;
      }
      scale = (double)params.value / 100.0;
      break;
    case IMGC_RESIZE_TARGET_WIDTH:
      if (params.value < 1) return IMGC_ERR_BAD_ARGS;
      scale = (double)params.value / (double)srcW;
      break;
    case IMGC_RESIZE_TARGET_HEIGHT:
      if (params.value < 1) return IMGC_ERR_BAD_ARGS;
      scale = (double)params.value / (double)srcH;
      break;
    case IMGC_RESIZE_FIT_BOX:
      if (params.value < 1 || params.value2 < 1) {
        return IMGC_ERR_BAD_ARGS;
      }
      scale = (double)params.value / (double)srcW;
      if ((double)params.value2 / (double)srcH < scale) {
        scale = (double)params.value2 / (double)srcH;
      }
      break;
    case IMGC_RESIZE_LONG_SIDE:
      if (params.value < 1) return IMGC_ERR_BAD_ARGS;
      scale = (double)params.value / (double)(srcW > srcH ? srcW : srcH);
      break;
    case IMGC_RESIZE_PAPER: {
      if (params.value < 1 || params.value2 < 1 || params.value3 < 1 ||
          params.value3 > 4800) {
        return IMGC_ERR_BAD_ARGS;
      }
      long long pw = params.value;
      long long ph = params.value2;
      /* the automatic orientation of the import: a landscape scan
         lands on the landscape paper */
      if ((srcW > srcH) != (pw > ph)) {
        const long long swapped = pw;
        pw = ph;
        ph = swapped;
      }
      const double boxW = (double)pw * (double)params.value3 / 72.0;
      const double boxH = (double)ph * (double)params.value3 / 72.0;
      scale = boxW / (double)srcW;
      if (boxH / (double)srcH < scale) scale = boxH / (double)srcH;
      break;
    }
    default:
      return IMGC_ERR_BAD_ARGS;
  }
  long long tw = (long long)((double)srcW * scale + 0.5);
  long long th = (long long)((double)srcH * scale + 0.5);
  if (tw < 1) tw = 1;
  if (th < 1) th = 1;
  if (tw > 2147483647LL || th > 2147483647LL) {
    return IMGC_ERR_BAD_ARGS;  /* never answers past the int */
  }
  *outW = tw;
  *outH = th;
  return IMGC_OK;
}
}  // namespace imgc
