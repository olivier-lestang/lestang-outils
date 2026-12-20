/* Options and answers of the confined image worker. Lot 515:
   the options carry the ceiling of the import plan, the argv
   hands it to the worker behind the quality.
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
    validateSandboxMemoryMb(memoryMb);
  }
}

/// A JPEG produced inside the sandbox, ready to be embedded in PDF.
class DecodedImage {
  const DecodedImage(this.jpeg, this.width, this.height);

  final Uint8List jpeg;
  final int width;
  final int height;
}
