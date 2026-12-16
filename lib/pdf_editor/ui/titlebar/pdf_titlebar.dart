/* Lot 284: the title bar of the editor window, the mockup's header
   converted: logo and app name, quick access row, document name with
   its modified badge, search box, theme toggle and the window
   controls on the desktop ( the window is frameless there, the bar
   steers it: drag to move, double click to maximize or restore,
   min / max / close ).
   Lot 366: the quick language segment ( FR, EN, Chinese ) walked
   out, the whole picker of the seventeen languages stays in the
   backstage. The bar itself reads a Material ( the ink of the
   buttons paints on it ) and every interactive cluster sits on a
   TitleBarSeat: a drag from a button never moves the window.
   One file per cluster lives next to this assembler. The taps are
   logged in design-debug.log ( debug runs alone ).
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/launch_modes.dart'
    show openToolsLabel;
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_state.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'app_logo.dart';
import 'bar_seat.dart';
import 'doc_name_badge.dart';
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
    this.onOpenTools,
  });

  final Translator translator;
  final bool dark;
  final PdfEditorViewState state;
  final PdfEditorActions actions;

  /// Starts the window drag ( desktop only, the shell owns the
  /// window manager call ).
  final VoidCallback? onDragWindow;

  /// Opens the tools window, null on the platforms without one.
  final VoidCallback? onOpenTools;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    final s = state;
    final a = actions;
    final bar = SizedBox(
      height: kTitleBarHeight,
      /* lot 366: the bar reads a Material, not a Container: the
         ink of its buttons ( the hover and the press washes )
         paints on the nearest Material, the opaque Container of
         the old road sat ON it and the feedback never showed */
      child: Material(
        color: p.chrome,
        child: Row(children: [
          AppLogo(translator: t, palette: p),
          Container(width: 1, height: 22, color: p.border),
          /* lot 366: every interactive cluster reads a seat: a
             drag that starts on a button never moves the window */
          TitleBarSeat(
            child: QatButtons(
              translator: t,
              palette: p,
              actions: a,
              /* lot 318: the quick access reads the real stacks, the
                 buttons sleep when the history holds nothing */
              canUndo: s.canUndo,
              canRedo: s.canRedo,
            ),
          ),
          /* lot 424: the name of the document takes the room the
             bar lends it, its own right inset keeps the 45 px the
             frame of the search box asks ( DocNameBadge ) */
          Expanded(child: DocNameBadge(translator: t, palette: p, state: s)),
          TitleBarSeat(
            child: TitleSearchBox(translator: t, palette: p, actions: a),
          ),
          const SizedBox(width: 8),
          TitleBarSeat(
            child: ThemeToggleButton(
                translator: t, palette: p, actions: a, dark: dark),
          ),
          if (onOpenTools != null) ...[
            const SizedBox(width: 4),
            TitleBarSeat(
              child: QatButton(
                  icon: Icons.widgets_outlined,
                  tooltip: openToolsLabel(t.language),
                  palette: p,
                  onTap: onOpenTools!),
            ),
          ],
          if (kDesktopWindow) ...[
            const SizedBox(width: 4),
            TitleBarSeat(
              child: WindowControls(translator: t, palette: p, actions: a),
            ),
          ],
        ]),
      ),
    );
    /* on the desktop the bar is also the drag region of the
       frameless window */
    if (kDesktopWindow && onDragWindow != null) {
      return _BarDragRegion(
        onDragWindow: onDragWindow!,
        onMaximizeOrRestore: a.maximizeOrRestoreWindow,
        child: bar,
      );
    }
    return bar;
  }
}

/// Lot 366: the drag region of the frameless window. The bar owns
/// the pan over its whole surface ( the seats of the interactive
/// clusters eat the drags that start on a button ) and the double
/// click of the empty surface maximizes or restores the window,
/// the gesture of every desktop software. The double click is read
/// by hand in the tap of the bar, not by a double tap recognizer:
/// that recognizer holds the arena kDoubleTapTimeout on every
/// release while it waits for a second tap, which would delay the
/// tap of every button of the bar by 300 ms. Here the tap of the
/// bar never fires under a button ( the button is deeper, it wins
/// the arena alone ), so a single tap stays instant everywhere.
class _BarDragRegion extends StatefulWidget {
  const _BarDragRegion({
    required this.onDragWindow,
    required this.onMaximizeOrRestore,
    required this.child,
  });

  final VoidCallback onDragWindow;
  final VoidCallback onMaximizeOrRestore;
  final Widget child;

  @override
  State<_BarDragRegion> createState() => _BarDragRegionState();
}

class _BarDragRegionState extends State<_BarDragRegion> {
  /* the window of the double click, the kDoubleTapTimeout of the
     gestures ( not re-exported by material.dart in this SDK ) */
  static const Duration _doubleTapWindow = Duration(milliseconds: 300);

  DateTime? _lastTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanStart: (_) {
        pdfViewLog('title bar drag');
        widget.onDragWindow();
      },
      onTap: () {
        final now = DateTime.now();
        final last = _lastTap;
        if (last != null && now.difference(last) <= _doubleTapWindow) {
          _lastTap = null;
          pdfViewLog('title bar double click');
          widget.onMaximizeOrRestore();
        } else {
          _lastTap = now;
        }
      },
      child: widget.child,
    );
  }
}
