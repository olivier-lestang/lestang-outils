/* Lot 633: the visible badge of an Alt key tip. The widget only
   renders the letter computed by ribbon_keytips.dart; light and dark
   themes keep a contrasting frame and ink. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// A small letter badge drawn over a tab or a command button.
class KeyTipBadge extends StatelessWidget {
  const KeyTipBadge({
    super.key,
    required this.letter,
    required this.palette,
    this.selected = false,
  });

  final String letter;
  final Palette palette;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: selected ? p.accent : p.chrome,
        border: Border.all(
          color: selected ? p.accent : p.borderStrong,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        letter.toUpperCase(),
        style: tsScaled(context, 10,
            weight: FontWeight.w700,
            color: selected ? p.chrome : p.ink),
      ),
    );
  }
}
