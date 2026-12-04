/* The dashed border of the views: the rounded outline the web
   draws with border: 1.5px dashed, the CSS the style sheet lays
   on the Add door of the shortcuts and on the tile of a move.
   Flutter ships no dashed border, the painter walks the metrics
   of the rounded rectangle and cuts it into dashes itself, the
   way the stroke-dasharray of an SVG does.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/* the dash of the style sheet: CSS dashed runs its dashes and its
   gaps at the same length, the painter keeps the pair */
const double kDash = 3, kDashGap = 3;

/// A rounded rectangle outline drawn as dashes, the border the Add doors of the tiles wear.
class DashedBorder extends StatelessWidget {
  /* the colour of the dashes, the hover of the door brightens it */
  final Color color;

  /* the weight of the strokes, 1.5 px the way of the web */
  final double strokeWidth;

  /* the radius of the outline, the door of the grid wears the 18
     px of the tiles */
  final double radius;
  final Widget child;
  const DashedBorder(
      {super.key,
      required this.color,
      this.strokeWidth = 1.5,
      this.radius = 18,
      required this.child});

  @override
  Widget build(BuildContext context) {
    /* the painter draws the FOREGROUND: the dashes ride on top of
       whatever the child paints, and the whole border follows the
       parent when it lifts ( a painter outside a transformed box
       would stay on the ground ) */
    return CustomPaint(
      foregroundPainter: _DashedRoundedRectPainter(
          color: color, strokeWidth: strokeWidth, radius: radius),
      child: child,
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;
  const _DashedRoundedRectPainter(
      {required this.color, required this.strokeWidth, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    /* the strokes centre on their line: half of the weight stays
       inside the bounds, the border never spills on the neighbour */
    final half = strokeWidth / 2;
    final rect = Rect.fromLTRB(half, half, size.width - half, size.height - half);
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    /* the dashes walk the metrics of the outline: every stretch of
       kDash paints, every gap of kDashGap skips, the corners keep
       their share the way a dashed border of the web does */
    for (final metric in outline.computeMetrics()) {
      var start = 0.0;
      while (start < metric.length) {
        final end =
            start + kDash > metric.length ? metric.length : start + kDash;
        canvas.drawPath(metric.extractPath(start, end), paint);
        start = end + kDashGap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRoundedRectPainter old) =>
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.radius != radius;
}
