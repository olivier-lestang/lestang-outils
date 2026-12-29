// Fragment of native/pdf_ocr/pdf_ocr_native.cpp: configuration, dictionary, confidence, box, and band-split exports.
//
// Textually included at global scope after the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.


PDFO_EXPORT void pdfo_set_page_timing_enabled(int enabled) {
  pdfoClearError();
  try {
    gPageTimingEnabled = enabled != 0;
    /* A new page must never inherit the previous page snapshot when the
       native call is refused before its guard is constructed. */
    gPageTimingHasPage = false;
    gPageTiming = PdfoPageTiming();
    gPageTiming.status = -1;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_set_page_timing_enabled", e.what());
  } catch (...) {
    pdfoFail("pdfo_set_page_timing_enabled", "unknown exception");
  }
}

PDFO_EXPORT int pdfo_last_page_timing(PdfoPageTiming* out) {
  pdfoClearError();
  try {
    if (!out) return -2;
    if (!gPageTimingHasPage) return 0;
    *out = gPageTiming;
    return 1;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_last_page_timing", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_last_page_timing", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT void pdfo_set_rec_max_width(int w) {
  pdfoClearError();
  try {
    setRecFrameCap(w);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_set_rec_max_width", e.what());
  } catch (...) {
    pdfoFail("pdfo_set_rec_max_width", "unknown exception");
  }
}

PDFO_EXPORT int pdfo_rec_max_width(void) {
  pdfoClearError();
  try {
    return gRecMaxWidth;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_rec_max_width", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_rec_max_width", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT void pdfo_set_det_cap(int cap) {
  pdfoClearError();
  try {
    setDetCap(cap);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_set_det_cap", e.what());
  } catch (...) {
    pdfoFail("pdfo_set_det_cap", "unknown exception");
  }
}

PDFO_EXPORT int pdfo_det_cap(void) {
  pdfoClearError();
  try {
    return gDetCap;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_det_cap", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_det_cap", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_dict_size(const char* yml) {
  pdfoClearError();
  try {
    int count = 0;
    if (!pdfoNarrowInt(parseDict(yml).size(), &count)) return -2;
    return count;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_dict_size", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_dict_size", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_dict_entry(const char* yml, int i, char* out, int cap) {
  pdfoClearError();
  try {
    if (!yml || i < 0) return -2;
    const std::vector<std::string> dict = parseDict(yml);
    if ((size_t)i >= dict.size() || cap < 0) return -2;
    const std::string& e = dict[(size_t)i];
    int needed = 0;
    if (!pdfoNarrowInt(e.size(), &needed)) return -2;
    if (!out) return needed;
    if (!pdfoCapCovers(cap, e.size() + 1)) return -1;
    std::memcpy(out, e.data(), e.size());
    out[e.size()] = 0;
    return needed;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_dict_entry", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_dict_entry", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_ctc_decode(const int* idx, int n, const char* yml,
                    char* out, int cap) {
  pdfoClearError();
  try {
    if (!idx || n < 0 || !yml) return -2;
    const std::vector<std::string> dict = loadRecDict(yml);
    std::string buf;
    int prev = -1;
    for (int s = 0; s < n; s++) {
      const int c = idx[s];
      if (c == prev) continue;
      prev = c;
      if (c == 0) continue;
      if (c >= 1 && (size_t)(c - 1) < dict.size()) {
        buf += dict[(size_t)(c - 1)];
      }
    }
    int needed = 0;
    if (cap < 0 || !pdfoNarrowInt(buf.size(), &needed)) return -2;
    if (!out) return needed;
    if (!pdfoCapCovers(cap, buf.size() + 1)) return -1;
    std::memcpy(out, buf.data(), buf.size());
    out[buf.size()] = 0;
    return needed;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_ctc_decode", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_ctc_decode", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT double pdfo_step_confidence(const float* row, int classes) {
  pdfoClearError();
  try {
    if (!row || classes <= 0) return 0.0;
    double maxV = row[0];
    double sum = 0.0;
    for (int c = 0; c < classes; c++) {
      const double v = row[c];
      sum += v;
      if (v > maxV) maxV = v;
    }
    if (sum > 0.5 && sum < 1.5) {
      if (maxV < 0.0) return 0.0;
      if (maxV > 1.0) return 1.0;
      return maxV;
    }
    double esum = 0.0;
    for (int c = 0; c < classes; c++) {
      esum += std::exp((double)row[c] - maxV);
    }
    return 1.0 / esum;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_step_confidence", e.what());
    return -1.0;
  } catch (...) {
    pdfoFail("pdfo_step_confidence", "unknown exception");
    return -1.0;
  }
}

/* lot 443: the confidence of a LINE, the rule of rec_postprocess:
   the mean of the max of the steps the CTC KEEPS, the repeats of
   the greedy path and the blank out. The mean over EVERY step of
   the lot 397 read 0.98 on a line the head had read wrong: the
   blank and the repeated step carry the highest probabilities of
   the row and drowned the characters that decide the text, so the
   filter at 0.5 of the Dart side never dropped anything. */
PDFO_EXPORT double pdfo_line_confidence(const int* idx, int n,
                                        const float* logits, int classes) {
  pdfoClearError();
  try {
    if (!idx || n <= 0 || !logits || classes <= 0) return 0.0;
    double sum = 0.0;
    int kept = 0;
    int prev = -1;
    for (int s = 0; s < n; s++) {
      const int c = idx[s];
      if (c == prev) continue;
      prev = c;
      if (c == 0) continue;
      sum += pdfo_step_confidence(&logits[(size_t)s * classes], classes);
      kept++;
    }
    if (kept <= 0) return 0.0;
    return sum / kept;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_line_confidence", e.what());
    return -1.0;
  } catch (...) {
    pdfoFail("pdfo_line_confidence", "unknown exception");
    return -1.0;
  }
}

PDFO_EXPORT int pdfo_boxes_from_map(const float* map, int mw, int mh,
                        PdfoBox* out, int cap) {
  pdfoClearError();
  try {
    if (!map || mw <= 0 || mh <= 0) return -2;
    std::vector<char> seen((size_t)mw * mh, 0);
    std::vector<PdfoBox> boxes;
    std::vector<size_t> stack;
    for (int y0 = 0; y0 < mh; y0++) {
      if (boxes.size() >= (size_t)kDetMaxCandidates) break;
      for (int x0 = 0; x0 < mw; x0++) {
        const size_t s0 = (size_t)y0 * (size_t)mw + (size_t)x0;
        if (seen[s0] || map[s0] < kDetThreshold) continue;
        if (boxes.size() >= (size_t)kDetMaxCandidates) break;
        stack.clear();
        stack.push_back(s0);
        seen[s0] = 1;
        int minX = x0, maxX = x0, minY = y0, maxY = y0;
        while (!stack.empty()) {
          const size_t s = stack.back();
          stack.pop_back();
          const int x = (int)(s % (size_t)mw);
          const int y = (int)(s / (size_t)mw);
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
          /* lot 444: the EIGHT neighbours of the pixel, the
             connectivity of the findContours of OpenCV that the
             reference walks. Four never join two stems that touch on
             a corner and the thin glyph of a small size then falls
             under kDetMinSide, so the box of a whole word never
             appears. */
          for (int dy = -1; dy <= 1; dy++) {
            const int ny = y + dy;
            if (ny < 0 || ny >= mh) continue;
            for (int dx = -1; dx <= 1; dx++) {
              if (dx == 0 && dy == 0) continue;
              const int nx = x + dx;
              if (nx < 0 || nx >= mw) continue;
              const size_t ns = (size_t)ny * (size_t)mw + (size_t)nx;
              if (seen[ns] || map[ns] < kDetThreshold) continue;
              seen[ns] = 1;
              stack.push_back(ns);
            }
          }
        }
        const int bw = maxX - minX + 1;
        const int bh = maxY - minY + 1;
        if (bw < kDetMinSide || bh < kDetMinSide) continue;
        /* lot 444: the score of the box, the box_score_fast of the
           reference: the mean of the map over the RECTANGLE of the
           component, never over the pixels it covers. A scribble or
           a border touches a tenth of its rectangle, the mean falls
           under kDetBoxThreshold and the box drops, where the mean
           over the pixels of a component always read 0.9 whatever
           the shape of the ink. */
        double boxSum = 0.0;
        for (int y = minY; y <= maxY; y++) {
          const float* row = map + (size_t)y * mw;
          for (int x = minX; x <= maxX; x++) boxSum += row[x];
        }
        const double score = boxSum / ((double)bw * (double)bh);
        if (score < kDetBoxThreshold) continue;
        PdfoBox raw;
        raw.x = minX;
        raw.y = minY;
        raw.w = bw;
        raw.h = bh;
        raw.score = score;
        boxes.push_back(unclipBox(raw, mw, mh));
      }
    }
    sortReadingOrder(boxes);
    int count = 0;
    if (cap < 0 || !pdfoNarrowInt(boxes.size(), &count)) return -2;
    if (!out) return count;
    if (!pdfoCapCovers(cap, boxes.size())) return -1;
    if (!boxes.empty()) {
      std::memcpy(out, boxes.data(), boxes.size() * sizeof(PdfoBox));
    }
    return count;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_boxes_from_map", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_boxes_from_map", "unknown exception");
    return -7;
  }
}

PDFO_EXPORT int pdfo_split_band(const unsigned char* rgb, int w, int h,
                    int cx, int cy, int cw, int ch,
                    PdfoBox* segs, int cap) {
  pdfoClearError();
  try {
    if (!rgb || w <= 0 || h <= 0 || cw <= 0 || ch <= 0) return -2;
    /* the crop rect, clamped the way cropRect walks */
    const int x0 = clampInt(cx, 0, w - 1);
    const int y0 = clampInt(cy, 0, h - 1);
    const int w0 = clampInt(cw, 1, w - x0);
    const int h0 = clampInt(ch, 1, h - y0);
    /* the rows of ink of the crop ( lot 427 ) */
    std::vector<char> rowInk((size_t)h0, 0);
    for (int y = 0; y < h0; y++) {
      for (int x = 0; x < w0; x++) {
        const unsigned char* p =
            rgb + (((size_t)(y0 + y) * w + (x0 + x)) * 3);
        if (p[0] < kRecInkThreshold || p[1] < kRecInkThreshold ||
            p[2] < kRecInkThreshold) {
          rowInk[(size_t)y] = 1;
          break;
        }
      }
    }
    /* lot 427: the printed lines of the crop. The detector answers
       ONE box over two printed lines ( a label and its value on two
       rows, a small block of the header ), and the head then reads a
       single frame carrying both: the columns of the two lines are
       the same columns, the runs cut across them and the chunks
       alternate. The dialog of the 15/12 at 21h39 read "votre
       vendeur Votre vendeur conseil est service EST CHRISTELLE C."
       where the page prints one label per row.
       The rows of ink cut the crop in lines first. The dot of an i,
       the accent of a capital, leave a band far thinner than the
       line under them, a few rows apart: they never cut a line in
       two. */
    std::vector<std::pair<int, int>> bands;
    {
      int s = -1;
      for (int y = 0; y <= h0; y++) {
        const bool inked = y < h0 && rowInk[(size_t)y] != 0;
        if (inked) {
          if (s < 0) s = y;
        } else if (s >= 0) {
          bands.push_back(std::make_pair(s, y - 1));
          s = -1;
        }
      }
      if (bands.empty()) return 0;
      std::vector<std::pair<int, int>> folded;
      for (size_t i = 0; i < bands.size(); i++) {
        if (!folded.empty()) {
          const int prevH = folded.back().second - folded.back().first + 1;
          const int curH = bands[i].second - bands[i].first + 1;
          const int gapRows = bands[i].first - folded.back().second - 1;
          const int tall = prevH > curH ? prevH : curH;
          const int thin = prevH < curH ? prevH : curH;
          /* a dot or an accent: a band at most half of its neighbour,
             closer than one line, or a gap under a quarter of it */
          const bool near = gapRows < tall;
          const bool piece = 2 * thin < tall;
          const bool thinGap = 4 * gapRows < tall;
          if (near && (piece || thinGap)) {
            folded.back().second = bands[i].second;
            continue;
          }
        }
        folded.push_back(bands[i]);
      }
      bands.swap(folded);
    }
    /* the rows every line owns: the middle of the gap it shares with
       its neighbour, the whole crop for a single line, so the frame
       of the lot 399 never moves */
    std::vector<PdfoBox> out;
    for (size_t i = 0; i < bands.size(); i++) {
      const int top =
          (i == 0) ? 0 : (bands[i - 1].second + 1 + bands[i].first) / 2;
      const int bottom =
          (i + 1 == bands.size())
              ? h0
              : (bands[i].second + 1 + bands[i + 1].first) / 2;
      const int bandH = bands[i].second - bands[i].first + 1;
      if (bottom <= top || bandH <= 0) continue;
      /* the column profile of THIS line */
      std::vector<char> ink((size_t)w0, 0);
      for (int y = top; y < bottom; y++) {
        for (int x = 0; x < w0; x++) {
          const unsigned char* p =
              rgb + (((size_t)(y0 + y) * w + (x0 + x)) * 3);
          if (p[0] < kRecInkThreshold || p[1] < kRecInkThreshold ||
              p[2] < kRecInkThreshold) {
            ink[(size_t)x] = 1;
          }
        }
      }
      int gap = (int)std::ceil(bandH * kRecGapRatio);
      if (gap < 1) gap = 1;
      /* the word runs of this line */
      std::vector<int> runStart;
      std::vector<int> runEnd;
      int s = -1;
      int last = -1;
      for (int x = 0; x < w0; x++) {
        if (ink[(size_t)x]) {
          if (s < 0) s = x;
          last = x;
        } else if (s >= 0 && x - last >= gap) {
          runStart.push_back(s);
          runEnd.push_back(last);
          s = -1;
          last = -1;
        }
      }
      if (s >= 0) {
        runStart.push_back(s);
        runEnd.push_back(last);
      }
      if (runStart.empty()) continue;
      /* lot 442: the chunk of a line reaches the width of a frame of
         the head, so a printed line answers ONE segment. The word
         gaps only split again for a head that fell back on the 320
         of the lot 402 ( gRecMaxWidth ), and the ceiling keeps a
         lone word crop whole, where the lot 399 read quotes at score
         1.0. */
      int maxChunk =
          (int)std::floor((double)gRecMaxWidth * bandH / kRecHeight);
      if (maxChunk < 1) maxChunk = 1;
      const int columnGap = (int)std::ceil(bandH * kRecColGapRatio);
      const auto pushChunk = [&](int from, int to) {
        PdfoBox seg;
        seg.x = x0 + runStart[(size_t)from];
        seg.y = y0 + top;
        seg.w = runEnd[(size_t)to] - runStart[(size_t)from] + 1;
        seg.h = bottom - top;
        seg.score = 0.0;
        out.push_back(seg);
      };
      /* lot 428: a run joins the chunk of its line until the frame would
         grow past its aspect, or until the gap before it is a COLUMN */
      int chunkFirst = 0;
      for (int r = 1; r < (int)runStart.size(); r++) {
        const int gapBefore = runStart[(size_t)r] - runEnd[(size_t)r - 1];
        const bool wide =
            runEnd[(size_t)r] - runStart[(size_t)chunkFirst] + 1 > maxChunk;
        if (!wide && gapBefore <= columnGap) continue;
        pushChunk(chunkFirst, r - 1);
        chunkFirst = r;
      }
      pushChunk(chunkFirst, (int)runStart.size() - 1);
    }
    if (!segs) return (int)out.size();
    if (cap < (int)out.size()) return -1;
    if (!out.empty()) {
      std::memcpy(segs, out.data(), out.size() * sizeof(PdfoBox));
    }
    return (int)out.size();
  } catch (const std::exception& e) {
    pdfoFail("pdfo_split_band", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_split_band", "unknown exception");
    return -7;
  }
}


PDFO_EXPORT int pdfo_small_page_single_band(double widthPt, double heightPt) {
  pdfoClearError();
  try {
    return pageAreaBelow90PercentA5(widthPt, heightPt) ? 1 : 0;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_small_page_single_band", e.what());
    return 0;
  } catch (...) {
    pdfoFail("pdfo_small_page_single_band", "unknown exception");
    return 0;
  }
}


PDFO_EXPORT void pdfo_set_page_geometry(double widthPt, double heightPt) {
  pdfoClearError();
  try {
    const bool valid = std::isfinite(widthPt) && std::isfinite(heightPt) &&
                       widthPt > 0.0 && heightPt > 0.0;
    gPageWidthPt = valid ? widthPt : 0.0;
    gPageHeightPt = valid ? heightPt : 0.0;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_set_page_geometry", e.what());
    gPageWidthPt = 0.0;
    gPageHeightPt = 0.0;
  } catch (...) {
    pdfoFail("pdfo_set_page_geometry", "unknown exception");
    gPageWidthPt = 0.0;
    gPageHeightPt = 0.0;
  }
}


PDFO_EXPORT int pdfo_set_layout_boxes(const PdfoBox* boxes, int count) {
  pdfoClearError();
  try {
    /* The layout module pins 512 blocks. Keep the recognition boundary
       independent of that header while enforcing the same hard ceiling.
       Box scores are merge priorities in this layout-only channel. */
    if (count < 0 || count > 512 || (count > 0 && boxes == NULL)) {
      return -2;
    }
    gLayoutBoxes.clear();
    if (count > 0) gLayoutBoxes.assign(boxes, boxes + count);
    return 0;
  } catch (const std::exception& e) {
    gLayoutBoxes.clear();
    pdfoFail("pdfo_set_layout_boxes", e.what());
    return -7;
  } catch (...) {
    gLayoutBoxes.clear();
    pdfoFail("pdfo_set_layout_boxes", "unknown exception");
    return -7;
  }
}
