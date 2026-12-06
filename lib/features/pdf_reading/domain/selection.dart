/* The selection of the text of a page ( lot 238 ): the inverse of
   the display conversion of text_search.dart, the hit test of the
   words and the span of the selection, pure and tested. The rects
   stay in PDF page coordinates ( y up ) like the words of
   page_text.dart.
   SPDX-License-Identifier: MIT. */
import 'page_text.dart';

/// One point of the display frame ( y down, the page turned by
/// [quarterTurns] clockwise ) back to the PDF frame ( y up ): the
/// inverse of baseToDisplay plus the flip of the y axis.
List<double> displayPointToPdf(double dx, double dy, int quarterTurns,
    double baseW, double baseH, double dispW, double dispH) {
  double bx, by;
  switch (quarterTurns % 4) {
    case 1:
      bx = dy;
      by = dispW - dx;
      break;
    case 2:
      bx = dispW - dx;
      by = dispH - dy;
      break;
    case 3:
      bx = dispH - dy;
      by = dx;
      break;
    default:
      bx = dx;
      by = dy;
  }
  return [bx, baseH - by];
}

/// One rect of the display frame back to the PDF frame ( the
/// [ left, top, right, bottom ] y up of the worker ): the inverse of
/// pdfRectToDisplay.
List<double> displayRectToPdf(List<double> r, int quarterTurns,
    double baseW, double baseH, double dispW, double dispH) {
  final p1 = displayPointToPdf(
      r[0], r[1], quarterTurns, baseW, baseH, dispW, dispH);
  final p2 = displayPointToPdf(
      r[2], r[3], quarterTurns, baseW, baseH, dispW, dispH);
  final l = p1[0] < p2[0] ? p1[0] : p2[0];
  final rr = p1[0] > p2[0] ? p1[0] : p2[0];
  final t = p1[1] > p2[1] ? p1[1] : p2[1];
  final b = p1[1] < p2[1] ? p1[1] : p2[1];
  return [l, t, rr, b];
}

/// The index of the word whose rect holds [px], [py] ( PDF
/// coordinates, y up ), the rects grow of [slop] points so a finger
/// on the edge still hits: the nearest center wins, -1 when no word
/// is near.
int hitWordIndex(List<TextWord> words, double px, double py,
    {double slop = 3}) {
  var best = -1;
  var bestD = double.infinity;
  for (var i = 0; i < words.length; i++) {
    final r = words[i].rect;
    if (px < r[0] - slop || px > r[2] + slop) continue;
    if (py > r[1] + slop || py < r[3] - slop) continue;
    final cx = (r[0] + r[2]) / 2;
    final cy = (r[1] + r[3]) / 2;
    final d = (px - cx) * (px - cx) + (py - cy) * (py - cy);
    if (d < bestD) {
      bestD = d;
      best = i;
    }
  }
  return best;
}

/// The span of the selection: the indices of the anchor word and of
/// the extent word inside the word list of the page.
class TextSelection {
  final int anchor;
  final int extent;
  const TextSelection(this.anchor, this.extent);
  int get lo => anchor < extent ? anchor : extent;
  int get hi => anchor < extent ? extent : anchor;
  bool get isEmpty => anchor < 0 || extent < 0;
}

/// The words of the span, in the reading order.
List<TextWord> spanWords(List<TextWord> words, TextSelection sel) {
  if (sel.isEmpty || words.isEmpty) return const [];
  final lo = sel.lo.clamp(0, words.length - 1);
  final hi = sel.hi.clamp(0, words.length - 1);
  return words.sublist(lo, hi + 1);
}

/// The text of the span: the words of one line join with a space,
/// the lines separate with a newline ( the line index of the words
/// of page_text.dart ).
String spanText(List<TextWord> span) {
  if (span.isEmpty) return '';
  final buf = StringBuffer();
  var line = span.first.line;
  for (final w in span) {
    if (w.line != line) {
      buf.write('\n');
      line = w.line;
    } else if (buf.isNotEmpty && !buf.toString().endsWith('\n')) {
      buf.write(' ');
    }
    buf.write(w.text);
  }
  return buf.toString();
}

/// The union rect of every line of the span ( PDF coordinates,
/// y up ): the rects a highlight annotation draws, one annotation
/// per line ( lot 239 ).
List<List<double>> spanLineRects(List<TextWord> span) {
  final byLine = <int, List<double>>{};
  for (final w in span) {
    final r = w.rect;
    final cur = byLine[w.line];
    if (cur == null) {
      byLine[w.line] = [r[0], r[1], r[2], r[3]];
    } else {
      if (r[0] < cur[0]) cur[0] = r[0];
      if (r[1] > cur[1]) cur[1] = r[1];
      if (r[2] > cur[2]) cur[2] = r[2];
      if (r[3] < cur[3]) cur[3] = r[3];
    }
  }
  final lines = [...byLine.keys]..sort();
  return [for (final l in lines) byLine[l]!];
}
