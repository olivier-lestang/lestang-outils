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
RibbonTabSpec organizeTabSpec() => RibbonTabSpec(
      tab: PdfRibbonTab.organize,
      categories: [
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-proteger',
            priority: 6,
            buttons: [organizePassword]),
        const RibbonCategorySpec(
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
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-pivoter',
            priority: 4,
            buttons: [organizeRotateRight]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-scinder',
            priority: 2,
            buttons: [organizeSplit]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-fusionner',
            priority: 3,
            buttons: [organizeMerge]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-signets',
            priority: 1,
            buttons: [organizeAddBookmark, organizeBookmarkPanel]),
      ],
    );
