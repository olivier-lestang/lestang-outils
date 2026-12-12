/* Lot 284: the window controls of the title bar, the mockup's
   win-btns cluster ( minimize, maximize, close ). They show on the
   desktop only ( Windows, Linux, macOS, the window is frameless
   there since lot 284 ); on Android the bar carries no window
   button. Every control calls the action of the shell, the close
   guard of the app answers first on unsaved changes.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'package:lestang_outils/views/palette_editor.dart';

/// The minimize / maximize / close row of the title bar.
class WindowControls extends StatelessWidget {
  const WindowControls({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
  });

  final Translator translator;
  final Palette palette;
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
      _winBtn(Icons.close, translator('pdf-tb-close'), palette, () {
        pdfViewLog('window close');
        actions.closeWindow();
      }, close: true),
    ]);
  }

  Widget _winBtn(IconData icon, String tip, Palette p, VoidCallback onTap,
      {bool close = false}) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 40,
        height: 40,
        /* lot 366: the hover wash of the palette like every other
           button of the chrome, the accent red holds the press until
           the pointer goes up ( the InkWell highlight lives the whole
           press ), the splash walks out */
        child: InkWell(
          onTap: onTap,
          hoverColor: p.hover,
          highlightColor: p.accent,
          splashColor: Colors.transparent,
          child: Icon(icon,
              size: 16, color: close ? p.text : p.text2),
        ),
      ),
    );
  }
}
