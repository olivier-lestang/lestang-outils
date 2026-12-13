/* Lot 358: the colour palette of the format buttons. No picker
   wheel: the fixed swatches of the editor answer the border
   and the fill, the dialog hands the tapped one back as the
   0xAARRGGBB the marks wear.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';

/// The swatches of the palette ( the house colours of the
/// marks ).
const List<int> kPaletteColors = [
  0xffdc2626, 0xffea580c, 0xfff59e0b, 0xff16a34a,
  0xff0d9488, 0xff2563eb, 0xff7c3aed, 0xffdb2777,
  0xff000000, 0xff4b5563, 0xff9ca3af, 0xffffffff,
];

/// Shows the palette under [title], returns the tapped colour
/// or null when the walk cancels.
Future<int?> showColorPalette(
    BuildContext context, Translator t, String title) {
  return showDialog<int>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < kPaletteColors.length; i++)
            InkWell(
              key: ValueKey('swatch$i'),
              onTap: () => Navigator.of(c).pop(kPaletteColors[i]),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Color(kPaletteColors[i]),
                  border: Border.all(color: Colors.black26),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(c).pop(),
          child: Text(t('cancel')),
        ),
      ],
    ),
  );
}
