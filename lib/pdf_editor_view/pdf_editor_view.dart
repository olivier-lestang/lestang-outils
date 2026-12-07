/* The view package of the PDF editor: the state, the actions, the
   logs, the backstage ( the File menu ). The lots 283 and 284 live
   in pdf_editor_v2 ( the ribbon, the title bar, the status bar, the
   rebuilt File rail ) and are re-exported here, so the screen
   imports this barrel only. */
// SPDX-License-Identifier: MIT.

export 'pdf_editor_actions.dart';
export 'pdf_editor_state.dart';
export 'pdf_view_log.dart';
export 'package:lestang_outils/pdf_editor_v2/backstage/button_file.dart';
export 'backstage/new/new_document.dart' show blankPdfBytes;
export 'package:lestang_outils/pdf_editor_v2/ribbon/pdf_ribbon.dart';
export 'package:lestang_outils/pdf_editor_v2/ribbon/ribbon_model.dart';
export 'package:lestang_outils/pdf_editor_v2/titlebar/pdf_titlebar.dart';
export 'package:lestang_outils/pdf_editor_v2/statusbar/pdf_statusbar.dart';
