//
// Textually included at global scope after detection.inc. The planner is a
// pure rectangle partition: detected boxes stay intact and the planned
// bands cover the whole page exactly once.

static PdfoBox coverageRect(int x0, int y0, int x1, int y1, double score) {
  PdfoBox out;
  out.x = x0;
  out.y = y0;
  out.w = x1 - x0;
  out.h = y1 - y0;
  out.score = score;
  return out;
}

static bool coveragePlanLegacy(const std::vector<PdfoBox>& input, int w, int h,
                         std::vector<PdfoBox>* out) {
  if (!out || w <= 0 || h <= 0) return false;
  out->clear();
  /* The physical small-page rule is independent of the raster size. One
     whole-page box lets pdfo_split_band find the lines and columns without
     asking the detector for another tiling pass. */
  if (pageAreaBelow90PercentA5(gPageWidthPt, gPageHeightPt)) {
    out->push_back(coverageRect(0, 0, w, h, 0.0));
    return true;
  }

  std::vector<PdfoBox> detected;
  std::vector<int> ys;
  ys.push_back(0);
  ys.push_back(h);
  for (const PdfoBox& source : input) {
    const long long x0 = source.x > 0 ? source.x : 0;
    const long long y0 = source.y > 0 ? source.y : 0;
    const long long x1 = std::min<long long>(w, (long long)source.x + source.w);
    const long long y1 = std::min<long long>(h, (long long)source.y + source.h);
    if (x1 <= x0 || y1 <= y0) continue;
    PdfoBox box = source;
    box.x = (int)x0;
    box.y = (int)y0;
    box.w = (int)(x1 - x0);
    box.h = (int)(y1 - y0);
    detected.push_back(box);
    ys.push_back((int)y0);
    ys.push_back((int)y1);
  }
  if (detected.empty()) {
    out->push_back(coverageRect(0, 0, w, h, 0.0));
    return true;
  }
  std::sort(ys.begin(), ys.end());
  ys.erase(std::unique(ys.begin(), ys.end()), ys.end());

  /* Each horizontal interval has a constant set of detected x intervals.
     Subtract those intervals from the page width, then join equal segments
     on consecutive rows. This avoids the exponential fragmentation of
     repeated four-strip subtraction. */
  std::vector<PdfoBox> coverage;
  std::vector<std::pair<int, int> > activeKeys;
  std::vector<int> activeIndices;
  for (size_t row = 0; row + 1 < ys.size(); ++row) {
    const int y0 = ys[row];
    const int y1 = ys[row + 1];
    if (y1 <= y0) continue;
    std::vector<std::pair<int, int> > covered;
    for (const PdfoBox& box : detected) {
      if (box.y <= y0 && box.y + box.h >= y1) {
        covered.push_back(std::make_pair(box.x, box.x + box.w));
      }
    }
    std::sort(covered.begin(), covered.end());
    std::vector<std::pair<int, int> > merged;
    for (const std::pair<int, int>& interval : covered) {
      if (interval.second <= interval.first) continue;
      if (!merged.empty() && interval.first <= merged.back().second) {
        merged.back().second = std::max(merged.back().second, interval.second);
      } else {
        merged.push_back(interval);
      }
    }
    std::vector<std::pair<int, int> > gaps;
    int cursor = 0;
    for (const std::pair<int, int>& interval : merged) {
      if (interval.first > cursor) {
        gaps.push_back(std::make_pair(cursor, interval.first));
      }
      cursor = std::max(cursor, interval.second);
    }
    if (cursor < w) gaps.push_back(std::make_pair(cursor, w));

    /* Only the gaps of the immediately previous row stay active.
       A gap that disappears and later returns must start a new rectangle,
       not reuse an index retained from an older row. */
    std::vector<std::pair<int, int> > nextActiveKeys;
    std::vector<int> nextActiveIndices;
    for (const std::pair<int, int>& gap : gaps) {
      if (gap.second <= gap.first) continue;
      int found = -1;
      for (size_t i = 0; i < activeKeys.size(); ++i) {
        if (activeKeys[i] == gap) {
          found = activeIndices[i];
          break;
        }
      }
      int index = -1;
      if (found >= 0 && coverage[(size_t)found].y +
                              coverage[(size_t)found].h == y0) {
        coverage[(size_t)found].h += y1 - y0;
        index = found;
      } else {
        coverage.push_back(coverageRect(gap.first, y0, gap.second, y1, 0.0));
        index = (int)coverage.size() - 1;
      }
      nextActiveKeys.push_back(gap);
      nextActiveIndices.push_back(index);
    }
    activeKeys.swap(nextActiveKeys);
    activeIndices.swap(nextActiveIndices);
  }
  out->insert(out->end(), detected.begin(), detected.end());
  out->insert(out->end(), coverage.begin(), coverage.end());
  sortReadingOrder(*out);
  return true;
}


struct CoverageBand {
  int y0;
  int y1;
};

/* ISO dimensions are compared in points, never inferred from pixels.
   A5 and A3 keep their ten percent tolerance; A4 uses the explicit
   US Letter/US Legal window in page_format.h. */
static bool coverageNearDimension(double value, double reference) {
  return std::isfinite(value) &&
         std::fabs(value - reference) <= reference * 0.10;
}

static bool coverageMatchesFormat(double widthPt, double heightPt,
                                  double referenceW, double referenceH) {
  return (coverageNearDimension(widthPt, referenceW) &&
          coverageNearDimension(heightPt, referenceH)) ||
         (coverageNearDimension(widthPt, referenceH) &&
          coverageNearDimension(heightPt, referenceW));
}

/* The budget counts horizontal bands. Columns can divide a band, and
   the memory guard can divide it again; both operations preserve the
   exact page partition. */
static int coverageFormatBandBudget() {
  if (pageAreaBelow90PercentA5(gPageWidthPt, gPageHeightPt)) return 1;
  const double w = gPageWidthPt;
  const double h = gPageHeightPt;
  if (!std::isfinite(w) || !std::isfinite(h) || w <= 0.0 || h <= 0.0) {
    return 10;
  }
  const double a4W = pdfo_page_format::mmToPoints(210.0);
  const double a4H = pdfo_page_format::mmToPoints(297.0);
  if (pdfo_page_format::matchesA4Window(w, h)) return 10;
  if (coverageMatchesFormat(w, h, pdfo_page_format::mmToPoints(148.0),
                            pdfo_page_format::mmToPoints(210.0))) {
    return 6;
  }
  if (coverageMatchesFormat(w, h, pdfo_page_format::mmToPoints(297.0),
                            pdfo_page_format::mmToPoints(420.0))) {
    /* A3 is two A4 pages: its budget stays a multiple of the A4 one. */
    return 20;
  }
  const double area = w * h;
  const double a4Area = a4W * a4H;
  if (!std::isfinite(area) || area <= 0.0 || a4Area <= 0.0) return 10;
  const double raw = std::ceil(area / a4Area * 10.0);
  if (!std::isfinite(raw)) return 40;
  return clampInt((int)std::min(raw, 40.0), 1, 40);
}

static bool coverageNormalizeBox(const PdfoBox& source, int w, int h,
                                 PdfoBox* out) {
  if (!out || source.w <= 0 || source.h <= 0) return false;
  const long long x0 = std::max(0LL, (long long)source.x);
  const long long y0 = std::max(0LL, (long long)source.y);
  const long long x1 = std::min((long long)w,
                                (long long)source.x + source.w);
  const long long y1 = std::min((long long)h,
                                (long long)source.y + source.h);
  if (x1 <= x0 || y1 <= y0) return false;
  *out = coverageRect((int)x0, (int)y0, (int)x1, (int)y1, source.score);
  return true;
}

/* Pad only the vertical ink interval used to plan horizontal bands.
   lot 626: a band keeps kInkMarginPx white rows around the detected
   ink whenever the page offers them, so recognition never reads a
   line glued to the top or the bottom of its crop. The original boxes
   stay untouched for the column detection and the memory subdivision,
   and the padding is clamped to the raster so the partition remains
   exact. */
static PdfoBox coveragePadInkBox(const PdfoBox& box, int h) {
  PdfoBox padded = box;
  const long long y0 = std::max(0LL, (long long)box.y - kInkMarginPx);
  const long long y1 = std::min(
      (long long)h, (long long)box.y + box.h + kInkMarginPx);
  padded.y = (int)y0;
  padded.h = (int)(y1 - y0);
  return padded;
}

/* A boundary inside a detected box is not allowed: recognition must
   not cut a printed line in two. Boundaries in a white gap are safe.
   The event sweep keeps this linear after sorting, even for a dense
   two-column page. */
static std::vector<CoverageBand> coverageSafeBands(
    const std::vector<PdfoBox>& boxes, int h) {
  std::vector<std::pair<int, int> > events;
  std::vector<int> ys;
  ys.push_back(0);
  ys.push_back(h);
  for (const PdfoBox& box : boxes) {
    events.push_back(std::make_pair(box.y, 1));
    events.push_back(std::make_pair(box.y + box.h, -1));
    ys.push_back(box.y);
    ys.push_back(box.y + box.h);
  }
  std::sort(events.begin(), events.end());
  std::sort(ys.begin(), ys.end());
  ys.erase(std::unique(ys.begin(), ys.end()), ys.end());
  /* A band ends only when no detected box crosses its lower edge.
     The band therefore contains complete detected boxes and every
     intervening free pixel; no recognized region is dropped. */
  std::vector<CoverageBand> bands;
  int active = 0;
  int start = 0;
  size_t event = 0;
  for (size_t i = 0; i < ys.size();) {
    const int y = ys[i];
    while (event < events.size() && events[event].first == y) {
      active += events[event].second;
      ++event;
    }
    if (active == 0 && start < y) {
      CoverageBand band = {start, y};
      bands.push_back(band);
      start = y;
    }
    while (i < ys.size() && ys[i] == y) ++i;
  }
  if (start < h) {
    CoverageBand band = {start, h};
    bands.push_back(band);
  }
  if (bands.empty()) {
    CoverageBand whole = {0, h};
    bands.push_back(whole);
  }
  return bands;
}

static int coverageDesiredBandCount(int w, int h, bool layoutMode,
                                    int layoutZoneCount) {
  const int formatBudget = coverageFormatBandBudget();
  const long long area = (long long)w * h;
  long long memoryBudget = (long long)gDetCap * gDetCap;
  if (memoryBudget < 1) memoryBudget = 1;
  const long long needed = (area + memoryBudget - 1) / memoryBudget;
  if (layoutMode) {
    /* PP-Layout supplies the logical zones. Only the A4 window has a
       three-band minimum; A3, A5 and non-standard pages keep their
       physical ceiling without inventing a minimum. The memory guard
       can only raise the target inside that ceiling. */
    const int minimum = pdfo_page_format::matchesA4Window(gPageWidthPt,
                                                          gPageHeightPt)
                            ? 3
                            : 1;
    int target = std::max(minimum, layoutZoneCount);
    target = std::min(target, formatBudget);
    const long long memoryTarget = std::min<long long>(needed, formatBudget);
    target = std::max(target, (int)memoryTarget);
    return clampInt(target, 1, formatBudget);
  }
  const long long bounded = std::max(1LL, std::min<long long>(needed,
                                                               formatBudget));
  return (int)bounded;
}

/* Merge adjacent safe bands until the format and memory budget is
   reached. Merging never crosses a detected box because every remaining
   boundary was safe when the bands were built. */
static void coverageMergeBands(std::vector<CoverageBand>* bands, int target) {
  if (!bands || target < 1) return;
  while (bands->size() > (size_t)target) {
    size_t best = 0;
    long long bestScore = -1;
    for (size_t i = 0; i + 1 < bands->size(); ++i) {
      const long long a = (*bands)[i].y1 - (*bands)[i].y0;
      const long long b = (*bands)[i + 1].y1 - (*bands)[i + 1].y0;
      const long long score = std::min(a, b);
      if (bestScore < 0 || score < bestScore) {
        best = i;
        bestScore = score;
      }
    }
    (*bands)[best].y1 = (*bands)[best + 1].y1;
    bands->erase(bands->begin() + best + 1);
  }
}

/* In layout mode, PdfoBox.score carries the merge priority assigned by
   Dart. The strongest band of a horizontal interval wins; page numbers
   have priority zero and therefore never raise the priority of a pair. */
static double coverageLayoutBandPriority(
    const CoverageBand& band, const std::vector<PdfoBox>& boxes) {
  double priority = 0.0;
  for (size_t i = 0; i < boxes.size(); ++i) {
    const PdfoBox& box = boxes[i];
    const int y0 = std::max(band.y0, box.y);
    const int y1 = std::min(band.y1, box.y + box.h);
    if (y1 > y0 && box.score > priority) priority = box.score;
  }
  return priority;
}

/* Merge the highest-priority adjacent pair first. A paragraph title and
   its paragraph text therefore fuse before unrelated bands, while a
   page-number-only band stays neutral. Equal priorities keep the legacy
   smallest-height tie break. */
static void coverageMergeLayoutBands(std::vector<CoverageBand>* bands,
                                     int target,
                                     const std::vector<PdfoBox>& boxes) {
  if (!bands || target < 1) return;
  while (bands->size() > (size_t)target) {
    size_t best = 0;
    double bestPriority = -1.0;
    long long bestHeight = -1;
    for (size_t i = 0; i + 1 < bands->size(); ++i) {
      const double priority =
          coverageLayoutBandPriority((*bands)[i], boxes) +
          coverageLayoutBandPriority((*bands)[i + 1], boxes);
      const long long a = (*bands)[i].y1 - (*bands)[i].y0;
      const long long b = (*bands)[i + 1].y1 - (*bands)[i + 1].y0;
      const long long height = std::min(a, b);
      if (priority > bestPriority ||
          (priority == bestPriority &&
           (bestHeight < 0 || height < bestHeight))) {
        best = i;
        bestPriority = priority;
        bestHeight = height;
      }
    }
    (*bands)[best].y1 = (*bands)[best + 1].y1;
    bands->erase(bands->begin() + best + 1);
  }
}

/* A layout page can answer fewer zones than the logical minimum. Split
   only through a vertical interval that no layout zone crosses. A zone
   that fills its band is never cut in two just to reach the target. */
static bool coverageLayoutSplitPosition(const CoverageBand& band,
                                        const std::vector<PdfoBox>& boxes,
                                        int* position) {
  if (!position || band.y1 - band.y0 < 2) return false;
  std::vector<std::pair<int, int> > blocked;
  for (size_t i = 0; i < boxes.size(); ++i) {
    const PdfoBox& box = boxes[i];
    const int y0 = std::max(band.y0, box.y);
    const int y1 = std::min(band.y1, box.y + box.h);
    if (y1 > y0) blocked.push_back(std::make_pair(y0, y1));
  }
  std::sort(blocked.begin(), blocked.end());
  int bestPosition = -1;
  int bestLength = 0;
  int cursor = band.y0;
  for (size_t i = 0; i <= blocked.size(); ++i) {
    const int gapEnd = i < blocked.size() ? blocked[i].first : band.y1;
    if (gapEnd > cursor && gapEnd - cursor >= 2) {
      const int candidate = cursor + (gapEnd - cursor) / 2;
      if (candidate > cursor && candidate < gapEnd &&
          gapEnd - cursor > bestLength) {
        bestLength = gapEnd - cursor;
        bestPosition = candidate;
      }
    }
    if (i < blocked.size()) {
      cursor = std::max(cursor, blocked[i].second);
    }
  }
  if (bestPosition < 0) return false;
  *position = bestPosition;
  return true;
}

static void coverageSplitLayoutBands(std::vector<CoverageBand>* bands,
                                     const std::vector<PdfoBox>& boxes,
                                     int target) {
  if (!bands || target < 1) return;
  while (bands->size() < (size_t)target) {
    size_t bestBand = bands->size();
    int bestPosition = -1;
    int bestLength = 0;
    for (size_t i = 0; i < bands->size(); ++i) {
      int position = -1;
      if (!coverageLayoutSplitPosition((*bands)[i], boxes, &position)) {
        continue;
      }
      const int length = (*bands)[i].y1 - (*bands)[i].y0;
      if (bestBand == bands->size() || length > bestLength) {
        bestBand = i;
        bestPosition = position;
        bestLength = length;
      }
    }
    if (bestBand == bands->size()) break;
    const CoverageBand band = (*bands)[bestBand];
    (*bands)[bestBand].y1 = bestPosition;
    bands->insert(bands->begin() + bestBand + 1,
                  CoverageBand{bestPosition, band.y1});
  }
}

/* Detect persistent vertical gutters from the detected x projection.
   Small word gaps are joined first; only a gutter wide enough to be a
   column separator splits the page. Full-width boxes bridge the gutter
   and therefore prevent a false column split. */
static void coverageColumnBounds(const std::vector<PdfoBox>& boxes, int w,
                                 std::vector<std::pair<int, int> >* out) {
  out->clear();
  out->push_back(std::make_pair(0, w));
  if (boxes.size() < 2) return;
  std::vector<int> heights;
  std::vector<std::pair<int, int> > intervals;
  for (const PdfoBox& box : boxes) {
    heights.push_back(box.h);
    intervals.push_back(std::make_pair(box.x, box.x + box.w));
  }
  std::sort(heights.begin(), heights.end());
  const double medianHeight = heights[heights.size() / 2];
  std::sort(intervals.begin(), intervals.end());
  std::vector<std::pair<int, int> > merged;
  const int joinGap = std::max(2, (int)std::ceil(medianHeight));
  for (const std::pair<int, int>& interval : intervals) {
    if (!merged.empty() &&
        (long long)interval.first - merged.back().second <= joinGap) {
      merged.back().second = std::max(merged.back().second, interval.second);
    } else {
      merged.push_back(interval);
    }
  }
  if (merged.size() < 2) return;
  const double minGap = std::max(4.0 * medianHeight, 0.08 * w);
  const int minColumn = std::max(16, w / 20);
  std::vector<int> cuts;
  for (size_t i = 0; i + 1 < merged.size(); ++i) {
    const double gap = (double)merged[i + 1].first - merged[i].second;
    if (gap < minGap) continue;
    const int cut = (merged[i].second + merged[i + 1].first) / 2;
    if (cut < minColumn || w - cut < minColumn) continue;
    if (!cuts.empty() && cut - cuts.back() < minColumn) continue;
    cuts.push_back(cut);
  }
  if (cuts.empty()) return;
  out->clear();
  int start = 0;
  for (const int cut : cuts) {
    if (cut <= start) continue;
    out->push_back(std::make_pair(start, cut));
    start = cut;
  }
  if (start < w) out->push_back(std::make_pair(start, w));
  if (out->empty()) out->push_back(std::make_pair(0, w));
}

const size_t kCoverageMaxRectangles = 100000;

/* Project the boxes crossing the rectangle onto the cut axis. A cut
   through one of these intervals would slice a detected ink box in two,
   which is forbidden: a printed line must stay in a single crop. */
static void coverageBlockedIntervals(
    const std::vector<PdfoBox>& boxes, int x0, int y0, int x1, int y1,
    bool splitX, std::vector<std::pair<int, int> >* blocked) {
  blocked->clear();
  for (size_t i = 0; i < boxes.size(); ++i) {
    const PdfoBox& box = boxes[i];
    int a = 0;
    int b = 0;
    if (splitX) {
      if (box.y >= y1 || box.y + box.h <= y0) continue;
      a = std::max(x0, box.x);
      b = std::min(x1, box.x + box.w);
    } else {
      if (box.x >= x1 || box.x + box.w <= x0) continue;
      a = std::max(y0, box.y);
      b = std::min(y1, box.y + box.h);
    }
    if (b > a) blocked->push_back(std::make_pair(a, b));
  }
  std::sort(blocked->begin(), blocked->end());
}

/* Cut at the middle of the largest free interval. With requireMargin,
   the interval must offer kInkMarginPx blank pixels on each side of the
   cut, so the crop keeps a white border around its ink. Without it, any
   blank interval qualifies: the cut still never crosses a box, the
   margin is simply bounded by the available white. Overlapping blocked
   intervals are skipped through the running cursor. */
static bool coverageCutPosition(
    int start, int end, const std::vector<std::pair<int, int> >& blocked,
    bool requireMargin, int* position) {
  if (!position || end - start < 2) return false;
  const int minLength = requireMargin ? 2 * kInkMarginPx : 1;
  int bestPosition = -1;
  int bestLength = 0;
  int cursor = start;
  for (size_t i = 0; i <= blocked.size(); ++i) {
    const int gapEnd = i < blocked.size() ? blocked[i].first : end;
    if (gapEnd > cursor) {
      const int length = gapEnd - cursor;
      if (length >= minLength) {
        const int candidate = cursor + length / 2;
        if (candidate > cursor && candidate < gapEnd &&
            length > bestLength) {
          bestLength = length;
          bestPosition = candidate;
        }
      }
    }
    if (i < blocked.size()) {
      cursor = std::max(cursor, blocked[i].second);
    }
  }
  if (bestPosition < 0) return false;
  *position = bestPosition;
  return true;
}

/* Choose a subdivision cut that never crosses ink. The preferred axis
   is tried first, then the other one; each axis first looks for a cut
   with the full white margin, then for any blank gap. */
static bool coverageSubdivisionCut(int x0, int y0, int x1, int y1,
                                   bool splitX,
                                   const std::vector<PdfoBox>& boxes,
                                   bool* outSplitX, int* outCut) {
  for (int attempt = 0; attempt < 2; ++attempt) {
    const bool axisX = attempt == 0 ? splitX : !splitX;
    const int start = axisX ? x0 : y0;
    const int end = axisX ? x1 : y1;
    if (end - start < 2) continue;
    std::vector<std::pair<int, int> > blocked;
    coverageBlockedIntervals(boxes, x0, y0, x1, y1, axisX, &blocked);
    for (int pass = 0; pass < 2; ++pass) {
      int cut = -1;
      if (coverageCutPosition(start, end, blocked, pass == 0, &cut)) {
        *outSplitX = axisX;
        *outCut = cut;
        return true;
      }
    }
  }
  return false;
}

/* Keep one recognition rectangle inside the detector area budget and
   inside the model side limit. Horizontal subdivision is preferred for
   ordinary pages so a printed line keeps its full width whenever the
   memory guard allows it. Every cut lies in a white gap between the
   original boxes, never inside a detected line. */
static bool coverageAppendSubdivided(int x0, int y0, int x1, int y1,
                                     const std::vector<PdfoBox>& boxes,
                                     std::vector<PdfoBox>* out) {
  if (!out || x1 <= x0 || y1 <= y0 || out->size() >= kCoverageMaxRectangles) {
    return false;
  }
  const long long area = (long long)(x1 - x0) * (y1 - y0);
  long long memoryBudget = (long long)gDetCap * gDetCap;
  if (memoryBudget < 1) memoryBudget = 1;
  const bool tooWide = x1 - x0 > kDetLongLimit;
  const bool tooTall = y1 - y0 > kDetLongLimit;
  if (area <= memoryBudget && !tooWide && !tooTall) {
    out->push_back(coverageRect(x0, y0, x1, y1, 0.0));
    return true;
  }
  bool splitX = false;
  if (tooWide || tooTall) {
    splitX = tooWide && (!tooTall || x1 - x0 >= y1 - y0);
  }
  /* Otherwise split the height first: recognition reads horizontal
     lines and a full-width crop is more useful than a narrow one. */
  bool cutAxisX = splitX;
  int cut = -1;
  if (!coverageSubdivisionCut(x0, y0, x1, y1, splitX, boxes, &cutAxisX,
                              &cut)) {
    /* Last resort when the boxes touch with no blank pixel left on
       either axis: keep the historical midpoint cut so the page plan
       still completes instead of dropping the page. */
    cutAxisX = splitX;
    if (cutAxisX && x1 - x0 > 1) {
      cut = x0 + (x1 - x0) / 2;
    } else if (!cutAxisX && y1 - y0 > 1) {
      cut = y0 + (y1 - y0) / 2;
    } else if (x1 - x0 > 1) {
      cutAxisX = true;
      cut = x0 + (x1 - x0) / 2;
    } else if (y1 - y0 > 1) {
      cut = y0 + (y1 - y0) / 2;
    } else {
      return false;
    }
  }
  if (cutAxisX) {
    return coverageAppendSubdivided(x0, y0, cut, y1, boxes, out) &&
           coverageAppendSubdivided(cut, y0, x1, y1, boxes, out);
  }
  return coverageAppendSubdivided(x0, y0, x1, cut, boxes, out) &&
         coverageAppendSubdivided(x0, cut, x1, y1, boxes, out);
}

/* Processed-page planner. The legacy planner remains the compatibility
   path for callers that do not know the physical page size. */
static bool coveragePlan(const std::vector<PdfoBox>& input, int w, int h,
                         std::vector<PdfoBox>* out, bool layoutMode = false) {
  if (!out || w <= 0 || h <= 0) return false;
  if (!layoutMode && (gPageWidthPt <= 0.0 || gPageHeightPt <= 0.0)) {
    return coveragePlanLegacy(input, w, h, out);
  }
  out->clear();
  const bool singleBand = pageAreaBelow90PercentA5(gPageWidthPt, gPageHeightPt);
  std::vector<PdfoBox> detected;
  std::vector<PdfoBox> bandBoxes;
  for (const PdfoBox& source : input) {
    PdfoBox box;
    if (coverageNormalizeBox(source, w, h, &box)) {
      detected.push_back(box);
      bandBoxes.push_back(coveragePadInkBox(box, h));
    }
  }
  std::vector<CoverageBand> bands;
  if (singleBand) {
    /* A small physical page is one logical band. The memory guard can
       still subdivide it without changing its reading order. */
    CoverageBand whole = {0, h};
    bands.push_back(whole);
  } else if (detected.empty()) {
    const int count = coverageDesiredBandCount(w, h, layoutMode,
                                                (int)detected.size());
    for (int i = 0; i < count; ++i) {
      CoverageBand band = {(int)((long long)h * i / count),
                           (int)((long long)h * (i + 1) / count)};
      if (band.y1 > band.y0) bands.push_back(band);
    }
  } else {
    bands = coverageSafeBands(bandBoxes, h);
    const int target = coverageDesiredBandCount(
        w, h, layoutMode, (int)detected.size());
    if (layoutMode) {
      coverageSplitLayoutBands(&bands, bandBoxes, target);
      coverageMergeLayoutBands(&bands,
                               std::min(target, (int)bands.size()),
                               bandBoxes);
    } else {
      coverageMergeBands(&bands, std::min(target, (int)bands.size()));
    }
  }
  std::vector<std::pair<int, int> > columns;
  if (singleBand) {
    columns.push_back(std::make_pair(0, w));
  } else {
    coverageColumnBounds(detected, w, &columns);
  }
  /* A genuine gutter makes this a column page: read one complete
     column from top to bottom before the next one. A single column
     keeps the ordinary band order. */
  if (columns.size() > 1) {
    for (const std::pair<int, int>& column : columns) {
      for (const CoverageBand& band : bands) {
        if (!coverageAppendSubdivided(column.first, band.y0, column.second,
                                      band.y1, detected, out)) {
          out->clear();
          return false;
        }
      }
    }
  } else {
    for (const CoverageBand& band : bands) {
      for (const std::pair<int, int>& column : columns) {
        if (!coverageAppendSubdivided(column.first, band.y0, column.second,
                                      band.y1, detected, out)) {
          out->clear();
          return false;
        }
      }
    }
  }
  return !out->empty();
}

/* Capacity-checked planner export. The input boxes and the output boxes use
   page pixels. A null output queries the needed count; a short output answers
   -1 without writing. Invalid arguments answer -2. */
PDFO_EXPORT int pdfo_plan_coverage_ex(int w, int h, const PdfoBox* boxes,
                                      int boxesCap, int boxCount,
                                      PdfoBox* out, int outCap) {
  pdfoClearError();
  try {
    if (w <= 0 || h <= 0 || boxesCap < 0 || boxCount < 0 ||
        boxCount > boxesCap || outCap < 0 || (out == NULL && outCap != 0) ||
        (boxes == NULL && boxCount != 0)) {
      return -2;
    }
    std::vector<PdfoBox> input;
    if (boxCount > 0) input.assign(boxes, boxes + boxCount);
    std::vector<PdfoBox> plan;
    const bool layoutMode = !gLayoutBoxes.empty();
    if (!coveragePlan(input, w, h, &plan, layoutMode) ||
        plan.size() > (size_t)INT_MAX) {
      return -2;
    }
    const int needed = (int)plan.size();
    if (out == NULL) return needed;
    if (outCap < needed) return -1;
    if (needed > 0) std::memcpy(out, plan.data(), plan.size() * sizeof(PdfoBox));
    return needed;
  } catch (const std::exception& e) {
    pdfoFail("pdfo_plan_coverage_ex", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_plan_coverage_ex", "unknown exception");
    return -7;
  }
}
