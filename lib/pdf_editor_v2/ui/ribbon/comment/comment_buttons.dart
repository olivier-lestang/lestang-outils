/* Lot 283: the buttons of the Comment tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_note ribbon button.
const commentNote = RibbonButtonSpec(
  id: 'b_note',
  icon: 'note',
  labelKey: 'pdf-sel-note',
);

/// The spec of the b_textbox ribbon button.
const commentTextbox = RibbonButtonSpec(
  id: 'b_textbox',
  icon: 'textbox',
  /* lot 310: the button id stays b_textbox on the wire, its label
     answers the typewriter of the other readers */
  labelKey: 'pdf-ribbon-typewriter',
);

/// The spec of the b_watermark ribbon button.
const commentWatermark = RibbonButtonSpec(
  id: 'b_watermark',
  icon: 'watermark',
  labelKey: 'pdf-ribbon-watermark',
);

/// The spec of the b_markRedact ribbon button.
const commentRedact = RibbonButtonSpec(
  id: 'b_markRedact',
  icon: 'redact',
  labelKey: 'pdf-ribbon-redact',
);

/// The spec of the b_guideLines ribbon button.
const commentGuideLines = RibbonButtonSpec(
  id: 'b_guideLines',
  icon: 'guideLines',
  labelKey: 'pdf-ribbon-guide-lines',
  kind: RibbonButtonKind.split,
);

/// The spec of the b_highlight ribbon button.
const commentHighlight = RibbonButtonSpec(
  id: 'b_highlight',
  icon: 'highlight',
  labelKey: 'pdf-pages-tool-highlight',
);

/// The spec of the b_underline ribbon button.
const commentUnderline = RibbonButtonSpec(
  id: 'b_underline',
  icon: 'underline',
  labelKey: 'pdf-ribbon-underline',
);

/// The spec of the b_strike ribbon button.
const commentStrike = RibbonButtonSpec(
  id: 'b_strike',
  icon: 'strike',
  labelKey: 'pdf-ribbon-strikethrough',
);

/// The spec of the b_replaceText ribbon button.
const commentReplaceText = RibbonButtonSpec(
  id: 'b_replaceText',
  icon: 'replaceText',
  labelKey: 'pdf-ribbon-replace-text',
);

/// The spec of the b_rect ribbon button.
const commentRect = RibbonButtonSpec(
  id: 'b_rect',
  icon: 'rectShape',
  labelKey: 'pdf-pages-outil-rectangle',
);

/// The spec of the b_ellipse ribbon button.
const commentEllipse = RibbonButtonSpec(
  id: 'b_ellipse',
  icon: 'ellipse',
  labelKey: 'pdf-pages-outil-ellipse',
);

/// The spec of the b_line ribbon button.
const commentLine = RibbonButtonSpec(
  id: 'b_line',
  icon: 'line',
  labelKey: 'pdf-pages-tool-line',
);

/// The spec of the b_arrow ribbon button.
const commentArrow = RibbonButtonSpec(
  id: 'b_arrow',
  icon: 'arrow',
  labelKey: 'pdf-pages-tool-arrow',
);

/// The spec of the b_pencil ribbon button.
const commentPencil = RibbonButtonSpec(
  id: 'b_pencil',
  icon: 'pencil',
  labelKey: 'pdf-ribbon-pencil',
);

/// The spec of the b_eraser ribbon button.
const commentEraser = RibbonButtonSpec(
  id: 'b_eraser',
  icon: 'eraser',
  labelKey: 'pdf-ribbon-eraser',
);

/// The spec of the b_commentList ribbon button.
const commentList = RibbonButtonSpec(
  id: 'b_commentList',
  icon: 'comment',
  labelKey: 'pdf-ribbon-comment-list',
);

/// The spec of the b_exportComments ribbon button.
const commentExport = RibbonButtonSpec(
  id: 'b_exportComments',
  icon: 'download',
  labelKey: 'pdf-ribbon-export-comments',
);
