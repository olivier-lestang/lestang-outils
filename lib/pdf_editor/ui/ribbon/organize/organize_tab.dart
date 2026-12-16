/* Lot 283: the Organize tab, the mockup's organize strip: the
   page sextet, the rotate, split, merge, the bookmarks pair. Lot
   423: the protection lock moved to the Protect tab. The buttons
   live in one declaration file next to this assembler ( lot 334 ).
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'organize_buttons.dart';

/// The categories of the Organize tab, left to right.
RibbonTabSpec organizeTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.organize,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-pages',
            priority: 5,
            buttons: [
              organizeInsertPage,
              organizeDeletePage,
              organizeExtractPage,
              organizeMovePage,
              organizeDuplicatePage,
              organizeCropPage
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-rotate',
            priority: 4,
            buttons: [organizeRotateRight]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-split',
            priority: 2,
            buttons: [organizeSplit]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-merge',
            priority: 3,
            buttons: [organizeMerge]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-bookmarks',
            priority: 1,
            buttons: [organizeAddBookmark, organizeBookmarkPanel]),
      ],
    );
