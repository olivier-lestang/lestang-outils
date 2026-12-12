/* Lot 283: the ribbon of the editor, the HTML mockup converted:
   the underline tab strip above ( File opens the backstage ), the
   strip below with its labeled categories. The strip compacts
   itself with the window width, the pure model decides the level
   of every category, and the level changes are logged in
   design-debug.log ( debug runs alone ). The strip is a
   StatefulWidget only to remember the last levels for the log.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'ribbon_category_widget.dart';
import 'ribbon_layout.dart';
import 'ribbon_model.dart';
import 'package:lestang_outils/views/palette_editor.dart';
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
        ),
        Container(
          /* lot 294: no fixed height, the categories wrap on the
             next row when the window narrows, like the mockup */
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
