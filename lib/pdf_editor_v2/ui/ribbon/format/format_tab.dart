/* Lot 283: the Format tab, the mockup's format strip while a
   zoomed page holds an active tool or a selected mark. Lot
   347: the categories follow the kind of the selected mark (
   the ask of Olivier primes the mockup here ): a shape answers
   Objet + Par défaut, a text box answers Police + Paragraphe +
   Alignement + Par défaut, the Par défaut category always
   walks FIRST in LTR, the plain strip without a selection
   keeps the defaults and the find/replace pair of the lot 283.
   The buttons live in one declaration file next to this
   assembler ( lot 334 ).
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'format_buttons.dart';

/// The categories of the Format tab, left to right, for the
/// [selKind] of the selection ( 'none', 'object' or 'text' ).
RibbonTabSpec formatTabSpec(String selKind) {
  switch (selKind) {
    case 'object':
      return const RibbonTabSpec(
        tab: PdfRibbonTab.format,
        categories: [
          RibbonCategorySpec(
              labelKey: 'pdf-group-defaults',
              priority: 2,
              buttons: [formatSetDefault]),
          RibbonCategorySpec(
              labelKey: 'pdf-group-object',
              priority: 1,
              buttons: [
                formatBorderColor,
                formatFillColor,
                formatObjectRotateLeft,
                formatObjectRotate,
                formatOpacity
              ]),
        ],
      );
    case 'text':
      return const RibbonTabSpec(
        tab: PdfRibbonTab.format,
        categories: [
          RibbonCategorySpec(
              labelKey: 'pdf-group-defaults',
              priority: 2,
              buttons: [formatSetDefault]),
          RibbonCategorySpec(
              labelKey: 'pdf-group-font',
              priority: 6,
              buttons: [formatBold, formatItalic]),
          RibbonCategorySpec(
              labelKey: 'pdf-group-paragraph',
              priority: 5,
              buttons: [formatLineSpacing, formatOpacity]),
          RibbonCategorySpec(
              labelKey: 'pdf-group-align',
              priority: 4,
              buttons: [
                formatAlignLeft,
                formatAlignCenter,
                formatAlignRight
              ]),
        ],
      );
    default:
      return const RibbonTabSpec(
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
  }
}
