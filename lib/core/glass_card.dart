/* The glass card of the web, ported to the app: the translucent
   block every mini-application of the site lives in ( .glass and
   .card of styles.css ). Every number travels from the style sheet:
   the glass rgba(15,21,42,.5) of the dark theme, the light glass
   #f3f4f9, the border of 14 % white alpha, the blur(18px) and the
   saturate(150%) of the backdrop, the shadow 0 8 32 rgba(2,6,20,.5),
   the radius of 1 rem, the padding of two spaces and the 3 px bar
   of the blue gradient at the very top of the card. The card
   centers itself in the window, away from the edges; the content
   sets its own height ( a Column inside takes mainAxisSize.min ),
   the block never stretches to the height of the window. The full
   layout ( lot 162 ) stretches the block to the whole area the
   tool zone gives it, the side panel and the title bar excluded,
   and the size changes of the content run as a short animation
   unless the system asks for reduced motion.
   SPDX-License-Identifier: MIT. */
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:lestang_outils/core/frame_time.dart' show frameTimes;

/* the animation of the size changes of a card: 250 ms below the
   vestibular threshold, an ease in and out, no parallax */
const Duration kCardAnim = Duration(milliseconds: 250);

/* the glass fill and the glass border of the theme, shared by the
   card and by the pieces of glass the screens build themselves ( the
   shortcut tiles, the pills ): one place, every change */
/// The fill colour of a glass card in the given brightness.
Color glassFill(bool dark) =>
    dark ? const Color(0x800f152a) : const Color(0xb8f3f4f9);

Color glassBorder(bool dark) =>
    dark ? const Color(0x24ffffff) : const Color(0x140f152a);

/* the stronger glass of the tiles of the web ( --glass-strong ) */
Color glassFillStrong(bool dark) =>
    dark ? const Color(0xb8152a3a) : const Color(0xd0e2e6f0);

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

  /* the numbers of the template: the radius of 1 rem, the padding of
     six spaces ( three times the two spaces of the web, the screens
     asked for air around the blocks ), the 3 px accent bar */
  final double radius, padding, barHeight;
  const GlassCard(
      {super.key, required this.child, this.maxWidth = 560,
      this.full = false, this.animate,
      this.radius = 16, this.padding = 48, this.barHeight = 3});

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

    /* the accent bar of the card::before, 3 px of the blue gradient */
    final bar = Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: Container(
            height: barHeight,
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xcc2563eb),
                      Color(0xcc3b82f6),
                      Color(0xcc60a5fa)
                    ]))));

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
                      child: Stack(children: [
                        bar,
                        Padding(
                            padding: EdgeInsets.only(
                                left: padding,
                                right: padding,
                                top: padding + barHeight,
                                bottom: padding),
                            child: AnimatedSize(
                                duration: animated
                                    ? kCardAnim
                                    : Duration.zero,
                                curve: Curves.easeInOutCubic,
                                alignment: Alignment.topCenter,
                                child: child)),
                      ]));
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
    return Center(
        child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: block));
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
