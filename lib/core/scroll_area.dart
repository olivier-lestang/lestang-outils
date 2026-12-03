/* The scroll area of the glass cards: the template every vertical
   scroll of a card reads. The scrollbar rides 16 px off the right
   border of the card, the content stretches to the full width of
   the card, so its runs and its columns centre against the card
   itself and not against the width of their own block: a Wrap or a
   Column shrinks to its widest child under the loose constraints of
   a scroll view, the whole block hugs the left edge and every
   attempt at centring dies there.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/material.dart';

/// Scroll area template: one scrollbar 16 px from the right border, a full-width centred content.
class ScrollArea extends StatelessWidget {
  final ScrollController controller;

  /* the thumb shows itself when the content needs it ( the flag of
     the screen decides, the tests pin it off ) */
  final bool thumbVisible;

  /* the margins of the content on its left and at its bottom: the
     thumb alone reaches the 16 px band, the text keeps its distance */
  final EdgeInsets padding;
  final Widget child;
  const ScrollArea(
      {super.key,
      required this.controller,
      this.thumbVisible = false,
      this.padding = EdgeInsets.zero,
      required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      /* the 16 px band of the scrollbar: the thumb stays 16 px off
         the right border of the card, the way the web keeps its
         scrollbars clear of the glass */
      padding: const EdgeInsets.only(right: 16),
      child: Scrollbar(
        thumbVisibility: thumbVisible,
        controller: controller,
        child: SingleChildScrollView(
          controller: controller,
          child: Padding(
            padding: padding,
            /* the full width of the card: the centring of the content
               reads the card, not the shrunken block of a scroll
               child */
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}
