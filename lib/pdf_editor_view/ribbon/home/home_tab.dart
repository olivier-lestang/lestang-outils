/* Lot 283: the Home tab, the mockup's home strip: the undo/redo
   stack, the clipboard, the tools, the annotate trio, the page
   quartet. One file per button lives next to this assembler.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'cut_button.dart';
import 'copy_button.dart';
import 'delete_page_button.dart';
import 'extract_page_button.dart';
import 'hand_button.dart';
import 'highlight_button.dart';
import 'note_button.dart';
import 'paste_button.dart';
import 'redo_button.dart';
import 'rotate_left_button.dart';
import 'rotate_right_button.dart';
import 'select_button.dart';
import 'select_comments_button.dart';
import 'textbox_button.dart';
import 'undo_button.dart';

/// The categories of the Home tab, left to right, the priorities
/// of the mockup ( the highest collapses first when narrow ).
RibbonTabSpec homeTabSpec() => RibbonTabSpec(
      tab: PdfRibbonTab.home,
      categories: [
        const RibbonCategorySpec(
            priority: 5, buttons: [homeUndo, homeRedo]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-presse-papiers',
            priority: 3,
            buttons: [homeCut, homeCopy, homePaste]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-outils',
            priority: 4,
            buttons: [homeHand, homeSelect, homeSelectComments]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-annoter',
            priority: 1,
            buttons: [homeHighlight, homeNote, homeTextbox]),
        const RibbonCategorySpec(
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
