/* Lot 285: the side rail of the editor window, the mockup's
   sidepanel: a hide button on top, the four panel tabs ( Miniatures,
   Signets, Commentaires, Caviardage ) and the panel body below.
   The rail can be hidden, a slim show button then stays on the
   left edge of the workspace.
   Lot 327: the rail stretches: a drag handle hugs the boundary
   with the page area, the width walks between the constants,
   the thumbnails re-flow into columns as the rail grows.
   Lot 366: the re-flow of the panels waits for the release of
   the handle: the frame follows the pointer, the body keeps its
   width under the drag.
    */

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The four panels of the rail, in the mockup's order.
enum RailPanel { thumbnails, bookmarks, comments, redact, layers }

/// Lot 421: the wash the body of the rail paints behind its panel
/// ( the kGray100 of the charte in the light theme, the chrome of
/// the dark one ), the bodies themselves stay transparent.
Color railBodyWash(bool dark, Palette p) => dark ? p.chrome : p.strip;

/// The key and the icon of a panel tab.
extension RailPanelSpec on RailPanel {
  String labelKey(Translator t) {
    switch (this) {
      case RailPanel.thumbnails:
        return 'pdf-v2-panel-thumbnails';
      case RailPanel.bookmarks:
        return 'pdf-v2-panel-bookmarks';
      case RailPanel.comments:
        return 'pdf-v2-panel-comments';
      case RailPanel.redact:
        return 'pdf-v2-panel-redaction';
      case RailPanel.layers:
        return 'pdf-v2-panel-layers';
    }
  }

  IconData get icon {
    switch (this) {
      case RailPanel.thumbnails:
        return Icons.view_sidebar_outlined;
      case RailPanel.bookmarks:
        return Icons.bookmark_outline;
      case RailPanel.comments:
        return Icons.chat_bubble_outline;
      case RailPanel.redact:
        return Icons.visibility_off_outlined;
      case RailPanel.layers:
        return Icons.layers_outlined;
    }
  }
}

/// The side rail with its panel tabs and the panel body [child].
class SideRail extends StatelessWidget {
  const SideRail({
    super.key,
    required this.translator,
    required this.dark,
    required this.panel,
    required this.onPanel,
    required this.onHide,
    required this.width,
    this.inactive = false,
    this.duration = kRailAnimation,
    required this.child,
  });

  final Translator translator;
  final bool dark;
  final RailPanel panel;
  final ValueChanged<RailPanel> onPanel;
  final VoidCallback onHide;
  final double width;

  /// Lot 423: the walk of the frame when the width changes ( a
  /// panel that opens wider, a rail that comes back at the width
  /// the user chose ). Zero while the handle is dragged: the
  /// frame then follows the pointer, it never trails behind.
  final Duration duration;

  /* lot 323: a rail without a document sleeps, its frame reads a
     step darker ( borderStrong ), the wake keeps the light line */
  final bool inactive;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    final t = translator;
    /* lot 423: the widening and the narrowing of the rail walk,
       an abrupt jump of 230 px between two panels read as a
       glitch: the frame follows an ease out of 180 ms */
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: width,
      /* lot 366: the rail reads a Material, not a Container: the
         ink of the tabs and of the hide button paints on the
         nearest Material, the opaque Container of the old road
         sat ON it and the feedback never showed */
      child: Material(
        color: p.chrome,
        child: Column(children: [
          SizedBox(
            height: 26,
            child: Row(children: [
              const Spacer(),
              Tooltip(
                message: t('pdf-v2-rail-hide'),
                child: InkWell(
                  onTap: onHide,
                  borderRadius: BorderRadius.circular(4),
                  /* lot 366: the wash of the palette answers the
                     hover, one step stronger holds the press */
                  hoverColor: p.hover,
                  highlightColor: p.borderStrong,
                  splashColor: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.chevron_left, size: 13, color: p.muted),
                      const SizedBox(width: 4),
                      Text(t('pdf-v2-rail-hide'),
                          maxLines: 1,
                          style: TextStyle(fontSize: 10, color: p.muted)),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
          Container(
              height: 1, color: inactive ? p.borderStrong : p.border),
          /* lot 421: the four tabs ride one row, the way of the
             mockup: the pictogram on top of its label, the active
             tab under the accent rule of two pixels */
          Container(
            padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
            decoration: BoxDecoration(
              color: p.chrome,
              border: Border(
                  bottom: BorderSide(
                      color: inactive ? p.borderStrong : p.border)),
            ),
            child: Row(children: [
              for (final rp in RailPanel.values) _ptab(p, t, rp, rp == panel),
            ]),
          ),
          Expanded(
            child: ColoredBox(color: railBodyWash(dark, p), child: child),
          ),
        ]),
      ),
    );
  }

  Widget _ptab(Palette p, Translator t, RailPanel rp, bool on) {
    return Expanded(
      child: InkWell(
        onTap: () => onPanel(rp),
        /* lot 366: the tab answers the pointer: the wash of the
           palette on the hover, one step stronger holds the press,
           the splash walks out */
        hoverColor: p.hover,
        highlightColor: p.borderStrong,
        splashColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.fromLTRB(1, 5, 1, 6),
          decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    color: on ? p.accent : Colors.transparent, width: 2)),
          ),
          child: Column(children: [
            Icon(rp.icon, size: 16, color: on ? p.accent : p.muted),
            const SizedBox(height: 2),
            Text(t(rp.labelKey(t)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 9.5,
                    height: 12 / 9.5,
                    color: on ? p.accent : p.muted,
                    fontWeight: on ? FontWeight.w600 : FontWeight.normal)),
          ]),
        ),
      ),
    );
  }
}

/// The slim button that shows the rail back when it is hidden.
class RailShowButton extends StatelessWidget {
  const RailShowButton({
    super.key,
    required this.translator,
    required this.dark,
    required this.onShow,
  });

  final Translator translator;
  final bool dark;
  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    return Tooltip(
      message: translator('pdf-v2-rail-show'),
      /* lot 366: the Material sits under the button, the ink of
         the press paints on it above the chrome */
      child: Material(
        color: p.chrome,
        child: InkWell(
          onTap: onShow,
          hoverColor: p.hover,
          highlightColor: p.borderStrong,
          splashColor: Colors.transparent,
          child: Container(
            width: 26,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 8),
            child: Icon(Icons.chevron_right, size: 16, color: p.muted),
          ),
        ),
      ),
    );
  }
}

/// The body of a panel that holds nothing yet: the panel icon and
/// its label, centered.
class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.translator,
    required this.dark,
    required this.panel,
  });

  final Translator translator;
  final bool dark;
  final RailPanel panel;

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(dark);
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(panel.icon, size: 24, color: p.muted),
        const SizedBox(height: 8),
        Text(translator(panel.labelKey(translator)),
            style: TextStyle(fontSize: 11, color: p.muted)),
      ]),
    );
  }
}

/// Lot 327: the default width of the rail ( the 200 px of the lot
/// 285 ), the narrowest the panels still read, the widest before
/// the page area starves.
const double kRailWidth = 200.0;
const double kRailMinWidth = 160.0;
const double kRailMaxWidth = 600.0;

/// Lot 423: the walk of the rail frame when its width changes.
const Duration kRailAnimation = Duration(milliseconds: 180);

/// Lot 327: the width of the drag handle between the rail and the
/// page area.
const double kRailResizeW = 6.0;

/* Lot 419: the stride every panel opens at, the mockup of the
   threads wrote it: the thumbnails read their tiles, the bookmarks
   and the redaction read the outline and the boxes, the comments
   read the threads with their pills and their composers. */
double kRailPanelWidth(RailPanel panel) {
  switch (panel) {
    case RailPanel.thumbnails:
      return 220.0;
    case RailPanel.bookmarks:
      return 260.0;
    case RailPanel.comments:
      return 452.0;
    case RailPanel.redact:
      return 260.0;
    case RailPanel.layers:
      return 260.0;
  }
}

/* Lot 419: the width the user chose outlives the widget and rides
   its panel: hiding and showing the rail rebuilds it, the widths
   stay, and every panel walks back to its own stride when the
   tab lands on it again ( the drag of one panel never stretches
   the others ). */
final Map<RailPanel, double> _railWidths = {};

/// Lot 327: the rail behind its resize handle: the handle hugs the
/// boundary with the page area, the drag walks the width between
/// the constants, a double click walks it home. Lot 366: the
/// frame follows the pointer live, the body keeps the width the
/// drag started from ( the thumbnails never re-flow under the
/// pointer ), the relayout walks once at the release.
class ResizableSideRail extends StatefulWidget {
  const ResizableSideRail({
    super.key,
    required this.translator,
    required this.dark,
    required this.panel,
    required this.onPanel,
    required this.onHide,
    this.inactive = false,
    required this.child,
  });

  final Translator translator;
  final bool dark;
  final RailPanel panel;
  final ValueChanged<RailPanel> onPanel;
  final VoidCallback onHide;

  /* lot 323: a rail without a document sleeps, its frame reads a
     step darker ( borderStrong ), the wake keeps the light line */
  final bool inactive;
  final Widget child;

  @override
  State<ResizableSideRail> createState() => _ResizableSideRailState();
}

class _ResizableSideRailState extends State<ResizableSideRail> {
  double _width = kRailPanelWidth(RailPanel.thumbnails);
  double _widthAtDragStart = 0;
  double _xAtDragStart = 0;
  bool _hovering = false;

  /* lot 366: the width the body lays out at: the drag freezes it,
     the release walks it onto the width of the frame */
  double _bodyWidth = kRailPanelWidth(RailPanel.thumbnails);
  bool _resizing = false;

  @override
  void initState() {
    super.initState();
    _width = _panelWidth(widget.panel);
    _bodyWidth = _width;
  }

  /* lot 419: the walk of a tab lands the stride of its panel: the
     comments open at 452, the thumbnails at 220, the width the
     drag of another panel chose never leaks in. */
  @override
  void didUpdateWidget(ResizableSideRail old) {
    super.didUpdateWidget(old);
    if (old.panel != widget.panel) {
      _width = _panelWidth(widget.panel);
      _bodyWidth = _width;
    }
  }

  double _panelWidth(RailPanel panel) =>
      _railWidths[panel] ?? kRailPanelWidth(panel);

  /* The body always walks the same ClipRect, SizedBox and
     OverflowBox seats, the panel never loses its element between
     the two roads. The frozen drag hands the panel the width the
     drag started from ( null hands it the width of the frame ):
     the thumbnails keep their columns and their sizes under the
     pointer, the clip stays pinned at the bounds of the frame (
     the SizedBox.expand owns them ), the relayout walks once at
     the release. */
  Widget _body() {
    final w = _resizing ? _bodyWidth : null;
    return ClipRect(
      child: SizedBox.expand(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: w,
          maxWidth: w,
          child: widget.child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = editorPalette(widget.dark);
    /* stretch: the handle hugs the full height of the rail, a
       zero-height sliver at the side of the page area would
       never sit under a pointer */
    return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
      SideRail(
        translator: widget.translator,
        dark: widget.dark,
        panel: widget.panel,
        onPanel: widget.onPanel,
        onHide: widget.onHide,
        width: _width,
        /* lot 423: no walk under the drag, the frame is glued to
           the pointer */
        duration: _resizing ? Duration.zero : kRailAnimation,
        inactive: widget.inactive,
        child: _body(),
      ),
      MouseRegion(
        cursor: SystemMouseCursors.resizeLeftRight,
        onEnter: (_) => setState(() => _hovering = true),
        onExit: (_) => setState(() => _hovering = false),
        child: GestureDetector(
          key: const ValueKey('rail-resize'),
          behavior: HitTestBehavior.opaque,
          /* the walk counts from the press, not from the spot the
             recognizer wakes at: the rail lands under the
             pointer, the first pixels of the drag never vanish */
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: (d) {
            _widthAtDragStart = _width;
            _xAtDragStart = d.globalPosition.dx;
            setState(() => _resizing = true);
          },
          onPanUpdate: (d) {
            final w =
                (_widthAtDragStart + d.globalPosition.dx - _xAtDragStart)
                    .clamp(kRailMinWidth, kRailMaxWidth);
            if (w == _width) return;
            setState(() {
              _width = w;
              _railWidths[widget.panel] = w;
            });
          },
          onPanEnd: (_) {
            setState(() {
              _resizing = false;
              _bodyWidth = _width;
            });
          },
          onPanCancel: () {
            setState(() {
              _resizing = false;
              _bodyWidth = _width;
            });
          },
          /* lot 422: a double click on the handle hides the rail, a
             tap on the slim button of the left edge shows it back
             ( the width the drag chose stays, the next show returns
             to it ) */
          onDoubleTap: () {
            _railWidths[widget.panel] = _width;
            widget.onHide();
          },
          child: Container(
            width: kRailResizeW,
            color: _hovering
                ? p.accent.withValues(alpha: 0.35)
                : Colors.transparent,
          ),
        ),
      ),
    ]);
  }
}
