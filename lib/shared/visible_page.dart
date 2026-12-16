/* Lot 426: the page the stage really shows. The mature readers
   never ask the scroll position where the user stands, they ask
   every page how much of ITSELF it shows: the page with the
   greatest ratio wins, the ties answer the first one of the list
   ( the left page of a spread reads first in LTR ), and a page
   the viewport never meets answers nothing. A page taller than
   the window still wins with the slice of it the eye reads, which
   is what the other software does and what Olivier asked for.
   Pure geometry, no widget and no controller: the viewer measures
   its pages and its window, this file ranks them, the tests walk
   the corners without a page tree.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' show Rect;

/// How much of [page] the [viewport] shows: 0 when the two never
/// meet, the ratio of the two surfaces otherwise ( 1 for a page
/// the window shows whole whatever the margins around it ).
double shownRatio(Rect page, Rect viewport) {
  final w = page.width;
  final h = page.height;
  if (w <= 0 || h <= 0) return 0;
  final inter = page.intersect(viewport);
  /* the intersection of two rects that never meet comes back with
     a negative side, the guard answers the plain zero */
  if (inter.width <= 0 || inter.height <= 0) return 0;
  return (inter.width * inter.height) / (w * h);
}

/// The index of the page whose ratio of itself shown is the
/// greatest, -1 when the window meets none of them. The ties
/// answer the FIRST page of the list, the order of the stage
/// ( the left page of a spread, the top of a column ).
int mostVisiblePage(List<Rect> pages, Rect viewport) {
  var best = -1;
  var bestRatio = 0.0;
  for (var i = 0; i < pages.length; i++) {
    final ratio = shownRatio(pages[i], viewport);
    /* the hair keeps the floating noise of two equal halves from
       stealing the seat of the page that reads first */
    if (ratio > bestRatio + 1e-9) {
      best = i;
      bestRatio = ratio;
    }
  }
  return best;
}
