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
  /* lot 398: the DetResizeForTest of the reference never grows a
     page: a side under the bound keeps its pixels, a 96 dpi page
     must not blow up to the 1568 of the bound ( three times
     the work of the detector for no new ink ) */
  var ratio = (ow >= oh ? maxSide / ow : maxSide / oh);
  if (ratio > 1.0) ratio = 1.0;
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

/// Resizes [crop] to the recognition frame: the height lands on
/// [height], the width keeps the aspect up to [maxWidth] and the
/// rest of the frame pads white, the way the reference pads its
/// batches to the widest crop of the batch. Same normalization
/// as the detection input.
PrepInput prepRecInput(Image crop,
    {int height = ppocrv6RecHeight, int maxWidth = ppocrv6RecMaxWidth}) {
  final w =
      _clampInt((crop.width * height / crop.height).round(), 1, maxWidth);
  /* lot 392: bilinear, the same resize as the detection input:
     the nearest sheared the glyphs of every scanned crop */
  /* lot 399: cubic, not bilinear: the crop of a small line can
     stretch ~2x to the frame, the bilinear blurred the strokes and
     the head read the gaps between the digits as quote strokes */
  final resized = copyResize(crop,
      width: w, height: height, interpolation: Interpolation.cubic);
  /* lot 398: the pinned export answers the frame of its
     training ( the CI read charpie of every crop the head had
     to stretch or squash: "wd" of a clean "Outils" at its
     native ratio, "" of a whole line at 214 px ): a crop
     narrower than the frame rides at its natural ratio and the
     rest pads white, a crop wider than the frame folds to it */
  final plane = maxWidth * height;
  final data = Float32List(3 * plane);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < maxWidth; x++) {
      var r = 0.0, g = 0.0, b = 0.0;
      if (x < w) {
        final p = resized.getPixel(x, y);
        r = p.r.toDouble();
        g = p.g.toDouble();
        b = p.b.toDouble();
      }
      final i = y * maxWidth + x;
      data[i] = (b / 255.0 - ppocrv6Mean[0]) / ppocrv6Std[0];
      data[plane + i] =
          (g / 255.0 - ppocrv6Mean[1]) / ppocrv6Std[1];
      data[2 * plane + i] =
          (r / 255.0 - ppocrv6Mean[2]) / ppocrv6Std[2];
    }
  }
  return PrepInput(data, maxWidth, height, 1.0);
}

/// Crops [src] to the rectangle, clamped to the image bounds.
Image cropRect(Image src, int x, int y, int w, int h) {
  final x0 = _clampInt(x, 0, src.width - 1);
  final y0 = _clampInt(y, 0, src.height - 1);
  final w0 = _clampInt(w, 1, src.width - x0);
  final h0 = _clampInt(h, 1, src.height - y0);
  return copyCrop(src, x: x0, y: y0, width: w0, height: h0);
}

/// One word of a line crop: the image of the word and its left
/// edge in the coordinates of the crop.
class CropWord {
  CropWord(this.image, this.x, this.y);

  /// The pixels of the word, cut on its ink band plus a margin.
  final Image image;

  /// The left edge of the word in the crop.
  final int x;

  /// The top edge of the word in the crop.
  final int y;
}

/// Splits [crop] at the white gaps between the words: the column
/// profile of the ink, the gaps wider than [gapRatio] of the
/// height of the GLYPH BAND of the crop cut, every word answers
/// its image and its place. A crop without a gap answers one
/// word, a white crop answers none. The lot 398: the recognition
/// head only knows the ratio of its training ( 320 over 48 ), a
/// whole line fed wide read charpie on the CI.
/// The lot 399: the words pack into chunks of aspect under
/// [ppocrv6RecChunkRatio] of the band, a lone word crop read as
/// quotes.
List<CropWord> splitCropWords(Image crop,
    {double gapRatio = ppocrv6RecGapRatio,
    int inkThreshold = ppocrv6RecInkThreshold,
    double inkMarginRatio = ppocrv6RecInkMarginRatio}) {
  final w = crop.width;
  final h = crop.height;
  if (w <= 0 || h <= 0) return const [];
  final ink = Uint8List(w);
  var inkTop = -1;
  var inkBottom = -1;
  for (var y = 0; y < h; y++) {
    var rowInk = false;
    for (var x = 0; x < w; x++) {
      final p = crop.getPixel(x, y);
      if (p.r < inkThreshold ||
          p.g < inkThreshold ||
          p.b < inkThreshold) {
        ink[x] = 1;
        rowInk = true;
      }
    }
    if (rowInk) {
      if (inkTop < 0) inkTop = y;
      inkBottom = y;
    }
  }
  if (inkTop < 0) return const [];
  var gap = ((inkBottom - inkTop + 1) * gapRatio).ceil();
  if (gap < 1) gap = 1;
  /* the word runs of the crop */
  final runStart = <int>[];
  final runEnd = <int>[];
  var s = -1;
  var last = -1;
  for (var x = 0; x < w; x++) {
    if (ink[x] == 1) {
      if (s < 0) s = x;
      last = x;
    } else if (s >= 0 && x - last >= gap) {
      /* the white run since the last ink reached the bound: the
         word ends after the last inked column */
      runStart.add(s);
      runEnd.add(last);
      s = -1;
      last = -1;
    }
  }
  if (s >= 0) {
    runStart.add(s);
    runEnd.add(last);
  }
  if (runStart.isEmpty) return const [];
  /* lot 399: the words pack into chunks of bounded aspect. A lone
     word crop ( a digit group of aspect ~2 ) read as quotes at
     score 1.0 on the CI while the letters of the same crop read
     fine: the head was trained on line snippets of aspect ~5 (
     the MultiScaleSampler of the yml ), the chunks keep that
     shape and never fold past the 320/48 frame of the head */
  final maxChunk =
      (ppocrv6RecChunkRatio * (inkBottom - inkTop + 1)).floor();
  final out = <CropWord>[];
  var chunkFirst = 0;
  for (var i = 0; i < runStart.length; i++) {
    if (i + 1 < runStart.length &&
        runEnd[i + 1] - runStart[chunkFirst] + 1 > maxChunk) {
      out.add(_cutChunk(crop, runStart[chunkFirst], runEnd[i],
          inkThreshold, inkMarginRatio));
      chunkFirst = i + 1;
    }
  }
  out.add(_cutChunk(crop, runStart[chunkFirst], runEnd.last,
      inkThreshold, inkMarginRatio));
  return out;
}

/// Cuts [crop] over the columns [x0..x1] on the ink band of those
/// columns plus the margin: one recognition chunk of a line.
CropWord _cutChunk(Image crop, int x0, int x1, int inkThreshold,
    double inkMarginRatio) {
  final h = crop.height;
  var top = -1;
  var bottom = -1;
  for (var x = x0; x <= x1; x++) {
    for (var y = 0; y < h; y++) {
      final p = crop.getPixel(x, y);
      if (p.r < inkThreshold ||
          p.g < inkThreshold ||
          p.b < inkThreshold) {
        if (top < 0 || y < top) top = y;
        if (y > bottom) bottom = y;
      }
    }
  }
  if (top < 0) {
    return CropWord(
        copyCrop(crop, x: x0, y: 0, width: x1 - x0 + 1, height: h),
        x0, 0);
  }
  final margin = ((bottom - top + 1) * inkMarginRatio).ceil();
  final y0 = (top - margin).clamp(0, h - 1);
  final y1 = (bottom + 1 + margin).clamp(y0 + 1, h);
  return CropWord(
      copyCrop(crop, x: x0, y: y0, width: x1 - x0 + 1, height: y1 - y0),
      x0, y0);
}
