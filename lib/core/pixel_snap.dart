/* One shared module for the pixel grid of the whole app ( lot 607 ):
   every height that carries text or a frame - a badge, a pill, a
   line box, a thumbnail tile - is rounded to the nearest PHYSICAL
   pixel of the running window, so the ink of the letters and the
   edges of the frames never fall between two pixels of the
   screen. The screen owns the only grid that exists: at 100 % and
   200 % it is the whole logical pixel, at 150 % the step is 2/3
   of it. The module owns the arithmetic, the screens never repeat
   it. Pure functions, no widget, no state: one place to test,
   one place to evolve if the engine ever lands subpixel rendering
   ( flutter/flutter#63043 ).

   The two laws every caller follows ( ADR 0015 ):
   1. Chrome snaps, content never does: the pages and the marks of
      the PDF stay in points, only the chrome walks this grid.
   2. What moves is left to the anti-aliasing of the engine: a
      scroll in flight, a dragging thumb, a progress edge are
      never snapped, what rests is ( container snapped, moving
      content anti-aliased ).
   The snap happens at BUILD time and is never cached in a member
   or a geometry cache: a window that changes monitor gets a new
   devicePixelRatio and the next build snaps to the new grid. */
library;

import 'package:flutter/widgets.dart';

import 'package:lestang_outils/core/style.dart' show kInkCenteredHeight;

/// Rounds [logical] to the nearest physical pixel of the window:
/// ( 12.375, 1.0 ) reads 12, ( 12.375, 1.5 ) reads 12.333... -
/// the closest point the screen can actually paint. A null, negative
/// or non-finite ratio ( a window between two monitors, a mock of a
/// test ) answers [logical] untouched: the snap never crashes a
/// screen on a ratio it cannot read.
double snapPx(double logical, double devicePixelRatio) =>
    devicePixelRatio <= 0 || !devicePixelRatio.isFinite
        ? logical
        : (logical * devicePixelRatio).roundToDouble() /
            devicePixelRatio;

/// The device pixel ratio of the window that paints [context].
double dprOf(BuildContext context) =>
    MediaQuery.devicePixelRatioOf(context);

/// The ink-centred line height of [fontSize] ( kInkCenteredHeight,
/// style.dart ) snapped to the pixel grid: 11 px reads a line of
/// 12.375 px that paints between pixels, this returns the factor
/// that lands the line box on 12 px ( 12 / 11 = 1.0909... ). The
/// ink stays centred within a tenth of a pixel, the letters stop
/// straddling two rows of the screen.
double snappedInkHeight(double fontSize, double devicePixelRatio) =>
    snapPx(fontSize * kInkCenteredHeight, devicePixelRatio) / fontSize;

/// The physical width of a one-row hairline: at DPR 2 a 0.5 px
/// logical line paints exactly one row of the screen, never two
/// blurred ones; at DPR 1.5 the 1 px logical line follows the
/// edge-snapping of the caller instead ( ADR 0015 ). A hairline is
/// the thinnest line the running screen can draw honestly.
double hairlineOf(double devicePixelRatio) => 1.0 / devicePixelRatio;
