/* Lot 283: the Insert tab, the mockup's insert strip: pages,
   images, the stamp, the header/footer trio, the forms. One file
   per button lives next to this assembler.
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'add_footer_button.dart';
import 'add_header_button.dart';
import 'blank_page_button.dart';
import 'checkbox_field_button.dart';
import 'dropdown_field_button.dart';
import 'image_clipboard_button.dart';
import 'image_from_file_button.dart';
import 'insert_clipboard_button.dart';
import 'insert_from_file_button.dart';
import 'page_number_button.dart';
import 'signature_field_button.dart';
import 'stamp_button.dart';
import 'text_field_button.dart';

/// The categories of the Insert tab, left to right.
RibbonTabSpec insertTabSpec() => RibbonTabSpec(
      tab: PdfRibbonTab.insert,
      categories: [
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-pages',
            priority: 5,
            buttons: [
              insertFromFile,
              insertBlankPage,
              insertClipboard
            ]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-images',
            priority: 4,
            buttons: [insertImageFromFile, insertImageClipboard]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-annotations',
            priority: 2,
            buttons: [insertStamp]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-entete-pied',
            priority: 1,
            buttons: [
              insertPageNumber,
              insertAddHeader,
              insertAddFooter
            ]),
        const RibbonCategorySpec(
            labelKey: 'pdf-groupe-formulaires',
            priority: 3,
            buttons: [
              insertTextField,
              insertCheckboxField,
              insertDropdownField,
              insertSignatureField
            ]),
      ],
    );
