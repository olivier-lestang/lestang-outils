/* Lot 285: the shell of the standalone editor window, the mockup's
   app assembled: title bar, ribbon ( tab strip + categories ),
   document tabs, the workspace ( side rail + page area ) and the
   status bar, with the backstage covering everything when the File
   tab is open. The shell is pure: it renders the state snapshot and
   calls the actions, the stateful screen behind it owns the worker.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/features/pdf_reading/pdf_reading.dart'
    show OutlineRow;
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_state.dart';
import '../doctabs/doc_tabs.dart';
import '../rail/side_rail.dart';
import '../rail/bookmarks_panel.dart';
import '../rail/comments_panel.dart';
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
    required this.actions,
    required this.ribbonTab,
    required this.onSelectRibbonTab,
    required this.onOpenFile,
    required this.backstageOpen,
    required this.docs,
    required this.activeDoc,
    required this.onSelectDoc,
    required this.onCloseDoc,
    required this.onAddDoc,
    required this.railOn,
    required this.railPanel,
    required this.onSelectPanel,
    required this.onToggleRail,
    required this.viewer,
    required this.onDragWindow,
    this.onOpenToolbox,
    this.thumbOf,
    this.pageSizeOf,
    this.onRangeSelect,
    this.onCopyPage,
    this.thumbNamespace,
    this.outlineRows,
    this.onOutlineGo,
    this.onOpenComment,
    this.backstage,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;
  final PdfRibbonTab ribbonTab;
  final ValueChanged<PdfRibbonTab> onSelectRibbonTab;
  final VoidCallback onOpenFile;
  final bool backstageOpen;
  final List<DocTabData> docs;
  final int activeDoc;
  final ValueChanged<int> onSelectDoc;
  final ValueChanged<int> onCloseDoc;
  final VoidCallback onAddDoc;
  final bool railOn;
  final RailPanel railPanel;
  final ValueChanged<RailPanel> onSelectPanel;
  final VoidCallback onToggleRail;
  final Widget viewer;

  /// The flattened outline of the active document ( lot 290 ),
  /// null when the screen has none.
  final List<OutlineRow>? outlineRows;

  /// Walks the stage to the page of an outline row.
  final ValueChanged<int>? onOutlineGo;

  /// Lot 320: walks the stage to the page of a comment row and
  /// selects its mark, null when the screen wires nothing.
  final void Function(int page, int mark)? onOpenComment;
  final VoidCallback? onDragWindow;

  /// Opens the tools window, null on the platforms without one.
  final VoidCallback? onOpenToolbox;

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

  /// Lot 326: the file state stamp of the caller, the tiles of the
  /// rail re-key when it changes.
  final String? thumbNamespace;
  final Widget? backstage;

  @override
  Widget build(BuildContext context) {
    final body = Column(children: [
      PdfTitleBar(
        translator: translator,
        dark: dark,
        state: state,
        actions: actions,
        onDragWindow: onDragWindow,
        onOpenToolbox: onOpenToolbox,
      ),
      PdfRibbon(
        translator: translator,
        dark: dark,
        state: state,
        actions: actions,
        tab: ribbonTab,
        onSelectTab: onSelectRibbonTab,
        onOpenFile: onOpenFile,
        fileOpen: backstageOpen,
      ),
      DocTabs(
        translator: translator,
        dark: dark,
        docs: docs,
        active: activeDoc,
        onSelect: onSelectDoc,
        onClose: onCloseDoc,
        onAdd: onAddDoc,
      ),
      Expanded(
        child: Row(children: [
          if (railOn)
            /* lot 327: the rail stretches behind its drag handle,
               the thumbnails re-flow into columns as it grows */
            ResizableSideRail(
              translator: translator,
              dark: dark,
              panel: railPanel,
              onPanel: onSelectPanel,
              onHide: onToggleRail,
              /* lot 323: the rail of an empty stage sleeps, its
                 frame reads darker */
              inactive: !state.hasDocument,
              child: _railBody(),
            )
          else
            RailShowButton(
              translator: translator,
              dark: dark,
              onShow: onToggleRail,
            ),
          Expanded(child: viewer),
        ]),
      ),
      PdfStatusBar(
        translator: translator,
        dark: dark,
        state: state,
        actions: actions,
      ),
    ]);
    if (backstage == null || !backstageOpen) return body;
    return Stack(children: [body, Positioned.fill(child: backstage!)]);
  }

  Widget _railBody() {
    if (railPanel == RailPanel.thumbnails) {
      return ThumbnailsPanel(
        dark: dark,
        pageCount: state.pageCount,
        currentPage: state.currentPage,
        /* lot 302: the plain tap selects the page and walks it on
           stage ( the doctrine of Foxit and PDF-XChange ), the
           operations of the ribbon answer the tapped tile alone */
        onPage: actions.selectPageTile,
        thumbOf: thumbOf,
        pageSizeOf: pageSizeOf,
        pageSelected: state.pageSelected,
        onToggleSelect: actions.togglePageSelect,
        onMovePage: actions.movePage,
        /* lot 326: the Shift tap selects a span, the Ctrl drag
           copies the tile, the stamp keeps the tiles honest */
        onRangeSelect: onRangeSelect,
        onCopyPage: onCopyPage,
        tileNamespace: thumbNamespace,
      );
    }
    if (railPanel == RailPanel.bookmarks) {
      return BookmarksPanel(
        dark: dark,
        translator: translator,
        rows: outlineRows ?? const [],
        onGo: onOutlineGo ?? (_) {},
      );
    }
    if (railPanel == RailPanel.comments) {
      /* lot 320: the marks of the tab as comment rows, the search
         of the panel filters them and a tap opens the mark */
      return CommentsPanel(
        dark: dark,
        translator: translator,
        rows: state.comments,
        onOpen: onOpenComment ?? (_, _) {},
      );
    }
    return EmptyPanel(translator: translator, dark: dark, panel: railPanel);
  }
}
