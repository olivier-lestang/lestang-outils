/* Lot 325: the window dimensions chip of the status bar, right of
   the RAM and workers counter: the size of the window in logical
   pixels, the physical pixels when the device scale differs, then
   the scale rate, the way the OS settings describe the display.
   The chip reads the MediaQuery of the editor window, the label
   itself stays pure ( windowSizeLabel,
   test/window_size_test.dart ).
   SPDX-License-Identifier: MIT. */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/palette_editor.dart';

/// The label of the window dimensions: the logical pixels, the
/// physical pixels when the device scale differs from one, then
/// the scale rate in percent.
String windowSizeLabel(String windowWord, String scaleWord,
    double width, double height, double deviceScale) {
  var label = '$windowWord : ${width.round()} × ${height.round()}';
  if (deviceScale > 0 && (deviceScale - 1).abs() > 0.001) {
    label = '$label · ${(width * deviceScale).round()}'
        ' × ${(height * deviceScale).round()}';
  }
  if (deviceScale > 0) {
    label = '$label · $scaleWord : ${(deviceScale * 100).round()} %';
  }
  return label;
}

/// The window dimensions chip of the editor status bar.
class WindowSizeChip extends StatelessWidget {
  const WindowSizeChip({
    super.key,
    required this.translator,
    required this.palette,
  });

  final Translator translator;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final m = MediaQuery.of(context);
    return Text(
      windowSizeLabel(translator('stat-window'), translator('stat-scale'),
          m.size.width, m.size.height, m.devicePixelRatio),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: statusText(palette),
    );
  }
}
