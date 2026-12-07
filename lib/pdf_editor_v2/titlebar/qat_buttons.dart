/* Lot 284: the quick access toolbar of the title bar, the mockup's
   qat-btn row: open, undo, redo, save, print. Every button calls
   the action it owns, the tooltips read the glossary, the taps are
   logged in design-debug.log ( debug runs alone ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_view_log.dart';
import '../ribbon/ribbon_style.dart';

/// One icon button of the quick access toolbar.
class QatButton extends StatelessWidget {
  const QatButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.palette,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String tooltip;
  final RibbonPalette palette;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 30,
        height: 30,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: enabled
              ? () {
                  pdfViewLog('qat tap: $tooltip');
                  onTap();
                }
              : null,
          child: Icon(icon,
              size: 17, color: enabled ? palette.text2 : palette.muted),
        ),
      ),
    );
  }
}

/// The quick access row of the title bar ( open, undo, redo, save,
/// print ): the undo and redo sleep while no mark walks.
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
  final RibbonPalette palette;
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
          tooltip: t('pdf-tb-ouvrir'),
          palette: palette,
          onTap: a.open),
      QatButton(
          icon: Icons.undo,
          tooltip: t('annuler'),
          palette: palette,
          enabled: canUndo,
          onTap: a.undoMark),
      QatButton(
          icon: Icons.redo,
          tooltip: t('pdf-retablir'),
          palette: palette,
          enabled: canRedo,
          onTap: a.redoMark),
      QatButton(
          icon: Icons.save_outlined,
          tooltip: t('pdf-tb-sauvegarder'),
          palette: palette,
          onTap: a.save),
      QatButton(
          icon: Icons.print_outlined,
          tooltip: t('pdf-tb-imprimer'),
          palette: palette,
          onTap: a.printDocument),
    ]);
  }
}
