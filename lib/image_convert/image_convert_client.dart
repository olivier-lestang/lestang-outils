/* Lot 514: the Dart facade of the native image conversion core.
   The ordinals of the ABI answer as pinned constants, the structs
   mirror the C layouts field by field, and every buffer the native
   side sizes walks through the guards of native_buffer.dart. The
   sandboxed image worker decodes through this facade from this lot:
   no package:image decode rides the worker anymore, the EXIF
   orientation bakes into the pixels and the re-encode drops
   everything the decoder ignored.
   Lot 518: encodeRgb answers the realignment: the deskewed pixels
   of the confined OCR worker ride the one encoder of the app
   through this facade, the pure Dart encoder of the road retired.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:ffi/ffi.dart' show Utf8, Utf8Pointer;
import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeCapacity, nativeCount, nativeView;

/* The formats of the core, the ordinals of ImgcFormat. The HEIC
   entry names the honest royalty refusal, no HEVC decoder rides. */
const int imgcFmtUnknown = 0;
const int imgcFmtJpeg = 1;
const int imgcFmtPng = 2;
const int imgcFmtWebp = 3;
const int imgcFmtAvif = 4;
const int imgcFmtTiff = 5;
const int imgcFmtBmp = 6;
const int imgcFmtGif = 7;
const int imgcFmtIco = 8;
const int imgcFmtTga = 9;
const int imgcFmtJxl = 10;
const int imgcFmtHeic = 11;

/* The error contract: a negative code crosses the FFI unchanged. */
const int imgcOk = 0;
const int imgcErrShortBuffer = -1;
const int imgcErrBadArgs = -2;
const int imgcErrUnsupported = -3;
const int imgcErrBomb = -4;
const int imgcErrDecode = -5;
const int imgcErrEncode = -6;
const int imgcErrNoCodec = -7;
const int imgcErrInternal = -8;

/* The probe flags of the core. */
const int imgcProbeFlagAnimated = 1;
const int imgcProbeFlagOversize = 2;
const int imgcProbeFlagDimensionsPending = 4;
const int imgcProbeFlagNoEoi = 8;
const int imgcProbeFlagHasIcc = 16;
const int imgcProbeFlagExifRotated = 32;

/* The orientations the proportions answer. */
const int imgcOrientUnknown = 0;
const int imgcOrientPortrait = 1;
const int imgcOrientLandscape = 2;
const int imgcOrientSquare = 3;

/* The probe result, the exact mirror of ImgcProbeResult. */
final class ImgcProbeResultNative extends ffi.Struct {
  @ffi.Int32()
  external int format;
  @ffi.Int32()
  external int width;
  @ffi.Int32()
  external int height;
  @ffi.Int32()
  external int orientation;
  @ffi.Int32()
  external int trailingBytes;
  @ffi.Int32()
  external int trailingAllZero;
  @ffi.Int32()
  external int flags;
}

/* The conversion params, the exact mirror of ImgcConvertParams. */
final class ImgcConvertParamsNative extends ffi.Struct {
  @ffi.Int32()
  external int targetFormat;
  @ffi.Int32()
  external int quality;
  @ffi.Int32()
  external int maxSide;
  @ffi.Int32()
  external int keepIcc;
  @ffi.Array(4)
  external ffi.Array<ffi.Int32> reserved;
}

/* What imgc_probe reports, in plain Dart. */
class ImageConvertInfo {
  const ImageConvertInfo({
    required this.format,
    required this.width,
    required this.height,
    required this.orientation,
    required this.trailingBytes,
    required this.trailingAllZero,
    required this.flags,
  });

  final int format;
  final int width;
  final int height;
  final int orientation;
  final int trailingBytes;
  final int trailingAllZero;
  final int flags;

  /// True when the file rides more than one frame.
  bool get animated => (flags & imgcProbeFlagAnimated) != 0;

  /// True when the bomb guards will refuse the image.
  bool get oversize => (flags & imgcProbeFlagOversize) != 0;

  /// True when the dims land with the codec of a later lot.
  bool get dimensionsPending => (flags & imgcProbeFlagDimensionsPending) != 0;

  /// True when a JPEG answers no EOI, a truncated file.
  bool get noEoi => (flags & imgcProbeFlagNoEoi) != 0;

  /// True when an ICC profile rides the file.
  bool get hasIcc => (flags & imgcProbeFlagHasIcc) != 0;

  /// True when the EXIF orientation baked the effective dims.
  bool get exifRotated => (flags & imgcProbeFlagExifRotated) != 0;
}

/* One conversion the caller asks of the core. */
class ImageConvertRequest {
  const ImageConvertRequest({
    this.targetFormat = imgcFmtJpeg,
    this.quality = 90,
    this.maxSide = 0,
    this.keepIcc = true,
  });

  final int targetFormat;
  final int quality;
  final int maxSide;
  final bool keepIcc;
}

/* One packed RGB answer: three bytes a pixel, stride width * 3. */
class ImageConvertPixels {
  const ImageConvertPixels(this.rgb, this.width, this.height, this.stride);

  final Uint8List rgb;
  final int width;
  final int height;
  final int stride;
}

/* A refusal of the core: the negative code and its message. */
class ImageConvertException implements Exception {
  const ImageConvertException(this.code, this.message);

  final int code;
  final String message;

  @override
  String toString() => 'image conversion answered $code: $message';
}

typedef _ProbeC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>, ffi.Int32, ffi.Pointer<ImgcProbeResultNative>);
typedef _ProbeD = int Function(
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ImgcProbeResultNative>);
typedef _DecodeC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _DecodeD = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>, ffi.Pointer<ffi.Int32>);
typedef _ConvertC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ImgcConvertParamsNative>,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>);
typedef _ConvertD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ImgcConvertParamsNative>,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Int32>);
typedef _EncodeC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ImgcConvertParamsNative>,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>);
typedef _EncodeD = int Function(ffi.Pointer<ffi.Uint8>, int, int, int,
    ffi.Pointer<ImgcConvertParamsNative>, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Int32>);
typedef _LastErrorC = ffi.Pointer<ffi.Uint8> Function();
typedef _LastErrorD = ffi.Pointer<ffi.Uint8> Function();

class ImageConvertClient {
  ImageConvertClient._(this._probe, this._decodeRgb, this._convert,
      this._encodeRgb, this._lastError);

  final _ProbeD _probe;
  final _DecodeD _decodeRgb;
  final _ConvertD _convert;
  final _EncodeD _encodeRgb;
  final _LastErrorD _lastError;

  static ImageConvertClient open() {
    final lib = ffi.DynamicLibrary.process();
    late final _ProbeD probe;
    late final _DecodeD decode;
    late final _ConvertD convert;
    late final _EncodeD encode;
    late final _LastErrorD lastError;
    try {
      probe = lib.lookupFunction<_ProbeC, _ProbeD>('imgc_probe');
      decode = lib.lookupFunction<_DecodeC, _DecodeD>('imgc_decode_rgb');
      convert = lib.lookupFunction<_ConvertC, _ConvertD>('imgc_convert');
      encode = lib.lookupFunction<_EncodeC, _EncodeD>('imgc_encode_rgb');
      lastError =
          lib.lookupFunction<_LastErrorC, _LastErrorD>('imgc_last_error');
    } catch (e) {
      throw StateError('the runner exports no image conversion core, the '
          'lot 514 links it into the executable: $e');
    }
    return ImageConvertClient._(probe, decode, convert, encode, lastError);
  }

  String _error() {
    final p = _lastError();
    if (p == ffi.nullptr) return '';
    return p.cast<Utf8>().toDartString();
  }

  void _refuse(int code, String operation) {
    throw ImageConvertException(code, '$operation: ${_error()}');
  }

  /// Probes the bytes: the format, the effective dims, the trailing
  /// weight after the EOI and the flags of the file.
  ImageConvertInfo probe(Uint8List bytes) {
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(bytes.length);
      nativeView(src, bytes.length, bytes.length).setAll(0, bytes);
      final out = scope.allocate<ImgcProbeResultNative>(
          ffi.sizeOf<ImgcProbeResultNative>());
      final rc = _probe(src, bytes.length, out);
      if (rc != imgcOk) _refuse(rc, 'imgc_probe');
      final r = out.ref;
      return ImageConvertInfo(
        format: r.format,
        width: r.width,
        height: r.height,
        orientation: r.orientation,
        trailingBytes: r.trailingBytes,
        trailingAllZero: r.trailingAllZero,
        flags: r.flags,
      );
    } finally {
      scope.close();
    }
  }

  /// Decodes to packed RGB. The capacity probe answers first, then
  /// one guarded allocation, then the decode. The pixels answer
  /// upright: the EXIF orientation baked into them.
  ImageConvertPixels decodeRgb(Uint8List bytes) {
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(bytes.length);
      nativeView(src, bytes.length, bytes.length).setAll(0, bytes);
      final width = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final height = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final stride = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      var need = _decodeRgb(
          src, bytes.length, ffi.nullptr, 0, width, height, stride);
      if (need < 0) _refuse(need, 'imgc_decode_rgb');
      var capacity = nativeCapacity(need, 0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done =
          _decodeRgb(src, bytes.length, dst, capacity, width, height, stride);
      if (done == imgcErrShortBuffer) {
        /* the capacity probe and the decode disagreed: the probe
           answers again, the guard bounds the retry */
        need = _decodeRgb(
            src, bytes.length, ffi.nullptr, 0, width, height, stride);
        if (need < 0) _refuse(need, 'imgc_decode_rgb');
        capacity = nativeCapacity(need, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done =
            _decodeRgb(src, bytes.length, dst, capacity, width, height, stride);
      }
      if (done < 0) _refuse(done, 'imgc_decode_rgb');
      nativeCount(done, capacity);
      final w = width.value;
      final h = height.value;
      final s = stride.value;
      if (w <= 0 || h <= 0 || s != w * 3 || w * h * 3 != done) {
        throw StateError('the native decode answered $w x $h, stride $s, '
            '$done bytes: not packed RGB');
      }
      final rgb = Uint8List.fromList(nativeView(dst, done, capacity));
      return ImageConvertPixels(rgb, w, h, s);
    } finally {
      scope.close();
    }
  }

  /// Converts the bytes. The capacity probe runs the whole pipeline
  /// once, the guarded allocation follows, and the answer owns its
  /// bytes: everything the decoder ignored never reached it.
  Uint8List convert(Uint8List bytes, ImageConvertRequest request) {
    if (request.quality < 1 || request.quality > 100) {
      throw ArgumentError.value(request.quality, 'quality');
    }
    if (request.maxSide < 0) {
      throw ArgumentError.value(request.maxSide, 'maxSide');
    }
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(bytes.length);
      nativeView(src, bytes.length, bytes.length).setAll(0, bytes);
      final params = scope.allocate<ImgcConvertParamsNative>(
          ffi.sizeOf<ImgcConvertParamsNative>());
      final p = params.ref;
      p.targetFormat = request.targetFormat;
      p.quality = request.quality;
      p.maxSide = request.maxSide;
      p.keepIcc = request.keepIcc ? 1 : 0;
      for (var i = 0; i < 4; i++) {
        p.reserved[i] = 0;
      }
      final outLen = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final need = _convert(src, bytes.length, params, ffi.nullptr, 0, outLen);
      if (need < 0) _refuse(need, 'imgc_convert');
      var capacity = nativeCapacity(need, 0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done = _convert(src, bytes.length, params, dst, capacity, outLen);
      if (done != imgcOk && done != imgcErrShortBuffer) {
        _refuse(done, 'imgc_convert');
      }
      if (done == imgcErrShortBuffer) {
        /* the buffer answered short: the probe of the capacity and
           the encode disagreed, the bounded retry follows */
        capacity = nativeCapacity(outLen.value, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done = _convert(src, bytes.length, params, dst, capacity, outLen);
        if (done != imgcOk) _refuse(done, 'imgc_convert');
      }
      final size = outLen.value;
      nativeCount(size, capacity);
      if (size <= 0) {
        throw StateError('the native convert answered $size bytes');
      }
      return Uint8List.fromList(nativeView(dst, size, capacity));
    } finally {
      scope.close();
    }
  }
  /// Lot 518: encodes packed RGB, the output road of the realignment.
  /// the realignment output: the deskewed pixels ride the one encoder
  /// of the app. The capacity probe answers first, then one guarded
  /// allocation, then the encode. maxSide never walks: the raw encode
  /// keeps the native size, the ceiling of a plan rides imgc_convert.
  Uint8List encodeRgb(Uint8List rgb, int width, int height,
      ImageConvertRequest request) {
    if (request.quality < 1 || request.quality > 100) {
      throw ArgumentError.value(request.quality, 'quality');
    }
    if (request.maxSide != 0) {
      throw ArgumentError.value(request.maxSide, 'maxSide');
    }
    if (width <= 0 || height <= 0 || rgb.length != width * height * 3) {
      throw ArgumentError.value(rgb.length, 'rgb');
    }
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(rgb.length);
      nativeView(src, rgb.length, rgb.length).setAll(0, rgb);
      final params = scope.allocate<ImgcConvertParamsNative>(
          ffi.sizeOf<ImgcConvertParamsNative>());
      final p = params.ref;
      p.targetFormat = request.targetFormat;
      p.quality = request.quality;
      p.maxSide = request.maxSide;
      p.keepIcc = request.keepIcc ? 1 : 0;
      for (var i = 0; i < 4; i++) {
        p.reserved[i] = 0;
      }
      final outLen = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final need = _encodeRgb(
          src, width, height, width * 3, params, ffi.nullptr, 0, outLen);
      if (need < 0) _refuse(need, 'imgc_encode_rgb');
      var capacity = nativeCapacity(need, 0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done = _encodeRgb(
          src, width, height, width * 3, params, dst, capacity, outLen);
      if (done != imgcOk && done != imgcErrShortBuffer) {
        _refuse(done, 'imgc_encode_rgb');
      }
      if (done == imgcErrShortBuffer) {
        /* the buffer answered short: the probe of the capacity and
           the encode disagreed, the bounded retry follows */
        capacity = nativeCapacity(outLen.value, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done = _encodeRgb(
            src, width, height, width * 3, params, dst, capacity, outLen);
        if (done != imgcOk) _refuse(done, 'imgc_encode_rgb');
      }
      final size = outLen.value;
      nativeCount(size, capacity);
      if (size <= 0) {
        throw StateError('the native encode answered $size bytes');
      }
      return Uint8List.fromList(nativeView(dst, size, capacity));
    } finally {
      scope.close();
    }
  }
}

ImageConvertClient? _imageConvertCache;
bool _imageConvertDone = false;

/// Null when the runner does not export the image conversion core,
/// notably on the pure Dart CI runner and on the web target.
ImageConvertClient? imageConvertNative() {
  if (!_imageConvertDone) {
    _imageConvertDone = true;
    try {
      _imageConvertCache = ImageConvertClient.open();
    } catch (_) {
      _imageConvertCache = null;
    }
  }
  return _imageConvertCache;
}
