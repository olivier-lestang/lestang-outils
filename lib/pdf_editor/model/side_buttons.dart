/* Lot 333: the raw side buttons of the mouse ride the undo and
   the redo. The mice that speak the keyboard ( a side button
   configured as Ctrl+Z ) ride the key handler of the screen
   already; the raw back and forward buttons arrive as
   PointerDownEvents, this pure mapping tells them apart from
   the plain buttons. Pure Dart, no io inside.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/gestures.dart'
    show kBackMouseButton, kForwardMouseButton;

/// Lot 333: what the raw side buttons of the mouse ride: -1 walks
/// the undo back, 1 walks the redo again, 0 answers the rest (
/// the plain and the wheel buttons stay the business of the
/// viewer ). Back wins when both side buttons press at once.
int sideRideOf(int buttons) {
  if (buttons & kBackMouseButton != 0) return -1;
  if (buttons & kForwardMouseButton != 0) return 1;
  return 0;
}
