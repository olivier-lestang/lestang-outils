/* The barrel of the PDF editor v2: the immutable state, the
   actions interface, the logs, the backstage entries ( the File
   menu ), then the chrome of the lots 283-286 ( the ribbon, the
   title bar, the status bar, the File rail ). The screen and the
   tests import this barrel only. */
// SPDX-License-Identifier: MIT.

export 'pdf_editor_actions.dart';
export 'pdf_editor_state.dart';
export 'pdf_view_log.dart';
export 'backstage/file_backstage.dart';
export 'backstage/new/new_document.dart' show blankPdfBytes;
export 'ribbon/pdf_ribbon.dart';
export 'ribbon/ribbon_model.dart';
export 'titlebar/pdf_titlebar.dart';
export 'statusbar/pdf_statusbar.dart';
export 'marks/marks_store.dart';
export 'pages/pages_store.dart';
export 'export/export_tasks.dart';
export 'rail/bookmarks_panel.dart';
export 'viewer/search_panel.dart';
