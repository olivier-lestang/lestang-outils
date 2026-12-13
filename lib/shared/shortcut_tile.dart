/* The tile family of the shortcuts, ported from the style sheet of
   the web: the tile wakes under the mouse the way of the site, the
   surface turns to glass, the frame lifts two pixels and a shadow
   opens under it, the three dots of the corner ride along inside
   the frame. The Add door wears the dashed outline of the site, a
   border Flutter ships without: DashedBorder cuts the rounded
   rectangle into dashes. The move mode draws the same dashes in
   yellow around the tile that travels.
   The tiles stay transparent at rest: the grey backing of the old
   port is gone, the block behind them carries the glass alone.
   SPDX-License-Identifier: MIT. */
import 'dart:io' show File;

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/favicon.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/dashed_border.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/glass_card.dart';

/* the numbers of the web: the tile runs 104 px wide, 8 px of inner
   padding on the sides, the label draws inside 88 px */
const double _tileWidth = 104, _tilePadH = 8;

/* the pace of the hover of the site, transition all .22s ease */
const Duration kTileAnim = Duration(milliseconds: 220);

/* the shadow of the site, box-shadow 0 8px 32px: dark lays a night
   ink, light a soft slate */
BoxShadow _tileShadow(bool dark) => BoxShadow(
      color: dark ? const Color(0x80020614) : const Color(0x2e465078),
      offset: const Offset(0, 8),
      blurRadius: 32,
    );

/* the colours the hover of the Add door trades: the dashes rest at
   35 % and wake at 70 %, dark inks of white, light inks of slate */
Color _addDash(bool dark, bool hover) => dark
    ? Color(hover ? 0xb3ffffff : 0x59ffffff)
    : Color(hover ? 0xb31c2233 : 0x591c2233);

/* The tile of the grid: the badge over the label, the three dots in
   the corner awake only under the mouse ( the way of the site, the
   touch keeps them through the long press ), the dashed outline in
   the move mode. The hover belongs to the site: the surface turns
   to glass, the tile lifts and the shadow opens, all in 220 ms. */
class ShortcutTile extends StatefulWidget {
  final String label;
  final String host;
  final String url;
  final bool noIcon;
  final Favicons? icons;
  final bool moving;
  final bool deleting;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onMenu;
  const ShortcutTile({
    super.key,
    required this.label,
    required this.host,
    required this.url,
    this.noIcon = false,
    this.icons,
    this.moving = false,
    this.deleting = false,
    required this.tooltip,
    required this.onTap,
    this.onLongPress,
    required this.onMenu,
  });

  @override
  State<ShortcutTile> createState() => _ShortcutTileState();
}

class _ShortcutTileState extends State<ShortcutTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    /* reduced motion skips the flight, the states land at once */
    final flight = (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
        ? Duration.zero
        : kTileAnim;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: flight,
          curve: Curves.ease,
          width: _tileWidth,
          transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            /* the tile rests on nothing: the grey backing of the old
               port is gone, only the modes and the hover paint */
            color: widget.moving
                ? const Color(0x24ffd25e)
                : widget.deleting
                    ? const Color(0x14fa5252)
                    : _hover
                        ? glassFill(dark)
                        : Colors.transparent,
            /* the border keeps its width in every state, the layout
               of the grid never walks when the hover lands; the move
               mode drops the solid line for its dashes */
            border: widget.moving
                ? null
                : Border.all(
                    color: widget.deleting
                        ? const Color(0x80fa5252)
                        : _hover
                            ? glassBorder(dark)
                            : Colors.transparent,
                    width: 1.5),
            boxShadow: _hover && !widget.moving
                ? [_tileShadow(dark)]
                : const <BoxShadow>[],
          ),
          /* the dashed outline of a move draws in the FOREGROUND of
             the tile itself: the dashes ride the lift of the hover,
             a painter outside a transformed box would stay on the
             ground; the padding sits inside the painter so the
             dashes walk the outer edge of the tile, not the shrunken
             content */
          child: CustomPaint(
            foregroundPainter: widget.moving
                ? _dashedOutline(const Color(0xccffd25e))
                : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(_tilePadH, 18, _tilePadH, 14),
              /* the Stack stays loose: the expand mode forces the
                 column into an infinite height when a frame arrives
                 without a bounded one ( the first frames of the
                 window on Windows, seen after the move to the
                 native core of Lot 124 ) */
              child: Stack(
                fit: StackFit.loose,
                clipBehavior: Clip.none,
                /* the alignment centers the column of the badge and
                   the label: without it the column hugs the left edge
                   when the label runs narrower than the tile */
                alignment: Alignment.topCenter,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      /* the delete mode draws the transparent circle
                         with the cross over the badge of the tile,
                         the icon stays under it */
                      widget.deleting
                          ? Stack(children: [
                              _TileIcon(
                                  label: widget.label,
                                  host: widget.host,
                                  url: widget.url,
                                  noIcon: widget.noIcon,
                                  icons: widget.icons),
                              const Positioned.fill(child: _DeleteMark()),
                            ])
                          : _TileIcon(
                              label: widget.label,
                              host: widget.host,
                              url: widget.url,
                              noIcon: widget.noIcon,
                              icons: widget.icons),
                      const SizedBox(height: 10),
                      /* the label fits its box ( lot 154 ): a name
                         that overflows by a few percents shrinks a
                         little ( Mairie de Paris whole at 95 % )
                         instead of growing an ellipsis wider than
                         the letters it eats */
                      FitText(
                        text: widget.label,
                        style: const TextStyle(fontSize: kFsLabel),
                        maxWidth: _tileWidth - 2 * _tilePadH,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  /* the three dots of the site, absolute in the
                     frame: they ride the lift of the hover the way
                     the web keeps them, awake only under the mouse */
                  Positioned(
                    top: 4,
                    right: 6,
                    child: AnimatedOpacity(
                      opacity: _hover ? 1 : 0,
                      duration: flight,
                      child: IconButton(
                        icon: const Icon(Icons.more_vert, size: 16),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                            minWidth: 32, minHeight: 32),
                        tooltip: widget.tooltip,
                        onPressed: widget.onMenu,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/* The row of the list view: the badge of the tile at the left, the
   name and its domain beside, the same hover of the site ( glass,
   lift, shadow ), the same borders of the move and the delete. */
class ShortcutListRow extends StatefulWidget {
  final String label;
  final String host;
  final String url;
  final bool noIcon;
  final Favicons? icons;
  final bool moving;
  final bool deleting;
  final String tooltip;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback onMenu;
  const ShortcutListRow({
    super.key,
    required this.label,
    required this.host,
    required this.url,
    this.noIcon = false,
    this.icons,
    this.moving = false,
    this.deleting = false,
    required this.tooltip,
    required this.onTap,
    this.onLongPress,
    required this.onMenu,
  });

  @override
  State<ShortcutListRow> createState() => _ShortcutListRowState();
}

class _ShortcutListRowState extends State<ShortcutListRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final flight = (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
        ? Duration.zero
        : kTileAnim;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: flight,
          curve: Curves.ease,
          padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
          margin: const EdgeInsets.only(bottom: 8),
          transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: widget.moving
                ? const Color(0x24ffd25e)
                : widget.deleting
                    ? const Color(0x14fa5252)
                    : _hover
                        ? glassFill(dark)
                        : Colors.transparent,
            border: widget.moving
                ? null
                : Border.all(
                    color: widget.deleting
                        ? const Color(0x80fa5252)
                        : _hover
                            ? glassBorder(dark)
                            : Colors.transparent,
                    width: 1.5),
            boxShadow: _hover && !widget.moving
                ? [_tileShadow(dark)]
                : const <BoxShadow>[],
          ),
          child: CustomPaint(
            foregroundPainter: widget.moving
                ? _dashedOutline(const Color(0xccffd25e))
                : null,
            child: Row(children: [
              widget.deleting
                  ? Stack(children: [
                      _TileIcon(
                          label: widget.label,
                          host: widget.host,
                          url: widget.url,
                          noIcon: widget.noIcon,
                          icons: widget.icons),
                      const Positioned.fill(child: _DeleteMark()),
                    ])
                  : _TileIcon(
                      label: widget.label,
                      host: widget.host,
                      url: widget.url,
                      noIcon: widget.noIcon,
                      icons: widget.icons),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    LayoutBuilder(
                        builder: (context, constraints) => FitText(
                              text: widget.label,
                              style: const TextStyle(
                                  fontSize: kFsBody,
                                  fontWeight: FontWeight.w500),
                              maxWidth: constraints.maxWidth,
                            )),
                    Text(
                      widget.host,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: kFsMicro,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(.55)),
                    ),
                  ],
                ),
              ),
              AnimatedOpacity(
                opacity: _hover ? 1 : 0,
                duration: flight,
                child: IconButton(
                  icon: const Icon(Icons.more_vert, size: 16),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  tooltip: widget.tooltip,
                  onPressed: widget.onMenu,
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/* The Add door of the grid: the dashed outline of the site, the wide
   plus, the label under it. The hover belongs to the door the way of
   the tiles: glass, lift, shadow, and the dashes brighten from 35 %
   to 70 %. The dashed border rides INSIDE the lift, the way a
   transformed box carries its painted children. */
class AddTile extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const AddTile({super.key, required this.label, required this.onTap});

  @override
  State<AddTile> createState() => _AddTileState();
}

class _AddTileState extends State<AddTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final flight = (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
        ? Duration.zero
        : kTileAnim;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: flight,
          curve: Curves.ease,
          width: _tileWidth,
          transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: _hover ? glassFill(dark) : Colors.transparent,
            boxShadow:
                _hover ? [_tileShadow(dark)] : const <BoxShadow>[],
          ),
          child: DashedBorder(
            color: _addDash(dark, _hover),
            child: Padding(
              padding:
                  const EdgeInsets.fromLTRB(_tilePadH, 18, _tilePadH, 14),
              child: Column(children: [
                const SizedBox(
                    width: 46,
                    height: 46,
                    child: Center(
                        child: Text('＋',
                            style: TextStyle(
                                fontSize: kFsScreenTitle,
                                fontWeight: FontWeight.w400)))),
                const SizedBox(height: 10),
                Text(widget.label,
                    style: const TextStyle(fontSize: kFsLabel)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/* The Add door of the list view: the same dashes, the same hover,
   at the width of the rows */
class AddListRow extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const AddListRow({super.key, required this.label, required this.onTap});

  @override
  State<AddListRow> createState() => _AddListRowState();
}

class _AddListRowState extends State<AddListRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final flight = (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
        ? Duration.zero
        : kTileAnim;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: flight,
          curve: Curves.ease,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: _hover ? glassFill(dark) : Colors.transparent,
            boxShadow:
                _hover ? [_tileShadow(dark)] : const <BoxShadow>[],
          ),
          child: DashedBorder(
            color: _addDash(dark, _hover),
            child: Row(children: [
              const SizedBox(
                  width: 46,
                  height: 46,
                  child: Center(child: Icon(Icons.add, size: 28))),
              const SizedBox(width: 12),
              Text(widget.label,
                  style: const TextStyle(fontSize: kFsLabel)),
            ]),
          ),
        ),
      ),
    );
  }
}

/* the painter of the move mode: the dashed outline of the site in
   yellow, drawn on the outer edge of the tile */
CustomPainter _dashedOutline(Color color) => _TileDashes(color);

class _TileDashes extends CustomPainter {
  final Color color;
  const _TileDashes(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const half = 0.75; /* half of the 1.5 px stroke of the web */
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTRB(half, half, size.width - half, size.height - half),
          const Radius.circular(18)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    /* the dashes walk the metrics of the outline: every stretch of
       kDash paints, every gap of kDashGap skips */
    for (final metric in outline.computeMetrics()) {
      var start = 0.0;
      while (start < metric.length) {
        final end =
            start + kDash > metric.length ? metric.length : start + kDash;
        canvas.drawPath(metric.extractPath(start, end), paint);
        start = end + kDashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TileDashes old) => old.color != color;
}

/* The badge of a tile: the deterministic gradient of the domain
   carries the initial of the site, the cached favicon paints on top
   when one arrives ( offline, a domain without an icon: the badge
   stays ). The numbers walk from the style sheet of the web: the
   icon of 46 px, the radius of 14 px, the letter of 19 px bold. */
class _TileIcon extends StatefulWidget {
  final String label;
  final String host;
  final String url;
  final bool noIcon;
  final Favicons? icons;
  const _TileIcon({
    required this.label,
    required this.host,
    required this.url,
    this.noIcon = false,
    this.icons,
  });

  @override
  State<_TileIcon> createState() => _TileIconState();
}

class _TileIconState extends State<_TileIcon> {
  String? _path;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /* a tile that changes its address ( a deletion shifts the grid,
     the elements recycle without their keys ) reloads the icon of
     its new home: the state keeps the path of the old one otherwise
     and the favicons stay a step behind their names */
  @override
  void didUpdateWidget(covariant _TileIcon old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url || old.noIcon != widget.noIcon) {
      _path = null;
      _load();
    }
  }

  void _load() {
    /* the tile without its favicon ( lot 157 ) keeps the badge of
       its initial: the placeholder of a walled site never downloads */
    if (widget.noIcon) return;
    (widget.icons ?? favicons).pathOf(widget.url).then((p) {
      if (mounted) setState(() => _path = p);
    });
  }

  @override
  Widget build(BuildContext context) {
    /* the tile without its favicon wears the badge alone, whatever a
       former download left on the disk */
    if (widget.noIcon) return _badge();
    if (_path != null) {
      return Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: glassBorder(
              Theme.of(context).brightness == Brightness.dark)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: ExcludeSemantics(
            /* the favicon is decoration, the name of the tile right
               below speaks for it ( lot 151 ). The decode walks
               under cacheWidth ( lot 257 ): a png that declares a
               giant canvas dies here, the tile never allocates the
               screen for a badge of 46 pixels */
            child: Image.file(
              File(_path!),
              fit: BoxFit.contain,
              cacheWidth: 138,
              errorBuilder: (_, _, _) => _badge(),
            ),
          ),
        ),
      );
    }
    return _badge();
  }

  /* the fallback badge: the hue of the domain hashes itself, the
     gradient of the site runs from hue to hue + 46 */
  Widget _badge() {
    var hue = 0;
    for (var ci = 0; ci < widget.host.length; ci++) {
      hue = (hue * 31 + widget.host.codeUnitAt(ci)) % 360;
    }
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromAHSL(1, hue.toDouble(), .62, .47).toColor(),
            HSLColor.fromAHSL(1, ((hue + 46) % 360).toDouble(), .62, .37)
                .toColor(),
          ],
        ),
        border: Border.all(color: glassBorder(
            Theme.of(context).brightness == Brightness.dark)),
      ),
      child: Text(
        widget.label.isEmpty ? '?' : widget.label[0].toUpperCase(),
        style: const TextStyle(
            fontSize: kFsHeading, fontWeight: FontWeight.w700, color: Colors.white),
      ),
    );
  }
}

/* The mark of the delete mode ( lot 152 ): the transparent circle
   with the cross over the badge of a tile, a pointer eats nothing,
   the tap of the whole tile removes the shortcut. */
class _DeleteMark extends StatelessWidget {
  const _DeleteMark();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0x59212529),
          ),
          child: const Icon(Icons.close, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}
