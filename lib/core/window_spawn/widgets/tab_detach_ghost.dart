/* The ghost of a detached tab ( lot 197 ): while the new editor
   window spawns, a chip flies from the slot the tab left in the
   strip to the point where the mouse was released, shrinking and
   fading like a browser tab dragged out of its window. An overlay
   entry, pointer ignored, removed when the flight ends.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/// One flying tab chip, from [from] ( global rect of the slot in the
/// strip ) to [to] ( global release point ), gone at [onDone].
class TabDetachGhost extends StatefulWidget {
  const TabDetachGhost({
    super.key,
    required this.from,
    required this.to,
    required this.label,
    this.duration = const Duration(milliseconds: 340),
    this.onDone,
  });

  /// The global rect the chip starts from.
  final Rect from;

  /// The global point the chip flies to.
  final Offset to;

  /// The label of the chip, the file name.
  final String label;

  /// The duration of the flight.
  final Duration duration;

  /// Called when the flight ends, the caller removes the entry.
  final VoidCallback? onDone;

  @override
  State<TabDetachGhost> createState() => _TabDetachGhostState();
}

class _TabDetachGhostState extends State<TabDetachGhost>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: widget.duration)..forward();

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        final pos = Offset.lerp(widget.from.center, widget.to, t)!;
        final scale = 1.0 - 0.5 * t;
        final opacity = 1.0 - t;
        return Positioned(
          left: pos.dx - widget.from.width / 2,
          top: pos.dy - widget.from.height / 2,
          width: widget.from.width,
          height: widget.from.height,
          child: IgnorePointer(
            ignoring: true,
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: scale,
                child: Material(
                  elevation: 8,
                  borderRadius: BorderRadius.circular(8),
                  color: scheme.primaryContainer,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.centerLeft,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.picture_as_pdf,
                          size: 16, color: scheme.onPrimaryContainer),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13,
                                color: scheme.onPrimaryContainer)),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
