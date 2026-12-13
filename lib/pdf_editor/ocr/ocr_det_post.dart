/* Lot 335: the post-processing of the PP-OCRv6 detection model,
   pure Dart: the probability map binarizes, the connected
   components answer their boxes, the unclip grows them and the
   reading order sorts them. SPDX-License-Identifier: MIT. */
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

  /// The mean probability of the component.
  final double score;
}

/// Expands the box by unclipRatio * area / perimeter, the
/// rectangle walk of the Vatti offset, and clamps it to the map.
DetBox unclipBox(DetBox b, int mapW, int mapH,
    {double unclipRatio = ppocrv6DetUnclipRatio}) {
  final area = b.w * b.h;
  final perimeter = 2 * (b.w + b.h);
  if (perimeter <= 0) return b;
  final d = area * unclipRatio / perimeter;
  final x = (b.x - d / 2).floor().clamp(0, mapW - 1);
  final y = (b.y - d / 2).floor().clamp(0, mapH - 1);
  final x2 = (b.x + b.w + d / 2).ceil().clamp(1, mapW);
  final y2 = (b.y + b.h + d / 2).ceil().clamp(1, mapH);
  return DetBox(x, y, x2 - x, y2 - y, b.score);
}

/// The connected components of the binarized map answer their
/// boxes: threshold, flood fill, per-component mean score, the
/// small ones drop out, the survivors grow by the unclip and
/// land in reading order.
List<DetBox> boxesFromProbMap(Float32List map, int w, int h,
    {double threshold = ppocrv6DetThreshold,
    double boxThreshold = ppocrv6DetBoxThreshold,
    int minSide = ppocrv6DetMinSide,
    double unclipRatio = ppocrv6DetUnclipRatio}) {
  final seen = Uint8List(w * h);
  final out = <DetBox>[];
  final stack = <int>[];
  for (var y0 = 0; y0 < h; y0++) {
    for (var x0 = 0; x0 < w; x0++) {
      final s0 = y0 * w + x0;
      if (seen[s0] == 1 || map[s0] < threshold) continue;
      stack
        ..clear()
        ..add(s0);
      seen[s0] = 1;
      var minX = x0, maxX = x0, minY = y0, maxY = y0, count = 0;
      var sum = 0.0;
      while (stack.isNotEmpty) {
        final s = stack.removeLast();
        final x = s % w;
        final y = s ~/ w;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        count++;
        sum += map[s];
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
      final bw = maxX - minX + 1;
      final bh = maxY - minY + 1;
      if (bw < minSide || bh < minSide) continue;
      final score = sum / count;
      if (score < boxThreshold) continue;
      out.add(unclipBox(DetBox(minX, minY, bw, bh, score), w, h,
          unclipRatio: unclipRatio));
    }
  }
  return sortReadingOrder(out);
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
      final ly = line.first.y;
      final lh = line.first.h;
      if (b.y < ly + lh && b.y + b.h > ly) {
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
