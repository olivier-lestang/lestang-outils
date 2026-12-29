// Fragment of native/pdf_ocr/pdf_ocr_native.cpp: recognition preparation, the recognition export, and the last-error export.
//
// Textually included at global scope; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

PDFO_EXPORT int pdfo_prep_rec(const unsigned char* rgb, int w, int h,
                  int cx, int cy, int cw, int ch,
                  float* out, int cap, int* recW) {
  pdfoClearError();
  try {
    if (!rgb || w <= 0 || h <= 0 || cw <= 0 || ch <= 0) return -2;
    const int x0 = clampInt(cx, 0, w - 1);
    const int y0 = clampInt(cy, 0, h - 1);
    const int w0 = clampInt(cw, 1, w - x0);
    const int h0 = clampInt(ch, 1, h - y0);
    /* lot 442: the frame IS the line, its width the one the ratio of
       the crop asks for, never a fixed grid that squeezed a line of
       nine hundred pixels into 320 columns. Lot 467 walks
       resize_norm_img of Paddle to the letter: max_wh_ratio starts at
       rec_image_shape[2] / rec_image_shape[1], the 320 / 48 of the
       training, so the width never falls UNDER 320 and a short line
       sits at the LEFT of the frame, the rest of it the np.zeros pad
       of the reference. That pad is a 0.0 in the -1..1 scale of the
       head, never the -1 of the ink: it reads as a blank, not as a
       glyph. imgW = int( imgH * ratio ) truncates like the Python
       one, resized_w = ceil( imgH * w0 / h0 ) bounds the columns the
       crop really fills. The cap of gRecMaxWidth bounds the memory
       of one frame. */
    const double ratio = (double)w0 / (double)h0;
    /* Lot 497: clamp in double BEFORE any floating-to-int conversion.
       A degenerate but representable crop can ask a ratio far beyond
       INT_MAX; the old cast was undefined before clampInt could run. */
    const double natural = (double)kRecHeight * ratio;
    const double bounded = natural > (double)gRecMaxWidth
        ? (double)gRecMaxWidth
        : natural;
    int rec = (int)bounded;
    if (rec < kRecMaxWidth) rec = kRecMaxWidth;
    rec = clampInt(rec, 1, gRecMaxWidth);
    const double usedNatural = std::ceil(natural);
    const int used = usedNatural >= (double)rec
        ? rec
        : (usedNatural <= 1.0 ? 1 : (int)usedNatural);
    if (recW) *recW = rec;
    size_t frameLength = 0;
    int need = 0;
    if (!pdfoTensorLength(3, rec, kRecHeight, &frameLength) ||
        !pdfoNarrowInt(frameLength, &need) || cap < 0) {
      return -2;
    }
    if (!out) return need;
    if (!pdfoCapCovers(cap, frameLength)) return -1;
    const size_t plane = frameLength / 3;
    for (int y = 0; y < kRecHeight; y++) {
      for (int x = 0; x < rec; x++) {
        const size_t i = (size_t)y * rec + x;
        if (x >= used) {
          out[i] = 0.0f;
          out[plane + i] = 0.0f;
          out[2 * plane + i] = 0.0f;
          continue;
        }
        double rr = 0.0, gg = 0.0, bb = 0.0;
        sampleBilinear(rgb, w, h,
                       x0 + (x + 0.5) * (double)w0 / used - 0.5,
                       y0 + (y + 0.5) * (double)h0 / kRecHeight - 0.5,
                       rr, gg, bb);
        normalizeRecPixel(rr, gg, bb, out, plane, i);
      }
    }
    return need;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_prep_rec", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_prep_rec", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_recognize_rgb(const unsigned char* rgb, int w, int h,
                       const char* yml,
                       PdfoDetFn det, void* detCtx,
                       PdfoRecFn rec, void* recCtx,
                       PdfoWord* words, int wordsCap,
                       char* textBuf, int textCap,
                       int* wordsNeeded, int* textNeeded) {
  pdfoClearError();
  try {
    PdfoPageTimingGuard pageTimingGuard;
    PdfoLayoutBoxesReset layoutBoxesReset;
    if (wordsNeeded) *wordsNeeded = 0;
    if (textNeeded) *textNeeded = 0;
    if (!rgb || w <= 0 || h <= 0 || !yml || !det || !rec) return -2;
    std::vector<std::string> dict;
    {
      PdfoStageTimer timer(&PdfoPageTiming::dictionaryUs);
      dict = loadRecDict(yml);
    }
    if (dict.size() <= 1) return -5;
    /* lot 446: a fallback of the frame never outlives the page */
    const RecCapGuard recCapGuard;
    (void)recCapGuard;
    /* PP-Layout zones replace the detector coverage input when the worker
       supplied them. The detector is then unnecessary for this page; its
       legacy path remains unchanged for every other caller. */
    std::vector<PdfoBox> boxes;
    const bool layoutMode = !gLayoutBoxes.empty();
    if (!layoutMode) {
      /* lot 424: the detection walks the page in tiles, the boxes
         come back in the pixels of the page */
      const int detEnd = detectPage(rgb, w, h, det, detCtx, &boxes);
      if (detEnd != 0) return detEnd;
    }
    /* New callers provide the physical page geometry. In that mode the
       planner adds the uncovered rectangles; legacy probes without geometry
       keep the detection-only path while the real-page A/B is measured. */
    std::vector<PdfoBox> recognitionBoxes;
    if (layoutMode) {
      if (!coveragePlan(gLayoutBoxes, w, h, &recognitionBoxes, true)) return -2;
    } else if (gPageWidthPt > 0.0 && gPageHeightPt > 0.0) {
      if (!coveragePlan(boxes, w, h, &recognitionBoxes)) return -2;
    } else {
      recognitionBoxes = boxes;
    }
    /* every box answers its words */
    std::vector<PdfoWord> outWords;
    std::string text;
    std::vector<float> recFrame;
    std::vector<int> idx;
    for (const PdfoBox& b : recognitionBoxes) {
      /* lot 442: the unclip of pdfo_boxes_from_map already grew the
         box by the distance the DB postprocess gives its polygon
         ( kDetUnclipRatio ), so the crop IS the box. The 40 % above
         and below and the 30 % on the sides of the lot 398 read the
         glyphs through a frame twice too tall: the band of a line 21
         pixels high stood 59 pixels, more white than ink, and the
         head lost the small characters. */
      const int cx = clampInt(b.x, 0, w - 1);
      const int cy = clampInt(b.y, 0, h - 1);
      const int cw = clampInt(b.w, 1, w - cx);
      const int chh = clampInt(b.h, 1, h - cy);
      /* lot 442: a callback that refuses the natural width of the
         line ( a model exported on a fixed 320 ) answers its old
         frame from now on. The splitter walks again for this box and
         the marks drop what the wide attempt had written. */
      const size_t wordsMark = outWords.size();
      const size_t textMark = text.size();
      for (int attempt = 0; attempt < 2; attempt++) {
        int segNeed = 0;
        {
          PdfoStageTimer timer(&PdfoPageTiming::recognitionPreprocessUs);
          segNeed = pdfo_split_band(rgb, w, h, cx, cy, cw, chh, nullptr, 0);
        }
        if (segNeed < 0) return -2;
        if (segNeed == 0) break;
        std::vector<PdfoBox> segs((size_t)segNeed);
        {
          PdfoStageTimer timer(&PdfoPageTiming::recognitionPreprocessUs);
          if (pdfo_split_band(rgb, w, h, cx, cy, cw, chh, segs.data(),
                              segNeed) != segNeed) {
            return -2;
          }
        }
        bool refused = false;
        for (const PdfoBox& seg : segs) {
          int recW = 0;
          int frameNeed = 0;
          {
            PdfoStageTimer timer(&PdfoPageTiming::recognitionPreprocessUs);
            frameNeed = pdfo_prep_rec(rgb, w, h, seg.x, seg.y, seg.w, seg.h,
                                      nullptr, 0, &recW);
          }
          if (frameNeed <= 0) return -2;
          if (recFrame.size() < (size_t)frameNeed) {
            recFrame.resize((size_t)frameNeed);
          }
          {
            PdfoStageTimer timer(&PdfoPageTiming::recognitionPreprocessUs);
            if (pdfo_prep_rec(rgb, w, h, seg.x, seg.y, seg.w, seg.h,
                              recFrame.data(), frameNeed, &recW) !=
                frameNeed) {
              return -2;
            }
          }
          /* lot 481: the head owns its output tensor. The callback
             lends its pointer, its length and the real shape, so the
             steps and the classes need no cap and no retry. The session
             keeps the tensor alive while this line decodes and releases
             it before the next inference. */
          const float* logits = nullptr;
          int logitsLength = 0;
          int steps = 0;
          int classes = 0;
          /* lot 483: diagnostic metadata only. It describes the crop
             and the attempt; it never changes preprocessing or decoding. */
          PdfoRecTrace trace;
          trace.x = seg.x;
          trace.y = seg.y;
          trace.w = seg.w;
          trace.h = seg.h;
          trace.attempt = attempt;
          trace.fallback = (gRecMaxWidth == kRecMaxWidth) ? 1 : 0;
          int code = 0;
          {
            PdfoStageTimer timer(&PdfoPageTiming::recognitionInferenceUs);
            code = rec(recCtx, recFrame.data(), recW, kRecHeight,
                               &logits, &logitsLength, &steps, &classes, &trace);
          }
          if (gPageTimingEnabled) {
            gPageTiming.recognitionFrames++;
            gPageTiming.recognitionFallbacks += trace.fallback;
          }
          size_t logitsNeeded = 0;
          const bool logitsShape =
              pdfoTensorLength(steps, classes, 1, &logitsNeeded);
          const bool lineRead =
              code == 0 && logits != nullptr && logitsShape &&
              logitsLength >= 0 && (size_t)logitsLength == logitsNeeded;
          if (!lineRead) {
            /* lot 482: only the explicit width refusal may lower the
               frame. A runtime error or a malformed output is not a
               narrow model: hiding it behind the 320 fallback dropped
               words while the page still answered success, and the
               lower cap could spoil every following line. */
            /* -1 belongs to the short output buffers of the Dart
               caller. A callback must never trigger that retry. */
            if (code != 4) return code < 0 && code != -1 ? code : -6;
            refused = true;
            break;
          }
          std::string word;
          {
            PdfoStageTimer timer(&PdfoPageTiming::recognitionDecodeUs);
            /* the argmax of every step */
            idx.assign((size_t)steps, 0);
            for (int st = 0; st < steps; st++) {
              const float* row = &logits[(size_t)st * classes];
              int best = 0;
              float bestV = row[0];
              for (int c = 1; c < classes; c++) {
                const float v = row[c];
                if (v > bestV) {
                  bestV = v;
                  best = c;
                }
              }
              idx[(size_t)st] = best;
            }
            /* the greedy CTC over the dictionary */
            int prev = -1;
            for (int st = 0; st < steps; st++) {
              const int c = idx[(size_t)st];
              if (c == prev) continue;
              prev = c;
              if (c == 0) continue;
              if (c >= 1 && (size_t)(c - 1) < dict.size()) {
                word += dict[(size_t)(c - 1)];
              }
            }
          }
          if (word.empty()) continue;
          PdfoWord wordOut;
          /* lot 421: the segments already carry ABSOLUTE page
             coordinates ( pdfo_split_band adds the clamped x0 / y0 of
             its crop ), the old `px + ( seg.x - cx )` added the crop
             offset a SECOND time and slid every word of a box that
             hugs the left or the top edge to the left or up ( px < 0
             clamps cx to 0, the difference is then negative ) */
          wordOut.x = seg.x;
          wordOut.y = seg.y;
          wordOut.w = seg.w;
          wordOut.h = seg.h;
          /* lot 443: the score of the line reads the characters the
             CTC kept, never the blanks between them */
          wordOut.score = pdfo_line_confidence_ex(
              idx.data(), steps, steps, logits, classes, logitsLength);
          int textOff = 0;
          int textLen = 0;
          if (!pdfoNarrowInt(text.size(), &textOff) ||
              !pdfoNarrowInt(word.size(), &textLen) ||
              text.size() > (size_t)(INT_MAX - textLen)) {
            return -6;
          }
          wordOut.textOff = textOff;
          wordOut.textLen = textLen;
          text += word;
          outWords.push_back(wordOut);
        }
        if (!refused) break;
        /* the wide attempt wrote nothing the page keeps */
        outWords.resize(wordsMark);
        text.resize(textMark);
        if (attempt == 0 && gRecMaxWidth > kRecMaxWidth) {
          setRecFrameCap(kRecMaxWidth);
          continue;
        }
        /* a crop a healthy head still refuses costs its words, never
           the page */
        break;
      }
    }
    int wordCount = 0;
    int textCount = 0;
    {
      PdfoStageTimer timer(&PdfoPageTiming::outputUs);
      if (wordsCap < 0 || textCap < 0 ||
          !pdfoNarrowInt(outWords.size(), &wordCount) ||
          !pdfoNarrowInt(text.size(), &textCount)) {
        return -2;
      }
      if (wordsNeeded) *wordsNeeded = wordCount;
      if (textNeeded) *textNeeded = textCount;
      if (!words || !pdfoCapCovers(wordsCap, outWords.size()) || !textBuf ||
          !pdfoCapCovers(textCap, text.size())) {
        return -1;
      }
      if (!outWords.empty()) {
        std::memcpy(words, outWords.data(),
                    outWords.size() * sizeof(PdfoWord));
      }
      if (!text.empty()) {
        std::memcpy(textBuf, text.data(), text.size());
      }
      if (gPageTimingEnabled) {
        gPageTiming.words = wordCount;
        gPageTiming.status = 0;
      }
    }
    return wordCount;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_recognize_rgb", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_recognize_rgb", "unknown exception");
    return -7;
  }
}

/* lot 492: the reason of the last refusal of this thread, read
   by the Dart binding after a negative answer. The pointer stays
   valid until the next export of the same thread. */
PDFO_EXPORT const char* pdfo_last_error(void) {
  return gPdfoLastError;
}
