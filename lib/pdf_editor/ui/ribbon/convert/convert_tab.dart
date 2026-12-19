/* Lot 283: the Convert tab, the mockup's convert strip: the JPEG
   conversion, the optimize pair. The buttons live in one declaration file next to this
   assembler ( lot 334 ). SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'convert_buttons.dart';

/// The categories of the Convert tab, left to right.
RibbonTabSpec convertTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.convert,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-to-image',
            priority: 3,
            buttons: [convertToJpeg]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-optimize',
            priority: 1,
            buttons: [
              convertCompress,
              convertOcr,
              convertRealign,
              convertOcrLanguages
            ]),
      ],
    );
