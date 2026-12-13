/* The anti-overlap lanes of the public transport lines ( lot 293,
   rewritten per segment in lot 296 ).
   Like the web site ( Google Drive ): two lines that walk the same
   track must not paint on top of each other, the shared stretch
   splits into parallel lanes, offset perpendicular to the track.
   The whole line, never only a branch, walks through here: the RER A
   and the transilien L share the branch of Cergy alone, their full
   polylines never match, the per-feature comparison of the lot 293
   found nothing there. Every two-point segment whose exact geometry
   ( the same points, any direction, rounded to `precision` decimals )
   belongs to another line joins a group, the group ranks its lines
   by label and spreads them symmetrically around zero, in units of
   the on-screen lane step. The offset itself is applied at draw time
   ( the geometry is cached across zooms, the lane step is not ).
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:ui' show Offset, Path;

/* one stretch of a feature and its lane offset in units of the lane
   step: the run covers the points [from, to), the factor 0 keeps the
   centre lane */
class LaneRun {
  final int from, to;
  final double factor;
  const LaneRun(this.from, this.to, this.factor);
  /* the tests read the runs, two runs of the same stretch and the
     same lane answer equal whatever their instance */
  @override
  bool operator ==(Object other) =>
      other is LaneRun &&
      other.from == from &&
      other.to == to &&
      other.factor == factor;
  @override
  int get hashCode => Object.hash(from, to, factor);
  @override
  String toString() => 'LaneRun($from, $to, $factor)';
}

/* the canonical signature of a two-point segment: the endpoints sort,
   so a track stored in both directions signs the same */
String _segmentSignature(List<double> a, List<double> b, int precision) {
  final sa =
      '${a[0].toStringAsFixed(precision)},${a[1].toStringAsFixed(precision)}';
  final sb =
      '${b[0].toStringAsFixed(precision)},${b[1].toStringAsFixed(precision)}';
  return sa.compareTo(sb) <= 0 ? '$sa;$sb' : '$sb;$sa';
}

/* the lane runs of every feature: one entry per feature, the runs
   partition its points. A segment no other line shares stays on the
   centre lane ( factor 0 ), a shared one takes the rank of its line
   inside the group of the sharing lines ( the ranks follow the
   labels, so the result is stable from one build to the next ); two
   entries of the same line never offset one another. */
List<List<LaneRun>> laneRunsOf(
  List<List<List<double>>> lines,
  List<String> labels, {
  int precision = 7,
}) {
  /* the factor of every segment of every feature, 0 by default */
  final segFactors = List.generate(lines.length,
      (i) => List<double>.filled(lines[i].length - 1, 0.0, growable: false));
  /* segment signature -> the ( feature, segment ) pairs that draw it */
  final groups = <String, List<List<int>>>{};
  for (var i = 0; i < lines.length; i++) {
    final pts = lines[i];
    for (var j = 0; j + 1 < pts.length; j++) {
      groups
          .putIfAbsent(
              _segmentSignature(pts[j], pts[j + 1], precision), () => [])
          .add([i, j]);
    }
  }
  for (final members in groups.values) {
    if (members.length < 2) continue;
    final names = <String>{for (final m in members) labels[m[0]]};
    if (names.length < 2) continue;
    final ordered = names.toList()..sort();
    final n = ordered.length;
    for (var rank = 0; rank < n; rank++) {
      final factor = rank - (n - 1) / 2;
      for (final m in members) {
        if (labels[m[0]] == ordered[rank]) segFactors[m[0]][m[1]] = factor;
      }
    }
  }
  /* the consecutive segments of one factor melt into one run, the
     neighbour runs share their boundary point so the line stays
     continuous where the lane begins and ends */
  final out = <List<LaneRun>>[];
  for (var i = 0; i < lines.length; i++) {
    final f = segFactors[i];
    final runs = <LaneRun>[];
    var start = 0;
    for (var j = 1; j < f.length; j++) {
      if (f[j] != f[start]) {
        runs.add(LaneRun(start, j + 1, f[start]));
        start = j;
      }
    }
    if (f.isNotEmpty) runs.add(LaneRun(start, f.length + 1, f[start]));
    out.add(runs);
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