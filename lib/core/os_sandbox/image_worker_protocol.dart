/* Options and answers of the confined image worker. Lot 515:
   the options carry the ceiling of the import plan, the argv
   hands it to the worker behind the quality. Lot 516: the target
   format of the conversion tool rides the same argv and the
   answer carries the trailing weight of the input.
   SPDX-License-Identifier: MIT. */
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
/// every other format ).
class ImageConvertAnswer {
  const ImageConvertAnswer(this.bytes, this.width, this.height,
      this.trailingBytes);

  final Uint8List bytes;
  final int width;
  final int height;
  final int trailingBytes;
}

/// A JPEG produced inside the sandbox, ready to be embedded in PDF.
class DecodedImage {
  const DecodedImage(this.jpeg, this.width, this.height);

  final Uint8List jpeg;
  final int width;
  final int height;
}
