/* Lot 283: the Comment tab, the mockup's comment strip:
   annotations, markups, the draw row, the comments pair. The buttons live in one declaration file next to this
   assembler ( lot 334 ).
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'comment_buttons.dart';

/// The categories of the Comment tab, left to right.
RibbonTabSpec commentTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.comment,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-groupe-annotations',
            priority: 5,
            buttons: [
              commentNote,
              commentTextbox,
              commentWatermark,
              commentRedact,
              commentGuideLines
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-marks',
            priority: 4,
            buttons: [
              commentHighlight,
              commentUnderline,
              commentStrike,
              commentReplaceText
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-draw',
            priority: 3,
            buttons: [
              commentRect,
              commentEllipse,
              commentLine,
              commentArrow,
              commentPencil,
              commentEraser
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-comments',
            priority: 2,
            buttons: [commentList, commentExport]),
      ],
    );
