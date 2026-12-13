/* The anti-overlap lanes of the public transport lines ( lot 293 ).
   Like the web site ( Google Drive, carte-union.js ): one line draws
   once, in its own colour, but two lines that share exactly the same
   segment must not paint on top of each other, the shared segment
   splits into parallel lanes, offset perpendicular to the track.
   The web stores the nearby tracks already offset in its source data;
   the app keeps one geometry per segment in the base, so the lanes are
   computed here: the segments with an identical geometry ( the same
   points, in any order, rounded to `precision` decimals ) form a group,
   each member gets a rank by label inside its group, and its lane
   offset is the rank spread symmetrically around zero, in units of
   laneStep. The offset itself is applied at draw time ( the geometry is
   cached across zooms, the on-screen lane step is not ).
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:ui' show Offset, Path;

/* the canonical signature of a polyline: its rounded points sorted, so
   that a segment drawn in both directions signs the same */
String laneSignature(List<List<double>> line, {int precision = 7}) {
  final pts = [
    for (final p in line)
      '${p[0].toStringAsFixed(precision)},${p[1].toStringAsFixed(precision)}'
  ]..sort();
  return pts.join(';');
}

/* one lane offset per polyline, in units of the lane step: 0 for a
   segment no other line shares, otherwise rank - ( n - 1 ) / 2 inside
   the group of identical segments ( the ranks follow the labels, so the
   result is stable from one build to the next ) */
List<double> laneOffsets(
  List<List<List<double>>> lines,
  List<String> labels, {
  int precision = 7,
}) {
  final groups = <String, List<int>>{};
  for (var i = 0; i < lines.length; i++) {
    groups
        .putIfAbsent(laneSignature(lines[i], precision: precision), () => [])
        .add(i);
  }
  final out = List<double>.filled(lines.length, 0.0);
  for (final members in groups.values) {
    if (members.length < 2) continue;
    final ordered = [...members]
      ..sort((a, b) => labels[a].compareTo(labels[b]));
    final n = ordered.length;
    for (var rank = 0; rank < n; rank++) {
      out[ordered[rank]] = rank - (n - 1) / 2;
    }
  }
  return out;
}

/* the lane-shifted copy of a plane polyline: every vertex moves along
   the averaged normal of its two adjacent segments by
   factor * stepPlane ( stepPlane is the on-screen lane step divided by
   the zoom, like the stroke width ). The point order is canonicalised
   first, so two lines sharing the same segment, even drawn in opposite
   directions, shift to opposite sides consistently. */
Path lanePath(List<Offset> pts, double factor, double stepPlane,
    {bool close = false}) {
  final p = Path();
  if (pts.isEmpty) return p;
  if (factor == 0 || pts.length < 2) {
    p.moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      p.lineTo(pts[i].dx, pts[i].dy);
    }
    if (close) p.close();
    return p;
  }
  var work = pts;
  final first = pts.first, last = pts.last;
  if (first.dx > last.dx || (first.dx == last.dx && first.dy > last.dy)) {
    work = pts.reversed.toList();
  }
  final shifted = <Offset>[];
  for (var i = 0; i < work.length; i++) {
    final prev = work[i == 0 ? 0 : i - 1];
    final next = work[i == work.length - 1 ? work.length - 1 : i + 1];
    var dx = next.dx - prev.dx, dy = next.dy - prev.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len > 0) {
      dx /= len;
      dy /= len;
    }
    shifted.add(Offset(
        work[i].dx - dy * factor * stepPlane,
        work[i].dy + dx * factor * stepPlane));
  }
  p.moveTo(shifted.first.dx, shifted.first.dy);
  for (var i = 1; i < shifted.length; i++) {
    p.lineTo(shifted[i].dx, shifted[i].dy);
  }
  if (close) p.close();
  return p;
}
