/* Lot 283: the Home tab, the mockup's home strip: the undo/redo
   stack, the clipboard, the tools, the annotate trio, the page
   quartet. The buttons live in one declaration file next to this
   assembler ( lot 334 ).
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'home_buttons.dart';

/// The categories of the Home tab, left to right, the priorities
/// of the mockup ( the highest collapses first when narrow ).
RibbonTabSpec homeTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.home,
      categories: [
        RibbonCategorySpec(
            priority: 5, buttons: [homeUndo, homeRedo]),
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
            labelKey: 'pdf-groupe-pages',
            priority: 2,
            buttons: [
              homeRotateLeft,
              homeRotateRight,
              homeDeletePage,
              homeExtractPage
            ]),
      ],
    );
