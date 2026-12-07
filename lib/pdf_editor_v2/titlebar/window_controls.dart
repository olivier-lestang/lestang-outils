/* Lot 284: the window controls of the title bar, the mockup's
   win-btns cluster ( minimize, maximize, close ). They show on the
   desktop only ( Windows, Linux, macOS, the window is frameless
   there since lot 284 ); on Android the bar carries no window
   button. Every control calls the action of the shell, the close
   guard of the app answers first on unsaved changes.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_view_log.dart';
import '../ribbon/ribbon_style.dart';

/// The minimize / maximize / close row of the title bar.
class WindowControls extends StatelessWidget {
  const WindowControls({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
  });

  final Translator translator;
  final RibbonPalette palette;
  final PdfEditorActions actions;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _winBtn(Icons.remove, translator('pdf-tb-min'), palette, () {
        pdfViewLog('window minimize');
        actions.minimizeWindow();
      }),
      _winBtn(Icons.crop_square, translator('pdf-tb-max'), palette, () {
        pdfViewLog('window maximize/restore');
        actions.maximizeOrRestoreWindow();
      }),
      _winBtn(Icons.close, translator('pdf-tb-fermer'), palette, () {
        pdfViewLog('window close');
        actions.closeWindow();
      }, close: true),
    ]);
  }

  Widget _winBtn(IconData icon, String tip, RibbonPalette p, VoidCallback onTap,
      {bool close = false}) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 40,
        height: 40,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon,
              size: 16, color: close ? p.text : p.text2),
        ),
      ),
    );
  }
}
