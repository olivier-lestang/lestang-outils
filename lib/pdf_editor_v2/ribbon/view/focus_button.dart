/* Lot 283: the b_focus button of the view ribbon tab. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_focus ribbon button.
const viewFocus = RibbonButtonSpec(
  id: 'b_focus',
  icon: 'focus',
  labelKey: 'pdf-ruban-focus',
  kind: RibbonButtonKind.split,
);
