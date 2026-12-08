/* Lot 283: the b_undo button of the home ribbon tab. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_undo ribbon button.
const homeUndo = RibbonButtonSpec(
  id: 'b_undo',
  icon: 'undo',
  labelKey: 'annuler',
  kind: RibbonButtonKind.stack,
);
