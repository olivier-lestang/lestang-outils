/* Lot 335: the post-processing of the PP-OCRv6 detection model,
   pure Dart: the probability map binarizes, the connected
   components answer their boxes, the unclip grows them and the
   reading order sorts them. Lot 398: one component answers one
   box per text line, the thin rows cut the bands and the wide
   gaps cut the chunks of a band. SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'ppocrv6.dart';

/// One detected text box, in the coordinates of the probability
/// map, grown by the unclip.
class DetBox {
  DetBox(this.x, this.y, this.w, this.h, this.score);

  /// The left edge.
  final int x;

  /// The top edge.
  final int y;

  /// The width.
  final int w;

  /// The height.
  final int h;

  /// The mean probability of the chunk.
  final double score;
}

/// Expands the box by unclipRatio * area / perimeter on EVERY
/// side, the pyclipper semantics of the DBPostProcess of the
/// reference, and clamps it to the map. The d / 2 of the lot 335
/// halved the offset: the boxes left the ascenders and the ends
/// of their lines on the page, the recognition head read charpie
/// ( the walk of the lot 398 ).
DetBox unclipBox(DetBox b, int mapW, int mapH,
    {double unclipRatio = ppocrv6DetUnclipRatio}) {
  final area = b.w * b.h;
  final perimeter = 2 * (b.w + b.h);
  if (perimeter <= 0) return b;
  final d = area * unclipRatio / perimeter;
  final x = (b.x - d).floor().clamp(0, mapW - 1);
  final y = (b.y - d).floor().clamp(0, mapH - 1);
  final x2 = (b.x + b.w + d).ceil().clamp(1, mapW);
  final y2 = (b.y + b.h + d).ceil().clamp(1, mapH);
  return DetBox(x, y, x2 - x, y2 - y, b.score);
}

/// The connected components of the binarized map answer their
/// boxes: threshold, flood fill, then one box per text line of
/// every component ( lot 398: the thin rows cut the bands, the
/// wide gaps cut the chunks of a band ), the small chunks drop
/// out, the survivors grow by the unclip and land in reading
/// order.
List<DetBox> boxesFromProbMap(Float32List map, int w, int h,
    {double threshold = ppocrv6DetThreshold,
    double boxThreshold = ppocrv6DetBoxThreshold,
    int minSide = ppocrv6DetMinSide,
    double unclipRatio = ppocrv6DetUnclipRatio,
    double thinRowRatio = ppocrv6DetThinRowRatio,
    double colGapRatio = ppocrv6DetColGapRatio}) {
  final seen = Uint8List(w * h);
  final out = <DetBox>[];
  final stack = <int>[];
  final pixels = <int>[];
  for (var y0 = 0; y0 < h; y0++) {
    for (var x0 = 0; x0 < w; x0++) {
      final s0 = y0 * w + x0;
      if (seen[s0] == 1 || map[s0] < threshold) continue;
      stack
        ..clear()
        ..add(s0);
      seen[s0] = 1;
      pixels.clear();
      while (stack.isNotEmpty) {
        final s = stack.removeLast();
        pixels.add(s);
        final x = s % w;
        final y = s ~/ w;
        if (x > 0 && seen[s - 1] == 0 && map[s - 1] >= threshold) {
          seen[s - 1] = 1;
          stack.add(s - 1);
        }
        if (x < w - 1 && seen[s + 1] == 0 && map[s + 1] >= threshold) {
          seen[s + 1] = 1;
          stack.add(s + 1);
        }
        if (y > 0 && seen[s - w] == 0 && map[s - w] >= threshold) {
          seen[s - w] = 1;
          stack.add(s - w);
        }
        if (y < h - 1 && seen[s + w] == 0 && map[s + w] >= threshold) {
          seen[s + w] = 1;
          stack.add(s + w);
        }
      }
      out.addAll(_componentBoxes(pixels, map, w, h,
          boxThreshold: boxThreshold,
          minSide: minSide,
          unclipRatio: unclipRatio,
          thinRowRatio: thinRowRatio,
          colGapRatio: colGapRatio));
    }
  }
  return sortReadingOrder(out);
}

/// One connected component answers one box per text line: the
/// rows thinner than [thinRowRatio] of the fullest row cut the
/// bands ( a stem or a bleed of the map never glues two lines ),
/// a column gap of [colGapRatio] times the height of the band
/// cuts its chunks ( the columns of a table answer their own
/// boxes ). Every chunk answers its own rectangle, its mean
/// score and its unclip.
List<DetBox> _componentBoxes(List<int> pixels, Float32List map, int w, int h,
    {required double boxThreshold,
    required int minSide,
    required double unclipRatio,
    required double thinRowRatio,
    required double colGapRatio}) {
  final rowCount = List<int>.filled(h, 0);
  var maxRow = 0;
  for (final s in pixels) {
    final y = s ~/ w;
    rowCount[y]++;
    if (rowCount[y] > maxRow) maxRow = rowCount[y];
  }
  if (maxRow <= 0) return const [];
  final thinCut = (maxRow * thinRowRatio).ceil();
  final bands = <int>[];
  for (var y = 0; y < h; y++) {
    if (rowCount[y] < thinCut) continue;
    var y2 = y;
    while (y2 + 1 < h && rowCount[y2 + 1] >= thinCut) {
      y2++;
    }
    bands
      ..add(y)
      ..add(y2 + 1);
    y = y2;
  }
  final out = <DetBox>[];
  final bandPixels = <int>[];
  for (var b = 0; b < bands.length; b += 2) {
    final by0 = bands[b];
    final by1 = bands[b + 1];
    bandPixels.clear();
    for (final s in pixels) {
      final y = s ~/ w;
      if (y >= by0 && y < by1) bandPixels.add(s);
    }
    if (bandPixels.isEmpty) continue;
    final colCount = List<int>.filled(w, 0);
    for (final s in bandPixels) {
      colCount[s % w]++;
    }
    final gapCut = ((by1 - by0) * colGapRatio).round();
    var x = 0;
    while (x < w) {
      if (colCount[x] <= 0) {
        x++;
        continue;
      }
      var last = x;
      var scan = x;
      while (scan + 1 < w) {
        scan++;
        if (colCount[scan] > 0) {
          last = scan;
        } else if (scan - last >= gapCut) {
          break;
        }
      }
      final cx = x;
      x = last + 1;
      var minY = by1, maxY = by0, count = 0;
      var sum = 0.0;
      for (final s in bandPixels) {
        final px = s % w;
        if (px < cx || px > last) continue;
        final py = s ~/ w;
        if (py < minY) minY = py;
        if (py > maxY) maxY = py;
        count++;
        sum += map[s];
      }
      if (count <= 0) continue;
      final cw = last - cx + 1;
      final ch = maxY - minY + 1;
      if (cw < minSide || ch < minSide) continue;
      final score = sum / count;
      if (score < boxThreshold) continue;
      out.add(unclipBox(DetBox(cx, minY, cw, ch, score), w, h,
          unclipRatio: unclipRatio));
    }
  }
  return out;
}

/// Groups the boxes into lines by vertical overlap and sorts the
/// lines top to bottom, the boxes of a line left to right.
List<DetBox> sortReadingOrder(List<DetBox> boxes) {
  final sorted = [...boxes]
    ..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
  final lines = <List<DetBox>>[];
  for (final b in sorted) {
    var placed = false;
    for (final line in lines) {
      /* lot 398: the unclipped boxes overlap their neighbours, a
         line groups by the CENTER of the box, the top edge of a
         tall box never joins the line above */
      final ly = line.first.y;
      final lh = line.first.h;
      final cy = b.y + b.h / 2;
      if (cy >= ly && cy <= ly + lh) {
        line.add(b);
        placed = true;
        break;
      }
    }
    if (!placed) lines.add([b]);
  }
  lines.sort((a, b) => a.first.y.compareTo(b.first.y));
  final out = <DetBox>[];
  for (final line in lines) {
    line.sort((a, b) => a.x.compareTo(b.x));
    out.addAll(line);
  }
  return out;
}
