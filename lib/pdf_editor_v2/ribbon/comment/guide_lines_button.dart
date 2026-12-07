/* Lot 283: the b_guideLines button of the comment ribbon tab. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_guideLines ribbon button.
const commentGuideLines = RibbonButtonSpec(
  id: 'b_guideLines',
  icon: 'guideLines',
  labelKey: 'pdf-ruban-lignes-repere',
  kind: RibbonButtonKind.split,
);
