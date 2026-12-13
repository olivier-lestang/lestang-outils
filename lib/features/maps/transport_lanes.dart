/* The anti-overlap lanes of the public transport lines ( lots 293 and
   296 ). Like the web site ( Google Drive, carte-union.js ): one line
   draws once, in its own colour, but two lines that share the same
   track must not paint on top of each other, the shared stretch
   splits into parallel lanes, offset perpendicular to the track.
   The web stores the nearby tracks already offset in its source
   data; the app keeps one geometry per line in the base, so the
   lanes are computed here. The lot 293 grouped whole identical
   polylines, but the base stores every line as a single polyline,
   so two lines that share a stretch between two stations never own
   the same whole geometry and kept painting on top of each other
   ( the m8 and the m9 between Opera and Bonne Nouvelle, the RER A
   and the line L between Cergy and Houilles ): the lot 296 groups
   EDGE BY EDGE. An edge ( a pair of consecutive vertices, rounded
   to `precision` decimals, in canonical order so a stretch drawn in
   both directions signs the same ) shared by at least two distinct
   labels forms a group, each label gets a rank inside its group, and
   the factor of its edges is the rank spread symmetrically around
   zero, in units of laneStep. The offset itself is applied at draw
   time ( the geometry is cached across zooms, the on-screen lane
   step is not ): the shift of a vertex averages the offsets of its
   two adjacent edges, each along the normal of its canonical
   direction, so a lane flares smoothly out of a shared stretch at
   its ends and two lines that follow a stretch in opposite
   directions still part to opposite sides.
   SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:ui' show Offset, Path;

/* the canonical signature of one edge: its two rounded vertices in
   sorted order, so that a stretch drawn in both directions signs the
   same */
String laneEdgeSignature(List<double> a, List<double> b,
    {int precision = 7}) {
  var p = a, q = b;
  if (q[0] < p[0] || (q[0] == p[0] && q[1] < p[1])) {
    p = b;
    q = a;
  }
  return '${p[0].toStringAsFixed(precision)},${p[1].toStringAsFixed(precision)}'
      ';${q[0].toStringAsFixed(precision)},${q[1].toStringAsFixed(precision)}';
}

/* the lane factor of every edge of every polyline, in units of the
   lane step: 0 for an edge no other line shares, otherwise the rank
   of the label inside the group of the edges that share the same two
   vertices, spread symmetrically around zero ( the ranks follow the
   labels, so the result is stable from one build to the next; a
   group that carries one label only stays plain: a line never parts
   from its own track, and the features of one line that the base
   splits at its '&' markers keep the same label ) */
List<List<double>> laneEdgeOffsets(
  List<List<List<double>>> lines,
  List<String> labels, {
  int precision = 7,
}) {
  /* the members of a group, flat feature and edge indexes: the
     signature of every edge lands in its group */
  final groups = <String, List<int>>{};
  for (var i = 0; i < lines.length; i++) {
    final pts = lines[i];
    for (var j = 0; j + 1 < pts.length; j++) {
      final g = groups.putIfAbsent(
          laneEdgeSignature(pts[j], pts[j + 1], precision: precision),
          () => <int>[]);
      g.add(i);
      g.add(j);
    }
  }
  final out = <List<double>>[
    for (final pts in lines)
      List<double>.filled(pts.length > 1 ? pts.length - 1 : 0, 0.0)
  ];
  for (final members in groups.values) {
    /* the distinct labels of the group, the ranks follow their order;
       a group answers when at least two of them meet there */
    final ordered = <String>[];
    for (var k = 0; k < members.length; k += 2) {
      final label = labels[members[k]];
      if (!ordered.contains(label)) ordered.add(label);
    }
    if (ordered.length < 2) continue;
    ordered.sort();
    final n = ordered.length;
    for (var k = 0; k < members.length; k += 2) {
      final i = members[k];
      out[i][members[k + 1]] = ordered.indexOf(labels[i]) - (n - 1) / 2;
    }
  }
  return out;
}

/* the plane normal of an edge, on the left of its canonical
   direction: two lines that share the edge, even drawn in opposite
   directions, read the same normal and part to opposite sides
   through their symmetric factors */
Offset laneEdgeNormal(Offset a, Offset b) {
  var u = a, v = b;
  if (v.dx < u.dx || (v.dx == u.dx && v.dy < u.dy)) {
    u = b;
    v = a;
  }
  var dx = v.dx - u.dx, dy = v.dy - u.dy;
  final len = math.sqrt(dx * dx + dy * dy);
  if (len > 0) {
    dx /= len;
    dy /= len;
  }
  return Offset(-dy, dx);
}

/* the lane-shifted copy of a plane polyline: the offset of a vertex
   is the average of the offsets of its two adjacent edges, each one
   its factor along the canonical normal of the edge, times
   stepPlane ( stepPlane is the on-screen lane step divided by the
   zoom, like the stroke width ). An edge that no other line shares
   carries the factor 0, so a lane flares smoothly out of a shared
   stretch at its ends; the ends of the polyline itself take the
   full offset of their single edge. */
Path laneEdgePath(List<Offset> pts, List<double> edgeFactors,
    double stepPlane,
    {bool close = false}) {
  final p = Path();
  if (pts.isEmpty) return p;
  /* the plain copy when the feature carries no shared edge ( or no
     factor at all ) */
  var plain = pts.length < 2 || edgeFactors.length < pts.length - 1;
  if (!plain) {
    var shared = false;
    for (final f in edgeFactors) {
      if (f != 0) {
        shared = true;
        break;
      }
    }
    plain = !shared;
  }
  if (plain) {
    p.moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      p.lineTo(pts[i].dx, pts[i].dy);
    }
    if (close) p.close();
    return p;
  }
  final shifted = <Offset>[];
  for (var i = 0; i < pts.length; i++) {
    /* the offsets of the two adjacent edges, averaged below */
    var dx = 0.0, dy = 0.0;
    var used = 0;
    for (final e in [i > 0 ? i - 1 : -1, i + 1 < pts.length ? i : -1]) {
      if (e < 0) continue;
      final f = e < edgeFactors.length ? edgeFactors[e] : 0.0;
      final normal = laneEdgeNormal(pts[e], pts[e + 1]);
      dx += normal.dx * f;
      dy += normal.dy * f;
      used++;
    }
    final scale = used == 2 ? 0.5 : 1.0;
    shifted.add(Offset(pts[i].dx + dx * stepPlane * scale,
        pts[i].dy + dy * stepPlane * scale));
  }
  p.moveTo(shifted.first.dx, shifted.first.dy);
  for (var i = 1; i < shifted.length; i++) {
    p.lineTo(shifted[i].dx, shifted[i].dy);
  }
  if (close) p.close();
  return p;
}