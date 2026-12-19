/* Lot 283: the buttons of the Insert tab of the mockup. Lot
   334: the one file per button folds into this single
   declaration per tab, the assembler next door gathers the
   categories, the specs keep their names and their ids stay on
   the wire. */
// SPDX-License-Identifier: MIT.

import '../ribbon_model.dart';

/// The spec of the b_insertFromFile ribbon button.
const insertFromFile = RibbonButtonSpec(
  id: 'b_insertFromFile',
  icon: 'insertPage',
  labelKey: 'pdf-ribbon-insert-from-file',
);

/// The spec of the b_blankPage ribbon button.
const insertBlankPage = RibbonButtonSpec(
  id: 'b_blankPage',
  icon: 'blankPage',
  labelKey: 'pdf-pages-blank-page',
);

/// The spec of the b_insertClipboard ribbon button.
const insertClipboard = RibbonButtonSpec(
  id: 'b_insertClipboard',
  icon: 'paste',
  labelKey: 'pdf-ribbon-clipboard-btn',
);

/// The spec of the b_imageFromFile ribbon button.
const insertImageFromFile = RibbonButtonSpec(
  id: 'b_imageFromFile',
  icon: 'image',
  labelKey: 'pdf-ribbon-image-from-file',
);

/// The spec of the b_imagePage ribbon button.
const insertImagePage = RibbonButtonSpec(
  id: 'b_imagePage',
  icon: 'image',
  labelKey: 'pdf-ribbon-insert-from-file',
);

/// The spec of the b_imageClipboard ribbon button.
const insertImageClipboard = RibbonButtonSpec(
  id: 'b_imageClipboard',
  icon: 'image',
  labelKey: 'pdf-ribbon-image-clipboard',
);

/// The spec of the b_stamp ribbon button.
const insertStamp = RibbonButtonSpec(
  id: 'b_stamp',
  icon: 'stamp',
  labelKey: 'pdf-ribbon-stamp',
);

/// The spec of the b_pageNumber ribbon button.
const insertPageNumber = RibbonButtonSpec(
  id: 'b_pageNumber',
  icon: 'pageLabels',
  labelKey: 'pdf-ribbon-page-number',
  kind: RibbonButtonKind.split,
);

/// The spec of the b_addHeader ribbon button.
const insertAddHeader = RibbonButtonSpec(
  id: 'b_addHeader',
  icon: 'headerFooter',
  labelKey: 'pdf-ribbon-add-header',
);

/// The spec of the b_addFooter ribbon button.
const insertAddFooter = RibbonButtonSpec(
  id: 'b_addFooter',
  icon: 'headerFooter',
  labelKey: 'pdf-ribbon-add-footer',
);

/// The spec of the b_textField ribbon button.
const insertTextField = RibbonButtonSpec(
  id: 'b_textField',
  icon: 'textField',
  labelKey: 'pdf-ribbon-text-field',
);

/// The spec of the b_checkboxField ribbon button.
const insertCheckboxField = RibbonButtonSpec(
  id: 'b_checkboxField',
  icon: 'checkboxField',
  labelKey: 'pdf-ribbon-checkbox',
);

/// The spec of the b_dropdownField ribbon button.
const insertDropdownField = RibbonButtonSpec(
  id: 'b_dropdownField',
  icon: 'dropdownField',
  labelKey: 'pdf-ribbon-dropdown',
);

/// The spec of the b_signatureField ribbon button.
const insertSignatureField = RibbonButtonSpec(
  id: 'b_signatureField',
  icon: 'signatureField',
  labelKey: 'pdf-ribbon-signature-field',
);
