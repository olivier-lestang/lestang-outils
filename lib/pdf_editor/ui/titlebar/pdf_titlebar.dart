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
   Lot 425: the words of the app left the bar ( the logo alone
   speaks it ), the groups of the row wear a separator ( after the
   logo, between the print and the history, before the name of the
   document ), and the history lends its two chevrons the steps of
   its stacks.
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
import 'bar_separator.dart';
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
    this.undoDepth = 0,
    this.redoDepth = 0,
    this.undoLabels = const [],
    this.redoLabels = const [],
    this.onUndoSteps,
    this.onRedoSteps,
    this.findController,
    this.findFocus,
    this.findTail = '',
    this.onFindChanged,
    this.onFindSubmitted,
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

  /// Lot 425: the steps the two stacks of the history hold, the
  /// length of the lists the chevrons open.
  final int undoDepth;
  final int redoDepth;

  /// Lot 426: the wording of every step of the two stacks, newest
  /// last, the list of the chevrons names its rows with it.
  final List<String> undoLabels;
  final List<String> redoLabels;

  /// Lot 425: walks [n] steps back or forward at once, null when
  /// the bar only shows the row ( the previews, the tests ).
  final ValueChanged<int>? onUndoSteps;
  final ValueChanged<int>? onRedoSteps;

  /// Lot 430: the search of the document. The box of the bar is its
  /// ONE door now ( the bandeau of the stage walked out ): the
  /// screen lends its pair of the field, the rank of the hit
  /// ( "2/7" ) and the two walks of the query, null when the bar
  /// only shows the field ( the previews, the tests ).
  final TextEditingController? findController;
  final FocusNode? findFocus;
  final String findTail;
  final ValueChanged<String>? onFindChanged;
  final VoidCallback? onFindSubmitted;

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
        /* lot 436: the bar of the title now reads the same tone as the
           strip of the ribbon tabs ( p.strip ), Olivier read the two
           bands as one block of chrome above the ribbon and asked for
           the title bar to answer the colour of the tab strip. The
           document tabs below keep their own tone, they have to read
           as the sheet, not as the chrome. */
        color: p.strip,
        child: Row(children: [
          /* lot 425: the logo alone, the name of the app left the
             bar ( the window title and the help carry it ) */
          const AppLogo(),
          TitleBarSeparator(palette: p),
          /* lot 366: every interactive cluster reads a seat: a
             drag that starts on a button never moves the window */
          TitleBarSeat(
            child: QatButtons(
              translator: t,
              palette: p,
              actions: a,
              dark: dark,
              /* lot 318: the quick access reads the real stacks, the
                 buttons sleep when the history holds nothing */
              canUndo: s.canUndo,
              canRedo: s.canRedo,
              /* lot 425: the chevrons of the history */
              undoDepth: undoDepth,
              redoDepth: redoDepth,
              /* lot 426: the wording of the steps of the stacks */
              undoLabels: undoLabels,
              redoLabels: redoLabels,
              onUndoSteps: onUndoSteps,
              onRedoSteps: onRedoSteps,
            ),
          ),
          /* lot 425: the history ends here, the name starts */
          TitleBarSeparator(palette: p),
          /* lot 424: the name of the document takes the room the
             bar lends it, its own right inset keeps the 45 px the
             frame of the search box asks ( DocNameBadge ) */
          Expanded(child: DocNameBadge(translator: t, palette: p, state: s)),
          TitleBarSeat(
            child: TitleSearchBox(
              translator: t,
              palette: p,
              actions: a,
              dark: dark,
              controller: findController,
              focusNode: findFocus,
              tail: findTail,
              onChanged: onFindChanged,
              onSubmitted: onFindSubmitted,
            ),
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
