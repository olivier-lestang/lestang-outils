/* Diagnostic comparison of the colour and gray roads of the OCR.
   The native deskew and recognition interfaces take packed RGB, so a
   gray conversion is duplicated on the three channels. The 140-level
   road quantizes the Rec.601 luma on 140 evenly spaced values including
   0 and 255; the threshold road keeps only black and white at 140.
   The PDF answer is an invisible Helvetica text layer in new files,
   never a rewrite of the source document.
    */
import 'dart:typed_data' show Uint8List;

import 'package:lestang_outils/pdf_editor/model/pdf_marks.dart'
    show PdfMarkModel, PdfMarkType, turnMark;
import 'package:lestang_outils/pdf_format/pdf_annots.dart'
    show pdfNum, pdfWinAnsiString;
import 'package:lestang_outils/pdf_format/pdf_fonts.dart' show pdfCp1252;

import 'ocr_text.dart' show PageOcrWord;

const int kOcrCompareGrayLevels = 140;
const int kOcrCompareThreshold = 140;

/// The Rec.601 luma with integer rounding, the same weights as the
/// usual video conversion. The result stays in 0..255.
int ocrCompareLuminance(int r, int g, int b) =>
    (r * 299 + g * 587 + b * 114 + 500) ~/ 1000;

void _checkRgb(Uint8List rgb, int width, int height) {
  if (width <= 0 || height <= 0 || rgb.length != width * height * 3) {
    throw ArgumentError('the RGB page answers ${rgb.length} bytes for '
        '${width}x$height');
  }
}

/// One packed RGB page whose pixels use [levels] gray values. The
/// quantization is uniform on 0..255 and includes both endpoints.
Uint8List ocrCompareGrayLevelsRgb(
    Uint8List rgb, int width, int height, int levels) {
  _checkRgb(rgb, width, height);
  if (levels < 2 || levels > 256) {
    throw ArgumentError.value(levels, 'levels', 'must be in 2..256');
  }
  final out = Uint8List(rgb.length);
  final denominator = levels - 1;
  for (var i = 0; i < rgb.length; i += 3) {
    final luma = ocrCompareLuminance(rgb[i], rgb[i + 1], rgb[i + 2]);
    final q = (luma * denominator + 127) ~/ 255;
    final value = (q * 255 + denominator ~/ 2) ~/ denominator;
    out[i] = value;
    out[i + 1] = value;
    out[i + 2] = value;
  }
  return out;
}

/// One packed RGB page reduced to black and white. A luma strictly
/// below [threshold] becomes 0, the other pixels become 255.
Uint8List ocrCompareThresholdRgb(
    Uint8List rgb, int width, int height, int threshold) {
  _checkRgb(rgb, width, height);
  if (threshold < 0 || threshold > 255) {
    throw ArgumentError.value(threshold, 'threshold', 'must be in 0..255');
  }
  final out = Uint8List(rgb.length);
  for (var i = 0; i < rgb.length; i += 3) {
    final value = ocrCompareLuminance(rgb[i], rgb[i + 1], rgb[i + 2]) <
            threshold
        ? 0
        : 255;
    out[i] = value;
    out[i + 1] = value;
    out[i + 2] = value;
  }
  return out;
}

/// The number of runes that the base Helvetica/WinAnsi layer cannot
/// carry. The diagnostic skips such words in the stamped PDF and counts
/// them in the JSON report instead of silently dropping their letters.
int ocrCompareWinAnsiUnsupported(String text) {
  var count = 0;
  for (final code in text.runes) {
    if ((code < 0x20 || code > 0x7e) && pdfCp1252(code) < 0) count++;
  }
  return count;
}

/// The invisible text layer of one page. [words] are in the display
/// frame of the rendered page, [rotate] is the native /Rotate quarter
/// turn and [origin] is the low corner of the CropBox. The geometry
/// follows the same inverse turn as the editor annotations; the text
/// itself uses PDF render mode 3, so it is searchable but not painted.
String ocrCompareContent(
  List<PageOcrWord> words, {
  required double displayW,
  required double displayH,
  required int rotate,
  required List<double> origin,
}) {
  if (displayW <= 0 || displayH <= 0) {
    throw ArgumentError('the display page answers a positive size');
  }
  final r = ((rotate % 360) + 360) % 360;
  if (r % 90 != 0) {
    throw ArgumentError.value(rotate, 'rotate', 'must be a quarter turn');
  }
  final quarter = r ~/ 90;
  final userH = quarter.isOdd ? displayW : displayH;
  final ox = origin.isNotEmpty ? origin[0] : 0.0;
  final oy = origin.length > 1 ? origin[1] : 0.0;
  final out = StringBuffer();
  for (final w in words) {
    if (w.text.isEmpty || w.w <= 0 || w.h <= 0) continue;
    final display = PdfMarkModel(
      type: PdfMarkType.typewriter,
      page: 1,
      x: w.x,
      y: w.y,
      w: w.w,
      h: w.h,
      text: w.text,
      color: 0,
      fontSize: w.h * 0.72,
    );
    final base = quarter == 0
        ? display
        : turnMark(display, (4 - quarter) % 4, displayW, displayH);
    final fontSize = base.h * 0.72;
    if (!(fontSize > 0) || !fontSize.isFinite) continue;
    final x = base.x + ox;
    final y = oy + userH - base.y - base.h;
    out.writeln('q BT /LsF ${pdfNum(fontSize)} Tf 3 Tr '
        '1 0 0 1 ${pdfNum(x)} ${pdfNum(y)} Tm '
        '${pdfWinAnsiString(w.text)} Tj ET Q');
  }
  return out.toString();
}
