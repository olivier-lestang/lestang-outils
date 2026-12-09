/* Lot 283: the Format tab, the mockup's format strip while a
   zoomed page holds an active tool or a selected mark: the
   defaults, the find/replace pair. The object, font, paragraph
   and align controls of the mockup stay on the zoomed page
   palette ( the note of the old strip said so already ). The buttons live in one declaration file next to this
   assembler ( lot 334 ).
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'format_buttons.dart';

/// The categories of the Format tab, left to right.
RibbonTabSpec formatTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.format,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-defaults',
            priority: 2,
            buttons: [formatSetDefault]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-search',
            priority: 3,
            buttons: [formatFind, formatReplace]),
      ],
    );
