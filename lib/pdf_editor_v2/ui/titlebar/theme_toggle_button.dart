/* Lot 284: the theme button of the title bar, the mockup's sun /
   moon qat-btn: it cycles the theme of the app ( light, dark,
   system ) through toggleTheme, the tooltip says which theme the
   next tap lands on.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'package:lestang_outils/views/palette_editor.dart';

/// The theme toggle of the title bar.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.dark,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: translator(dark ? 'pdf-tb-theme-light' : 'pdf-tb-theme-dark'),
      child: SizedBox(
        width: 30,
        height: 30,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          /* lot 366: the same feedback language as the window
             controls and the quick access row */
          hoverColor: palette.hover,
          highlightColor: palette.accent,
          splashColor: Colors.transparent,
          onTap: () {
            pdfViewLog('theme toggle');
            actions.toggleTheme();
          },
          child: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 17,
              color: palette.text2),
        ),
      ),
    );
  }
}
