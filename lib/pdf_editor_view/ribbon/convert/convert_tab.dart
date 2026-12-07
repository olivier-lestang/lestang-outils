/* Lot 283: the Convert tab, the mockup's convert strip: the JPEG
   conversion, the optimize pair. One file per button lives next
   to this assembler. SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'compress_button.dart';
import 'ocr_button.dart';
import 'to_jpeg_button.dart';

/// The categories of the Convert tab, left to right.
RibbonTabSpec convertTabSpec() => RibbonTabSpec(
      tab: PdfRibbonTab.convert,
      categories: [
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-vers-image',
            priority: 3,
            buttons: [convertToJpeg]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-optimiser',
            priority: 1,
            buttons: [convertCompress, convertOcr]),
      ],
    );
