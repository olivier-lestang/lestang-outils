/* Lot 423: the Protect tab, the protection category of the mockup
   ( label and password button ) taken from the Organize tab. The
   buttons live in one declaration file next to this assembler.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'protect_buttons.dart';

/// The categories of the Protect tab, left to right.
RibbonTabSpec protectTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.protect,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-protect',
            priority: 6,
            buttons: [protectPassword]),
      ],
    );
