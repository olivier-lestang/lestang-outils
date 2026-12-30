/* Lot 285: the shell of the standalone editor window, the mockup's
   app assembled: title bar, ribbon ( tab strip + categories ),
   document tabs, the workspace ( side rail + page area ) and the
   status bar, with the backstage covering the stage under the
   title bar when the File tab is open. The shell is pure: it renders the state snapshot and
   calls the actions, the stateful screen behind it owns the worker.
   Lot 328: the retained UI, the way the mature software works: the
   interaction state lives in the signals, every zone ( the title
   bar, the ribbon, the rail, the status bar ) subscribes to the
   aspects it draws alone and rebuilds alone, a walk of the zoom
   slider never rebuilds the ribbon.
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart'
    show OutlineRow;
import 'package:lestang_outils/pdf_editor/model/comment_threads.dart'
    show CommentPanelActions;
import 'package:lestang_outils/pdf_editor/model/editor_signals.dart';
import 'package:lestang_outils/pdf_editor/model/layer_order.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/wheel_scroll.dart';
import '../doctabs/doc_tabs.dart';
import '../rail/side_rail.dart';
import '../rail/bookmarks_panel.dart';
import '../rail/comments_panel.dart';
import '../rail/layers_panel.dart';
import '../rail/thumbnails_panel.dart';
import '../ribbon/pdf_ribbon.dart';
import '../ribbon/ribbon_model.dart';
import '../statusbar/pdf_statusbar.dart';
import '../titlebar/pdf_titlebar.dart';

/// The whole editor window, backstage included.
class PdfEditorShell extends StatelessWidget {
  const PdfEditorShell({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.signals,
    required this.actions,
    required this.onSelectRibbonTab,
    required this.onOpenFile,
    required this.backstageOpen,
    required this.docs,
    required this.activeDoc,
    required this.onSelectDoc,
    required this.onCloseDoc,
    required this.onAddDoc,
    required this.onSelectPanel,
    required this.onToggleRail,
    required this.viewer,
    this.layerMarks = const <PdfMarkModel>[],
    this.selectedLayerUid,
    this.onSelectLayer,
    this.onLayerRename,
    this.onLayerToggleVisibility,
    this.onLayerToggleLock,
    required this.onDragWindow,
    this.onOpenTools,
    this.thumbOf,
    this.pageSizeOf,
    this.onRangeSelect,
    this.onCopyPage,
    this.onUndoRealign,
    this.realignUndoablePages = const [],
    this.thumbNamespace,
    this.outlineRows,
    this.onOutlineGo,
    this.onOpenComment,
    this.commentActions,
    this.backstage,
    this.onUndoSteps,
    this.onRedoSteps,
    this.findController,
    this.findFocus,
    this.findTail = '',
    this.onFindChanged,
    this.onFindSubmitted,
    this.wheelMode,
    this.onWheelModeChanged,
    this.zoneFocusNodes,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;

  /// Lot 328: the observables of the interaction state, the
  /// zones of the window subscribe to the aspects they draw.
  final EditorSignals signals;
  final PdfEditorActions actions;

  /// Lot 501: temporary wheel mode selector of the test branch.
  final WheelScrollMode? wheelMode;
  final ValueChanged<WheelScrollMode>? onWheelModeChanged;

  /// Lot 633: the four F6 zone nodes, supplied by the screen.
  final List<FocusNode>? zoneFocusNodes;

  final ValueChanged<PdfRibbonTab> onSelectRibbonTab;
  final VoidCallback onOpenFile;
  final bool backstageOpen;
  final List<DocTabData> docs;
  final int activeDoc;
  final ValueChanged<int> onSelectDoc;
  final ValueChanged<int> onCloseDoc;
  final VoidCallback onAddDoc;
  final ValueChanged<RailPanel> onSelectPanel;
  final VoidCallback onToggleRail;
  final Widget viewer;

  /// Lot 634: the annotations of the current page, bottom first.
  final List<PdfMarkModel> layerMarks;
  final int? selectedLayerUid;
  final ValueChanged<int>? onSelectLayer;
  final void Function(int uid, String name)? onLayerRename;
  final ValueChanged<int>? onLayerToggleVisibility;
  final ValueChanged<int>? onLayerToggleLock;

  /// The flattened outline of the active document ( lot 290 ),
  /// null when the screen has none.
  final List<OutlineRow>? outlineRows;

  /// Walks the stage to the page of an outline row.
  final ValueChanged<int>? onOutlineGo;

  /// Lot 320: walks the stage to the page of a comment row and
  /// selects its mark, null when the screen wires nothing.
  final void Function(int page, int mark)? onOpenComment;

  /// Lot 419: the walks of the comment threads of the rail, null
  /// when the screen wires nothing ( the empty stage ).
  final CommentPanelActions? commentActions;
  final VoidCallback? onDragWindow;

  /// Opens the tools window, null on the platforms without one.
  final VoidCallback? onOpenTools;

  /// Builds the thumbnail of a 1-based page for the rail, null when
  /// no renderer is available.
  final Widget Function(int page)? thumbOf;

  /// The size of a 1-based page in PDF points, null when the screen
  /// has none; the thumbnail tiles keep the aspect of the page.
  final List<double> Function(int page)? pageSizeOf;

  /// Lot 326: the Shift tap of a tile selects the span that runs
  /// from the anchor of the screen to the tapped page.
  final ValueChanged<int>? onRangeSelect;

  /// Lot 326: the Ctrl drag of a tile asks the screen to copy the
  /// page instead of moving it.
  final void Function(int from, int to)? onCopyPage;

  /// Lot 511: exact realignment undo of the selected thumbnail pages.
  final ValueChanged<List<int>>? onUndoRealign;
  final List<int> realignUndoablePages;

  /// Lot 326: the file state stamp of the caller, the tiles of the
  /// rail re-key when it changes.
  final String? thumbNamespace;
  final Widget? backstage;

  /// Lot 425: walks [n] steps of the history back or forward at
  /// once, the list of the chevrons of the title bar. Null leaves
  /// the two chevrons asleep.
  final ValueChanged<int>? onUndoSteps;
  final ValueChanged<int>? onRedoSteps;

  /// Lot 430: the search of the document lives in the box of the
  /// title bar, the screen lends its pair of the field, the rank of
  /// the hit the stage shows and the two walks of the query.
  final TextEditingController? findController;
  final FocusNode? findFocus;
  final String findTail;
  final ValueChanged<String>? onFindChanged;
  final VoidCallback? onFindSubmitted;

  @override
  Widget build(BuildContext context) {
    final s = signals;
    /* lot 366: the title bar keeps its own seat above everything:
       the backstage of the File menu covers the stage, never the
       bar ( the drag, the maximize and the close stay on the
       road, the user never loses the way home ) */
    final title = _zone([s.searchOn, s.marks], () {
      final live = _live();
      return PdfTitleBar(
        translator: translator,
        dark: dark,
        state: live,
        actions: actions,
        onDragWindow: onDragWindow,
        onOpenTools: onOpenTools,
        /* lot 425: the chevrons of the history read the depth of the
           two stacks and walk n steps at once */
        undoDepth: live.undoDepth,
        redoDepth: live.redoDepth,
        /* lot 426: the wording of the two stacks, the list of the
           chevrons names its steps with it */
        undoLabels: s.marks.value.undoLabels,
        redoLabels: s.marks.value.redoLabels,
        onUndoSteps: onUndoSteps,
        onRedoSteps: onRedoSteps,
        /* lot 430: the field of the search of the document */
        findController: findController,
        findFocus: findFocus,
        findTail: findTail,
        onFindChanged: onFindChanged,
        onFindSubmitted: onFindSubmitted,
      );
    });
    final body = Column(children: [
      _focusZone(_zone([
        s.tab,
        s.tool,
        s.marks,
        s.selection,
        s.searchOn,
        s.ribbonOpen,
        s.ribbonTransient,
        s.editingText,
        if (findFocus != null) findFocus!,
      ], () => PdfRibbon(
            translator: translator,
            dark: dark,
            state: _live(),
            actions: actions,
            tab: s.tab.value,
            /* lot 424: the tab answers the screen FIRST, then the
               fold. A folded ribbon unfolds for one visit on a single
               click ( the gesture of Word ), a ribbon that came for
               one visit folds when the same tab answers again, and a
               click on another tab keeps it up on that tab. */
            onSelectTab: (tab) {
              final same = tab == s.tab.value;
              onSelectRibbonTab(tab);
              if (!s.ribbonOpen.value) {
                s.ribbonOpen.value = true;
                s.ribbonTransient.value = true;
              } else if (s.ribbonTransient.value && same) {
                s.ribbonOpen.value = false;
                s.ribbonTransient.value = false;
              }
            },
            onOpenFile: onOpenFile,
            fileOpen: backstageOpen,
            keyTipsEnabled: !backstageOpen &&
                !s.editingText.value &&
                (findFocus?.hasFocus != true),
            /* lot 423: the fold of the strip, the double click of a
               tab and the Deplier button answer it. Lot 424: that
               walk PINS the ribbon, a click in the body of a ribbon
               that came for one visit folds it back. */
            open: s.ribbonOpen.value,
            transient: s.ribbonTransient.value,
            onToggle: () {
              s.ribbonOpen.value = !s.ribbonOpen.value;
              s.ribbonTransient.value = false;
            },
            onFold: () {
              s.ribbonOpen.value = false;
              s.ribbonTransient.value = false;
            },
          )), _zoneNode(0)),
      _focusZone(DocTabs(
        translator: translator,
        dark: dark,
        docs: docs,
        active: activeDoc,
        onSelect: onSelectDoc,
        onClose: onCloseDoc,
        onAdd: onAddDoc,
      ), _zoneNode(1)),
      Expanded(
        child: Row(children: [
          _railZone(),
          /* lot 455: the ground of the stage answers PLAIN. The
             two shadow bands of the lot 436 washed the window
             with a fading gradient, Olivier asked for one
             uniform colour: the bands walk out and the pages sit
             on the plain ground of the window itself, the strip
             of the tabs keeps its own kGray500 line and the
             status bar its own chrome */
          Expanded(
            child: _focusZone(viewer, _zoneNode(2)),
          ),
        ]),
      ),
      _focusZone(_zone([s.zoom, s.page, s.layout, s.marks, s.selection, s.railOn],
          () => PdfStatusBar(
                translator: translator,
                dark: dark,
                state: _live(),
                actions: actions,
                pageSizeOf: pageSizeOf,
                wheelMode: wheelMode,
                onWheelModeChanged: onWheelModeChanged,
              )), _zoneNode(3)),
    ]);
    if (backstage == null || !backstageOpen) {
      return Column(children: [title, Expanded(child: body)]);
    }
    return Column(children: [
      title,
      Expanded(
        child: Stack(
          children: [body, Positioned.fill(child: backstage!)],
        ),
      ),
    ]);
  }

  FocusNode? _zoneNode(int index) {
    final nodes = zoneFocusNodes;
    return nodes != null && index < nodes.length ? nodes[index] : null;
  }

  /* Lot 633: a visible frame around the zone owned by F6. The
     transparent frame at rest keeps the layout stable. */
  Widget _focusZone(Widget child, FocusNode? node) {
    if (node == null) return child;
    return Focus(
      focusNode: node,
      child: Builder(
        builder: (context) {
          final focused = Focus.of(context).hasFocus;
          return Container(
            decoration: focused
                ? BoxDecoration(
                    border: Border.all(
                        color: const Color(0xFF2684FF), width: 1))
                : null,
            child: child,
          );
        },
      ),
    );
  }

  /* lot 328: one zone of the retained UI. The zone rebuilds when
     one of its aspects changes and never for a state it ignores */
  Widget _zone(List<Listenable> aspects, Widget Function() build) {
    return AnimatedBuilder(
      animation: Listenable.merge(aspects),
      builder: (context, _) => build(),
    );
  }

  /* lot 328: the overlay of the signals over the snapshot the
     screen published: the interaction fields read the observables,
     the lifecycle fields ( the documents, the recents, the
     backstage ) stay with the screen */
  PdfEditorViewState _live() {
    final s = signals;
    final sel = s.selection.value;
    final marks = s.marks.value;
    return state.copyWith(
      zoomPercent: s.zoom.value,
      currentPage: s.page.value,
      viewMode: s.layout.value,
      activeTool: s.tool.value,
      railOpen: s.railOn.value,
      searchOpen: s.searchOn.value,
      outlineOpen:
          s.railOn.value && s.railPanel.value == RailPanel.bookmarks,
      /* lot 347: the Format tab answers a selected mark under the
         plain select tool too, the categories follow the kind of
         the selection */
      formatVisible: state.hasDocument &&
          (s.tool.value != 'select' || marks.selKind != 'none'),
      formatSelKind: marks.selKind,
      pageSelected: sel.flags,
      selectedCount: sel.count,
      comments: marks.comments,
      marksCount: marks.count,
      canUndo: marks.canUndo,
      canRedo: marks.canRedo,
      /* lot 426: the depth of the two stacks of the history follows
         the digest of the marks, never the snapshot of the screen:
         the chevron of the undo wakes the moment a walk lands, the
         old road kept the count of the last rebuild and the click
         fell on a sleeping chevron */
      undoDepth: marks.undoLabels.length,
      redoDepth: marks.redoLabels.length,
    );
  }

  Widget _railZone() {
    final s = signals;
    return _zone([s.railOn, s.railPanel, s.page, s.selection, s.marks],
        () {
      if (!s.railOn.value) {
        return RailShowButton(
          translator: translator,
          dark: dark,
          onShow: onToggleRail,
        );
      }
      /* lot 327: the rail stretches behind its drag handle, the
         thumbnails re-flow into columns as it grows */
      return ResizableSideRail(
        translator: translator,
        dark: dark,
        panel: s.railPanel.value,
        onPanel: onSelectPanel,
        onHide: onToggleRail,
        /* lot 323: the rail of an empty stage sleeps, its
           frame reads darker */
        inactive: !state.hasDocument,
        child: _railBody(),
      );
    });
  }

  Widget _railBody() {
    final s = signals;
    if (s.railPanel.value == RailPanel.thumbnails) {
      final live = _live();
      return ThumbnailsPanel(
        dark: dark,
        pageCount: live.pageCount,
        currentPage: live.currentPage,
        /* lot 302: the plain tap selects the page and walks it on
           stage ( the doctrine of Foxit and PDF-XChange ), the
           operations of the ribbon answer the tapped tile alone */
        onPage: actions.selectPageTile,
        thumbOf: thumbOf,
        pageSizeOf: pageSizeOf,
        pageSelected: live.pageSelected,
        onToggleSelect: actions.togglePageSelect,
        onMovePage: actions.movePage,
        /* lot 326: the Shift tap selects a span, the Ctrl drag
           copies the tile, the stamp keeps the tiles honest */
        onRangeSelect: onRangeSelect,
        onCopyPage: onCopyPage,
        onUndoRealign: onUndoRealign,
        canUndoRealign: (page) => realignUndoablePages.contains(page),
        undoRealignLabel: onUndoRealign == null
            ? null
            : translator('pdf-realign-undo'),
        tileNamespace: thumbNamespace,
      );
    }
    if (s.railPanel.value == RailPanel.bookmarks) {
      return BookmarksPanel(
        dark: dark,
        translator: translator,
        rows: outlineRows ?? const [],
        onGo: onOutlineGo ?? (_) {},
      );
    }
    if (s.railPanel.value == RailPanel.comments) {
      /* lot 419: the threads of the tab walk in from the digest,
         the panel owns its filter bar and its composers, the
         actions bundle walks the store of the screen */
      final m = s.marks.value;
      return CommentThreadsPanel(
        dark: dark,
        translator: translator,
        threads: m.threads,
        selfAuthor: m.selfAuthor,
        selectedUid: m.selUid,
        hasDocument: state.hasDocument,
        actions: commentActions,
      );
    }
    if (s.railPanel.value == RailPanel.layers) {
      return LayersPanel(
        translator: translator,
        dark: dark,
        marks: layerMarks,
        selectedUid: selectedLayerUid,
        onSelect: onSelectLayer ?? (_) {},
        onRename: (uid, name) {
          final cb = onLayerRename;
          if (cb != null) cb(uid, name);
        },
        onToggleVisibility: (uid) {
          final cb = onLayerToggleVisibility;
          if (cb != null) cb(uid);
        },
        onToggleLock: (uid) {
          final cb = onLayerToggleLock;
          if (cb != null) cb(uid);
        },
        onMove: (move) {
          final command = switch (move) {
            LayerMove.front => 'layer:front',
            LayerMove.forward => 'layer:forward',
            LayerMove.backward => 'layer:backward',
            LayerMove.back => 'layer:back',
          };
          actions.runCommand(command);
        },
      );
    }
    return EmptyPanel(
      translator: translator,
      dark: dark,
      panel: s.railPanel.value,
    );
  }
}
