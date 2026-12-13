/* Lot 283: the buttons of the Format tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. Lot 347: the object, font, paragraph and align
   buttons of the mockup's format strip join, they ride the
   single runCommand door like every other button. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_setDefault ribbon button.
const formatSetDefault = RibbonButtonSpec(
  id: 'b_setDefault',
  icon: 'defFmt',
  labelKey: 'pdf-ribbon-set-default',
);

/// The spec of the b_borderColor ribbon button ( the object
/// category, lot 347 ).
const formatBorderColor = RibbonButtonSpec(
  id: 'b_borderColor',
  icon: 'borderColor',
  labelKey: 'pdf-ribbon-border-color',
);

/// The spec of the b_fillColor ribbon button ( the object
/// category, lot 347 ).
const formatFillColor = RibbonButtonSpec(
  id: 'b_fillColor',
  icon: 'fillColor',
  labelKey: 'pdf-ribbon-fill-color',
);

/// The spec of the b_opacity ribbon button ( the object and
/// the paragraph categories, lot 353: one tap cycles the
/// opacity of the selected mark through 100, 75, 50 and 25 % ).
const formatOpacity = RibbonButtonSpec(
  id: 'b_opacity',
  icon: 'opacity',
  labelKey: 'pdf-ribbon-opacity',
);

/// The spec of the b_objRotateL ribbon button ( the object
/// category, lot 347: one tap walks the selected mark a quarter
/// turn counter-clockwise ).
const formatObjectRotateLeft = RibbonButtonSpec(
  id: 'b_objRotateL',
  icon: 'rotateObjL',
  labelKey: 'pdf-ribbon-object-rotate-left',
);

/// The spec of the b_objRotate ribbon button ( the object
/// category, lot 347: one tap walks the selected mark a quarter
/// turn clockwise ).
const formatObjectRotate = RibbonButtonSpec(
  id: 'b_objRotate',
  icon: 'rotateObj',
  labelKey: 'pdf-ribbon-object-rotate',
);

/// The spec of the b_bold ribbon button ( the font category,
/// lot 347: the words of the selected text box toggle the flag
/// as one ).
const formatBold = RibbonButtonSpec(
  id: 'b_bold',
  icon: 'bold',
  labelKey: 'pdf-v2-style-bold',
);

/// The spec of the b_italic ribbon button ( the font category,
/// lot 347 ).
const formatItalic = RibbonButtonSpec(
  id: 'b_italic',
  icon: 'italic',
  labelKey: 'pdf-v2-style-italic',
);

/// The spec of the b_lineSpacing ribbon button ( the paragraph
/// category, lot 347: the words walk after the engine owns the
/// paragraph, the door logs the ask meanwhile ).
const formatLineSpacing = RibbonButtonSpec(
  id: 'b_lineSpacing',
  icon: 'lineSpacing',
  labelKey: 'pdf-ribbon-line-spacing',
);

/// The spec of the b_alignL ribbon button ( the align category,
/// lot 347 ).
const formatAlignLeft = RibbonButtonSpec(
  id: 'b_alignL',
  icon: 'alignL',
  labelKey: 'pdf-ribbon-align-left',
);

/// The spec of the b_alignC ribbon button ( the align category,
/// lot 347 ).
const formatAlignCenter = RibbonButtonSpec(
  id: 'b_alignC',
  icon: 'alignC',
  labelKey: 'pdf-ribbon-align-center',
);

/// The spec of the b_alignR ribbon button ( the align category,
/// lot 347 ).
const formatAlignRight = RibbonButtonSpec(
  id: 'b_alignR',
  icon: 'alignR',
  labelKey: 'pdf-ribbon-align-right',
);

/// The spec of the b_find ribbon button.
const formatFind = RibbonButtonSpec(
  id: 'b_find',
  icon: 'search',
  labelKey: 'pdf-ribbon-search',
);

/// The spec of the b_replace ribbon button.
const formatReplace = RibbonButtonSpec(
  id: 'b_replace',
  icon: 'replace',
  labelKey: 'pdf-ribbon-replace',
);
