/* Lot 325: the window dimensions chip of the status bar, right of
   the RAM and workers counter: the size of the window in logical
   pixels, the physical pixels when the device scale differs, then
   the scale rate, the way the OS settings describe the display.
   The chip reads the MediaQuery of the editor window, the label
   itself stays pure ( windowSizeLabel,
   test/window_size_test.dart ).
    */

import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/shared/pdf_units.dart';

/// The physical size of a PDF page, converted from points to millimetres.
/// One decimal keeps cropped and non-standard pages readable without
/// pretending that their dimensions are an exact ISO format.
String pageSizeMmLabel(double widthPt, double heightPt) {
  if (!widthPt.isFinite || !heightPt.isFinite || widthPt <= 0 || heightPt <= 0) {
    return '';
  }
  return '${pdfPointsToMm(widthPt).toStringAsFixed(1)} × '
      '${pdfPointsToMm(heightPt).toStringAsFixed(1)} mm';
}

/// The page dimensions chip of the editor status bar. The window chip
/// stays independent: it describes the display, this chip describes the
/// current PDF page.
class PageSizeChip extends StatelessWidget {
  const PageSizeChip({super.key, required this.pageSize, required this.palette});

  final List<double>? pageSize;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final size = pageSize;
    if (size == null || size.length < 2) return const SizedBox.shrink();
    final label = pageSizeMmLabel(size[0], size[1]);
    if (label.isEmpty) return const SizedBox.shrink();
    return Text(
      label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: statusText(palette),
    );
  }
}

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
