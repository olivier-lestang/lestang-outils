/* Lot 284: the status bar of the editor window, the mockup's
   footer converted: the tool chip, the file size and the protection
   badge on the left; the page navigation, the layout switch, the
   zoom control and the fit buttons on the right. One file per
   cluster lives next to this assembler. The taps are logged in
   design-debug.log ( debug runs alone ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/shared/mock_spinner.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'file_meta.dart';
import 'fit_buttons.dart';
import 'mem_workers.dart';
import 'layout_switch.dart';
import 'page_nav.dart';
import 'tool_chip.dart';
import 'window_size.dart';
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
    return SizedBox(
      height: kStatusBarHeight,
      /* lot 366: the bar reads a Material, not a Container: the
         ink of its buttons ( the zoom steps, the page arrows, the
         fits ) paints on the nearest Material, the opaque
         Container of the old road sat ON it and the feedback
         never showed */
      child: Material(
        color: p.strip,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(children: [
        /* lot 384: the busy wheel of the bar: the ribbon greys
           its buttons alone during a heavy walk ( an open, a
           save ), the user read a frozen app; the bar answers
           with its small wheel and its tooltip word while the
           walk runs */
        if (s.busy) ...[
          /* lot 490: the wheel keeps the flat red of the HTML
             mockup in both brightnesses; the dark accent is a
             lighter pink and is not the illustration of the charte.
             The grey track is the one of the same mockup. */
          Tooltip(
            message: translator('pdf-status-busy'),
            child: MockSpinner(color: kRedPrimary, track: p.border),
          ),
          _sep(p),
        ],
        /* lot 298: one status bar for the whole editor, whatever
           the stage holds: with a document the tool chip, the file
           meta and the memory counter walk the left side, without
           one the memory counter answers alone; the left cluster
           owns ALL the free space ( a single Expanded ), so the
           right cluster stays glued to the right edge in both
           states, and the mem chip shrinks first when the window
           is narrow */
        Expanded(
          child: s.hasDocument
              ? Row(children: [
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
                    isReadOnly: s.isReadOnly,
                    isFreed: s.isFreed,
                    cryptKey: s.cryptKey,
                    sigStatus: s.sigStatus,
                    certified: s.certified,
                  ),
                  _sep(p),
                  Flexible(
                      child: MemWorkersChip(translator: translator, palette: p)),
                  _sep(p),
                  Flexible(
                      child: WindowSizeChip(
                          translator: translator, palette: p)),
                ])
              : Row(children: [
                  Flexible(
                      child: MemWorkersChip(translator: translator, palette: p)),
                  _sep(p),
                  Flexible(
                      child: WindowSizeChip(
                          translator: translator, palette: p)),
                ]),
        ),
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
            dark: dark,
          ),
          _sep(p),
          FitButtons(translator: translator, palette: p, actions: actions),
        ]),
      ]),
        ),
      ),
    );
  }

  Widget _sep(Palette p) => Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      /* lot 366: the strong border grey of the palette ( the one
         of the boxes of the app ), the plain one read too weak */
      color: p.borderStrong);
}
