/* The geometry of the windows of the app ( lot 199 ): the main window
   and the standalone PDF editor windows share the same shape, the
   rule lives here, pure and tested. SPDX-License-Identifier: MIT. */
import 'dart:math' as math;
import 'dart:ui' show Size;

/// The template size of a window, the one a silent screen keeps.
const Size kWindowDefaultSize = Size(1280, 720);

/// The smallest window the app accepts.
const Size kWindowMinSize = Size(720, 560);

/// The size of a window for the [usable] size of the primary display:
/// a small screen takes the template, capped at its own height, a
/// generous one gives three quarters of its space, so the center of
/// the screen keeps a margin all around. A screen that stays silent
/// ( null ) keeps the template size.
Size windowSizeFor(Size? usable) {
  if (usable == null) return kWindowDefaultSize;
  if (usable.height <= 1080) {
    return Size(math.min(1280.0, usable.width), usable.height);
  }
  return Size(usable.width * 0.75, usable.height * 0.75);
}
