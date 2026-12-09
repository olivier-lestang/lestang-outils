/* Lot 284: the title bar of the editor window, the mockup's header
   converted: logo and app name, quick access row, document name with
   its modified badge, search box, language segment, theme toggle and
   the window controls on the desktop ( the window is frameless
   there, the bar steers it: drag to move, double click to
   maximize or restore, min / max / close ).
   One file per cluster lives next to this assembler. The taps are
   logged in design-debug.log ( debug runs alone ).
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/launch_modes.dart'
    show openToolboxLabel;
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import '../editor_style.dart';
import 'app_logo.dart';
import 'doc_name_badge.dart';
import 'lang_segment.dart';
import 'qat_buttons.dart';
import 'theme_toggle_button.dart';
import 'title_search_box.dart';
import 'window_controls.dart';

/// The height of the title bar.
const kTitleBarHeight = 40.0;

/// True on the platforms that draw a steerable window.
bool get kDesktopWindow =>
    !kIsWeb &&
    (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

/// The title bar of the editor window.
class PdfTitleBar extends StatelessWidget {
  const PdfTitleBar({
    super.key,
    required this.translator,
    required this.dark,
    required this.state,
    required this.actions,
    this.onDragWindow,
    this.onOpenToolbox,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;

  /// Starts the window drag ( desktop only, the shell owns the
  /// window manager call ).
  final VoidCallback? onDragWindow;

  /// Opens the tools window, null on the platforms without one.
  final VoidCallback? onOpenToolbox;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    final s = state;
    final a = actions;
    final bar = Container(
      height: kTitleBarHeight,
      color: p.chrome,
      padding: const EdgeInsets.only(right: 0),
      child: Row(children: [
        AppLogo(translator: t, palette: p),
        Container(width: 1, height: 22, color: p.border),
        QatButtons(
          translator: t,
          palette: p,
          actions: a,
          /* lot 318: the quick access reads the real stacks, the
             buttons sleep when the history holds nothing */
          canUndo: s.canUndo,
          canRedo: s.canRedo,
        ),
        DocNameBadge(translator: t, palette: p, state: s),
        const Expanded(child: SizedBox.shrink()),
        TitleSearchBox(translator: t, palette: p, actions: a),
        const SizedBox(width: 8),
        LangSegment(
            translator: t,
            palette: p,
            actions: a,
            currentLang: s.interfaceLang),
        const SizedBox(width: 8),
        ThemeToggleButton(
            translator: t, palette: p, actions: a, dark: dark),
        if (onOpenToolbox != null) ...[
          const SizedBox(width: 4),
          QatButton(
              icon: Icons.widgets_outlined,
              tooltip: openToolboxLabel(t.language),
              palette: p,
              onTap: onOpenToolbox!),
        ],
        if (kDesktopWindow) ...[
          const SizedBox(width: 4),
          WindowControls(translator: t, palette: p, actions: a),
        ],
      ]),
    );
    /* on the desktop the bar is also the drag region of the
       frameless window */
    if (kDesktopWindow && onDragWindow != null) {
      return GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: (_) {
          pdfViewLog('title bar drag');
          onDragWindow!();
        },
        /* lot 322: the double click of the bar maximizes or
           restores the window, the gesture of every desktop
           software, the drag keeps the move */
        onDoubleTap: () {
          pdfViewLog('title bar double click');
          a.maximizeOrRestoreWindow();
        },
        child: bar,
      );
    }
    return bar;
  }
}
