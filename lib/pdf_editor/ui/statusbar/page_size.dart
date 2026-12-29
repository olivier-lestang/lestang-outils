/* Lot 629 WP4: the current page size chip of the editor status bar.
   The label arrives already converted to millimetres by the native
   pdf_units core; this widget only paints it. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The current page size of the editor status bar, in millimetres with two
/// decimals.
class PageSizeChip extends StatelessWidget {
  const PageSizeChip({
    super.key,
    required this.label,
    required this.palette,
  });

  final String label;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: statusText(palette),
    );
  }
}
