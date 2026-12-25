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
   Lot 300: a long press now DRAGS the tile between the other
   tiles, the panel auto-scrolls when the pointer nears its top
   or bottom edge, and the drop asks the screen to move the page.
   A Ctrl tap ( Cmd tap on macOS ) toggles the selection, so a
   plain tap still walks to the page and a plain long press
   without movement stays free of side effects.
   Lot 326: a Shift tap asks the span from the last plain tap to
   the tapped tile, a Ctrl drop copies the dragged tile instead
   of moving it, and the tiles re-key with the file state stamp
   of the caller.
   Lot 327: the drag starts at once ( no long press ): the plain
   press of the mouse walks the tile the moment the pointer
   moves, a translucent copy of the tile rides the pointer the
   way the other software draws a floating drag, the tile fades
   under its copy. The drag answers the mouse alone: the wheel
   owns the scroll of the list, a touch drag stays the scroll.
   Lot 366: the seat of the drop answers its blue bar, drawn
   between the two tiles without shifting the row; the column
   math walks the slots ( tile + margins ) so a wide rail never
   overflows its rows.
    */

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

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

/// The blue of the drop bar of a tile drag ( lot 366 ): the blue of
/// the site and of the tools window, the bar of the drop reads it
/// between the two tiles the seat sits.
const Color kThumbDropBar = Color(0xFF3B82F6);

/// Lot 300: how close to the top or bottom edge ( logical
/// pixels ) the pointer must hover before the drag scrolls the
/// list on its own.
const double kThumbAutoScrollEdge = 64.0;

/// Lot 300: the auto-scroll speed, logical pixels per tick; the
/// timer ticks at the frame rate of a light screen so the scroll
/// stays smooth without a ticker of its own.
const double kThumbAutoScrollStep = 9.0;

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
    this.onMovePage,
    this.onRangeSelect,
    this.onCopyPage,
    this.tileNamespace,
    this.onUndoRealign,
    this.canUndoRealign,
    this.undoRealignLabel,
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

  /// Lot 300: a Ctrl tap toggles the selection of the page.
  final ValueChanged<int>? onToggleSelect;

  /// Lot 300: the tile dragged onto another slot asks the screen
  /// to move the page: from is the page it left, to the page it
  /// now sits before ( or the last page when dropped past the
  /// end ).
  final void Function(int from, int to)? onMovePage;

  /// Lot 326: a Shift tap asks the screen to select the span that
  /// runs from the anchor tile to the tapped page.
  final ValueChanged<int>? onRangeSelect;

  /// Lot 326: a Ctrl drop asks the screen to copy the dragged
  /// page before the page of the slot ( past the end when the
  /// slot is the last one ), the original keeps its seat.
  final void Function(int from, int to)? onCopyPage;

  /// Lot 326: the file state stamp of the caller, the tiles
  /// re-key when it changes: a rebuilt page never rides the
  /// element of the old one.
  final String? tileNamespace;

  /// Lot 511: right click opens the exact realignment undo command.
  /// The callback receives the selected pages when the tile belongs to
  /// a multi-selection, and the tapped page otherwise.
  final ValueChanged<List<int>>? onUndoRealign;
  final bool Function(int page)? canUndoRealign;
  final String? undoRealignLabel;

  @override
  State<ThumbnailsPanel> createState() => _ThumbnailsPanelState();
}

class _ThumbnailsPanelState extends State<ThumbnailsPanel> {
  final _scroll = ScrollController();
  final GlobalKey _listKey = GlobalKey();

  /* Lot 300: the drag of a tile: the page it carries, the slot
     it hovers, and the pointer position the auto-scroll keeps
     re-targeting while the list slides under it. */
  int _dragFrom = 0;
  int _dragTo = 0;
  Offset _dragPoint = Offset.zero;
  Timer? _autoScroll;
  double _rowStride = 0;
  double _slotW = 0;
  int _columns = 1;

  @override
  void dispose() {
    _stopAutoScroll();
    _scroll.dispose();
    super.dispose();
  }

  /* Lot 327: the drag starts the moment the pointer moves, the
     tile of the dragged page fades, the blue bar of the drop
     answers the hovered slot and a translucent copy of the tile
     rides the pointer */
  void _dragStart(int page) {
    if (widget.onMovePage == null && widget.onCopyPage == null) return;
    final box = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    _dragFrom = page;
    _dragTo = page;
    /* the stride of a row walks from the aspect of the dragged
       page: the thumb, its padding and margins, the page number
       and its gap */
    final thumbW = _slotW - 2 * kThumbMargin - 2 * kThumbPadding;
    _rowStride = thumbW / _aspect(page) + 2 * kThumbPadding + 25;
    _startAutoScroll();
    if (mounted) setState(() {});
  }

  void _dragUpdate(DragUpdateDetails d) {
    if (_dragFrom == 0) return;
    _dragPoint = d.globalPosition;
    _retarget(d.globalPosition);
  }

  void _dragEnd() {
    if (_dragFrom == 0) return;
    final from = _dragFrom;
    var to = _dragTo;
    _dragFrom = 0;
    _dragTo = 0;
    _stopAutoScroll();
    if (mounted) setState(() {});
    /* to is the slot the tile hovers: the page moves before the
       page of that slot, or past the end when the slot is the
       last one; a move to itself is a no-op the screen still
       accepts for free. */
    if (to > widget.pageCount) to = widget.pageCount;
    /* lot 326: a Ctrl drop ( Cmd drop on macOS ) copies the tile
       instead of moving it: a copy beside its source is a real
       seat, the plain drop keeps the no-op guards of the move */
    if (HardwareKeyboard.instance.isControlPressed &&
        widget.onCopyPage != null) {
      widget.onCopyPage!(from, to);
    } else if (from != to && from + 1 != to) {
      widget.onMovePage?.call(from, to);
    }
  }

  /* Maps a global pointer position onto the 1-based slot it
     hovers: the row comes from the scrolled content, the column
     from the x of the pointer. */
  void _retarget(Offset global) {
    final box = _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final local = box.globalToLocal(global);
    final y = local.dy + _scroll.offset - 6;
    final row = y <= 0 ? 0 : (y / _rowStride).floor();
    final col = _slotW <= 0
        ? 0
        : ((local.dx / _slotW).floor()).clamp(0, _columns - 1);
    var slot = row * _columns + col + 1;
    if (slot < 1) slot = 1;
    if (slot > widget.pageCount) slot = widget.pageCount;
    if (slot != _dragTo && mounted) setState(() => _dragTo = slot);
  }

  /* Lot 300: while the pointer hovers near the top or bottom of
     the panel the list slides on its own; each tick scrolls one
     step and re-targets the slot, because the content moved
     under the pointer. */
  void _startAutoScroll() {
    _stopAutoScroll();
    _autoScroll = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (_dragFrom == 0) {
        _stopAutoScroll();
        return;
      }
      final box = _listKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null) return;
      final local = box.globalToLocal(_dragPoint);
      var dir = 0.0;
      if (local.dy < kThumbAutoScrollEdge && local.dy >= 0) {
        dir = -1.0;
      } else if (local.dy > box.size.height - kThumbAutoScrollEdge &&
          local.dy <= box.size.height) {
        dir = 1.0;
      }
      if (dir == 0.0) return;
      final pos = _scroll.position;
      final next = (pos.pixels + dir * kThumbAutoScrollStep)
          .clamp(pos.minScrollExtent, pos.maxScrollExtent);
      if (next == pos.pixels) return;
      pos.jumpTo(next);
      _retarget(_dragPoint);
    });
  }

  void _stopAutoScroll() {
    _autoScroll?.cancel();
    _autoScroll = null;
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    if (widget.pageCount <= 0) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        /* lot 295: the tiles share the width of the rail ( logical
           pixels ): one column fills it, a wide rail adds columns,
           the rows center what they hold. Lot 366: every tile
           carries its two margins, so the slot ( tile + margins )
           walks the math: the old road deducted the margins once
           for the whole row, the second column pushed the row past
           the width of the rail ( the overflow of the resizer ),
           the slot now owns them and the row never overflows */
        final avail = constraints.maxWidth - kThumbScrollbar;
        var columns = (avail / (kThumbMinSlot + 2 * kThumbMargin)).floor();
        if (columns < 1) columns = 1;
        final slotW = avail / columns;
        /* lot 607: every tile box walks the physical grid
           ( core/pixel_snap.dart ), the slot stays the elastic that
           absorbs the fraction of the rail width; the frame of a
           tile paints the same thickness on all four sides, the
           bottom edge stops falling between two pixel rows. */
        final tileW = _atLeast0(snapPx(slotW - 2 * kThumbMargin, dprOf(context)));
        _columns = columns;
        _slotW = slotW;
        final rows = (widget.pageCount + columns - 1) ~/ columns;
        /* lot 295: the scrollbar stays visible, inside the 14 px
           the tiles already keep for it */
        return Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: ListView.builder(
            key: _listKey,
            controller: _scroll,
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: rows,
            itemBuilder: (context, r) {
              /* lot 366: the blue bar of the drop sits on the seam
                 the hovered slot answers, horizontal between two
                 rows, vertical between two tiles, drawn over the row
                 without taking room ( the tiles never shift ) */
              Widget row = Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var c = 0; c < columns; c++)
                    if (r * columns + c < widget.pageCount)
                      _tile(
                          p, r * columns + c + 1, r * columns + c, tileW),
                ],
              );
              final dropRow = _dragFrom != 0 && _dragTo != _dragFrom
                  ? (_dragTo - 1) ~/ _columns
                  : -1;
              if (dropRow == r) {
                /* lot 366: the seam reads the hovered seat. The first
                   column answers the boundary between two rows, the
                   bar reads horizontal over the top edge of the row (
                   the eight pixel gap straddles that edge ); a middle
                   column answers the boundary between two tiles of
                   the row, the bar reads vertical between them */
                final col = (_dragTo - 1) % _columns;
                final rowStart =
                    (constraints.maxWidth - columns * slotW) / 2;
                if (col == 0) {
                  final left = rowStart + kThumbMargin;
                  row = Stack(children: [
                    row,
                    Positioned(
                      left: left < 0 ? 0 : left,
                      top: 0,
                      child: Container(
                        width: tileW,
                        height: 3,
                        color: kThumbDropBar,
                      ),
                    ),
                  ]);
                } else {
                  final thumbH =
                      (tileW - 2 * kThumbPadding) / _aspect(_dragTo);
                  final left = rowStart + col * slotW - 1.5;
                  row = Stack(children: [
                    row,
                    Positioned(
                      left: left < 0 ? 0 : left,
                      top: 4,
                      child: Container(
                        width: 3,
                        height: thumbH + 2 * kThumbPadding,
                        color: kThumbDropBar,
                      ),
                    ),
                  ]);
                }
              }
              return row;
            },
          ),
        );
      },
    );
  }

  Future<void> _showUndoRealignMenu(int page, Offset position) async {
    final label = widget.undoRealignLabel;
    final onUndo = widget.onUndoRealign;
    if (label == null || onUndo == null || !mounted) return;
    final selected = widget.pageSelected ?? const <bool>[];
    final multi = page <= selected.length && selected[page - 1] &&
        selected.where((s) => s).length > 1;
    final targets = multi
        ? [for (var i = 0; i < selected.length; i++) if (selected[i]) i + 1]
        : [page];
    final enabled = targets.any(
        (p) => widget.canUndoRealign?.call(p) ?? false);
    if (!enabled) return;
    final choice = await showMenu<int>(
      context: context,
      position: RelativeRect.fromLTRB(
          position.dx, position.dy, position.dx, position.dy),
      items: [
        PopupMenuItem<int>(
          value: page,
          child: Text(label),
        ),
      ],
    );
    if (choice != null && mounted) onUndo(targets);
  }


  Widget _tile(Palette p, int page, int i, double tileW) {
    final on = page == widget.currentPage;
    final sel = i < (widget.pageSelected?.length ?? 0) &&
        (widget.pageSelected?[i] ?? false);
    /* lot 428: a LONE selected tile drops on one plain click. The
       rail of the other readers answers the gesture the same way (
       the page the user just marked leaves on the second click, a
       Ctrl click was the only door of the old road, which Olivier
       found heavy for a single tile ). Two tiles or more keep the
       plain click of the walk: the user that selected a span means
       the stage, not the drop. */
    final loneSelection = sel &&
        widget.onToggleSelect != null &&
        (widget.pageSelected?.where((s) => s).length ?? 0) == 1;
    final dragging = _dragFrom == page;
    /* lot 366: the blue bar of the drop answers the seat, the
       target border of the old road walked out */
    /* the frame wraps the thumbnail only, like the mockup; the
       page number stays outside */
    /* lot 607: the sheet keeps its ratio inside the snapped tile,
       the height of the frame walks the grid too and what the snap
       moves is clipped by the frame, never shown as a second blurred
       edge; the drag ghost of the lot 366 stays unsnapped, motion
       belongs to the anti-aliasing of the engine ( ADR 0015 ) */
    final thumbW = tileW - 2 * kThumbPadding;
    final thumbH = snapPx(thumbW / _aspect(page), dprOf(context));
    final body = Opacity(
        opacity: dragging ? 0.35 : 1,
        child: Container(
          margin: const EdgeInsets.symmetric(
              horizontal: kThumbMargin, vertical: 4),
          padding: const EdgeInsets.all(kThumbPadding),
          width: tileW,
          child: Column(children: [
            /* lot 427: the SQUARE frame of the tile ( Olivier asked
               the corners back ). No radius, so the bitmap of the
               page never bites a round ink: the frame of a Border
               insets its child by its own width, the sheet of the
               page lands inside and the four corners of the sheet
               and of the frame are the same. The old RoundedFrame
               of the lot 426 walked out of the app with the corners
               it served.
               Lot 427, ONE ink per seat: the accent frame names the
               page the stage SHOWS, alone, and the wash plus the
               check badge name the pages the operations will touch.
               The old road painted the accent frame for both, so a
               click that walked the stage one way and a selection
               that stayed the other read TWO red frames. */
            SizedBox(
              height: thumbH,
              width: thumbW,
              child: Container(
                decoration: BoxDecoration(
                  color: sel
                      ? p.accent.withValues(alpha: 0.22)
                      : on
                          ? p.accentSoft
                          : Colors.transparent,
                  /* lot 455: the tiles wear the same kGray500 frame
                     as the pages of the stage ( #6B7280, the frame
                     of the file tabs ), the accent still names the
                     page the stage shows alone */
                  border: Border.all(color: on ? p.accent : kGray500),
                ),
                child: Stack(children: [
                  Positioned.fill(
                    child: widget.thumbOf?.call(page) ??
                        Center(
                            child: Icon(Icons.picture_as_pdf,
                                size: 20, color: p.muted)),
                  ),
                  if (sel)
                    Positioned(
                      top: 3,
                      right: 3,
                      child: Icon(Icons.check_circle,
                          size: 16, color: p.accent),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 3),
            Text('$page',
                style: TextStyle(
                    fontSize: 10, color: sel || on ? p.accent : p.text2)),
          ]),
        ),
    );
    /* lot 327: the Draggable starts the move the moment the
       pointer walks ( a plain tap stays a tap ), the translucent
       copy of the tile rides the pointer, the tile fades under
       its copy; the Ctrl drop of the lot 326 keeps its walk. The
       drag answers the mouse alone, the wheel owns the scroll */
    final canDrag =
        widget.onMovePage != null || widget.onCopyPage != null;
    return _MouseDraggable(
      /* lot 326: the stamp of the caller re-keys the tile, a
         rebuilt page never rides the element of the old one */
      key: ValueKey('${widget.tileNamespace ?? ''}|$page'),
      data: page,
      maxSimultaneousDrags: canDrag ? 1 : 0,
      feedback: _dragFeedback(p, page, tileW),
      childWhenDragging: body,
      onDragStarted: () => _dragStart(page),
      onDragUpdate: _dragUpdate,
      onDragEnd: (_) => _dragEnd(),
      onDraggableCanceled: (_, _) => _dragEnd(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        /* lot 300: a Ctrl tap ( Cmd tap on macOS ) toggles the
           selection. Lot 302: the plain tap selects the page and
           walks it on stage ( the door of the screen answers
           both, the doctrine of Foxit and PDF-XChange ) */
        onTap: () {
          if (HardwareKeyboard.instance.isControlPressed &&
              widget.onToggleSelect != null) {
            widget.onToggleSelect!(page);
          } else if (loneSelection) {
            /* lot 428: the one selected tile drops on a plain click */
            widget.onToggleSelect!(page);
          } else if (HardwareKeyboard.instance.isShiftPressed &&
              widget.onRangeSelect != null) {
            /* lot 326: the Shift tap selects the span that runs
               from the anchor tile of the screen to the tapped
               page */
            widget.onRangeSelect!(page);
          } else {
            widget.onPage(page);
          }
        },
        onSecondaryTapDown: widget.onUndoRealign == null
            ? null
            : (details) {
                unawaited(
                    _showUndoRealignMenu(page, details.globalPosition));
              },
        child: body,
      ),
    );
  }

  /* Lot 327: the copy of the tile that rides the pointer: the
     thumbnail, its page number, translucent and framed the way
     the other software draws a floating drag */
  Widget _dragFeedback(Palette p, int page, double tileW) {
    final thumbW = tileW - 2 * kThumbPadding;
    final thumbH = thumbW / _aspect(page);
    return Material(
      type: MaterialType.transparency,
      child: Opacity(
        opacity: 0.55,
        child: Container(
          padding: const EdgeInsets.all(kThumbPadding),
          decoration: BoxDecoration(
            color: p.chrome,
            border: Border.all(color: p.accent),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 10),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            /* lot 427: the copy of the tile wears the same SQUARE
               frame as the tile it left */
            SizedBox(
              height: thumbH,
              width: thumbW,
              child: widget.thumbOf?.call(page) ??
                  Center(
                      child: Icon(Icons.picture_as_pdf,
                          size: 20, color: p.muted)),
            ),
            const SizedBox(height: 3),
            Text('$page',
                style: TextStyle(fontSize: 10, color: p.accent)),
          ]),
        ),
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

/* Lot 327: the drag walks the primary button alone, a click of
   the wheel or the right button never lifts a tile */
bool _primaryButtonOnly(int buttons) => buttons == kPrimaryButton;

/* Lot 327: the mouse-only draggable of a tile: the recognizer
   of the stock Draggable eats the vertical drag of the touch,
   the list never scrolls under a finger; the mouse drags and
   the wheel scrolls, the way the desktop editors work */
class _MouseDraggable extends Draggable<int> {
  const _MouseDraggable({
    super.key,
    required super.data,
    required super.feedback,
    required super.child,
    super.maxSimultaneousDrags,
    super.childWhenDragging,
    super.onDragStarted,
    super.onDragUpdate,
    super.onDragEnd,
    super.onDraggableCanceled,
  });

  @override
  MultiDragGestureRecognizer createRecognizer(
      GestureMultiDragStartCallback onStart) {
    return ImmediateMultiDragGestureRecognizer(
        supportedDevices: const {PointerDeviceKind.mouse},
        allowedButtonsFilter: _primaryButtonOnly)
      ..onStart = onStart;
  }
}
