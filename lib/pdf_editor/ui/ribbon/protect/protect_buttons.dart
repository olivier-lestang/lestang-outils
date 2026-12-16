/* Lot 423: the buttons of the Protect tab, the protection category
   of the mockup moved out of the Organize tab. The ids stay on the
   wire, b_password keeps its name for the handlers of the screen.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';

/// The spec of the b_password ribbon button.
const protectPassword = RibbonButtonSpec(
  id: 'b_password',
  icon: 'lock',
  labelKey: 'pdf-ribbon-password',
);
