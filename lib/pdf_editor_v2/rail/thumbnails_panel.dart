/* Lot 288: the thumbnails panel of the rail: one tile per page,
   the thumbnail when the screen can render it, the page number
   always. A tap walks the stage to the page, a long press toggles
   the tile in the page selection ( lot 288 ).
   Lot 294: the tile size is fixed, but the panel shows several
   tiles per row when the rail is wide enough; the frame wraps
   the thumbnail only, the page number stays outside.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import '../ribbon/ribbon_style.dart';

/// The height of a thumbnail tile.
const double kThumbH = 72.0;

/// The horizontal margin of a tile.
const double kThumbMargin = 8.0;

/// The padding inside a tile.
const double kThumbPadding = 4.0;

/// The width the scrollbar takes on the right of the list.
const double kThumbScrollbar = 14.0;

/// The thumbnail list of the current document.
class ThumbnailsPanel extends StatelessWidget {
  const ThumbnailsPanel({
    super.key,
    required this.dark,
    required this.pageCount,
    required this.currentPage,
    required this.onPage,
    this.thumbOf,
    this.pageSizeOf,
    this.pageSelected,
    this.onToggleSelect,
  });

  final bool dark;
  final int pageCount;
  final int currentPage;
  final ValueChanged<int> onPage;

  /// Builds the thumbnail of a 1-based page, null when the screen
  /// has no renderer ( tests, empty stage ).
  final Widget Function(int page)? thumbOf;

  /// The size of a 1-based page in PDF points, null when the screen
  /// has none; the tile keeps the aspect of the page ( lot 293 ).
  final List<double> Function(int page)? pageSizeOf;

  /// Lot 288: the selection flag of every tile, one flag per page
  /// ( index 0 = page 1 ), empty when the caller has none.
  final List<bool>? pageSelected;

  /// Lot 288: the long press of a tile toggles its selection.
  final ValueChanged<int>? onToggleSelect;

  @override
  Widget build(BuildContext context) {
    final p = ribbonPalette(dark);
    if (pageCount <= 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        /* lot 294: fixed tile size, several tiles per row when the
           rail is wide enough; the list stays lazy row by row */
        final slot = kThumbH + 2 * kThumbMargin + 2 * kThumbPadding;
        var columns =
            ((constraints.maxWidth - kThumbScrollbar) / slot).floor();
        if (columns < 1) columns = 1;
        final rows = (pageCount + columns - 1) ~/ columns;
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: rows,
          itemBuilder: (context, r) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var c = 0; c < columns; c++)
                  if (r * columns + c < pageCount)
                    _tile(p, r * columns + c + 1, r * columns + c),
              ],
            );
          },
        );
      },
    );
  }

  Widget _tile(RibbonPalette p, int page, int i) {
    final on = page == currentPage;
    final sel =
        i < (pageSelected?.length ?? 0) && (pageSelected?[i] ?? false);
    return InkWell(
      key: ValueKey(page),
      onTap: () => onPage(page),
      onLongPress: onToggleSelect == null
          ? null
          : () => onToggleSelect!(page),
      child: Container(
        margin: const EdgeInsets.symmetric(
            horizontal: kThumbMargin, vertical: 4),
        padding: const EdgeInsets.all(kThumbPadding),
        child: Column(children: [
          /* lot 294: the frame and the tint wrap the thumbnail
             only, like the mockup, the page number stays outside */
          Container(
            height: kThumbH,
            width: kThumbH * _aspect(page),
            decoration: BoxDecoration(
              color: sel
                  ? p.accent.withValues(alpha: 0.22)
                  : on
                      ? p.accentSoft
                      : Colors.transparent,
              border: Border.all(color: sel || on ? p.accent : p.border),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Stack(children: [
              Positioned.fill(
                child: thumbOf?.call(page) ??
                    Center(
                        child: Icon(Icons.picture_as_pdf,
                            size: 22, color: p.muted)),
              ),
              if (sel)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Icon(Icons.check_circle, size: 16, color: p.accent),
                ),
            ]),
          ),
          const SizedBox(height: 3),
          Text('$page',
              style: TextStyle(
                  fontSize: 10, color: sel || on ? p.accent : p.text2)),
        ]),
      ),
    );
  }

  /* The width over height of a page, the A4 ratio when the screen
     has no size for it. */
  double _aspect(int page) {
    final size = pageSizeOf?.call(page);
    if (size != null && size.length >= 2 && size[1] > 0) {
      return size[0] / size[1];
    }
    return 595.0 / 842.0;
  }
}
