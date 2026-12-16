/* Lot 328: the signals of the editor, the way the retained UI
   of the mature software works: the interaction state ( the
   zoom, the page on stage, the layout, the tool, the rail, the
   search, the inline text, the selection of the tiles, the
   marks, the ribbon tab ) lives in observables, every zone of
   the shell subscribes to the aspects it draws alone, and a
   walk of the zoom slider never rebuilds the ribbon. The
   document lifecycle ( open, close, save, the recents, the
   outline, the backstage ) stays on the screen: those events
   change the whole window and rebuild it honestly.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/foundation.dart';
import 'comment_threads.dart' show PdfCommentThread;
import '../ui/rail/comment_row.dart';
import '../ui/rail/side_rail.dart';
import '../ui/ribbon/ribbon_model.dart';

/// Lot 328: the digest of the marks store at one instant, built
/// by the screen after every mutation: the counts and the undo
/// flags the ribbon and the bar read, the rows the comments
/// panel lists. Immutable, cheap to hand around.
@immutable
class EditorMarks {
  const EditorMarks({
    this.count = 0,
    this.canUndo = false,
    this.canRedo = false,
    this.comments = const [],
    this.selKind = 'none',
    this.threads = const [],
    this.selfAuthor = '',
    this.selUid = -1,
    this.undoLabels = const [],
    this.redoLabels = const [],
  });

  final int count;
  final bool canUndo;
  final bool canRedo;
  final List<PdfCommentRow> comments;

  /// Lot 426: the wording of the steps the history can walk back,
  /// newest LAST ( the list of the chevrons reads the stack
  /// reversed ), and the wording of the steps of the redo branch.
  /// The depth of each stack answers the length of its list: the
  /// two follow the digest, so a chevron wakes the moment a walk
  /// lands, without waiting for a rebuild of the screen.
  final List<String> undoLabels;
  final List<String> redoLabels;

  /// Lot 419: the comment threads of the active document, oldest
  /// first, the comments panel of the rail reads them.
  final List<PdfCommentThread> threads;

  /// Lot 419: the author of the session, their own words open on
  /// a tap inside the threads.
  final String selfAuthor;

  /// Lot 347: the kind of the selected mark the Format tab reads (
  /// 'none' when the stage holds no selection, 'object' for a
  /// shape, 'text' for the typewriter ).
  final String selKind;

  /// Lot 422: the uid of the selected mark, -1 when the stage holds
  /// no selection. The comments panel reads it: the thread anchored
  /// on that object wears the red border of the thread in force.
  final int selUid;
}

/// Lot 328: the page selection of the rail at one instant: the
/// flags of the tiles ( false past the page count ) and how
/// many the ribbon answers.
@immutable
class EditorSelection {
  const EditorSelection({this.flags = const [], this.count = 0});

  final List<bool> flags;
  final int count;
}

/// Lot 328: the observables of the editor. The screen owns one,
/// writes into it through its actions and bumps the digests
/// after every store mutation; the shell zones merge the
/// aspects they draw and rebuild alone.
class EditorSignals {
  EditorSignals({
    double zoom = 100,
    int page = 1,
    int layout = 2,
    String tool = 'select',
    bool railOn = true,
    RailPanel railPanel = RailPanel.thumbnails,
    bool searchOn = false,
    bool editingText = false,
    PdfRibbonTab tab = PdfRibbonTab.home,
    bool ribbonOpen = true,
    bool ribbonTransient = false,
    EditorMarks marks = const EditorMarks(),
    EditorSelection selection = const EditorSelection(),
  })  : zoom = ValueNotifier<double>(zoom),
        page = ValueNotifier<int>(page),
        layout = ValueNotifier<int>(layout),
        tool = ValueNotifier<String>(tool),
        railOn = ValueNotifier<bool>(railOn),
        railPanel = ValueNotifier<RailPanel>(railPanel),
        searchOn = ValueNotifier<bool>(searchOn),
        editingText = ValueNotifier<bool>(editingText),
        tab = ValueNotifier<PdfRibbonTab>(tab),
        ribbonOpen = ValueNotifier<bool>(ribbonOpen),
        ribbonTransient = ValueNotifier<bool>(ribbonTransient),
        marks = ValueNotifier<EditorMarks>(marks),
        selection = ValueNotifier<EditorSelection>(selection);

  /// The zoom of the stage in percent, 25..400.
  final ValueNotifier<double> zoom;

  /// The page on stage, 1-based.
  final ValueNotifier<int> page;

  /// The view mode of the stage: 0 grid, 1 continuous, 2 double.
  final ValueNotifier<int> layout;

  /// The name of the active mark tool.
  final ValueNotifier<String> tool;

  /// True while the rail sits on the stage.
  final ValueNotifier<bool> railOn;

  /// The panel the rail wears.
  final ValueNotifier<RailPanel> railPanel;

  /// True while the search bar overlays the stage.
  final ValueNotifier<bool> searchOn;

  /// True while the selected text box takes its words inline.
  final ValueNotifier<bool> editingText;

  /// The ribbon tab the strip wears.
  final ValueNotifier<PdfRibbonTab> tab;

  /// Lot 423: true while the strip under the tabs shows, false when
  /// the ribbon is folded ( the double click of a tab folds it, the
  /// Deplier button and the double click unfold it ).
  final ValueNotifier<bool> ribbonOpen;

  /// Lot 424: the strip showed on a SINGLE click of a tab, and it
  /// walks back down at the next click, the gesture of Word: the
  /// tab opens the ribbon for one visit, the Deplier button and
  /// the double click pin it.
  final ValueNotifier<bool> ribbonTransient;

  /// The digest of the marks store.
  final ValueNotifier<EditorMarks> marks;

  /// The page selection of the rail.
  final ValueNotifier<EditorSelection> selection;

  /// Lot 328: the screen walks away, the observables walk with
  /// it.
  void dispose() {
    zoom.dispose();
    page.dispose();
    layout.dispose();
    tool.dispose();
    railOn.dispose();
    railPanel.dispose();
    searchOn.dispose();
    editingText.dispose();
    tab.dispose();
    ribbonOpen.dispose();
    ribbonTransient.dispose();
    marks.dispose();
    selection.dispose();
  }
}
