/* Lot 283: the Organize tab, the mockup's organize strip: the
   protection lock, the page sextet, the rotate, split, merge,
   the bookmarks pair. One file per button lives next to this
   assembler. SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'add_bookmark_button.dart';
import 'bookmark_panel_button.dart';
import 'crop_page_button.dart';
import 'delete_page_button.dart';
import 'duplicate_page_button.dart';
import 'extract_page_button.dart';
import 'insert_page_button.dart';
import 'merge_button.dart';
import 'move_page_button.dart';
import 'password_button.dart';
import 'rotate_right_button.dart';
import 'split_button.dart';

/// The categories of the Organize tab, left to right.
RibbonTabSpec organizeTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.organize,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-protect',
            priority: 6,
            buttons: [organizePassword]),
        RibbonCategorySpec(
            labelKey: 'pdf-groupe-pages',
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
