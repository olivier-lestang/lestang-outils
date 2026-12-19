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

/// The spec of the b_ocrLangs ribbon button ( lot 349: the
/// languages of the recognition answer their own dialog ).
const convertOcrLanguages = RibbonButtonSpec(
  id: 'b_ocrLangs',
  icon: 'ocrLangs',
  labelKey: 'pdf-ribbon-ocr-languages',
);

/// The spec of the b_realign ribbon button ( lot 508: measured native deskew ).
const convertRealign = RibbonButtonSpec(
  id: 'b_realign',
  icon: 'realign',
  labelKey: 'pdf-ribbon-realign',
);
