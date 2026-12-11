/* Lot 284: the page navigation of the status bar, the mockup's
   pnav cluster: previous arrow, "Page n sur t" with the editable
   page number, next arrow. The arrows and the field walk goToPage
   and stepPage.
   Lot 295: the field centers its words in its box, keeps its
   controller between the builds ( the value never resets under
   the fingers ), and the typed number applies on Enter AND on the
   blur, the way the zoom field does.
   Lot 327: the editable number walks the shared gabarit of the
   bar ( number_field.dart ): Escape leaves with the page of the
   state, the typed number clamps to the count of pages.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/model/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_v2/io/pdf_view_log.dart';
import 'package:lestang_outils/views/palette_editor.dart';
import 'number_field.dart';

/// The page navigation of the status bar.
class PageNav extends StatelessWidget {
  const PageNav({
    super.key,
    required this.translator,
    required this.palette,
    required this.actions,
    required this.currentPage,
    required this.pageCount,
  });

  final Translator translator;
  final Palette palette;
  final PdfEditorActions actions;
  final int currentPage;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    if (pageCount <= 0) return const SizedBox.shrink();
    final t = translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _navBtn(Icons.chevron_left, t('pdf-nav-prev'), currentPage > 1,
          () {
        pdfViewLog('page prev');
        actions.stepPage(-1);
      }),
      const SizedBox(width: 2),
      Text(t('pdf-sb-page'), style: statusText(palette)),
      const SizedBox(width: 3),
      StatusNumberField(
          palette: palette,
          width: 34,
          value: '$currentPage',
          min: 1,
          max: pageCount,
          onApply: (v) {
            pdfViewLog('page field: $v');
            actions.goToPage(v);
          }),
      const SizedBox(width: 3),
      Text(t('pdf-nav-of-total').replaceFirst('{t}', '$pageCount'),
          style: statusText(palette)),
      const SizedBox(width: 2),
      _navBtn(Icons.chevron_right, t('pdf-nav-next'),
          currentPage < pageCount, () {
        pdfViewLog('page next');
        actions.stepPage(1);
      }),
    ]);
  }

  Widget _navBtn(
      IconData icon, String tip, bool enabled, VoidCallback onTap) {
    return Tooltip(
      message: tip,
      child: SizedBox(
        width: 24,
        height: 38,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          /* lot 366: the shared feedback language of the buttons
             of the bar ( the hover wash, the accent holds the
             press ) */
          hoverColor: palette.hover,
          highlightColor: palette.accent,
          splashColor: Colors.transparent,
          onTap: enabled ? onTap : null,
          child: Icon(icon,
              size: kStatusIcon,
              color: enabled ? palette.text2 : palette.muted),
        ),
      ),
    );
  }
}
