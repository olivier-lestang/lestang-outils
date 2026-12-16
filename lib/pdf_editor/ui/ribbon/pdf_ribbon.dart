/* Lot 283: the ribbon of the editor, the HTML mockup converted:
   the underline tab strip above ( File opens the backstage ), the
   strip below with its labeled categories. The strip compacts
   itself with the window width, the pure model decides the level
   of every category, and the level changes are logged in
   design-debug.log ( debug runs alone ). The strip is a
   StatefulWidget only to remember the last levels for the log.
   Lot 423: the strip folds on a double click of a tab or on the
   Deplier button, 180 ms in both walks. Lot 424: a strip that a
   SINGLE click of a tab opened folds at the next click of its
   body, the gesture of Word.
   SPDX-License-Identifier: MIT. */

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'ribbon_category_widget.dart';
import 'ribbon_layout.dart';
import 'ribbon_model.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'ribbon_style.dart';
import 'ribbon_tab_strip.dart';

/// The tab row and the compacting strip of the selected tab.
class PdfRibbon extends StatefulWidget {
  const PdfRibbon({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.actions,
    required this.tab,
    required this.onSelectTab,
    required this.onOpenFile,
    required this.fileOpen,
    this.open = true,
    this.onToggle,
    this.transient = false,
    this.onFold,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;
  final PdfRibbonTab tab;

  /// The tab the user picked.
  final ValueChanged<PdfRibbonTab> onSelectTab;

  /// File pressed: the backstage opens.
  final VoidCallback onOpenFile;

  /// True while the backstage covers the stage.
  final bool fileOpen;

  /// Lot 423: true while the strip under the tabs shows, false when
  /// the ribbon is folded.
  final bool open;

  /// Lot 423: the walk of the fold ( the double click of a tab, the
  /// Deplier button of the strip ). Null leaves the strip always
  /// open, the previews and the tests read it that way.
  final VoidCallback? onToggle;

  /// Lot 424: the strip showed on a SINGLE click of a tab, so it
  /// folds at the next click of its body: the gesture of Word, the
  /// ribbon comes for one visit.
  final bool transient;

  /// Lot 424: folds the strip once the click that just answered has
  /// done its work. Null leaves the strip alone ( the tests, the
  /// previews ).
  final VoidCallback? onFold;

  @override
  State<PdfRibbon> createState() => _PdfRibbonState();
}

class _PdfRibbonState extends State<PdfRibbon> {
  List<RibbonCategoryMode>? _lastModes;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    /* lot 347: the Format categories follow the kind of the
       selected mark, the state of the zone stays fresh with the
       marks digest */
    final spec = tabSpecOf(widget.tab, widget.state.formatSelKind);
    /* lot 294: no fixed height, the categories wrap on the next row
       when the window narrows, like the mockup */
    final strip = Container(
      constraints: const BoxConstraints(minHeight: kRibbonHeight),
      decoration: BoxDecoration(
        color: p.chrome,
        border: Border(bottom: BorderSide(color: p.borderStrong)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 3, 6, 0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final modes =
              computeCategoryModes(constraints.maxWidth, spec.categories);
          _logModes(modes);
          return Wrap(
            children: [
              for (var i = 0; i < spec.categories.length; i++)
                RibbonCategoryWidget(
                  category: spec.categories[i],
                  mode: modes[i],
                  last: i == spec.categories.length - 1,
                  translator: widget.translator,
                  palette: p,
                  state: widget.state,
                  actions: widget.actions,
                ),
            ],
          );
        },
      ),
    );
    final body = widget.transient
        ? Listener(
            onPointerUp: (_) {
              final fold = widget.onFold;
              if (fold == null) return;
              pdfViewLog('ribbon folds after its click');
              scheduleMicrotask(fold);
            },
            child: strip,
          )
        : strip;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RibbonTabStrip(
          translator: widget.translator,
          palette: p,
          tab: widget.tab,
          formatVisible: widget.state.formatVisible,
          fileOpen: widget.fileOpen,
          onSelectTab: widget.onSelectTab,
          onOpenFile: widget.onOpenFile,
          collapsed: !widget.open,
          onToggle: widget.onToggle,
        ),
        /* lot 423: the fold of the strip, 180 ms in both walks, the
           tabs never jump: the strip slides under its own row. Lot
           424: a strip that a single click opened folds at the next
           click of its body, the microtask lets the command of the
           button answer first. */
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: widget.open ? body : const SizedBox(height: 0),
        ),
      ],
    );
  }

  /// One design line per compaction change, debug runs alone.
  void _logModes(List<RibbonCategoryMode> modes) {
    final last = _lastModes;
    _lastModes = modes;
    if (last == null || last.length != modes.length) {
      pdfViewLog('${widget.tab.name} modes: ${modes.map((m) => m.name)}');
      return;
    }
    for (var i = 0; i < modes.length; i++) {
      if (last[i] != modes[i]) {
        pdfViewLog(
            '${widget.tab.name} modes: ${modes.map((m) => m.name)}');
        return;
      }
    }
  }
}
