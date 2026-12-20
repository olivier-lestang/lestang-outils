/* Lot 524: the native save policy, the truth table of the saves of
   the editor. One pure function, eight integers in, the mode and
   the reason out: the rules with a security incidence live here, in
   C++, like the cryptography of the lot 367, the OCR core of the
   lot 402 and the image core of the lot 512; the Dart side of
   lib/pdf_editor/model/save_policy.dart owns the words and the
   presentation only, its pure twin savePolicyTwin walks the same
   clauses when the symbols are absent ( the runner without
   PDFP_LIB, the web target ) and the contract test of the lot 524
   proves the two answers agree on the whole input space.
   The order of the clauses is the contract: the permissions answer
   first ( a locked document refuses before its encryption is even
   read ), the protected files answer their honest no ( the lot
   355, the complete rewrite cannot recalculate the encryption ),
   a signed or certified file only accepts the incremental save (
   the lot 371, the signature of the original never breaks ), a
   plain file answers the complete rewrite of the lot 348.
   Lot 525: the realign decision walks the same core. The direct
   DCT road of the lot 523 feeds the deskew worker with the
   ORIGINAL bytes of an embedded scan, so the facts of the image
   dictionary are a matter of integrity: the /Decode array of the
   inverted scans would answer a realigned page in negative, the
   soft masks would drop a transparency the slice never carries.
   The clauses mirror ocrRealignDirectEligible and
   deskewExpandedDimensions of ocr_realign_plan.dart exactly, the
   Dart twin walks them when the symbol is absent and the contract
   test proves the two agree.
   SPDX-License-Identifier: MIT. */
#include "pdf_policy.h"

#include <cmath>

namespace {

/* The one clause table: the reason first, the mode walks it. The
   order mirrors saveRefusalKeyOf ( lib/pdf_editor/model/
   pdf_permissions.dart, the lot 472 ) and needsIncrementalSave (
   signature_status.dart, the lot 371 ) exactly, so the contract
   test reads this table against the Dart twin on every input. */
int pdfp_reason_of(int sigStatus, int certified, int encrypted,
                   int docMdp, int canModify, int canAnnotate,
                   int contentChanged, int marksChanged) {
  const bool content = contentChanged != 0;
  const bool marks = marksChanged != 0;
  if (content || marks) {
    /* docMdp 1 forbids every change, annotations included */
    if (docMdp == 1) return PDFP_REASON_MDP;
    if (content && canModify == 0) return PDFP_REASON_MODIFY;
    if (marks && canAnnotate == 0) return PDFP_REASON_ANNOT;
  }
  if (encrypted != 0) return PDFP_REASON_ENCRYPTED;
  if (sigStatus != PDFP_SIG_NONE || certified != 0) {
    return PDFP_REASON_SIGNED;
  }
  return PDFP_REASON_NONE;
}

/* The exact expanded dimensions of the native cache, the mirror of
   deskewExpandedDimensions ( ocr_realign_plan.dart ): the four
   pixel-corner centres rotate around the image centre, each axis
   keeps ceil( range ) + 1 pixels. */
void pdfp_expanded_dimensions(int width, int height, double correctionDeg,
                               int* outW, int* outH) {
  const double angle = correctionDeg * 3.14159265358979323846 / 180.0;
  const double cosine = std::cos(angle);
  const double sine = std::sin(angle);
  const double centerX = (width - 1) / 2.0;
  const double centerY = (height - 1) / 2.0;
  const double cornerX[4] = {0.0, width - 1.0, 0.0, width - 1.0};
  const double cornerY[4] = {0.0, 0.0, height - 1.0, height - 1.0};
  double minX = 1.0e300, minY = 1.0e300;
  double maxX = -1.0e300, maxY = -1.0e300;
  for (int i = 0; i < 4; i++) {
    const double dx = cornerX[i] - centerX;
    const double dy = cornerY[i] - centerY;
    const double x = cosine * dx - sine * dy;
    const double y = sine * dx + cosine * dy;
    if (x < minX) minX = x;
    if (y < minY) minY = y;
    if (x > maxX) maxX = x;
    if (y > maxY) maxY = y;
  }
  *outW = static_cast<int>(std::ceil(maxX - minX)) + 1;
  *outH = static_cast<int>(std::ceil(maxY - minY)) + 1;
}

}  // namespace

PDFP_EXPORT int pdfp_save_policy(int sigStatus, int certified,
    int encrypted, int docMdp, int canModify, int canAnnotate,
    int contentChanged, int marksChanged) {
  const int reason = pdfp_reason_of(sigStatus, certified, encrypted,
      docMdp, canModify, canAnnotate, contentChanged, marksChanged);
  if (reason == PDFP_REASON_MDP || reason == PDFP_REASON_MODIFY ||
      reason == PDFP_REASON_ANNOT || reason == PDFP_REASON_ENCRYPTED) {
    return PDFP_REFUSED;
  }
  if (reason == PDFP_REASON_SIGNED) return PDFP_INCREMENTAL;
  return PDFP_REWRITE;
}

PDFP_EXPORT int pdfp_save_reason(int sigStatus, int certified,
    int encrypted, int docMdp, int canModify, int canAnnotate,
    int contentChanged, int marksChanged) {
  return pdfp_reason_of(sigStatus, certified, encrypted, docMdp,
      canModify, canAnnotate, contentChanged, marksChanged);
}

/* Lot 525: the direct DCT road of the realign. The clauses mirror
   the Dart walk: the shape of the image dictionary first ( the
   bare /DCTDecode filter, no /DecodeParms, no /Decode array, no
   soft mask, no stencil mask, the raw span the parser pinned ),
   then the budgets ( the aspect of the image must read like the
   page under the drift of the worker, the worst-case expanded
   cache stays inside the side and byte budgets of the render
   road ). One answers the direct road, zero answers the ordinary
   render, the twin of ocr_realign_plan.dart walks the same
   clauses for the targets without the symbol. */
PDFP_EXPORT int pdfp_realign_direct_eligible(
    int filterBareDct, int hasDecodeParms, int hasDecodeArray,
    int hasSMask, int hasMask, int isImageMask, int hasSpan,
    int imageWidth, int imageHeight,
    double pageWidthPt, double pageHeightPt,
    int maxSide, long long maxCacheBytes, double maxCorrectionDeg) {
  if (filterBareDct == 0 || hasDecodeParms != 0 || hasDecodeArray != 0 ||
      hasSMask != 0 || hasMask != 0 || isImageMask != 0 ||
      hasSpan == 0) {
    return 0;
  }
  if (imageWidth <= 0 || imageHeight <= 0 ||
      !(pageWidthPt > 0.0) || !(pageHeightPt > 0.0) ||
      !std::isfinite(pageWidthPt) || !std::isfinite(pageHeightPt) ||
      !std::isfinite(maxCorrectionDeg)) {
    return 0;
  }
  const double dpiW = imageWidth * 72.0 / pageWidthPt;
  const double dpiH = imageHeight * 72.0 / pageHeightPt;
  if (!(dpiW > 0.0) || !(dpiH > 0.0) ||
      std::fabs(dpiW - dpiH) > dpiW * 0.015) {
    return 0;
  }
  int expandedW = 0;
  int expandedH = 0;
  pdfp_expanded_dimensions(imageWidth, imageHeight, maxCorrectionDeg,
                           &expandedW, &expandedH);
  if (expandedW > maxSide || expandedH > maxSide ||
      static_cast<long long>(expandedW) * expandedH * 3 > maxCacheBytes) {
    return 0;
  }
  return 1;
}
