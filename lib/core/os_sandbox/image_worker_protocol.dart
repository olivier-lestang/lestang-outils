/* Options and answers of the confined image worker. Lot 515:
   the options carry the ceiling of the import plan, the argv
   hands it to the worker behind the quality. Lot 516: the target
   format of the conversion tool rides the same argv and the
   answer carries the trailing weight of the input. Lot 520: the
   resize request of the conversion tool rides the same options:
   the mode, its values, the filter and the colour space walk the
   argv, the worker chains decode, resize and encode in its
   sandbox. Lot 609: the pixel budgets of the options REDUCE
   instead of refusing ( the road of Chrome's ImageDecoder, ADR
   0017 ): an image over the budget downsamples into it and the
   answer reports the reduction; the bomb guard of the core
   keeps refusing the headers the decoder itself would refuse.
    */
import 'dart:math' show sqrt;
import 'dart:typed_data';

import 'src/sandbox_limits.dart';

/// The argument that relaunches the application as an image worker.
const String kImageWorkerArg = '--image-worker';

/// Per-call limits of the image worker. The defaults refuse a
/// decompression bomb before the decoder allocates its pixels.
class ImageSandboxOptions {
  const ImageSandboxOptions({
    this.maxInputBytes = 104857600,
    this.maxEdge = 8192,
    this.maxPixels = 67108864,
    this.timeout = const Duration(seconds: 60),
    this.jpegQuality = 85,
    this.convertMaxSide = 0,
    this.targetFormat = 1,
    this.resizeMode = 0,
    this.resizeValue = 0,
    this.resizeValue2 = 0,
    this.resizeValue3 = 0,
    this.resizeFilter = 0,
    this.resizeColorSpace = 0,
    this.memoryMb,
  });

  final int maxInputBytes;
  final int maxEdge;
  final int maxPixels;
  final Duration timeout;
  final int jpegQuality;

  /// 0 keeps the native size: a positive value only ever shrinks
  /// ( the import ceiling of the pure plan, lot 515 ), the native
  /// core never upscales.
  final int convertMaxSide;

  /// The encode target of the answer, an ImgcFormat ordinal of the
  /// native core ( 1 the JPEG of the PDF roads, lot 516 opens png,
  /// webp, avif and jxl to the conversion tool ).
  final int targetFormat;

  /// The resize mode of the conversion tool ( lot 520 ): 0 keeps
  /// the plain conversion road, the ordinals of ImgcResizeParams
  /// name the others ( the percent, one side, the fit box, the
  /// long side, the paper with its dpi ).
  final int resizeMode;

  /// The values of the resize mode: the percent, a side in pixels,
  /// the fit box, the paper points and its dpi.
  final int resizeValue;

  /// The second value of the mode: the fit box, the paper height.
  final int resizeValue2;

  /// The third value of the mode: the dpi of the paper.
  final int resizeValue3;

  /// The resample filter: 0 auto, 1 the exact box, 2 lanczos3.
  final int resizeFilter;

  /// The colour space of the mix: 0 sRGB, 1 the linear light.
  final int resizeColorSpace;

  /// Null keeps 2048 MiB on Windows and no explicit cap elsewhere.
  final int? memoryMb;

  void validate() {
    if (maxInputBytes <= 0) {
      throw ArgumentError.value(maxInputBytes, 'maxInputBytes');
    }
    if (maxEdge <= 0) throw ArgumentError.value(maxEdge, 'maxEdge');
    if (maxPixels <= 0) throw ArgumentError.value(maxPixels, 'maxPixels');
    if (timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, 'timeout');
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError.value(jpegQuality, 'jpegQuality');
    }
    if (convertMaxSide < 0) {
      throw ArgumentError.value(convertMaxSide, 'convertMaxSide');
    }
    if (!kImageWorkerTargets.contains(targetFormat)) {
      throw ArgumentError.value(targetFormat, 'targetFormat');
    }
    if (resizeMode < 0 || resizeMode > 6) {
      throw ArgumentError.value(resizeMode, 'resizeMode');
    }
    if (resizeValue < 0) {
      throw ArgumentError.value(resizeValue, 'resizeValue');
    }
    if (resizeValue2 < 0) {
      throw ArgumentError.value(resizeValue2, 'resizeValue2');
    }
    if (resizeValue3 < 0) {
      throw ArgumentError.value(resizeValue3, 'resizeValue3');
    }
    if (resizeFilter < 0 || resizeFilter > 2) {
      throw ArgumentError.value(resizeFilter, 'resizeFilter');
    }
    if (resizeColorSpace < 0 || resizeColorSpace > 1) {
      throw ArgumentError.value(resizeColorSpace, 'resizeColorSpace');
    }
    validateSandboxMemoryMb(memoryMb);
  }
}

/// The JPEG answer of the worker road the PDF pages embed.
const int kImageWorkerJpeg = 1;

/* The encode targets the worker accepts, the ImgcFormat ordinals
   of the native core: jpeg, png, webp, avif and the jxl of the
   archives. Every other ordinal answers an honest refusal. */
const Set<int> kImageWorkerTargets = <int>{1, 2, 3, 4, 10};

/// The extension the answer payload carries for one target format.
String imageWorkerExtOf(int format) => switch (format) {
      1 => 'jpg',
      2 => 'png',
      3 => 'webp',
      4 => 'avif',
      10 => 'jxl',
      _ => throw ArgumentError.value(format, 'format'),
    };

/// The answer of one conversion: the encoded bytes, the effective
/// dimensions and the trailing weight the probe of the input
/// reported ( the bytes that rode after the EOI of a JPEG, -1 for
/// every other format ). Lot 609: [reduced] tells the honest
/// story of a downsampling ( ADR 0017 ): true when the answer had
/// to shrink into the budgets of the options, false when the
/// pixels of the input walked untouched.
class ImageConvertAnswer {
  const ImageConvertAnswer(this.bytes, this.width, this.height,
      this.trailingBytes, {this.reduced = false});

  final Uint8List bytes;
  final int width;
  final int height;
  final int trailingBytes;
  final bool reduced;
}

/// Lot 609: the target dims of the downsampling of an over-budget
/// image ( reduce, never refuse, the road of Chrome's
/// ImageDecoder, ADR 0017 ): the target keeps the ratio of the
/// source, never upscales, and lands under both [maxEdge] and
/// [maxPixels]. The floors of the scaled sides keep the product
/// under the pixel budget by construction. Pure, the test suite
/// walks it.
List<int> imageWorkerFitDims(
    int width, int height, int maxEdge, int maxPixels) {
  var w = width;
  var h = height;
  if (w <= 0 || h <= 0 || maxEdge <= 0 || maxPixels <= 0) return [w, h];
  if (w > maxEdge) {
    h = (h * maxEdge / w).round().clamp(1, maxEdge);
    w = maxEdge;
  }
  if (h > maxEdge) {
    w = (w * maxEdge / h).round().clamp(1, maxEdge);
    h = maxEdge;
  }
  if (w * h > maxPixels) {
    final f = sqrt(maxPixels / (w * h));
    w = (w * f).floor().clamp(1, maxEdge);
    h = (h * f).floor().clamp(1, maxEdge);
  }
  return [w, h];
}

/// A JPEG produced inside the sandbox, ready to be embedded in PDF.
class DecodedImage {
  const DecodedImage(this.jpeg, this.width, this.height);

  final Uint8List jpeg;
  final int width;
  final int height;
}
