//
// Textually included at global scope after detection.inc. The planner is a
// pure rectangle partition: detected boxes stay intact and the complementary
// rectangles cover every other pixel of the page exactly once.

static PdfoBox coverageRect(int x0, int y0, int x1, int y1, double score) {
  PdfoBox out;
  out.x = x0;
  out.y = y0;
  out.w = x1 - x0;
  out.h = y1 - y0;
  out.score = score;
  return out;
}

static bool coveragePlan(const std::vector<PdfoBox>& input, int w, int h,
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
    if (!coveragePlan(input, w, h, &plan) || plan.size() > (size_t)INT_MAX) {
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
