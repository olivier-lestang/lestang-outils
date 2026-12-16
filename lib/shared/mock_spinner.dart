/* Lot 423: the loading wheel of the editor, one gabarit for the
   whole app. The mockup draws its busy signs in the accent of the
   charte; this wheel keeps that language everywhere a walk runs (
   the status bar, the page that renders, the search panel ): a ring
   of the accent, two pixels of stroke, round ends, three quarters
   of a turn, one turn in 900 ms, on an optional track of the
   palette grey. No Material spinner: the M3 indicator of Flutter
   paints its own colours and its own arc, the window read two
   different wheels.
   SPDX-License-Identifier: MIT. */

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The busy wheel of the editor, a turning arc of the accent.
class MockSpinner extends StatefulWidget {
  const MockSpinner({
    super.key,
    this.size = 14,
    this.stroke = 2,
    this.color,
    this.track,
    this.period = const Duration(milliseconds: 900),
  });

  /// The side of the square the wheel paints in.
  final double size;

  /// The width of the ring.
  final double stroke;

  /// The ink of the arc, the accent of the palette when null ( the
  /// primary colour of the theme answers the last resort ).
  final Color? color;

  /// The grey the full ring paints under the arc, none when null.
  final Color? track;

  /// The time of one turn.
  final Duration period;

  @override
  State<MockSpinner> createState() => _MockSpinnerState();
}

class _MockSpinnerState extends State<MockSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn =
      AnimationController(vsync: this, duration: widget.period)..repeat();

  @override
  void didUpdateWidget(MockSpinner old) {
    super.didUpdateWidget(old);
    /* a period that changes keeps the wheel honest: the controller
       restarts at the new stride, the phase of the turn is lost on
       purpose ( a busy wheel has no meaningful phase ) */
    if (old.period != widget.period) {
      _turn.duration = widget.period;
      _turn
        ..reset()
        ..repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _turn,
        builder: (context, _) => CustomPaint(
          painter: _WheelPainter(
            turn: _turn.value,
            ink: ink,
            track: widget.track,
            stroke: widget.stroke,
          ),
        ),
      ),
    );
  }
}

/// The painter of one frame of the wheel: the optional track, then
/// the arc of three quarters of a turn, its head leading.
class _WheelPainter extends CustomPainter {
  const _WheelPainter({
    required this.turn,
    required this.ink,
    required this.stroke,
    this.track,
  });

  final double turn;
  final Color ink;
  final Color? track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.shortestSide - stroke) / 2;
    if (r <= 0) return;
    final c = Offset(size.width / 2, size.height / 2);
    final t = track;
    if (t != null) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = t,
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      turn * 2 * math.pi,
      math.pi * 1.5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.turn != turn ||
      old.ink != ink ||
      old.track != track ||
      old.stroke != stroke;
}
