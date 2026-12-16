/* Lot 436: one badge of the editor, the pill that carries a short
   state of the document ( protected, read only, freed, signed,
   certified ). Lot 437: the pill walks the shared badge module
   ( shared/ink_badge.dart ): ONE rule for every badge of the app,
   a fixed height, the words centred on both axes, semibold 600 and
   a 1 px frame in the tone of the family.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/style.dart';
import 'package:lestang_outils/pdf_editor/ui/shared/ink_badge.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The height of a badge of the status bar.
const double kStatusBadgeH = 18.0;

/// The gap between two badges, and between the size of the file and
/// the first badge.
const double kStatusBadgeGap = 10.0;

/// The amber tone of the family of a partial coverage ( a signature
/// that covers only a part of the document ): the fill of the pill
/// and the frame that closes it.
const Color kAmberFill = Color(0xFFFFF3CD);
const Color kAmberInk = Color(0xFFB8860B);

/// One pill of the status bar: an icon, its words, a tone. [onTap]
/// turns the pill into a button, [tooltip] carries the sentence of
/// the pointer.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.icon,
    required this.label,
    required this.palette,
    required this.tone,
    this.fill,
    this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final String label;
  final Palette palette;

  /// The tone of the frame, and the default tone of the fill.
  final Color tone;

  /// The fill of the pill when it differs from a wash of [tone].
  final Color? fill;

  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return InkBadge(
      label: label,
      tooltip: tooltip,
      onTap: onTap,
      icon: icon,
      iconSize: kStatusIcon,
      tone: tone,
      fill: fill,
      ink: palette.text2,
      height: kStatusBadgeH,
      fontSize: kFsMicro,
      padH: 6,
      radius: 4,
    );
  }
}
