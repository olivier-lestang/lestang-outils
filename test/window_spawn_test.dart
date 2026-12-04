/* The pure policy of the tab drag out ( lot 197 ): a tab of the PDF
   organiser strip detaches into its own editor window when the mouse
   is released outside the horizontal row of the strip, with a margin
   of forgiveness around it. Pure code, no widget is built here.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/window_spawn/window_spawn.dart';

void main() {
  /* the strip: a horizontal row at the top of the window, its bottom
     edge sits at y = 78, its right edge at x = 824 */
  const strip = Rect.fromLTWH(24, 40, 800, 38);

  test('a release inside the strip never detaches', () {
    expect(shouldDetachFromStrip(const Offset(100, 59), strip), isFalse);
    expect(shouldDetachFromStrip(const Offset(24, 40), strip), isFalse);
    expect(shouldDetachFromStrip(const Offset(823, 77), strip), isFalse);
  });

  test('a release outside the strip detaches, even inside the window', () {
    /* under the row, still inside the window: like a browser, the
       release point does not have to leave the window */
    expect(shouldDetachFromStrip(const Offset(100, 200), strip), isTrue);
    expect(shouldDetachFromStrip(const Offset(10, 59), strip), isTrue);
    expect(shouldDetachFromStrip(const Offset(900, 59), strip), isTrue);
    expect(shouldDetachFromStrip(const Offset(100, 20), strip), isTrue);
  });

  test('the margin of forgiveness keeps the near releases inside', () {
    /* a few pixels around the row still counts as inside, the finger
       of a touch screen drifts */
    expect(shouldDetachFromStrip(const Offset(100, 79), strip), isFalse);
    expect(shouldDetachFromStrip(const Offset(100, 78 + kStripForgiveness - 0.5),
        strip), isFalse);
    expect(shouldDetachFromStrip(const Offset(18, 59), strip), isFalse);
    /* just past the margin, the tab detaches ( the edges are open ) */
    expect(
        shouldDetachFromStrip(const Offset(100, 78 + kStripForgiveness), strip),
        isTrue);
    expect(shouldDetachFromStrip(const Offset(24 - kStripForgiveness - 0.5, 59),
        strip), isTrue);
  });

  test('a strip not laid out yet never detaches', () {
    expect(shouldDetachFromStrip(const Offset(100, 500), null), isFalse);
  });
}
