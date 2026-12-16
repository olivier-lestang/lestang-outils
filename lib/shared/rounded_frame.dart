/* Lot 426: the rounded frame of the app, one gabarit for every
   box whose corners must stay whole. The defect Olivier kept
   meeting: a Container with a borderRadius and a border paints
   its child to the four CORNERS, the square bitmap of a thumbnail
   bites the round ink of the frame and the corner reads cut. The
   clip of a Container cannot answer either, it follows the outer
   shape and the child covers the border itself. This frame draws
   the surface and its border, then clips its child to the radius
   of the INNER edge ( radius minus the width of the border ), so
   the ink of the frame survives at every corner, whatever the
   child paints. The thumbnails of the rail, their floating copy
   and the small previews of the app read it.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/// A box with rounded corners whose child never punches through
/// the frame: the surface, the border and the shadow walk the
/// decoration, the child is clipped to the inner edge.
class RoundedFrame extends StatelessWidget {
  const RoundedFrame({
    super.key,
    required this.child,
    this.radius = 4,
    this.background,
    this.border,
    this.borderWidth = 1,
    this.shadow = const [],
    this.padding = EdgeInsets.zero,
  });

  final Widget child;

  /// The radius of the OUTER edge of the frame.
  final double radius;

  /// The surface behind the child, null for a transparent frame.
  final Color? background;

  /// The colour of the border, null for a frameless box.
  final Color? border;

  /// The width of the border, the inner clip follows it.
  final double borderWidth;

  /// The shadows of the frame, empty for a flat box.
  final List<BoxShadow> shadow;

  /// The room between the frame and the child.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final w = border == null ? 0.0 : borderWidth;
    final inner = (radius - w).clamp(0.0, radius).toDouble();
    Widget body = padding == EdgeInsets.zero
        ? child
        : Padding(padding: padding, child: child);
    if (inner > 0) {
      body = ClipRRect(
        borderRadius: BorderRadius.circular(inner),
        child: body,
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: border == null
            ? null
            : Border.all(color: border!, width: borderWidth),
        boxShadow: shadow.isEmpty ? null : shadow,
      ),
      child: body,
    );
  }
}
