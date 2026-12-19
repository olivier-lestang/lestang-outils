/* Lot 512: the conversion plan. The rule of the cahier des charges:
   the reduction only, never an enlargement, the import ceiling takes
   the largest side of the existing pages and an image already inside
   keeps its native size. The scale reads the LONGEST side, so a
   portrait page and a landscape page under the same ceiling land
   under it together, and the orientation follows the proportions
   of the target, the automatic portrait or landscape of the import.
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

}  // namespace imgc
