/* Lot 256: the editor grows a ribbon and a backstage. The view
   package stays platform-pure: it renders a state, it calls an
   interface, the screen behind the interface owns the workers,
   the files and the platform. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/foundation.dart';
import 'rail/comment_row.dart';

/// What the ribbon and the backstage need to draw themselves: a
/// snapshot of the editor, cheap to build, immutable, no worker
/// and no platform call inside.
@immutable
class PdfEditorViewState {
  const PdfEditorViewState({
    required this.busy,
    required this.hasDocument,
    required this.documentPath,
    required this.pageCount,
    required this.selectedCount,
    required this.marksCount,
    this.canUndo = false,
    this.canRedo = false,
    required this.recentPaths,
    required this.canMakeDefault,
    required this.searchOpen,
    required this.outlineOpen,
    required this.railOpen,
    required this.viewMode,
    required this.formatVisible,
    required this.dpi,
    required this.quality,
    required this.activeTool,
    required this.docName,
    required this.modified,
    required this.zoomPercent,
    required this.currentPage,
    required this.fileSizeLabel,
    required this.isProtected,
    required this.interfaceLang,
    this.pageSelected = const [],
    this.comments = const [],
  });

  /// True while a worker runs ( every action button sleeps ).
  final bool busy;

  /// True when a tab holds a living document.
  final bool hasDocument;

  /// The path of the open document, null on the empty stage.
  final String? documentPath;

  /// The page count of the current tab.
  final int pageCount;

  /// How many tiles the selection holds.
  final int selectedCount;

  /// Lot 288: the selection flag of every page tile ( the long
  /// press of a thumbnail toggles it ), empty when no document.
  final List<bool> pageSelected;

  /// Lot 320: the marks of the current tab as comment rows for the
  /// rail panel, empty when no document.
  final List<PdfCommentRow> comments;

  /// The annotation count of the current tab.
  final int marksCount;

  /// Lot 318: true while the undo stacks hold a step ( the marks
  /// first, the page operations behind them ): the undo buttons
  /// of the ribbon and of the quick access read it.
  final bool canUndo;

  /// Lot 318: true while the redo stacks hold a step.
  final bool canRedo;

  /// The recent documents, the newest first ( full paths ).
  final List<String> recentPaths;

  /// True on Windows only ( the default viewer asks the registry ).
  final bool canMakeDefault;

  /// True while the search bar sits on the stage.
  final bool searchOpen;

  /// True while the outline panel sits on the stage.
  final bool outlineOpen;

  /// True while the thumbnail rail sits on the stage.
  final bool railOpen;

  /// The view mode of the stage: 0 grid, 1 continuous, 2 double.
  final int viewMode;

  /// True when a page is zoomed and a tool or a mark is active: the
  /// Format tab shows then, and only then.
  final bool formatVisible;

  /// The DPI of the raster exports.
  final int dpi;

  /// The JPEG quality of the raster exports.
  final int quality;

  /// The name of the active mark tool ( PdfMarkTool.select.name
  /// ... ): the ribbon highlights the matching tool button.
  final String activeTool;

  /// The file name of the open document, null on the empty stage:
  /// the title bar wears it next to the app name.
  final String? docName;

  /// True while the document holds unsaved changes: the title bar
  /// and the document tabs wear the modified badge.
  final bool modified;

  /// The zoom of the stage in percent ( 25..400 ): the slider and
  /// the value box of the status bar read it.
  final double zoomPercent;

  /// The page on stage, 1-based: the page navigation of the status
  /// bar reads it.
  final int currentPage;

  /// The human-readable size of the open file ( "1,2 Mo" ): the
  /// status bar wears it, empty on the empty stage.
  final String fileSizeLabel;

  /// True while the document is protected: the status bar wears
  /// the lock badge.
  final bool isProtected;

  /// The code of the interface language ( fr, en, zh-Hans ... ):
  /// the language segment of the title bar marks it.
  final String interfaceLang;
}
