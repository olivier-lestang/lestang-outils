/* Capacity-checked OCR exports, split from the legacy translation unit so
   each source stays reviewable and below the mobile connector's push limit.
   The build links this file with pdf_ocr_native.cpp; no algorithm lives here.
   SPDX-License-Identifier: MIT. */
#include "pdf_ocr_native.h"
#include "pdf_ocr_checked.h"

#include <exception>

using namespace pdfo_checked;

/* Lot 497: these wrappers are the capacity boundary. They validate the
   INPUT storage before the legacy implementation reads it, then preserve
   the algorithm, output contract and exception barrier of that implementation.
   No geometry, model cap or recognition rule changes in this lot. */
PDFO_EXPORT int pdfo_dict_size_ex(const char* yml, int ymlCap) {
  pdfoClearError();
  try {
    if (!pdfoCStringWithin(yml, ymlCap)) return -2;
    return pdfo_dict_size(yml);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_dict_size_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_dict_size_ex", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_dict_entry_ex(const char* yml, int ymlCap, int i,
                                   char* out, int cap) {
  pdfoClearError();
  try {
    if (!pdfoCStringWithin(yml, ymlCap) || i < 0 || cap < 0) return -2;
    return pdfo_dict_entry(yml, i, out, cap);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_dict_entry_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_dict_entry_ex", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_ctc_decode_ex(const int* idx, int n, int idxCap,
                                   const char* yml, int ymlCap,
                                   char* out, int cap) {
  pdfoClearError();
  try {
    if (n < 0 || !pdfoCapCovers(idxCap, (size_t)n) ||
        (n > 0 && !idx) || !pdfoCStringWithin(yml, ymlCap) || cap < 0) {
      return -2;
    }
    return pdfo_ctc_decode(idx, n, yml, out, cap);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_ctc_decode_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_ctc_decode_ex", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT double pdfo_step_confidence_ex(const float* row, int classes,
                                           int rowCap) {
  pdfoClearError();
  try {
    size_t needed = 0;
    if (!row || !pdfoTensorLength(classes, 1, 1, &needed) ||
        !pdfoCapCovers(rowCap, needed)) {
      return 0.0;
    }
    return pdfo_step_confidence(row, classes);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_step_confidence_ex", e.what());
    return -1.0;
  } catch (...) {
    pdfoFail("pdfo_step_confidence_ex", "unknown exception");
    return -1.0;
  }
}

PDFO_EXPORT double pdfo_line_confidence_ex(const int* idx, int n, int idxCap,
                                           const float* logits, int classes,
                                           int logitsCap) {
  pdfoClearError();
  try {
    size_t logitsNeeded = 0;
    if (!idx || !logits || n <= 0 ||
        !pdfoCapCovers(idxCap, (size_t)n) ||
        !pdfoTensorLength(n, classes, 1, &logitsNeeded) ||
        !pdfoCapCovers(logitsCap, logitsNeeded)) {
      return 0.0;
    }
    return pdfo_line_confidence(idx, n, logits, classes);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_line_confidence_ex", e.what());
    return -1.0;
  } catch (...) {
    pdfoFail("pdfo_line_confidence_ex", "unknown exception");
    return -1.0;
  }
}

PDFO_EXPORT int pdfo_boxes_from_map_ex(const float* map, int mw, int mh,
                                       int mapCap, PdfoBox* out, int cap) {
  pdfoClearError();
  try {
    size_t needed = 0;
    if (!map || !pdfoTensorLength(mw, mh, 1, &needed) ||
        !pdfoCapCovers(mapCap, needed) || cap < 0) {
      return -2;
    }
    return pdfo_boxes_from_map(map, mw, mh, out, cap);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_boxes_from_map_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_boxes_from_map_ex", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_split_band_ex(const unsigned char* rgb, int w, int h,
                                   int rgbCap, int cx, int cy, int cw, int ch,
                                   PdfoBox* segs, int cap) {
  pdfoClearError();
  try {
    size_t needed = 0;
    if (!rgb || !pdfoRgbLength(w, h, &needed) ||
        !pdfoCapCovers(rgbCap, needed) || cw <= 0 || ch <= 0 || cap < 0) {
      return -2;
    }
    return pdfo_split_band(rgb, w, h, cx, cy, cw, ch, segs, cap);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_split_band_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_split_band_ex", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_prep_det_ex(const unsigned char* rgb, int w, int h,
                                 int rgbCap, float* out, int cap,
                                 int* pw, int* ph, double* ratio) {
  pdfoClearError();
  try {
    size_t needed = 0;
    if (!rgb || !pdfoRgbLength(w, h, &needed) ||
        !pdfoCapCovers(rgbCap, needed) || cap < 0) {
      return -2;
    }
    return pdfo_prep_det(rgb, w, h, out, cap, pw, ph, ratio);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_prep_det_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_prep_det_ex", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_prep_rec_ex(const unsigned char* rgb, int w, int h,
                                 int rgbCap, int cx, int cy, int cw, int ch,
                                 float* out, int cap, int* recW) {
  pdfoClearError();
  try {
    size_t needed = 0;
    if (!rgb || !pdfoRgbLength(w, h, &needed) ||
        !pdfoCapCovers(rgbCap, needed) || cw <= 0 || ch <= 0 || cap < 0) {
      return -2;
    }
    return pdfo_prep_rec(rgb, w, h, cx, cy, cw, ch, out, cap, recW);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_prep_rec_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_prep_rec_ex", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_recognize_rgb_ex(const unsigned char* rgb, int w, int h,
                                      int rgbCap, const char* yml, int ymlCap,
                                      PdfoDetFn det, void* detCtx,
                                      PdfoRecFn rec, void* recCtx,
                                      PdfoWord* words, int wordsCap,
                                      char* textBuf, int textCap,
                                      int* wordsNeeded, int* textNeeded) {
  pdfoClearError();
  try {
    size_t needed = 0;
    if (wordsNeeded) *wordsNeeded = 0;
    if (textNeeded) *textNeeded = 0;
    if (!rgb || !pdfoRgbLength(w, h, &needed) ||
        !pdfoCapCovers(rgbCap, needed) ||
        !pdfoCStringWithin(yml, ymlCap) || !det || !rec ||
        wordsCap < 0 || textCap < 0) {
      return -2;
    }
    return pdfo_recognize_rgb(rgb, w, h, yml, det, detCtx, rec, recCtx,
                              words, wordsCap, textBuf, textCap,
                              wordsNeeded, textNeeded);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_recognize_rgb_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_recognize_rgb_ex", "unknown exception");
    return -7;
  }
}

