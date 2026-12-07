/* Lot 283: the Format tab, the mockup's format strip while a
   zoomed page holds an active tool or a selected mark: the
   defaults, the find/replace pair. The object, font, paragraph
   and align controls of the mockup stay on the zoomed page
   palette ( the note of the old strip said so already ). One
   file per button lives next to this assembler.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'find_button.dart';
import 'replace_button.dart';
import 'set_default_button.dart';

/// The categories of the Format tab, left to right.
RibbonTabSpec formatTabSpec() => RibbonTabSpec(
      tab: PdfRibbonTab.format,
      categories: [
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-par-defaut',
            priority: 2,
            buttons: [formatSetDefault]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-rechercher',
            priority: 3,
            buttons: [formatFind, formatReplace]),
      ],
    );
