/* Lot 422: the card with a head band, one shared module for the
   panels of the app. The mockup writes every framed block the same
   way: a rounded rect of eight pixels, a frame of two or three
   pixels of kBlack40, and a head band ( the strip of the panel ) that
   wears the top corners of the block. Drawn the naive way ( a
   Container with a border, clipBehavior and the band as its first
   child ) the band keeps its square corners and cuts the round ones:
   the band paints over the arc of the frame. Here the outer
   Container paints the frame and insets the body by its width, the
   body is clipped with the INNER radius ( the radius of the mockup
   minus the width of the frame ), so the band follows the arc of the
   block and the frame covers the seam. The card owns no business: it
   takes a head, a body, the washes, and draws them. The thread card
   of the comments panel is its first customer, the dialogs and the
   cards of the tools window can walk in next.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

/// A rounded card with an optional head band, its corners rounded
/// on the right radius whatever the width of its frame ( see the
/// note of the file ).
class FramedCard extends StatelessWidget {
  const FramedCard({
    super.key,
    required this.child,
    this.header,
    this.headerWash,
    this.headerBorder,
    this.background,
    this.frame,
    this.frameWidth = 1,
    this.radius = 8,
    this.margin,
  });

  /// The body of the card, under the head.
  final Widget child;

  /// The head band, painted on [headerWash] and above [child].
  final Widget? header;

  /// The wash of the head band.
  final Color? headerWash;

  /// The line under the head band ( the border of the mockup ).
  final Border? headerBorder;

  /// The wash behind the body.
  final Color? background;

  /// The colour of the frame, null for a card without one.
  final Color? frame;

  /// The width of the frame, zero for a card without one.
  final double frameWidth;

  /// The radius of the OUTER corners ( the mockup writes 8 ).
  final double radius;

  /// The air around the card.
  final EdgeInsetsGeometry? margin;

  /// The inner radius: the outer one, less the frame.
  BorderRadius get innerRadius => BorderRadius.circular(
      radius > frameWidth ? radius - frameWidth : 0);

  @override
  Widget build(BuildContext context) {
    final body = ClipRRect(
      borderRadius: innerRadius,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (header != null)
            DecoratedBox(
              decoration: BoxDecoration(
                color: headerWash,
                border: headerBorder,
              ),
              child: header!,
            ),
          child,
        ],
      ),
    );
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        border: frame == null || frameWidth <= 0
            ? null
            : Border.all(color: frame!, width: frameWidth),
      ),
      /* the body is already clipped on the inner radius, the frame
         of the decoration paints over the seam */
      child: body,
    );
  }
}
