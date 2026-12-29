// Fragment of native/pdf_ocr/pdf_ocr_native.cpp: detector preparation, tiling, box merging, and page detection.
//
// Textually included at global scope with internal-linkage helpers; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

/* lot 424: the preparation of ONE rectangle of the page, the
   detector reads one tile at a time. The whole page call below
   answers the same bytes it always did ( the origin 0,0 and the
   full width and height ), the smoke and the Dart contract of
   the lot 421 never move. */
static int prepDetRect(const unsigned char* rgb, int w, int h, int rx,
                       int ry, int tw, int th, int sideLimit, float* out,
                       int cap, int* pw, int* ph, double* ratio) {
  if (!rgb || w <= 0 || h <= 0 || tw <= 0 || th <= 0) return -2;
  if (sideLimit <= 0) sideLimit = gDetCap;
  /* the DetResizeForTest never shrinks past the cap ( the lot 398 ).
     lot 478: the cap of the SHRINK is the side of the rectangle the
     caller hands over, never the cap of the area. A band of 2480 by
     960 pixels under a 1568 cap of area is 2480 wide, and the old
     line shrank it to 63 % before the tiles had even chosen it: the
     tiler bounds the area, the prep obeys the rectangle it is given,
     so a band lands on the model at its native resolution. The whole
     page call of pdfo_prep_det still passes the cap, its contract
     never moves. */
  double r = (tw >= th) ? (double)sideLimit / tw : (double)sideLimit / th;
  if (r > 1.0) r = 1.0;
  /* lot 445: the other half of the DetResizeForTest, the one that
     GROWS. The reference scales a page whose shorter side stands
     under the 736 of its limit_side_len ( the limit_type min of the
     yml ) and never past the 4000 of its max_side_limit, so a photo
     of a page at 600 by 800 pixels, a scan at 100 dpi, read the
     glyphs at the size the head of the detector was trained for.
     The page that passes the 1568 of the cap keeps its resolution
     and its tiles ( lot 424 ) : the reference would SHRINK it to
     the 736, which loses more than it gains, and the tiles of this
     core already read the small print a 300 dpi page carries. */
  if (tw == w && th == h) {
    const int shortSide = tw < th ? tw : th;
    const int longSide = tw < th ? th : tw;
    if (shortSide < kDetMinSideLen) {
      double grow = (double)kDetMinSideLen / shortSide;
      if ((double)longSide * grow > (double)kDetLongLimit) {
        grow = (double)kDetLongLimit / longSide;
      }
      if (grow > 1.0 && grow > r) r = grow;
    }
  }
  const int sideCap = r > 1.0 ? kDetLongLimit : sideLimit;
  const int rw = clampInt(dartRound(tw * r), 1, sideCap);
  const int rh = clampInt(dartRound(th * r), 1, sideCap);
  const int pW = (rw + kDetMultiple - 1) / kDetMultiple * kDetMultiple;
  const int pH = (rh + kDetMultiple - 1) / kDetMultiple * kDetMultiple;
  if (pw) *pw = pW;
  if (ph) *ph = pH;
  if (ratio) *ratio = r;
  size_t detLength = 0;
  int need = 0;
  if (!pdfoTensorLength(3, pW, pH, &detLength) ||
      !pdfoNarrowInt(detLength, &need) || cap < 0) {
    return -2;
  }
  if (!out) return need;
  if (!pdfoCapCovers(cap, detLength)) return -1;
  const size_t plane = detLength / 3;
  for (int y = 0; y < pH; y++) {
    for (int x = 0; x < pW; x++) {
      double rr = 0.0, gg = 0.0, bb = 0.0;
      if (x < rw && y < rh) {
        sampleBilinear(rgb, w, h,
                       rx + (x + 0.5) * (double)tw / rw - 0.5,
                       ry + (y + 0.5) * (double)th / rh - 0.5, rr, gg, bb);
      }
      normalizePixel(rr, gg, bb, out, plane, (size_t)y * pW + x);
    }
  }
  return need;
}

PDFO_EXPORT int pdfo_prep_det(const unsigned char* rgb, int w, int h,
                              float* out, int cap, int* pw, int* ph,
                              double* ratio) {
  pdfoClearError();
  try {
    return prepDetRect(rgb, w, h, 0, 0, w, h, gDetCap, out, cap, pw, ph,
                       ratio);
  } catch (const std::exception& e) {
    pdfoFail("pdfo_prep_det", e.what());
    return -7;
  } catch (...) {
    pdfoFail("pdfo_prep_det", "unknown exception");
    return -7;
  }
}

/* lot 478: the grid of the detector over one page. The reference
   never cuts a page: it bounds its LONG side ( max_side_limit, the
   4000 of the det yml ) and hands the whole image to the model, so
   an A4 at 300 dpi asks ONE inference of 2496 by 3520 pixels, 8.79
   megapixels. That input does not fit in the memory of the machine
   the lot 476 probe ran on ( 2496 by 2496, 6.23 megapixels, was
   refused: "ReorderInput ... bad allocation" ), so we cut the page,
   and we cut it where the text does not run: in BANDS of the full
   width, because a printed line is wide and flat. A band keeps a
   line whole as long as the line stands under the seam of 96
   pixels, and consecutive bands always share kTileOverlap, so every
   line shorter than the seam sits whole in at least one band. */
struct DetGrid {
  int ex; /* the width of a band, in pixels of the page */
  int ey; /* its height, in pixels of the page */
  int cols;
  int rows;
};

/* how many bands an axis wants: the first one covers its extent,
   every next one steps back by the seam, so the last one lands on
   the edge of the page */
int axisCount(int size, int extent) {
  if (size <= extent) return 1;
  const int step = extent - kTileOverlap;
  if (step <= 0) return 1;
  return (size - kTileOverlap + step - 1) / step;
}

/* the bands of an axis share their seams evenly: the first starts
   at 0, the last ends on the size, the ones between land at their
   share of what the extent leaves over */
int axisStart(int i, int n, int size, int extent) {
  if (n <= 1 || size <= extent) return 0;
  const int s = dartRound((double)i * (size - extent) / (n - 1));
  return clampInt(s, 0, size - extent);
}

int axisLen(int start, int size, int extent) {
  return clampInt(extent, 1, size - start);
}

/* lot 478: the two extents of one page, from the AREA of the cap and
   the width of the page. The width takes all the room the reference
   would give it ( the page, or the max_side_limit of 4000 ), the
   height takes what the area leaves of that width, rounded DOWN to
   a multiple of 32 so the detector never reads a band of black
   padding on its own height. Measured on the pages of the probe: an
   A4 at 300 dpi ( 2480 by 3507 ) answers 2480 by 960, one column
   and four bands, 9.5 megapixels instead of the 14.8 of the six
   square tiles, and the line of 1713 pixels of the invoice now sits
   in ONE band. */
static int axisExtent(int size) {
  /* the page keeps itself while the reference would keep it: its own
     size under the max_side_limit of 4000, or a sliver over it that
     no seam would ever separate ( a 4050 pixel page stays one piece,
     two pieces of 4000 would see 3040 pixels twice ) */
  if (size <= kDetLongLimit) return size;
  if (size - kDetLongLimit <= kTileOverlap) return size;
  /* a page wider or taller than the 4000 of the reference: its pieces
     share it EVENLY, they never each take the 4000. A 4960 pixel page
     would otherwise answer two bands of 4000 starting on the 0 and
     the 960, so 3040 of its pixels would land on the model twice,
     and a 600 dpi A4 costs 68 megapixels of inference instead of the
     44 of this rule ( 2528 pixels of band, 2 columns, 18 bands ) */
  long n = 2;
  while ((long)size + (long)(n - 1) * kTileOverlap >
         (long)n * kDetLongLimit) {
    n++;
  }
  long e = ((long)size + (long)(n - 1) * kTileOverlap + (n - 1)) / n;
  if (e > kDetLongLimit) e = kDetLongLimit;
  return (int)e;
}

DetGrid detGrid(int w, int h) {
  DetGrid g;
  /* A small physical page is read as ONE band. The decision uses the
     current page dimensions in points, never the original document page or
     the raster DPI. Other formats keep the measured area budget below. */
  if (pageAreaBelow90PercentA5(gPageWidthPt, gPageHeightPt)) {
    g.ex = w;
    g.ey = h;
    g.cols = 1;
    g.rows = 1;
    return g;
  }
  const long budget = (long)gDetCap * (long)gDetCap;
  g.ex = axisExtent(w);
  g.ey = axisExtent(h);
  if ((long)g.ex * (long)g.ey > budget) {
    long band = budget / (long)g.ex;
    band = (band / kDetMultiple) * kDetMultiple;
    if (band < kDetMinBand) band = kDetMinBand;
    if (band < (long)g.ey) g.ey = (int)band;
  }
  /* a sliver over the area keeps the page whole, the way a sliver
     over the 4000 of the side does: a 2480 by 1010 page would
     otherwise answer two bands that see 96 % of the same ink */
  if (h > g.ey && h - g.ey <= kTileOverlap) g.ey = h;
  g.cols = axisCount(w, g.ex);
  g.rows = axisCount(h, g.ey);
  return g;
}

/* the side the preparation must obey: every rectangle the grid hands
   over stands under it on both axes, so its ratio lands on 1.0 and
   the band reaches the model at the resolution of the page */
int gridSide(const DetGrid& g) { return g.ex > g.ey ? g.ex : g.ey; }

/* lot 425: the tiles OVERLAP by design ( 656 pixels on the width of
   a 300 dpi A4, 598 on its height ), so the words sitting on a seam
   answer in two or three tiles. The lot 424 tried to spot the twins
   by their centre and their size within ten pixels: it never matched,
   because two tiles disagree by tens of pixels on the ends of a wide
   line while covering 95 % of the same ink, and the page came back
   with the words of every seam twice ( the dialog of the 15/12 at
   20h31 reads "RUE RUE ARMAND ARMA NUMES"; 190 boxes on the invoice
   against 139 before the tiling, 348 on the contract against 228, and
   348 is 1.53 times 228, which is the share of the page two tiles
   cover at once ).
   This fix does not guess: every axis SPLITS the page at the middle
   of its seams, one cell per tile, half open intervals, the page
   partitioned. A box belongs to the tile whose cell holds its centre,
   so a word has exactly one owner and the text layer cannot carry it
   twice, whatever the two tiles answered. Measured on a 2480 by 3507
   page: two columns, one boundary at 1240; three rows, the boundaries
   at 1269 and 2238. lot 478 moves the extents the rule reads, never
   the rule: the same A4 at 300 dpi now answers ONE band column and
   four bands of 960 pixels, so the boundaries fall on the 904, the
   1751 and the 2599. */
int axisCellStart(int i, int n, int size, int extent) {
  if (i <= 0) return 0;
  const int seam =
      axisStart(i - 1, n, size, extent) + extent +
      axisStart(i, n, size, extent);
  return seam / 2;
}

int axisCellEnd(int i, int n, int size, int extent) {
  if (i >= n - 1) return size;
  const int seam =
      axisStart(i, n, size, extent) + extent +
      axisStart(i + 1, n, size, extent);
  return seam / 2;
}

/* the ink the two boxes share, in pixels of the page */
long boxIntersection(const PdfoBox& a, const PdfoBox& b) {
  const long ax2 = (long)a.x + a.w;
  const long ay2 = (long)a.y + a.h;
  const long bx2 = (long)b.x + b.w;
  const long by2 = (long)b.y + b.h;
  const long ix = (ax2 < bx2 ? ax2 : bx2) - (a.x > b.x ? a.x : b.x);
  const long iy = (ay2 < by2 ? ay2 : by2) - (a.y > b.y ? a.y : b.y);
  if (ix <= 0 || iy <= 0) return 0;
  return ix * iy;
}

/* the same ink twice: half of the union, or the bigger box swallowing
   the smaller one at the same height ( a line and one of its words ),
   never two lines of different heights ( a box the detector merged
   over two lines must not swallow the lines it covers ) */
bool sameInk(const PdfoBox& a, const PdfoBox& b) {
  const long inter = boxIntersection(a, b);
  if (inter <= 0) return false;
  const double sa = (double)a.w * a.h;
  const double sb = (double)b.w * b.h;
  const double uni = sa + sb - (double)inter;
  if (uni > 0.0 && (double)inter / uni >= kTileSameIou) return true;
  const double small = sa < sb ? sa : sb;
  if (small <= 0.0) return false;
  const double ratio =
      a.h > b.h ? (double)a.h / b.h : (double)b.h / a.h;
  return ratio <= kTileSameHeight && (double)inter / small >= kTileSwallow;
}

/* lot 426: two boxes sit on the same printed line when their
   vertical bands coincide at 70 % of the smaller height */
bool sameBand(const PdfoBox& a, const PdfoBox& b) {
  const int top = a.y > b.y ? a.y : b.y;
  const int bottom =
      (a.y + a.h) < (b.y + b.h) ? (a.y + a.h) : (b.y + b.h);
  const int common = bottom - top;
  if (common <= 0) return false;
  const int small = a.h < b.h ? a.h : b.h;
  if (small <= 0) return false;
  const double ratio = a.h > b.h ? (double)a.h / b.h : (double)b.h / a.h;
  if (ratio > kTileSameHeight) return false;
  return (double)common / small >= kTileBandShare;
}

/* the rectangle that covers both boxes, the sharper score of the two */
PdfoBox unionBox(const PdfoBox& a, const PdfoBox& b) {
  const int x0 = a.x < b.x ? a.x : b.x;
  const int y0 = a.y < b.y ? a.y : b.y;
  const int x1 = (a.x + a.w) > (b.x + b.w) ? (a.x + a.w) : (b.x + b.w);
  const int y1 = (a.y + a.h) > (b.y + b.h) ? (a.y + a.h) : (b.y + b.h);
  PdfoBox out;
  out.x = x0;
  out.y = y0;
  out.w = x1 - x0;
  out.h = y1 - y0;
  out.score = a.score > b.score ? a.score : b.score;
  return out;
}

/* the detection of the whole page, tile by tile: every tile lands
   on the detector at its own resolution, its ratio brings the
   boxes back to the pixels of the page ( the space the crops and
   the bands below have always walked ). Every box then goes to the
   cell of its centre, one owner and never two ( lot 425 ), and the
   copy the cell refuses still reaches the line it belongs to when
   that line answers elsewhere ( lot 477 ) */
int detectPage(const unsigned char* rgb, int w, int h, PdfoDetFn det,
               void* detCtx, std::vector<PdfoBox>* boxes) {
  /* lot 478: the grid of the page, bands of its full width, see
     detGrid above */
  const DetGrid grid = detGrid(w, h);
  const int cols = grid.cols;
  const int rows = grid.rows;
  const int side = gridSide(grid);
  /* lot 477: the boxes the cell rule refuses, the pass below reads
     them last. A tile that meets a line only at its own edge answers
     a box whose centre sits in the cell of the NEIGHBOUR, so the cell
     drops the only copy that carries the beginning of the line. */
  std::vector<PdfoBox> deferred;
  /* lot 478: one input and one box list for the whole page, reused
     band after band, never one allocation per band. Lot 481: the
     probability map is BORROWED from the runtime, so no vector of
     pW * pH floats coexists with its output and its activations.
     The memory of ONE inference is the input, the output of the
     runtime and its activations, never the number of bands. */
  std::vector<float> detIn;
  std::vector<PdfoBox> tileBoxes;
  for (int ty = 0; ty < rows; ty++) {
    for (int tx = 0; tx < cols; tx++) {
      const int x0 = axisStart(tx, cols, w, grid.ex);
      const int y0 = axisStart(ty, rows, h, grid.ey);
      const int tw = axisLen(x0, w, grid.ex);
      const int th = axisLen(y0, h, grid.ey);
      int pW = 0;
      int pH = 0;
      double ratio = 1.0;
      if (gPageTimingEnabled) gPageTiming.detectionTiles++;
      int detNeed = 0;
      {
        PdfoStageTimer timer(&PdfoPageTiming::detectionPreprocessUs);
        detNeed = prepDetRect(rgb, w, h, x0, y0, tw, th, side, nullptr, 0,
                              &pW, &pH, &ratio);
      }
      if (detNeed <= 0) return -2;
      detIn.resize((size_t)detNeed);
      {
        PdfoStageTimer timer(&PdfoPageTiming::detectionPreprocessUs);
        if (prepDetRect(rgb, w, h, x0, y0, tw, th, side, detIn.data(), detNeed,
                        &pW, &pH, &ratio) != detNeed) {
          return -2;
        }
      }
      const float* prob = nullptr;
      int probLength = 0;
      int mW = 0;
      int mH = 0;
      size_t probNeeded = 0;
      const bool probShape = pdfoTensorLength(pW, pH, 1, &probNeeded);
      int detCode = 0;
      {
        PdfoStageTimer timer(&PdfoPageTiming::detectionInferenceUs);
        detCode = det(detCtx, detIn.data(), pW, pH, &prob, &probLength, &mW,
                      &mH);
      }
      if (detCode != 0 || mW != pW || mH != pH || prob == nullptr ||
          !probShape || probLength < 0 ||
          (size_t)probLength != probNeeded) {
        return -3;
      }
      int boxNeed = 0;
      {
        PdfoStageTimer timer(&PdfoPageTiming::detectionPostprocessUs);
        boxNeed = pdfo_boxes_from_map_ex(prob, pW, pH, probLength, nullptr, 0);
      }
      if (boxNeed < 0) return -2;
      tileBoxes.resize((size_t)boxNeed);
      {
        PdfoStageTimer timer(&PdfoPageTiming::detectionPostprocessUs);
        if (boxNeed > 0 &&
            pdfo_boxes_from_map_ex(prob, pW, pH, probLength, tileBoxes.data(),
                                   boxNeed) != boxNeed) {
          return -2;
        }
      }
      /* lot 425: the cell of this tile, the half open rectangle the
         page gives it; a word belongs to the tile whose cell holds
         its centre, so a seam answers once whatever the two tiles
         saw */
      const int cellX0 = axisCellStart(tx, cols, w, grid.ex);
      const int cellX1 = axisCellEnd(tx, cols, w, grid.ex);
      const int cellY0 = axisCellStart(ty, rows, h, grid.ey);
      const int cellY1 = axisCellEnd(ty, rows, h, grid.ey);
      for (int bi = 0; bi < boxNeed; bi++) {
        const PdfoBox& b = tileBoxes[(size_t)bi];
        PdfoBox page;
        page.x = dartRound(b.x / ratio) + x0;
        page.y = dartRound(b.y / ratio) + y0;
        page.w = dartRound(b.w / ratio);
        page.h = dartRound(b.h / ratio);
        page.score = b.score;
        if (page.w <= 0 || page.h <= 0) continue;
        const int cx = page.x + page.w / 2;
        const int cy = page.y + page.h / 2;
        if (cx < cellX0 || cx >= cellX1 || cy < cellY0 || cy >= cellY1) {
          /* lot 477: the owner of the centre may be the tile that CUT
             this box. The copy is kept aside, the pass below merges it
             into the box of its line when one exists, and drops it the
             way the cell rule always dropped it when none does: the
             page never carries the ink twice either way. */
          deferred.push_back(page);
          continue;
        }
        bool twin = false;
        for (PdfoBox& kept : *boxes) {
          if (!sameInk(kept, page)) continue;
          if (page.score > kept.score) kept = page;
          twin = true;
          break;
        }
        if (!twin) boxes->push_back(page);
      }
    }
  }
  /* lot 477: a box the cell refused goes back to the line it belongs
     to. The first measure of the lot 476 read the invoice of the
     12/01/19 ( 2480 by 3503 pixels, 300 dpi, cap 1568 ) and showed
     where the cell rule bites: two columns, the second tile starting
     on the 912, three rows starting on the 0, the 970 and the 1939,
     the cells ending on the 1240, the 1269 and the 2238. The line
     "Notre technicien effectuera le metre le 28/01/19 entre 09:00 et
     11:00" runs from the 196 to the 1909, the line "Metre valable
     pour une installation effectuee par nos soins" from the 199 to
     the 1686: neither fits in the 1568 of a tile, so the tile of the
     column 0 answers the beginning of the line and the tile of the
     column 1 answers the end of it, and the two copies carry their
     centre inside the cell of the column 1. The cell kept the end of
     the line and threw the beginning away: the dialog read "e metre
     le 28/01/19 entre 09:00 et 11:00" and "lation effectuee par nos
     soins", seven words of the layer lost and one word mutilated,
     measured at 311 words of the 350 of the layer before this pass.
     The two copies of one line share the band and the ink: the union
     of them carries the line whole and the rec reads it ONCE. A box
     the cell refused with no partner is still dropped the way the
     cell rule always dropped it: nothing of the page enters twice. */
  PdfoPageClock::time_point detectionPostStarted;
  if (gPageTimingEnabled) detectionPostStarted = PdfoPageClock::now();
  for (const PdfoBox& lost : deferred) {
    for (PdfoBox& kept : *boxes) {
      if (!sameBand(kept, lost)) continue;
      if (boxIntersection(kept, lost) <= 0) continue;
      kept = unionBox(kept, lost);
      break;
    }
  }
  /* lot 426: the same printed line answered twice, each tile cutting
     it at its own place, leaves two PARTIAL boxes whose centres fall
     in two cells and whose halves cover a third of each other: the
     cell of a centre and the union of the lot 425 see neither. They
     overlap, they sit on the same band, so they are one line and
     their union is the box. The sweep restarts on every merge, the
     union may catch a box the first pass had left behind. */
  bool again = true;
  while (again) {
    again = false;
    for (std::vector<PdfoBox>::iterator i = boxes->begin();
         i != boxes->end() && !again; ++i) {
      for (std::vector<PdfoBox>::iterator j = i + 1; j != boxes->end();
           ++j) {
        if (!sameBand(*i, *j)) continue;
        if (boxIntersection(*i, *j) <= 0) continue;
        *i = unionBox(*i, *j);
        boxes->erase(j);
        again = true;
        break;
      }
    }
  }
  /* the tiles answer tile after tile, the text layer reads the page
     top to bottom and left to right ( lot 425 ) */
  sortReadingOrder(*boxes);
  if (gPageTimingEnabled) {
    gPageTiming.detectionPostprocessUs +=
        pdfoPageElapsedUs(detectionPostStarted);
    gPageTiming.detectionBoxes = static_cast<int>(boxes->size());
  }
  return 0;
}
