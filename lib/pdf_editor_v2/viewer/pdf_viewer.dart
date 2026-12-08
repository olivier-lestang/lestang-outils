/* Lot 285: the page area of the editor window, the mockup's viewer:
   the empty state when no document is open, otherwise the pages of
   the active document in one of the three layout modes ( single,
   two pages, continuous scroll ). Every page lives in a box whose
   size follows the zoom of the status bar; the screen hands the
   rendered page widget through [pageOf].
   Lot 292: the empty state carries the identity of the mockup, the
   editor glyph of the title bar on the accent red of the ribbon,
   not the generic Material PDF page of the old editor.
   Lot 296: the visible scrollbars never lean on the shared
   PrimaryScrollController ( the rail and the viewer both hold a
   scroll zone and the Scrollbar asserts on more than one
   position ): every scroll zone owns its controller here.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/core/style.dart';
import '../editor_style.dart';

/// The base width of an A4 page at zoom 100 %.
const double kPageBaseWidth = 595.0 * 1.2;

/// The base height of an A4 page at zoom 100 %.
const double kPageBaseHeight = 842.0 * 1.2;

/// The page area of the workspace.
class PdfViewer extends StatefulWidget {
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
    this.pageSizeOf,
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

  /// The size of a 1-based page in PDF points [ width, height ],
  /// null when the screen has none ( the A4 box answers there ).
  final List<double> Function(int page)? pageSizeOf;

  @override
  State<PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends State<PdfViewer> {
  /* lot 296: the vertical controller serves the continuous list and
     the single page column ( they never live together ), the
     horizontal one serves the side travel of the single mode */
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    final t = widget.translator;
    if (widget.pageCount <= 0) {
      return ColoredBox(
        color: p.canvas,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SvgPicture.asset('assets/icon/app-icon-editor.svg',
                width: 44, height: 44),
            const SizedBox(height: 12),
            Text(t('pdf-v2-empty-title'),
                style: ts(kFsTitle, color: p.text)),
            const SizedBox(height: 6),
            Text(t('pdf-v2-empty-text'),
                style: ts(kFsBody, color: p.text2)),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: widget.onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.folder_open, size: 16),
              label: Text(t('pdf-v2-empty-button')),
            ),
          ]),
        ),
      );
    }
    final scale = widget.zoomPercent / 100.0;
    /* lot 293: the box of a page follows its real size in points,
       the A4 box only answers when the document has none */
    List<double> boxOf(int page) {
      final size = widget.pageSizeOf?.call(page);
      if (size != null && size.length >= 2 && size[0] > 0 && size[1] > 0) {
        return size;
      }
      return [595.0, 842.0];
    }

    if (widget.layout == 2) {
      /* lot 295: the scrollbars stay visible, the mockup and the
         classic readers never hide them */
      return ColoredBox(
        color: p.canvas,
        child: Scrollbar(
          controller: _vertical,
          thumbVisibility: true,
          child: ListView.builder(
            controller: _vertical,
            padding: const EdgeInsets.symmetric(vertical: 16),
            itemCount: widget.pageCount,
            itemBuilder: (context, i) {
              final page = i + 1;
              final box = boxOf(page);
              return Center(
                child: GestureDetector(
                  onTap: () => widget.onPage(page),
                  child: Container(
                    width: box[0] * 1.2 * scale,
                    height: box[1] * 1.2 * scale,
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
                    child: ClipRect(child: widget.pageOf(page)),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }
    final pages = widget.layout == 1
        ? [widget.currentPage, widget.currentPage + 1]
        : [widget.currentPage];
    return ColoredBox(
      color: p.canvas,
      child: Scrollbar(
        controller: _horizontal,
        thumbVisibility: true,
        child: SingleChildScrollView(
          controller: _horizontal,
          scrollDirection: Axis.horizontal,
          child: Scrollbar(
            controller: _vertical,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _vertical,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final page in pages)
                      if (page <= widget.pageCount)
                        GestureDetector(
                          onTap: () => widget.onPage(page),
                          child: () {
                            final box = boxOf(page);
                            return Container(
                              width: box[0] * 1.2 * scale,
                              height: box[1] * 1.2 * scale,
                              margin: const EdgeInsets.only(right: 16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black
                                          .withValues(alpha: 0.35),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2)),
                                ],
                              ),
                              child: ClipRect(child: widget.pageOf(page)),
                            );
                          }(),
                        ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
