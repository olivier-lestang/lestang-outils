/* Lot 283: the b_pageNumber button of the insert ribbon tab. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_pageNumber ribbon button.
const insertPageNumber = RibbonButtonSpec(
  id: 'b_pageNumber',
  icon: 'pageLabels',
  labelKey: 'pdf-ruban-numero-page',
  kind: RibbonButtonKind.split,
);
