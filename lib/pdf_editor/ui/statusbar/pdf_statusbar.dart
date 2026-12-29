/* Lot 284: the status bar of the editor window, the mockup's
   footer converted: the tool chip, the file size and the protection
   badge on the left; the page navigation, the layout switch, the
   zoom control and the fit buttons on the right. One file per
   cluster lives next to this assembler. The taps are logged in
   design-debug.log ( debug runs alone ).
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/wheel_scroll.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_units.dart'
    show pdfUnitsNative, pdfPageSizePtLabelMm;
import 'file_meta.dart';
import 'page_size.dart';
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
    this.pageSizeOf,
    this.wheelMode,
    this.onWheelModeChanged,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;

  /// The size of a 1-based page in PDF points, when the screen has one.
  final List<double> Function(int page)? pageSizeOf;

  /// Lot 501: temporary wheel mode selector of the test branch.
  final WheelScrollMode? wheelMode;
  final ValueChanged<WheelScrollMode>? onWheelModeChanged;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final s = state;
    final pageSizeText = pageSizeOf == null
        ? ''
        : pdfPageSizePtLabelMm(pageSizeOf!(s.currentPage), pdfUnitsNative());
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
                  _sep(context, p),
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
                  _sep(context, p),
                  Flexible(
                      child: MemWorkersChip(translator: translator, palette: p)),
                  _sep(context, p),
                  Flexible(
                      child: WindowSizeChip(
                          translator: translator, palette: p)),
                  if (pageSizeText.isNotEmpty) ...[
                    _sep(context, p),
                    Flexible(
                        child: PageSizeChip(
                            label: pageSizeText, palette: p)),
                  ],
                ])
              : Row(children: [
                  Flexible(
                      child: MemWorkersChip(translator: translator, palette: p)),
                  _sep(context, p),
                  Flexible(
                      child: WindowSizeChip(
                          translator: translator, palette: p)),
                ]),
        ),
        Row(mainAxisSize: MainAxisSize.min, children: [
          if (wheelMode != null && onWheelModeChanged != null) ...[
            _wheelModeButton(p),
            _sep(context, p),
          ],
          PageNav(
            translator: translator,
            palette: p,
            actions: actions,
            currentPage: s.currentPage,
            pageCount: s.pageCount,
          ),
          if (s.pageCount > 0) _sep(context, p),
          LayoutSwitch(
              translator: translator,
              palette: p,
              actions: actions,
              viewMode: s.viewMode),
          _sep(context, p),
          ZoomControl(
            translator: translator,
            palette: p,
            actions: actions,
            zoomPercent: s.zoomPercent,
            dark: dark,
          ),
          _sep(context, p),
          FitButtons(translator: translator, palette: p, actions: actions),
        ]),
      ]),
        ),
      ),
    );
  }

  Widget _wheelModeButton(Palette p) {
    final mode = wheelMode!;
    return PopupMenuButton<WheelScrollMode>(
      tooltip: 'Mode de molette (test)',
      initialValue: mode,
      onSelected: onWheelModeChanged,
      itemBuilder: (context) => [
        for (final m in WheelScrollMode.values)
          PopupMenuItem<WheelScrollMode>(
            value: m,
            child: Text(m.label),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: p.borderStrong),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mouse, size: 16, color: p.text),
            const SizedBox(width: 4),
            Text('Molette: ${mode.label}',
                style: TextStyle(fontSize: 12, color: p.text)),
          ],
        ),
      ),
    );
  }

  Widget _sep(BuildContext context, Palette p) => Container(
      /* lot 607: the filet walks the nearest whole physical rows
         ( core/pixel_snap.dart ), never a blurred half of a row */
      width: snapPx(1, dprOf(context)),
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      /* lot 366: the strong border grey of the palette ( the one
         of the boxes of the app ), the plain one read too weak */
      color: p.borderStrong);
}
