/* The pure policy of the tab drag out ( lot 197 ): a tab of the PDF
   organiser strip detaches into its own editor window when the
   mouse is released OUTSIDE the horizontal row of the strip,
   anywhere else ( even inside the same window, like a browser ).
   Pure code, the test suite walks it. SPDX-License-Identifier: MIT. */
import 'dart:ui' show Offset, Rect;

/// The pixels of forgiveness around the strip: a release a few
/// pixels under the row still counts as inside, the finger of a
/// touch screen drifts.
const double kStripForgiveness = 6.0;

/// True when the release [globalRelease] falls outside the strip
/// [stripRect] ( in global coordinates ), so the tab detaches into a
/// new window. A null strip ( not laid out yet ) never detaches.
bool shouldDetachFromStrip(Offset globalRelease, Rect? stripRect) {
  if (stripRect == null) return false;
  return !stripRect.inflate(kStripForgiveness).contains(globalRelease);
}
