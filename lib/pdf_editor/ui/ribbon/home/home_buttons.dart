/* Lot 283: the buttons of the Home tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_undo ribbon button ( lot 318: the undo
/// wears its own glossary entry, the cancel key never
/// translated it right ).
const homeUndo = RibbonButtonSpec(
  id: 'b_undo',
  icon: 'undo',
  labelKey: 'pdf-undo',
  kind: RibbonButtonKind.stack,
);

/// The spec of the b_redo ribbon button.
const homeRedo = RibbonButtonSpec(
  id: 'b_redo',
  icon: 'redo',
  labelKey: 'pdf-redo',
  kind: RibbonButtonKind.stack,
);

/// The spec of the b_cut ribbon button.
const homeCut = RibbonButtonSpec(
  id: 'b_cut',
  icon: 'scissors',
  labelKey: 'pdf-ribbon-cut',
);

/// The spec of the b_copy ribbon button.
const homeCopy = RibbonButtonSpec(
  id: 'b_copy',
  icon: 'copy',
  labelKey: 'pdf-ribbon-copy',
);

/// The spec of the b_paste ribbon button.
const homePaste = RibbonButtonSpec(
  id: 'b_paste',
  icon: 'paste',
  labelKey: 'pdf-ribbon-paste',
);

/// The spec of the b_hand ribbon button.
const homeHand = RibbonButtonSpec(
  id: 'b_hand',
  icon: 'hand',
  labelKey: 'pdf-pages-tool-freehand',
);

/// The spec of the b_select ribbon button.
const homeSelect = RibbonButtonSpec(
  id: 'b_select',
  icon: 'cursor',
  labelKey: 'pdf-sel-activate',
);

/// The spec of the b_selectComments ribbon button.
const homeSelectComments = RibbonButtonSpec(
  id: 'b_selectComments',
  icon: 'comment',
  labelKey: 'pdf-ribbon-select-comments',
);

/// The spec of the b_highlight ribbon button.
const homeHighlight = RibbonButtonSpec(
  id: 'b_highlight',
  icon: 'highlight',
  labelKey: 'pdf-pages-tool-highlight',
);

/// The spec of the b_note ribbon button.
const homeNote = RibbonButtonSpec(
  id: 'b_note',
  icon: 'note',
  labelKey: 'pdf-sel-note',
);

/// The spec of the b_textbox ribbon button.
const homeTextbox = RibbonButtonSpec(
  id: 'b_textbox',
  icon: 'textbox',
  /* lot 310: the button id stays b_textbox on the wire, its label
     answers the typewriter of the other readers */
  labelKey: 'pdf-ribbon-typewriter',
);

/// The spec of the b_rotateL ribbon button.
const homeRotateLeft = RibbonButtonSpec(
  id: 'b_rotateL',
  icon: 'rotateL',
  labelKey: 'pdf-ribbon-rotate-left',
);

/// The spec of the b_rotateR ribbon button.
const homeRotateRight = RibbonButtonSpec(
  id: 'b_rotateR',
  icon: 'rotateR',
  labelKey: 'pdf-ribbon-rotate-right',
);

/// The spec of the b_deletePage ribbon button.
const homeDeletePage = RibbonButtonSpec(
  id: 'b_deletePage',
  icon: 'deletePage',
  labelKey: 'pdf-ribbon-delete-page',
);

/// The spec of the b_extractPage ribbon button.
const homeExtractPage = RibbonButtonSpec(
  id: 'b_extractPage',
  icon: 'extractPage',
  labelKey: 'pdf-ribbon-extract-pages',
);
