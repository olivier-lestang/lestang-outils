/* Lot 335: the image preparation of the OCR pipeline, pure Dart
   over package:image: the letterboxed detection input and the
   resized recognition crop, both normalized to the ImageNet
   statistics of PP-OCRv6. The lot 338 walks the planes in the
   BGR order of the DecodeImage of the yml configs.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:image/image.dart';

import 'ppocrv6.dart';

/// One prepared model input: the CHW float data and the geometry
/// the post-processing needs to map the boxes back.
class PrepInput {
  PrepInput(this.data, this.width, this.height, this.ratio);

  /// The normalized pixels, channel first, the BGR order of
  /// the DecodeImage of the yml configs.
  final Float32List data;

  /// The padded width of [data].
  final int width;

  /// The padded height of [data].
  final int height;

  /// The resize scale of the original image: an original
  /// coordinate reads as padded / ratio.
  final double ratio;
}

/// Clamps [v] to [lo]..[hi] as an int, the analyzer-proof walk.
int _clampInt(int v, int lo, int hi) => v < lo ? lo : (v > hi ? hi : v);

/// Resizes [image] so its longer side fits [maxSide], pads the
/// result to a multiple of [multiple] and normalizes it to CHW
/// floats. The padded pixels stay black.
PrepInput prepDetInput(Image image,
    {int maxSide = ppocrv6DetMaxSide, int multiple = ppocrv6DetMultiple}) {
  final ow = image.width;
  final oh = image.height;
  final ratio = (ow >= oh ? maxSide / ow : maxSide / oh);
  final rw = _clampInt((ow * ratio).round(), 1, maxSide);
  final rh = _clampInt((oh * ratio).round(), 1, maxSide);
  /* lot 392: bilinear, the resize the reference preprocess walks
     ( the cv2 default of the DetResizeForTest of the ymls ): the
     nearest of the lot 335 dropped three pixels of every four on
     a 300 dpi scan, the stems the detector reads thinned out */
  final resized = copyResize(image,
      width: rw, height: rh, interpolation: Interpolation.linear);
  final pw = (rw + multiple - 1) ~/ multiple * multiple;
  final ph = (rh + multiple - 1) ~/ multiple * multiple;
  final data = Float32List(3 * pw * ph);
  final plane = pw * ph;
  for (var y = 0; y < ph; y++) {
    for (var x = 0; x < pw; x++) {
      var r = 0.0, g = 0.0, b = 0.0;
      if (x < rw && y < rh) {
        final p = resized.getPixel(x, y);
        r = p.r.toDouble();
        g = p.g.toDouble();
        b = p.b.toDouble();
      }
      final i = y * pw + x;
      data[i] = (b / 255.0 - ppocrv6Mean[0]) / ppocrv6Std[0];
      data[plane + i] = (g / 255.0 - ppocrv6Mean[1]) / ppocrv6Std[1];
      data[2 * plane + i] = (r / 255.0 - ppocrv6Mean[2]) / ppocrv6Std[2];
    }
  }
  return PrepInput(data, pw, ph, ratio);
}

/// Resizes [crop] to the recognition input: the height lands on
/// [height], the width keeps the aspect and never walks past
/// [maxWidth]. Same normalization as the detection input.
PrepInput prepRecInput(Image crop,
    {int height = ppocrv6RecHeight, int maxWidth = ppocrv6RecMaxWidth}) {
  final w =
      _clampInt((crop.width * height / crop.height).round(), 1, maxWidth);
  /* lot 392: bilinear, the same resize as the detection input:
     the nearest sheared the glyphs of every scanned crop */
  final resized = copyResize(crop,
      width: w, height: height, interpolation: Interpolation.linear);
  final plane = w * height;
  final data = Float32List(3 * plane);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < w; x++) {
      final p = resized.getPixel(x, y);
      final i = y * w + x;
      data[i] = (p.b.toDouble() / 255.0 - ppocrv6Mean[0]) / ppocrv6Std[0];
      data[plane + i] =
          (p.g.toDouble() / 255.0 - ppocrv6Mean[1]) / ppocrv6Std[1];
      data[2 * plane + i] =
          (p.r.toDouble() / 255.0 - ppocrv6Mean[2]) / ppocrv6Std[2];
    }
  }
  return PrepInput(data, w, height, 1.0);
}

/// Crops [src] to the rectangle, clamped to the image bounds.
Image cropRect(Image src, int x, int y, int w, int h) {
  final x0 = _clampInt(x, 0, src.width - 1);
  final y0 = _clampInt(y, 0, src.height - 1);
  final w0 = _clampInt(w, 1, src.width - x0);
  final h0 = _clampInt(h, 1, src.height - y0);
  return copyCrop(src, x: x0, y: y0, width: w0, height: h0);
}
/// Lot 398: crops [src] to the rectangle grown by [padRatio] of
/// the height of the box on every side, clamped to the bounds.
/// The recognition head reads a line that breathes: the boxes of
/// the detector cover the shrunk core of the glyphs ( the DB
/// training shrinks the text of its ground truth ) and a crop
/// edge to edge beheads the ascenders, the head decodes charpie.
Image cropRectPadded(Image src, int x, int y, int w, int h,
    {double padRatio = ppocrv6RecPadRatio}) {
  final pad = (h * padRatio).round();
  final x0 = (x - pad).clamp(0, src.width - 1);
  final y0 = (y - pad).clamp(0, src.height - 1);
  final x1 = (x + w + pad).clamp(1, src.width);
  final y1 = (y + h + pad).clamp(1, src.height);
  return cropRect(src, x0, y0, x1 - x0, y1 - y0);
}

