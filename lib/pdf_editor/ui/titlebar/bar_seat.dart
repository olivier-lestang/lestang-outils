/* Lot 366: the seat of the interactive clusters of the title bar.
   The bar owns the drag of the frameless window over its whole
   surface ( the translucent GestureDetector of pdf_titlebar.dart ):
   a press that turns into a drag ON A BUTTON of the bar moved the
   window with it, the way no desktop software ever moved. The seat
   owns a no-op pan recognizer: the recognizers of the arena read
   the hit test order, the deepest accepts first, so the drag of
   the bar never claims a gesture that lands on the seat's child,
   while the taps of the child keep their road ( the tap wins the
   arena before any pan wakes ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

/// Wraps one interactive cluster of the title bar so a drag that
/// starts on it never moves the window: the drag of the bar only
/// answers the empty surface of the bar.
class TitleBarSeat extends StatelessWidget {
  const TitleBarSeat({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      /* the no-op recognizer: it accepts the pan before the bar
         does, then answers nothing, the window stays put */
      onPanStart: (_) {},
      child: child,
    );
  }
}
