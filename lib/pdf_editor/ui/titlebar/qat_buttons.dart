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
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor/io/pdf_view_log.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// Lot 424: the width of one quick access button ( the mockup drew
/// 31, Olivier asked for 45 ) and the height it keeps.
const double kQatButtonWidth = 45;
const double kQatButtonHeight = 30;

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

/// The quick access row of the title bar ( open, save, print, undo,
/// redo ): the undo and redo sleep while no mark walks.
class QatButtons extends StatelessWidget {
  const QatButtons({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.canUndo,
    required this.canRedo,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final bool canUndo;
  final bool canRedo;

  @override
  Widget build(BuildContext context) {
    final t = translator;
    final a = actions;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      QatButton(
          icon: Icons.folder_open_outlined,
          tooltip: t('pdf-tb-open'),
          palette: palette,
          onTap: a.open),
      QatButton(
          icon: Icons.save_outlined,
          tooltip: t('pdf-tb-save'),
          palette: palette,
          onTap: a.save),
      QatButton(
          icon: Icons.print_outlined,
          tooltip: t('pdf-tb-print'),
          palette: palette,
          onTap: a.printDocument),
      /* lot 424: the history sits right of the print, the seat of
         Word and Excel */
      QatButton(
          icon: Icons.undo,
          /* lot 318: the undo wears its own glossary entry, the
             cancel key never translated it right ( the readers
             answer Undo ) */
          tooltip: t('pdf-undo'),
          palette: palette,
          enabled: canUndo,
          onTap: a.undoMark),
      QatButton(
          icon: Icons.redo,
          tooltip: t('pdf-redo'),
          palette: palette,
          enabled: canRedo,
          onTap: a.redoMark),
    ]);
  }
}
