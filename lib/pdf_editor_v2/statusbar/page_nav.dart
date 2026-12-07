/* Lot 284: the page navigation of the status bar, the mockup's
   pnav cluster: previous arrow, "Page n sur t" with the editable
   page number, next arrow. The arrows and the field walk goToPage
   and stepPage.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_editor_actions.dart';
import 'package:lestang_outils/pdf_editor_view/pdf_view_log.dart';
import '../ribbon/ribbon_style.dart';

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
  final RibbonPalette palette;
  final PdfEditorActions actions;
  final int currentPage;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    if (pageCount <= 0) return const SizedBox.shrink();
    final t = translator;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      _navBtn(Icons.chevron_left, t('pdf-nav-precedente'), currentPage > 1,
          () {
        pdfViewLog('page prev');
        actions.stepPage(-1);
      }),
      const SizedBox(width: 2),
      Text(t('pdf-sb-page'),
          style: ts(kFsMicro, color: palette.text2)),
      const SizedBox(width: 3),
      SizedBox(
        width: 34,
        height: 22,
        child: TextField(
          controller: TextEditingController(text: '$currentPage'),
          textAlign: TextAlign.center,
          style: ts(kFsMicro, color: palette.text),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: palette.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide(color: palette.border),
            ),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (v) {
            final p = int.tryParse(v);
            if (p != null) {
              pdfViewLog('page field: $p');
              actions.goToPage(p);
            }
          },
        ),
      ),
      const SizedBox(width: 3),
      Text(t('pdf-nav-sur-total').replaceFirst('{t}', '$pageCount'),
          style: ts(kFsMicro, color: palette.text2)),
      const SizedBox(width: 2),
      _navBtn(Icons.chevron_right, t('pdf-nav-suivante'),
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
        height: 24,
        child: InkWell(
          borderRadius: BorderRadius.circular(4),
          onTap: enabled ? onTap : null,
          child: Icon(icon,
              size: 15, color: enabled ? palette.text2 : palette.muted),
        ),
      ),
    );
  }
}
