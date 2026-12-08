/* Lot 288: the thumbnails panel of the rail: one tile per page,
   the thumbnail when the screen can render it, the page number
   always. A tap walks the stage to the page, a long press toggles
   the tile in the page selection ( lot 288 ).
   Lot 294: the panel shows several tiles per row when the rail
   is wide enough; the frame wraps the thumbnail only, the page
   number stays outside.
   Lot 295: the thumbnail fills the width of the rail ( minus the
   scrollbar and the margins, logical pixels ), the height keeps
   the aspect of the page, and the row centers inside the panel.
   Lot 296: the visible scrollbar owns its controller, it never
   leans on the shared PrimaryScrollController ( the viewer holds
   another scroll zone and the Scrollbar asserts on more than one
   position ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import '../editor_style.dart';

/// The guard of an impossibly narrow rail: the tile never reads
/// a negative width.
double _atLeast0(double v) => v < 0 ? 0 : v;

/// The horizontal margin of a tile.
const double kThumbMargin = 8.0;

/// The padding inside a tile.
const double kThumbPadding = 4.0;

/// The width the scrollbar takes on the right of the list.
const double kThumbScrollbar = 14.0;

/// The narrowest a tile reads well: the panel adds a column only
/// when the rail holds this width for each of them.
const double kThumbMinSlot = 160.0;

/// The thumbnail list of the current document.
class ThumbnailsPanel extends StatefulWidget {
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

  /// The size of a 1-based page in PDF points, null when the
  /// screen has none; the tile keeps the aspect of the page
  /// ( lot 293 ).
  final List<double> Function(int page)? pageSizeOf;

  /// Lot 288: the selection flag of every tile, one flag per page
  /// ( index 0 = page 1 ), empty when the caller has none.
  final List<bool>? pageSelected;

  /// Lot 288: the long press of a tile toggles its selection.
  final ValueChanged<int>? onToggleSelect;

  @override
  State<ThumbnailsPanel> createState() => _ThumbnailsPanelState();
}

class _ThumbnailsPanelState extends State<ThumbnailsPanel> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    if (widget.pageCount <= 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        /* lot 295: the tiles share the width of the rail ( logical
           pixels ): one column fills it, a wide rail adds columns,
           the rows center what they hold */
        final avail =
            constraints.maxWidth - kThumbScrollbar - 2 * kThumbMargin;
        var columns = (avail / kThumbMinSlot).floor();
        if (columns < 1) columns = 1;
        final tileW = _atLeast0(avail / columns);
        final rows = (widget.pageCount + columns - 1) ~/ columns;
        /* lot 295: the scrollbar stays visible, inside the 14 px
           the tiles already keep for it */
        return Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: rows,
            itemBuilder: (context, r) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var c = 0; c < columns; c++)
                    if (r * columns + c < widget.pageCount)
                      _tile(
                          p, r * columns + c + 1, r * columns + c, tileW),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _tile(EditorPalette p, int page, int i, double tileW) {
    final on = page == widget.currentPage;
    final sel = i < (widget.pageSelected?.length ?? 0) &&
        (widget.pageSelected?[i] ?? false);
    /* the frame wraps the thumbnail only, like the mockup; the
       page number stays outside */
    final thumbW = tileW - 2 * kThumbPadding;
    final thumbH = thumbW / _aspect(page);
    return InkWell(
      key: ValueKey(page),
      onTap: () => widget.onPage(page),
      onLongPress: widget.onToggleSelect == null
          ? null
          : () => widget.onToggleSelect!(page),
      child: Container(
        margin: const EdgeInsets.symmetric(
            horizontal: kThumbMargin, vertical: 4),
        padding: const EdgeInsets.all(kThumbPadding),
        width: tileW,
        child: Column(children: [
          Container(
            height: thumbH,
            width: thumbW,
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
                child: widget.thumbOf?.call(page) ??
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
    final size = widget.pageSizeOf?.call(page);
    if (size != null && size.length >= 2 && size[1] > 0) {
      return size[0] / size[1];
    }
    return 595.0 / 842.0;
  }
}
