/* Lot 283: the b_undo button of the home ribbon tab. Lot 318:
   the undo wears its own glossary entry, the cancel key never
   translated it right. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_undo ribbon button.
const homeUndo = RibbonButtonSpec(
  id: 'b_undo',
  icon: 'undo',
  labelKey: 'pdf-undo',
  kind: RibbonButtonKind.stack,
);

<<<LESTANG-FILE:lib/core/l10n.dart>>>