/* Lot 333: the pure mapping of the raw side buttons of the
   mouse, back rides the undo, forward rides the redo, the plain
   buttons answer nothing. SPDX-License-Identifier: MIT. */

import 'package:flutter/gestures.dart'
    show
        kBackMouseButton,
        kForwardMouseButton,
        kPrimaryButton,
        kSecondaryButton,
        kTertiaryButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/model/side_buttons.dart';

void main() {
  test('the side buttons of the mouse ride the undo ( lot 333 )', () {
    expect(sideRideOf(kBackMouseButton), -1);
    expect(sideRideOf(kForwardMouseButton), 1);
    /* the plain buttons stay the business of the viewer */
    expect(sideRideOf(kPrimaryButton), 0);
    expect(sideRideOf(kSecondaryButton), 0);
    expect(sideRideOf(kTertiaryButton), 0);
    /* a side button pressed together with the plain button
       answers its side, the walk wins over the click */
    expect(sideRideOf(kPrimaryButton | kBackMouseButton), -1);
    /* back wins when both side buttons press at once */
    expect(sideRideOf(kBackMouseButton | kForwardMouseButton), -1);
    expect(sideRideOf(0), 0);
  });
}
