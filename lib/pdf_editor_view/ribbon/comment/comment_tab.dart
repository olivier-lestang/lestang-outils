/* Lot 283: the Comment tab, the mockup's comment strip:
   annotations, markups, the draw row, the comments pair. One file
   per button lives next to this assembler.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'arrow_button.dart';
import 'comment_list_button.dart';
import 'ellipse_button.dart';
import 'eraser_button.dart';
import 'export_comments_button.dart';
import 'guide_lines_button.dart';
import 'highlight_button.dart';
import 'line_button.dart';
import 'note_button.dart';
import 'pencil_button.dart';
import 'rect_button.dart';
import 'redact_button.dart';
import 'replace_text_button.dart';
import 'strike_button.dart';
import 'textbox_button.dart';
import 'underline_button.dart';
import 'watermark_button.dart';

/// The categories of the Comment tab, left to right.
RibbonTabSpec commentTabSpec() => RibbonTabSpec(
      tab: PdfRibbonTab.comment,
      categories: [
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-annotations',
            priority: 5,
            buttons: [
              commentNote,
              commentTextbox,
              commentWatermark,
              commentRedact,
              commentGuideLines
            ]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-marquages',
            priority: 4,
            buttons: [
              commentHighlight,
              commentUnderline,
              commentStrike,
              commentReplaceText
            ]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-dessin',
            priority: 3,
            buttons: [
              commentRect,
              commentEllipse,
              commentLine,
              commentArrow,
              commentPencil,
              commentEraser
            ]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-commentaires',
            priority: 2,
            buttons: [commentList, commentExport]),
      ],
    );
