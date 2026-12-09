/* Lot 283: the buttons of the Convert tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_toJpg ribbon button.
const convertToJpeg = RibbonButtonSpec(
  id: 'b_toJpg',
  icon: 'image',
  labelKey: 'pdf-ribbon-convert-jpeg',
);

/// The spec of the b_compress ribbon button.
const convertCompress = RibbonButtonSpec(
  id: 'b_compress',
  icon: 'compress',
  labelKey: 'pdf-ribbon-reduce-size',
);

/// The spec of the b_ocr ribbon button.
const convertOcr = RibbonButtonSpec(
  id: 'b_ocr',
  icon: 'ocr',
  labelKey: 'pdf-ribbon-recognize-text',
);
