/* Lot 283: the Home tab, the mockup's home strip: the clipboard,
   the tools, the annotate trio, the page quartet. The buttons live
   in one declaration file next to this assembler ( lot 334 ).
   Lot 424: the undo and redo pair left the tab, Olivier wants the
   history in the title bar alone ( the quick access row wears it,
   right of the print, the seat Word and Excel give it ), never
   twice in two places.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'home_buttons.dart';

/// The categories of the Home tab, left to right, the priorities
/// of the mockup ( the highest collapses first when narrow ).
RibbonTabSpec homeTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.home,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-clipboard',
            priority: 3,
            buttons: [homeCut, homeCopy, homePaste]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-tools',
            priority: 4,
            buttons: [homeHand, homeSelect, homeSelectComments]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-annotate',
            priority: 1,
            buttons: [homeHighlight, homeNote, homeTextbox]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-pages',
            priority: 2,
            buttons: [
              homeRotateLeft,
              homeRotateRight,
              homeDeletePage,
              homeExtractPage
            ]),
      ],
    );
