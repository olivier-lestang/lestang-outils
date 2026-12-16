/* Lot 423: the slider of the editor, one gabarit for the whole
   app, read from the mockup: its zoomslider is the native range of
   the browser, a thin rounded track of four pixels filled with the
   accent on the left of the thumb, a plain grey on the right, and a
   round thumb of the accent with no elevation and no shadow, 104 px
   wide, steps of five ( min 25, max 400 ). The Material slider of
   Flutter painted a thick track, a small thumb and a halo; this
   widget keeps the language of the mockup wherever a slider shows
   up ( the zoom of the status bar today, the opacity of Format
   tomorrow ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';

/// The track of the slider under its filled half, light then dark
/// ( the input-bd of the charte, one step darker on the dark
/// chrome ).
const Color kSliderTrack = Color(0xFFD7DBE1);
const Color kSliderTrackDark = Color(0xFF454F5C);

/// The round thumb of the mockup: 16 px of diameter, no halo, no
/// elevation.
const double kSliderThumbRadius = 8.0;

/// A slider drawn the way the mockup draws it.
class MockSlider extends StatelessWidget {
  const MockSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.onChangeEnd,
    this.width = 104,
    this.divisions,
    this.dark = false,
    this.accent,
    this.enabled = true,
  });

  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// The width of the whole control ( the mockup: 104 px ).
  final double width;

  /// The steps of the mockup ( step=5 on the zoom slider ), null for
  /// a free walk.
  final int? divisions;

  final bool dark;

  /// The accent of the caller ( the editor passes the red of its
  /// palette ); null reads the slider theme, then the scheme.
  final Color? accent;

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = SliderTheme.of(context);
    final accent = this.accent ??
        theme.activeTrackColor ??
        theme.thumbColor ??
        Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: width,
      height: 24,
      child: SliderTheme(
        data: theme.copyWith(
          trackHeight: 4,
          activeTrackColor: accent,
          inactiveTrackColor: dark ? kSliderTrackDark : kSliderTrack,
          thumbColor: accent,
          disabledActiveTrackColor: accent.withValues(alpha: 0.4),
          disabledInactiveTrackColor:
              (dark ? kSliderTrackDark : kSliderTrack).withValues(alpha: 0.5),
          disabledThumbColor: accent.withValues(alpha: 0.4),
          overlayColor: accent.withValues(alpha: 0.12),
          trackShape: const RoundedRectSliderTrackShape(),
          thumbShape: const RoundSliderThumbShape(
            enabledThumbRadius: kSliderThumbRadius,
            disabledThumbRadius: kSliderThumbRadius,
            elevation: 0,
            pressedElevation: 0,
          ),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
          tickMarkShape: SliderTickMarkShape.noTickMark,
          showValueIndicator: ShowValueIndicator.never,
        ),
        child: Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: enabled ? onChanged : null,
          onChangeEnd: onChangeEnd,
        ),
      ),
    );
  }
}
