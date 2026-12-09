/* Lot 283: the buttons of the Format tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_setDefault ribbon button.
const formatSetDefault = RibbonButtonSpec(
  id: 'b_setDefault',
  icon: 'defFmt',
  labelKey: 'pdf-ribbon-set-default',
);

/// The spec of the b_find ribbon button.
const formatFind = RibbonButtonSpec(
  id: 'b_find',
  icon: 'search',
  labelKey: 'pdf-ribbon-search',
);

/// The spec of the b_replace ribbon button.
const formatReplace = RibbonButtonSpec(
  id: 'b_replace',
  icon: 'replace',
  labelKey: 'pdf-ribbon-replace',
);
