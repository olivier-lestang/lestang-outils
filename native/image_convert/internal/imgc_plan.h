/* Lot 512: the validated conversion plan.
   SPDX-License-Identifier: MIT. */
#ifndef IMGC_PLAN_H
#define IMGC_PLAN_H

#include "../image_convert.h"

namespace imgc {

struct Plan {
  int targetW;
  int targetH;
  int orientation;
  double scale;  /* <= 1.0, the core never upscales */
};

/* Validates the params and computes the plan of the cahier des
   charges: the quality answers 1..100, the target is one of the
   encodable formats, maxSide only ever SHRINKS the image and the
   orientation answers the proportions of the TARGET. Returns
   IMGC_OK, IMGC_ERR_BAD_ARGS, or IMGC_ERR_NO_CODEC while the
   dimensions of the source format land with its codec. */
int buildPlan(const ImgcProbeResult& info,
              const ImgcConvertParams& params, Plan* out);

/* Lot 519: the pure resize target of a validated request: the
   aspect ratio survives every mode, and
   the enlargement answers an honest ask, the caller bounds the
   answer with the bomb guards. */
int resizeTarget(int srcW, int srcH, const ImgcResizeParams& params,
                 long long* outW, long long* outH);

}  // namespace imgc

#endif
