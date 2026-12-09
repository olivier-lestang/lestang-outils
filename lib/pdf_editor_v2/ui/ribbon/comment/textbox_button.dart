/* Lot 283: the b_textbox button of the comment ribbon tab. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_textbox ribbon button.
const commentTextbox = RibbonButtonSpec(
  id: 'b_textbox',
  icon: 'textbox',
  /* lot 310: the button id stays b_textbox on the wire, its label
     answers the typewriter of the other readers */
  labelKey: 'pdf-ribbon-typewriter',
);
