/* Lot 426: the page the stage really shows. The mature readers
   never ask the scroll position where the user stands, they ask
   every page how much of ITSELF it shows: the page with the
   greatest ratio wins, and a page the viewport never meets answers
   nothing. A page taller than the window still wins with the slice
   of it the eye reads, which is what the other software does and
   what Olivier asked for.
   Lot 427: the tie of several pages ( a spread read whole, three
   pages of a row at a zoomed out view ) answers the page whose
   CENTRE sits nearest the centre of the window, the one the eye
   holds; the pages of a facing pair are equally near, the first of
   the list keeps that seat, the reading order of the stage ( the
   left page of a spread reads first in LTR ). The old road always
   answered the first, so a row of three named the left one even
   when the user read the middle one.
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
/// greatest, -1 when the window meets none of them. A tie answers
/// the page whose centre sits nearest the centre of the window,
/// the one the eye holds; two pages equally near ( a facing pair )
/// answer the FIRST page of the list, the order of the stage (
/// the left page of a spread, the top of a column ).
int mostVisiblePage(List<Rect> pages, Rect viewport) {
  final middle = viewport.center;
  var best = -1;
  var bestRatio = 0.0;
  var bestGap = double.infinity;
  for (var i = 0; i < pages.length; i++) {
    final ratio = shownRatio(pages[i], viewport);
    /* a page the window never meets answers nothing, the eye holds
       no slice of it */
    if (ratio <= 0) continue;
    /* how far the middle of that page sits from the middle of the
       window: the seat of the tie */
    final gap = (pages[i].center - middle).distance;
    /* a greater ratio wins outright; the hair of 1e-9 keeps the
       floating noise of two equal slices from deciding alone */
    if (best < 0 ||
        ratio > bestRatio + 1e-9 ||
        (ratio >= bestRatio - 1e-9 && gap < bestGap - 1e-6)) {
      best = i;
      bestRatio = ratio;
      bestGap = gap;
    }
  }
  return best;
}
