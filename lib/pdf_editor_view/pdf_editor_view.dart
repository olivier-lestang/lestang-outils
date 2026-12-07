/* Lot 283: the view package of the PDF editor: the ribbon ( the
   tab row, the compacting strip, one folder per tab category,
   one file per button ) and the backstage ( the File menu ). The
   screen imports this barrel only. */
// SPDX-License-Identifier: MIT.

export 'pdf_editor_actions.dart';
export 'pdf_editor_state.dart';
export 'pdf_view_log.dart';
export 'backstage/button_file.dart';
export 'backstage/new/new_document.dart' show blankPdfBytes;
export 'ribbon/pdf_ribbon.dart';
export 'ribbon/ribbon_model.dart';
export 'titlebar/pdf_titlebar.dart';
export 'statusbar/pdf_statusbar.dart';
