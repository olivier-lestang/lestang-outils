/* Lot 284: the status bar of the editor window, the mockup's
   footer converted: the tool chip, the file size and the protection
   badge on the left; the page navigation, the layout switch, the
   zoom control and the fit buttons on the right. One file per
   cluster lives next to this assembler. The taps are logged in
   design-debug.log ( debug runs alone ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/pdf_editor_state.dart';
import '../editor_style.dart';
import 'file_meta.dart';
import 'fit_buttons.dart';
import 'mem_workers.dart';
import 'layout_switch.dart';
import 'page_nav.dart';
import 'tool_chip.dart';
import 'zoom_control.dart';

/// The height of the status bar ( the mockup: 45 px, lot 294 ).
const kStatusBarHeight = 45.0;

/// The status bar of the editor window.
class PdfStatusBar extends StatelessWidget {
  const PdfStatusBar({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.actions,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final s = state;
    return Container(
      height: kStatusBarHeight,
      color: p.strip,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(children: [
        if (s.hasDocument) ...[
          ToolChip(
              translator: translator,
              palette: p,
              activeTool: s.activeTool),
          _sep(p),
          FileMeta(
            translator: translator,
            palette: p,
            actions: actions,
            fileSizeLabel: s.fileSizeLabel,
            isProtected: s.isProtected,
          ),
          _sep(p),
          /* the chip shrinks first when the window is narrow, its
             text ellipsizes instead of pushing the bar off-screen */
          Flexible(
              child: MemWorkersChip(translator: translator, palette: p)),
        ] else
          Text('—', style: statusText(p)),
        /* lot 295: the whole right side, from the previous-page
           button to the fit buttons, reads as ONE cluster glued
           to the right edge of the window */
        const Expanded(child: SizedBox.shrink()),
        Row(mainAxisSize: MainAxisSize.min, children: [
          PageNav(
            translator: translator,
            palette: p,
            actions: actions,
            currentPage: s.currentPage,
            pageCount: s.pageCount,
          ),
          if (s.pageCount > 0) _sep(p),
          LayoutSwitch(
              translator: translator,
              palette: p,
              actions: actions,
              viewMode: s.viewMode),
          _sep(p),
          ZoomControl(
            translator: translator,
            palette: p,
            actions: actions,
            zoomPercent: s.zoomPercent,
          ),
          _sep(p),
          FitButtons(translator: translator, palette: p, actions: actions),
        ]),
      ]),
    );
  }

  Widget _sep(EditorPalette p) => Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      color: p.border);
}
