/* Lot 256: the editor grows a ribbon and a backstage. The view
   package stays platform-pure: it renders a state, it calls an
   interface, the screen behind the interface owns the workers,
   the files and the platform. */
// SPDX-License-Identifier: MIT.

import 'package:flutter/foundation.dart';
import '../ui/rail/comment_row.dart';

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
    this.undoDepth = 0,
    this.redoDepth = 0,
    required this.recentPaths,
    required this.canMakeDefault,
    required this.searchOpen,
    required this.outlineOpen,
    required this.railOpen,
    required this.viewMode,
    required this.formatVisible,
    this.formatSelKind = 'none',
    required this.dpi,
    required this.quality,
    required this.activeTool,
    required this.docName,
    required this.modified,
    required this.zoomPercent,
    required this.currentPage,
    required this.fileSizeLabel,
    required this.isProtected,
    this.isReadOnly = false,
    this.isFreed = false,
    this.cryptKey = '',
    this.sigStatus = 'none',
    this.certified = false,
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

  /// Lot 425: how many steps the undo stack holds ( the base of the
  /// open excluded ): the length of the list the chevron of the
  /// title bar opens, 0 while the history sleeps.
  final int undoDepth;

  /// Lot 425: how many steps the redo branch holds.
  final int redoDepth;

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

  /// Lot 347: the kind of the selected mark the Format categories
  /// follow ( 'none' without a selection, 'object' for a shape,
  /// 'text' for the typewriter ).
  final String formatSelKind;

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

  /// Lot 354: the original refuses its write today ( a lock, an
  /// attribute, a permission ): the status bar wears the read
  /// only badge beside the lock.
  final bool isReadOnly;

  /// Lot 355: the probe found the write back, the badge turns
  /// clickable and the reload answers the click.
  final bool isFreed;

  /// Lot 367: the l10n key of the crypt scheme of the open
  /// document ( '' when the file carries no readable /Encrypt ):
  /// the lock badge of the status bar translates it.
  final String cryptKey;

  /// Lot 371: the signature status of the open document ( 'none',
  /// 'valid', 'partial' ): the status bar wears the signed badge.
  final String sigStatus;

  /// Lot 371: true when the document is locked by a certificate: the
  /// status bar wears the certified badge.
  final bool certified;

  /// The code of the interface language ( fr, en, zh-Hans ... ):
  /// the language segment of the title bar marks it.
  final String interfaceLang;

  /// Lot 328: the overlay a shell zone builds from the signals:
  /// the snapshot the screen last published, the interaction
  /// fields overridden by the observables that own them. Only
  /// the aspects a zone subscribes to change between two calls,
  /// so a zone never rebuilds for a state it ignores.
  PdfEditorViewState copyWith({
    bool? busy,
    bool? hasDocument,
    String? documentPath,
    int? pageCount,
    int? selectedCount,
    List<bool>? pageSelected,
    List<PdfCommentRow>? comments,
    int? marksCount,
    bool? canUndo,
    bool? canRedo,
    int? undoDepth,
    int? redoDepth,
    List<String>? recentPaths,
    bool? canMakeDefault,
    bool? searchOpen,
    bool? outlineOpen,
    bool? railOpen,
    int? viewMode,
    bool? formatVisible,
    String? formatSelKind,
    int? dpi,
    int? quality,
    String? activeTool,
    String? docName,
    bool? modified,
    double? zoomPercent,
    int? currentPage,
    String? fileSizeLabel,
    bool? isProtected,
    bool? isReadOnly,
    bool? isFreed,
    String? cryptKey,
    String? sigStatus,
    bool? certified,
    String? interfaceLang,
  }) {
    return PdfEditorViewState(
      busy: busy ?? this.busy,
      hasDocument: hasDocument ?? this.hasDocument,
      documentPath: documentPath ?? this.documentPath,
      pageCount: pageCount ?? this.pageCount,
      selectedCount: selectedCount ?? this.selectedCount,
      marksCount: marksCount ?? this.marksCount,
      canUndo: canUndo ?? this.canUndo,
      canRedo: canRedo ?? this.canRedo,
      undoDepth: undoDepth ?? this.undoDepth,
      redoDepth: redoDepth ?? this.redoDepth,
      recentPaths: recentPaths ?? this.recentPaths,
      canMakeDefault: canMakeDefault ?? this.canMakeDefault,
      searchOpen: searchOpen ?? this.searchOpen,
      outlineOpen: outlineOpen ?? this.outlineOpen,
      railOpen: railOpen ?? this.railOpen,
      viewMode: viewMode ?? this.viewMode,
      formatVisible: formatVisible ?? this.formatVisible,
      formatSelKind: formatSelKind ?? this.formatSelKind,
      dpi: dpi ?? this.dpi,
      quality: quality ?? this.quality,
      activeTool: activeTool ?? this.activeTool,
      docName: docName ?? this.docName,
      modified: modified ?? this.modified,
      zoomPercent: zoomPercent ?? this.zoomPercent,
      currentPage: currentPage ?? this.currentPage,
      fileSizeLabel: fileSizeLabel ?? this.fileSizeLabel,
      isProtected: isProtected ?? this.isProtected,
      isReadOnly: isReadOnly ?? this.isReadOnly,
      isFreed: isFreed ?? this.isFreed,
      cryptKey: cryptKey ?? this.cryptKey,
      sigStatus: sigStatus ?? this.sigStatus,
      certified: certified ?? this.certified,
      interfaceLang: interfaceLang ?? this.interfaceLang,
      pageSelected: pageSelected ?? this.pageSelected,
      comments: comments ?? this.comments,
    );
  }
}
