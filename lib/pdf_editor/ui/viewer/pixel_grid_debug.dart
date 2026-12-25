/* The debug pixel grid of the viewer ( lot 608 ): a compile-time
   flag ( PIXEL_GRID_DEBUG, false in the shipped builds, the tree
   shakes the painter out of the binary ) paints the physical grid
   of the window above the stage, one row of two shaded: on a
   capture a border that sits on the grid reads at once, a border
   that straddles two rows reads too ( the paint rects and the
   tile borders of Chromium walk the same idea ). The bands stay
   a pure function of the size and the dpr, the test suite walks
   them without an engine.
    */
import 'package:flutter/material.dart';

import 'package:lestang_outils/core/pixel_snap.dart' show dprOf;

/// True when the build carries `--dart-define=PIXEL_GRID_DEBUG=true`:
/// the debug pixel grid rides above the stage of the viewer.
const bool kPixelGridDebug = bool.fromEnvironment('PIXEL_GRID_DEBUG');

/* lot 608: the bands of the grid, one physical row of two and one
   physical column of two: the step of the grid reads 1 / dpr
   logical ( the whole pixel at 100 %, two thirds of it at
   150 % ). Pure geometry, the suite walks the counts and the
   step. */
List<Rect> pixelGridBands(Size size, double dpr) {
  final step = 1.0 / dpr;
  final bands = <Rect>[];
  for (var k = 0; 2 * k * step < size.width; k++) {
    bands.add(Rect.fromLTWH(2 * k * step, 0, step, size.height));
  }
  for (var k = 0; 2 * k * step < size.height; k++) {
    bands.add(Rect.fromLTWH(0, 2 * k * step, size.width, step));
  }
  return bands;
}

class _PixelGridPainter extends CustomPainter {
  _PixelGridPainter(this.dpr);

  final double dpr;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x1600E5FF);
    for (final band in pixelGridBands(size, dpr)) {
      canvas.drawRect(band, paint);
    }
  }

  @override
  bool shouldRepaint(_PixelGridPainter old) => old.dpr != dpr;
}

/// The overlay itself: read-only, hit-transparent, the grid of
/// the physical pixels of the window that paints it.
class PixelGridDebug extends StatelessWidget {
  const PixelGridDebug({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(painter: _PixelGridPainter(dprOf(context))),
    );
  }
}
