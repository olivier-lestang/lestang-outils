/* Lot 283: the b_redo button of the home ribbon tab. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_redo ribbon button.
const homeRedo = RibbonButtonSpec(
  id: 'b_redo',
  icon: 'redo',
  labelKey: 'pdf-redo',
  kind: RibbonButtonKind.stack,
);
