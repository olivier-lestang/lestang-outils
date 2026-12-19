/* Lot 283: the Insert tab, the mockup's insert strip: pages,
   images, the stamp, the header/footer trio, the forms. The buttons live in one declaration file next to this
   assembler ( lot 334 ).
   SPDX-License-Identifier: MIT. */

import '../ribbon_model.dart';
import 'insert_buttons.dart';

/// The categories of the Insert tab, left to right.
RibbonTabSpec insertTabSpec() => const RibbonTabSpec(
      tab: PdfRibbonTab.insert,
      categories: [
        RibbonCategorySpec(
            labelKey: 'pdf-group-pages',
            priority: 5,
            buttons: [
              insertFromFile,
              insertBlankPage,
              insertClipboard
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-images',
            priority: 4,
            buttons: [insertImageFromFile, insertImagePage, insertImageClipboard]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-annotations',
            priority: 2,
            buttons: [insertStamp]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-header-footer',
            priority: 1,
            buttons: [
              insertPageNumber,
              insertAddHeader,
              insertAddFooter
            ]),
        RibbonCategorySpec(
            labelKey: 'pdf-group-forms',
            priority: 3,
            buttons: [
              insertTextField,
              insertCheckboxField,
              insertDropdownField,
              insertSignatureField
            ]),
      ],
    );
