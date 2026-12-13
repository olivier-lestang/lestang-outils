/* The glass card of the web, ported to the app: the translucent
   block every mini-application of the site lives in ( .glass and
   .card of styles.css ). Every number travels from the style sheet:
   the dark glass rgba(15,21,42,.5) of the dark theme, the white
   glass rgba(255,255,255,.62) of the light theme ( the site keeps
   one --glass variable per theme ), the border of the theme, the
   blur(18px) and the saturate(150%) of the backdrop, the shadow of
   the theme, the radius of 1 rem and the padding of two spaces (
   the screens of the app breathe wider ). Lot 211 took the 3 px
   bar of the blue gradient away: the head of the block reads as
   plain glass now, the site keeps its bar but the app drops its
   own. The card centers itself in the window, away from the
   edges; the content sets its own height ( a Column inside takes
   mainAxisSize.min ), the block never stretches to the height of
   the window. The full layout ( lot 162 ) stretches the block to
   the whole area the tool zone gives it, the side panel and the
   title bar excluded, and the size changes of the content run as a
   short animation unless the system asks for reduced motion.
   Lot 260 reread styles.css beside the question of the default
   background: the block of the site carries no colour of its own,
   only the --glass opacity, and the numbers below are the exact
   ones; the default backdrop the site paints behind its cards (
   the gradient of body::after ) now lives in main.dart and walks
   the same values. Lot 260 also gives the horizontal sizes their
   flight: a window that jumps ( the maximize, the restore, the
   Snap of Windows ) eases the card toward the width its zone
   allows, the continuous drag keeps tracking the mouse the way
   the SDK itself tracks a child that changes every frame.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/frame_time.dart' show frameTimes;

/* the animation of the size changes of a card: 250 ms below the
   vestibular threshold, an ease in and out, no parallax */
const Duration kCardAnim = Duration(milliseconds: 250);

/* the glass fill and the glass border of the theme, shared by the
   card and by the pieces of glass the screens build themselves ( the
   shortcut tiles, the pills ): one place, every change; the light
   numbers walk from body.wp-light of the style sheet, the dark ones
   from its root */
/// The fill colour of a glass card in the given brightness.
Color glassFill(bool dark) =>
    dark ? const Color(0x800f152a) : const Color(0x9effffff);

Color glassBorder(bool dark) =>
    dark ? const Color(0x24ffffff) : const Color(0x291c2233);

/* the stronger glass of the tiles of the web ( --glass-strong ) */
Color glassFillStrong(bool dark) =>
    dark ? const Color(0xb80f152a) : const Color(0xe0ffffff);

/// The frosted card of the application ( dart:ui blur behind a translucent fill ).
class GlassCard extends StatelessWidget {
  final Widget child;

  /* the maximal width of the block: the web cards cap their content
     the same way, the window of the app stretches wider */
  final double maxWidth;

  /* the full layout ( lot 162 ): the block spans the whole area
     the tool zone gives it, the side panel and the title bar of
     the window excluded, the centered template gives way */
  final bool full;

  /* the animation of the size changes: null ( the default ) keeps
     the animation on and turns it off the day the system asks for
     reduced motion ( the disableAnimations flag of the MediaQuery,
     the "Effets d'animation" switch of Windows ), true forces the
     animation on, false keeps the changes instant */
  final bool? animate;

  /* the numbers of the template: the radius of 1 rem and the padding
     of six spaces ( three times the two spaces of the web, the
     screens asked for air around the blocks ) */
  final double radius, padding;
  const GlassCard(
      {super.key, required this.child, this.maxWidth = 560,
      this.full = false, this.animate,
      this.radius = 16, this.padding = 48});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    /* the saturating blur of the style sheet: blur(18px) then
       saturate(150%), the standard saturation matrix of the video
       tools with the luminance weights .213 .715 .072 */
    const sat = 1.5;
    final filter = ui.ImageFilter.compose(
        outer: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        inner: const ui.ColorFilter.matrix([
          0.213 + 0.787 * sat, 0.715 - 0.715 * sat, 0.072 - 0.072 * sat, 0, 0,
          0.213 - 0.213 * sat, 0.715 + 0.285 * sat, 0.072 - 0.072 * sat, 0, 0,
          0.213 - 0.213 * sat, 0.715 - 0.715 * sat, 0.072 + 0.928 * sat, 0, 0,
          0, 0, 0, 1, 0,
        ]));

    /* the shadow paints outside the clip: a clipped shadow would be
       cut in half by its own rounded corner */
    /* the accessibility flag of the system answers first ( the
       "reduce motion" of the platform, the disabled animations of
       the MediaQuery ): the size changes stay instant the day the
       user asks the system for calm, the explicit argument of the
       card overrides the flag for the tests */
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animated = animate ?? !reduce;
    final block = Container(
        decoration: const BoxDecoration(
            boxShadow: [
              BoxShadow(
                  color: Color(0x80020614),
                  offset: Offset(0, 8),
                  blurRadius: 32)
            ]),
        child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            /* the blur asks the GPU at every frame ( the 18 px
               backdrop filter is the most expensive piece of
               the interface ): the automatic mode of lot 159
               takes it away when the frames drag on a weak
               machine, the translucency stays */
            child: ListenableBuilder(
                listenable: frameTimes.blurEnabled,
                builder: (_, _) {
                  final glass = Container(
                      decoration: BoxDecoration(
                        color: glassFill(dark),
                        border: Border.all(color: glassBorder(dark)),
                      ),
                      child: Padding(
                          padding: EdgeInsets.all(padding),
                          child: AnimatedSize(
                              duration: animated
                                  ? kCardAnim
                                  : Duration.zero,
                              curve: Curves.easeInOutCubic,
                              alignment: Alignment.topCenter,
                              child: child)));
                  return frameTimes.blurEnabled.value
                      ? BackdropFilter(
                          filter: filter, child: glass)
                      : glass;
                })));
    /* the full layout stretches the block over the whole area the
       tool zone gives it, the centered template with its maximal
       width gives way, the margins of the window stay those of the
       padding around the screens */
    if (full) {
      return SizedBox.expand(child: block);
    }
    /* lot 260: the horizontal flight of the card. The vertical
       sizes of the content animate since lot 162 ( the AnimatedSize
       below ); the horizontal ones never did: the width walks with
       the window ( the zone lays its constraints on the card ) and
       a parent constraint is the law, no render object resists it,
       the card snapped at every jump of the window. The
       LayoutBuilder reads the zone, the OverflowBox frees the
       card of the constraints ( the card may lay out wider than
       its zone while the flight runs ), the ClipRect keeps the
       transient spill inside the zone and the little _ZoneWidth
       below eases the cap the way the SDK renders the vertical
       flights: a discrete jump of the window flies, a continuous
       drag tracks the mouse instantly */
    return LayoutBuilder(builder: (context, zone) {
      if (!zone.maxWidth.isFinite || !zone.maxHeight.isFinite) {
        /* the scrolled hosts and the tests without bounds keep the
           plain path: the overflow box sizes itself on its zone,
           it never meets an unbounded one */
        return Center(
            child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: block));
      }
      return ClipRect(
          child: OverflowBox(
              alignment: Alignment.center,
              maxWidth: double.infinity,
              child: _ZoneWidth(
                  cap: zone.maxWidth < maxWidth ? zone.maxWidth : maxWidth,
                  animate: animated,
                  child: block)));
    });
  }
}

/* lot 260: the cap the card lays out under, eased toward the
   target: 250 ms below the vestibular threshold, the same ease in
   and out as the vertical flights; a target that lands while a
   flight still runs tracks instantly ( the unstable state of the
   SDK, the drag of a window edge ), a target that lands on a
   quiet card flies. The card keeps its loose constraints, a
   content narrower than the cap keeps its own width */
class _ZoneWidth extends StatefulWidget {
  final double cap;
  final bool animate;
  final Widget child;
  const _ZoneWidth(
      {required this.cap, required this.animate, required this.child});

  @override
  State<_ZoneWidth> createState() => _ZoneWidthState();
}

class _ZoneWidthState extends State<_ZoneWidth>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flight =
      AnimationController(vsync: this, duration: kCardAnim);
  late final CurvedAnimation _ease =
      CurvedAnimation(parent: _flight, curve: Curves.easeInOutCubic);
  late double _shown = widget.cap;
  double _from = 0, _to = 0;
  bool _flying = false;

  @override
  void initState() {
    super.initState();
    _from = _to = widget.cap;
    _flight.addListener(_settle);
  }

  @override
  void dispose() {
    _flight.dispose();
    _ease.dispose();
    super.dispose();
  }

  void _settle() {
    if (_flying) {
      setState(() => _shown = _from + (_to - _from) * _ease.value);
    }
  }

  @override
  void didUpdateWidget(_ZoneWidth old) {
    super.didUpdateWidget(old);
    if (widget.cap == _to) return;
    _to = widget.cap;
    if (!widget.animate || _flight.isAnimating) {
      /* the reduced motion, or the window edge drags on: the card
         tracks the zone the way the SDK tracks a child that
         changes every frame */
      _flight.stop();
      _flying = false;
      _from = widget.cap;
      setState(() => _shown = widget.cap);
      return;
    }
    _from = _shown;
    _flying = true;
    _flight.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: _shown),
        child: widget.child);
  }
}

/* The checkbox of the glass cards: the template every option of a
   block inherits. The box sits at the left of its label, the whole
   row answers to the tap like the <label> of the web options.
   SPDX-License-Identifier: MIT. */
class OptionCheckbox extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const OptionCheckbox(
      {super.key, required this.label, required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(value: value, onChanged: (b) => onChanged(b ?? false)),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ]),
      ),
    );
  }
}
