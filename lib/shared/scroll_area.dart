/* The scroll area of the glass cards: the template every vertical
   scroll of a card reads. The scrollbar rides 16 px off the right
   border of the card, the content stretches to the full width of
   the card, so its runs and its columns centre against the card
   itself and not against the width of their own block: a Wrap or a
   Column shrinks to its widest child under the loose constraints of
   a scroll view, the whole block hugs the left edge and every
   attempt at centring dies there.
   Lot 211 adds the smooth wheel: the mouse no longer jumps the
   content line by line, every turn of the wheel runs a short
   animation instead ( the way the browsers scroll ). The listener
   sits INSIDE the scroll view, around the content: the pointer
   signal resolver of the binding keeps the first registrar of an
   event, the deep listener wins over the native handling of the
   scrollable, so the wheel drives the animation alone. The reduced
   motion of the system keeps the instant jumps, the touch of a
   phone never passes here ( its drag physics already glide ), and
   the thumb of the scrollbar keeps its native drag.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/* the wheel animation: short enough to stay out of the way, long
   enough to read as a glide; a new turn of the wheel retargets the
   running animation, consecutive turns chain into one motion */
const Duration kWheelAnim = Duration(milliseconds: 150);

/// Scroll area template: one scrollbar 16 px from the right border, a full-width centred content, a smooth wheel.
class ScrollArea extends StatefulWidget {
  final ScrollController controller;

  /* the thumb shows itself when the content needs it ( the flag of
     the screen decides, the tests pin it off ) */
  final bool thumbVisible;

  /* the margins of the content on its left and at its bottom: the
     thumb alone reaches the 16 px band, the text keeps its distance */
  final EdgeInsets padding;
  final Widget child;

  /* the smooth wheel of lot 211: false gives the native line jumps
     back ( a screen that wants them ), true animates every turn */
  final bool smoothWheel;
  const ScrollArea(
      {super.key,
      required this.controller,
      this.thumbVisible = false,
      this.padding = EdgeInsets.zero,
      this.smoothWheel = true,
      required this.child});

  @override
  State<ScrollArea> createState() => _ScrollAreaState();
}

class _ScrollAreaState extends State<ScrollArea> {
  /* the wheel of the mouse: the deep listener registers first with
     the resolver, the scrollable never sees the event again; the
     horizontal wheels and the missing clients stay native */
  void _onPointerSignal(PointerSignalEvent event) {
    if (!widget.smoothWheel || event is! PointerScrollEvent) return;
    if (event.scrollDelta.dy == 0 || !widget.controller.hasClients) {
      return;
    }
    GestureBinding.instance.pointerSignalResolver
        .register(event, _onWheelResolved);
  }

  /* the resolver picked the smooth handler: the delta walks to its
     target through a short animation, the offset stays inside the
     extents of the position; the reduced motion of the system
     keeps the instant jump of the native wheel */
  void _onWheelResolved(PointerSignalEvent signal) {
    final event = signal as PointerScrollEvent;
    final position = widget.controller.position;
    final target = (position.pixels + event.scrollDelta.dy)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) {
      widget.controller.jumpTo(target);
      return;
    }
    widget.controller.animateTo(target,
        duration: kWheelAnim, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      /* the 16 px band of the scrollbar: the thumb stays 16 px off
         the right border of the card, the way the web keeps its
         scrollbars clear of the glass */
      padding: const EdgeInsets.only(right: 16),
      child: Scrollbar(
        thumbVisibility: widget.thumbVisible,
        controller: widget.controller,
        child: SingleChildScrollView(
          controller: widget.controller,
          child: Padding(
            padding: widget.padding,
            /* the full width of the card: the centring of the content
               reads the card, not the shrunken block of a scroll
               child; the listener rides inside so the resolver hears
               it before the scrollable */
            child: SizedBox(
                width: double.infinity,
                child: Listener(
                  onPointerSignal: _onPointerSignal,
                  child: widget.child,
                )),
          ),
        ),
      ),
    );
  }
}
