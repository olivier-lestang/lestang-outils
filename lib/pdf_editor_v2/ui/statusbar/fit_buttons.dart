/* Lot 284: the fit buttons of the status bar, the mockup's fitw /
   fith pair at the right end of the footer: fit the page width to
   the stage, fit the whole page. They walk fitWidth / fitHeight.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'package:lestang_outils/views/palette_editor.dart';

/// The fit-width and fit-page buttons of the status bar.
class FitButtons extends StatelessWidget {
  const FitButtons({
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
      _fitBtn(Icons.swap_horiz, translator('pdf-sb-fit-width'), () {
        pdfViewLog('fit width');
        actions.fitWidth();
      }),
      _fitBtn(Icons.fit_screen, translator('pdf-sb-fit-height'), () {
        pdfViewLog('fit height');
        actions.fitHeight();
      }),
    ]);
  }

  Widget _fitBtn(IconData icon, String tip, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 26,
        height: 24,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          /* lot 366: the shared feedback language of the buttons
             of the bar */
          hoverColor: palette.hover,
          highlightColor: palette.accent,
          splashColor: Colors.transparent,
          onTap: onTap,
          child: Icon(icon, size: kStatusIcon, color: palette.text2),
        ),
      ),
    );
  }
}
