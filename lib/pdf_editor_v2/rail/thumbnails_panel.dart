/* Lot 285: the thumbnails panel of the rail: one tile per page,
   the thumbnail when the screen can render it, the page number
   always. A tap walks the stage to the page.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import '../ribbon/ribbon_style.dart';

/// The thumbnail list of the current document.
class ThumbnailsPanel extends StatelessWidget {
  const ThumbnailsPanel({
    super.key,
    required this.dark,
    required this.pageCount,
    required this.currentPage,
    required this.onPage,
    this.thumbOf,
  });

  final bool dark;
  final int pageCount;
  final int currentPage;
  final ValueChanged<int> onPage;

  /// Builds the thumbnail of a 1-based page, null when the screen
  /// has no renderer ( tests, empty stage ).
  final Widget Function(int page)? thumbOf;

  @override
  Widget build(BuildContext context) {
    final p = ribbonPalette(dark);
    if (pageCount <= 0) return const SizedBox.shrink();
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: pageCount,
      itemBuilder: (context, i) {
        final page = i + 1;
        final on = page == currentPage;
        return InkWell(
          onTap: () => onPage(page),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: on ? p.accentSoft : Colors.transparent,
              border: Border.all(color: on ? p.accent : p.border),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(children: [
              SizedBox(
                height: 72,
                child: thumbOf?.call(page) ??
                    Center(
                        child: Icon(Icons.picture_as_pdf,
                            size: 22, color: p.muted)),
              ),
              const SizedBox(height: 3),
              Text('$page',
                  style: TextStyle(
                      fontSize: 10, color: on ? p.accent : p.text2)),
            ]),
          ),
        );
      },
    );
  }
}
