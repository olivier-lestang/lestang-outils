/* Lot 285: the page area of the editor window, the mockup's viewer:
   the empty state when no document is open, otherwise the pages of
   the active document in one of the three layout modes ( single,
   two pages, continuous scroll ). Every page lives in a box whose
   size follows the zoom of the status bar; the screen hands the
   rendered page widget through [pageOf].
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../ribbon/ribbon_style.dart';

/// The base width of an A4 page at zoom 100 %.
const double kPageBaseWidth = 595.0 * 1.2;

/// The base height of an A4 page at zoom 100 %.
const double kPageBaseHeight = 842.0 * 1.2;

/// The page area of the workspace.
class PdfViewer extends StatelessWidget {
  const PdfViewer({
    super.key,
    required this.translator,
    required this.dark,
    required this.layout,
    required this.zoomPercent,
    required this.pageCount,
    required this.currentPage,
    required this.onPage,
    required this.pageOf,
    required this.onOpen,
  });

  final Translator translator;
  final bool dark;
  final int layout;
  final double zoomPercent;
  final int pageCount;
  final int currentPage;
  final ValueChanged<int> onPage;
  final Widget Function(int page) pageOf;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final p = ribbonPalette(dark);
    final t = translator;
    if (pageCount <= 0) {
      return ColoredBox(
        color: p.canvas,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.picture_as_pdf, size: 44, color: p.muted),
            const SizedBox(height: 12),
            Text(t('pdf-v2-vide-titre'),
                style: ts(kFsTitle, color: p.text)),
            const SizedBox(height: 6),
            Text(t('pdf-v2-vide-texte'),
                style: ts(kFsBody, color: p.text2)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.folder_open, size: 16),
              label: Text(t('pdf-v2-vide-bouton')),
            ),
          ]),
        ),
      );
    }
    final scale = zoomPercent / 100.0;
    final w = kPageBaseWidth * scale;
    final h = kPageBaseHeight * scale;
    if (layout == 2) {
      return ColoredBox(
        color: p.canvas,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 16),
          itemCount: pageCount,
          itemBuilder: (context, i) {
            final page = i + 1;
            return Center(
              child: GestureDetector(
                onTap: () => onPage(page),
                child: Container(
                  width: w,
                  height: h,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 6,
                          offset: const Offset(0, 2)),
                    ],
                  ),
                  child: ClipRect(child: pageOf(page)),
                ),
              ),
            );
          },
        ),
      );
    }
    final pages = layout == 1
        ? [currentPage, currentPage + 1]
        : [currentPage];
    return ColoredBox(
      color: p.canvas,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final page in pages)
                  if (page <= pageCount)
                    GestureDetector(
                      onTap: () => onPage(page),
                      child: Container(
                        width: w,
                        height: h,
                        margin: const EdgeInsets.only(right: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 6,
                                offset: const Offset(0, 2)),
                          ],
                        ),
                        child: ClipRect(child: pageOf(page)),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
