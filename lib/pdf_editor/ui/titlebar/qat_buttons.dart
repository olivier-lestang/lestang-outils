/* Lot 284: the quick access toolbar of the title bar, the mockup's
   qat-btn row: open, save, print, then the undo and redo pair.
   Every button calls the action it owns, the tooltips read the
   glossary, the taps are logged in design-debug.log ( debug runs
   alone ).
   Lot 424: the buttons read 45 px of width ( the mockup drew 31,
   Olivier asked for 45, the height keeps its 30 ), the history
   walked right of the print, the seat Word and Excel give it, and
   the hover wash answers the DISABLED buttons too: a greyed undo
   lights up under the pointer like its neighbours, it just does
   nothing, which is what every large editor does.
   Lot 425: the row reads as three groups, the file commands, then
   the history split by a separator, then the name of the document
   behind its own separator, and each half of the history carries
   the chevron that opens the steps of its stack ( the gesture of
   Word, Excel and of every large editor ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'bar_separator.dart';
import 'qat_history_menu.dart';
import 'qat_style.dart';

export 'qat_style.dart';

/// One icon button of the quick access toolbar.
class QatButton extends StatefulWidget {
  const QatButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.palette,
    required this.onTap,
    this.enabled = true,
    this.width = kQatButtonWidth,
    this.height = kQatButtonHeight,
  });

  final IconData icon;
  final String tooltip;
  final Palette palette;
  final VoidCallback onTap;
  final bool enabled;
  final double width;
  final double height;

  @override
  State<QatButton> createState() => _QatButtonState();
}

class _QatButtonState extends State<QatButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final on = widget.enabled;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: on ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) {
          if (!_hover) setState(() => _hover = true);
        },
        onExit: (_) {
          if (_hover) setState(() => _hover = false);
        },
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
            /* lot 366: the same feedback language as the window
               controls, the hover wash of the palette, the accent
               holds the press until the pointer goes up */
            hoverColor: p.hover,
            highlightColor: p.accent,
            splashColor: Colors.transparent,
            onTap: on
                ? () {
                    pdfViewLog('qat tap: ${widget.tooltip}');
                    widget.onTap();
                  }
                : null,
            /* lot 424: an InkWell answers no hover while its onTap
               is null, so the disabled button paints the very same
               wash itself: the pointer reads the button, the tooltip
               says why it sleeps */
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: !on && _hover ? p.hover : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Icon(widget.icon,
                    size: 17, color: on ? p.text2 : p.muted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The quick access row of the title bar: open, save, print, a
/// separator, then the history ( undo, redo ) with the chevron that
/// opens the steps of each stack. The buttons sleep while the
/// history holds nothing.
class QatButtons extends StatefulWidget {
  const QatButtons({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.canUndo,
    required this.canRedo,
    this.undoDepth = 0,
    this.redoDepth = 0,
    this.undoLabels = const [],
    this.redoLabels = const [],
    this.onUndoSteps,
    this.onRedoSteps,
    this.dark = false,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final bool canUndo;
  final bool canRedo;

  /// Lot 425: how many steps each stack holds, the length of the
  /// list the chevron opens ( 0 when the screen wires nothing ).
  final int undoDepth;
  final int redoDepth;

  /// Lot 426: the wording of every step, newest last, as the
  /// glossary KEY of the command ( the store of the marks names
  /// its walks ). The list of the chevron translates them at the
  /// display, so a window that walks to another language reads
  /// its history in that language; a step the store never named
  /// keeps the word of the button and its rank.
  final List<String> undoLabels;
  final List<String> redoLabels;

  /// Lot 425: walks [n] steps back or forward at once. Null leaves
  /// the chevrons asleep ( the previews, the tests that only read
  /// the row ).
  final ValueChanged<int>? onUndoSteps;
  final ValueChanged<int>? onRedoSteps;

  /// Lot 425: the brightness of the window, read by the list of the
  /// steps ( its thumb, its frame ) and by nothing else here.
  final bool dark;

  @override
  State<QatButtons> createState() => _QatButtonsState();
}

class _QatButtonsState extends State<QatButtons> {
  /* lot 425: one anchor per chevron, the list opens under it */
  final GlobalKey _undoAnchor = GlobalKey(debugLabel: 'qat-undo');
  final GlobalKey _redoAnchor = GlobalKey(debugLabel: 'qat-redo');

  void _open(BuildContext context, GlobalKey anchor, String word,
      List<String> labels, int steps, ValueChanged<int>? pick) {
    if (pick == null || steps < 1) return;
    /* lot 426: the rows read the wording of the steps, the NEWEST
       first ( the list of Word and of Excel ); a step the store
       never named answers the empty string and the panel falls
       back to the word of the button and its rank */
    final rows = <String>[
      for (var i = 0; i < steps; i++)
        i < labels.length ? labels[labels.length - 1 - i] : '',
    ];
    showQatHistoryMenu(
      context: context,
      anchor: anchor,
      palette: widget.palette,
      dark: widget.dark,
      fallback: word,
      rows: rows,
      onPick: pick,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translator;
    final a = widget.actions;
    final p = widget.palette;
    final undoDepth = widget.onUndoSteps == null ? 0 : widget.undoDepth;
    final redoDepth = widget.onRedoSteps == null ? 0 : widget.redoDepth;
    /* lot 426: the wording of the steps in the language of the
       window, the empty key answers nothing and the panel falls
       back on the word of the button */
    final undoRows = <String>[
      for (final k in widget.undoLabels) k.isEmpty ? '' : t(k),
    ];
    final redoRows = <String>[
      for (final k in widget.redoLabels) k.isEmpty ? '' : t(k),
    ];
    return Row(mainAxisSize: MainAxisSize.min, children: [
      QatButton(
          icon: Icons.folder_open_outlined,
          tooltip: t('pdf-tb-open'),
          palette: p,
          onTap: a.open),
      QatButton(
          icon: Icons.save_outlined,
          tooltip: t('pdf-tb-save'),
          palette: p,
          onTap: a.save),
      QatButton(
          icon: Icons.print_outlined,
          tooltip: t('pdf-tb-print'),
          palette: p,
          onTap: a.printDocument),
      /* lot 425: the file commands end here, the history starts */
      TitleBarSeparator(palette: p),
      QatButton(
          icon: Icons.undo,
          /* lot 318: the undo wears its own glossary entry, the
             cancel key never translated it right ( the readers
             answer Undo ) */
          tooltip: t('pdf-undo'),
          palette: p,
          enabled: widget.canUndo,
          onTap: a.undoMark),
      QatChevron(
          key: _undoAnchor,
          palette: p,
          tooltip: t('pdf-undo'),
          enabled: widget.canUndo && undoDepth > 0,
          onTap: () => _open(context, _undoAnchor, t('pdf-undo'), undoRows,
              undoDepth, widget.onUndoSteps)),
      QatButton(
          icon: Icons.redo,
          tooltip: t('pdf-redo'),
          palette: p,
          enabled: widget.canRedo,
          onTap: a.redoMark),
      QatChevron(
          key: _redoAnchor,
          palette: p,
          tooltip: t('pdf-redo'),
          enabled: widget.canRedo && redoDepth > 0,
          onTap: () => _open(context, _redoAnchor, t('pdf-redo'), redoRows,
              redoDepth, widget.onRedoSteps)),
    ]);
  }
}
