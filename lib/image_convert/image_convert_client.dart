/* Lot 514: the Dart facade of the native image conversion core.
   The ordinals of the ABI answer as pinned constants, the structs
   mirror the C layouts field by field, and every buffer the native
   side sizes walks through the guards of native_buffer.dart. The
   sandboxed image worker decodes through this facade from this lot:
   no package:image decode rides the worker anymore, the EXIF
   orientation bakes into the pixels and the re-encode sanitises by
   construction.
   Lot 518: encodeRgb answers the realignment: the deskewed pixels
   of the confined OCR worker ride the one encoder of the app
   through this facade, the pure Dart encoder of the road retired.
   Lot 520: resizePlan and resizeRgb answer the resize on the
   shared road of the conversion tool and of the PDF editor: the
   pure plan and the separable resample of the core ride the same
   facade, no pixel walk ever crosses the UI process.
   Lot 531: injectJpegMetadata reapplies the native metadata policy
   after a raw RGB encode, the source JPEG never being parsed in Dart.
   Lot 532: injectPngMetadata carries the same policy as PNG chunks.
    */
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:ffi/ffi.dart' show Utf8, Utf8Pointer;
import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeCapacity, nativeCount, nativeProduct,
        nativeView;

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

/* The resize modes, the filters and the colour spaces of the core,
   the ordinals of ImgcResizeParams. */
const int imgcResizeNone = 0;
const int imgcResizePercent = 1;
const int imgcResizeTargetWidth = 2;
const int imgcResizeTargetHeight = 3;
const int imgcResizeFitBox = 4;
const int imgcResizeLongSide = 5;
const int imgcResizePaper = 6;
const int imgcResizeFilterAuto = 0;
const int imgcResizeFilterBox = 1;
const int imgcResizeFilterLanczos3 = 2;
const int imgcResizeColorSrgb = 0;
const int imgcResizeColorLinear = 1;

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

/* The resize params, the exact mirror of ImgcResizeParams. */
final class ImgcResizeParamsNative extends ffi.Struct {
  @ffi.Int32()
  external int mode;
  @ffi.Int32()
  external int value;
  @ffi.Int32()
  external int value2;
  @ffi.Int32()
  external int value3;
  @ffi.Int32()
  external int filter;
  @ffi.Int32()
  external int colorSpace;
  @ffi.Array(2)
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

/* One resize the caller asks of the core: the plan keeps the
   aspect ratio on every road, the enlargement answers an honest
   ask bounded by the bomb guards. */
class ImageResizeRequest {
  const ImageResizeRequest({
    this.mode = imgcResizeNone,
    this.value = 0,
    this.value2 = 0,
    this.value3 = 0,
    this.filter = imgcResizeFilterAuto,
    this.colorSpace = imgcResizeColorSrgb,
  });

  final int mode;
  final int value;
  final int value2;
  final int value3;
  final int filter;
  final int colorSpace;
}

/* The pure target plan of one resize: the preview of the tool
   answers with the same math the resize runs. */
class ImageResizePlan {
  const ImageResizePlan(this.width, this.height);

  final int width;
  final int height;
}

/* The pure capacity plan of one conversion: the target dims and the
   conservative output bound the caller allocates once. */
class ImageConvertPlan {
  const ImageConvertPlan(this.width, this.height, this.maxBytes);

  final int width;
  final int height;
  final int maxBytes;
}

/* The pure capacity plan of one raw encode: the conservative output
   bound the caller allocates once. */
class ImageEncodePlan {
  const ImageEncodePlan(this.maxBytes);

  final int maxBytes;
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
typedef _InjectMetadataC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>);
typedef _InjectMetadataD = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, int, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Int32>);
typedef _ResizePlanC = ffi.Int32 Function(
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ImgcResizeParamsNative>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _ResizePlanD = int Function(
    int,
    int,
    ffi.Pointer<ImgcResizeParamsNative>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _ResizeC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ImgcResizeParamsNative>,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _ResizeD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    int,
    int,
    ffi.Pointer<ImgcResizeParamsNative>,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _LastErrorC = ffi.Pointer<ffi.Uint8> Function();
typedef _LastErrorD = ffi.Pointer<ffi.Uint8> Function();

typedef _ConvertPlanC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ImgcConvertParamsNative>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _ConvertPlanD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ImgcConvertParamsNative>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);

typedef _EncodePlanC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ImgcConvertParamsNative>,
    ffi.Pointer<ffi.Int32>);
typedef _EncodePlanD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    int,
    int,
    ffi.Pointer<ImgcConvertParamsNative>,
    ffi.Pointer<ffi.Int32>);

class ImageConvertClient {
  ImageConvertClient._(this._probe, this._decodeRgb, this._convert,
      this._convertPlan, this._encodeRgb, this._encodePlan,
      this._injectMetadata, this._injectPngMetadata, this._resizePlan,
      this._resizeRgb, this._lastError);

  final _ProbeD _probe;
  final _DecodeD _decodeRgb;
  final _ConvertD _convert;
  final _ConvertPlanD _convertPlan;
  final _EncodeD _encodeRgb;
  final _EncodePlanD _encodePlan;
  final _InjectMetadataD _injectMetadata;
  final _InjectMetadataD _injectPngMetadata;
  final _ResizePlanD _resizePlan;
  final _ResizeD _resizeRgb;
  final _LastErrorD _lastError;

  static ImageConvertClient open() {
    final lib = ffi.DynamicLibrary.process();
    late final _ProbeD probe;
    late final _DecodeD decode;
    late final _ConvertD convert;
    late final _ConvertPlanD convertPlan;
    late final _EncodeD encode;
    late final _EncodePlanD encodePlan;
    late final _InjectMetadataD injectMetadata;
    late final _InjectMetadataD injectPngMetadata;
    late final _ResizePlanD resizePlan;
    late final _ResizeD resize;
    late final _LastErrorD lastError;
    try {
      probe = lib.lookupFunction<_ProbeC, _ProbeD>('imgc_probe');
      decode = lib.lookupFunction<_DecodeC, _DecodeD>('imgc_decode_rgb');
      convert = lib.lookupFunction<_ConvertC, _ConvertD>('imgc_convert');
      convertPlan =
          lib.lookupFunction<_ConvertPlanC, _ConvertPlanD>('imgc_convert_plan');
      encode = lib.lookupFunction<_EncodeC, _EncodeD>('imgc_encode_rgb');
      encodePlan =
          lib.lookupFunction<_EncodePlanC, _EncodePlanD>('imgc_encode_rgb_plan');
      injectMetadata = lib.lookupFunction<_InjectMetadataC, _InjectMetadataD>(
          'imgc_inject_jpeg_metadata');
      injectPngMetadata =
          lib.lookupFunction<_InjectMetadataC, _InjectMetadataD>(
              'imgc_inject_png_metadata');
      resizePlan =
          lib.lookupFunction<_ResizePlanC, _ResizePlanD>('imgc_resize_plan');
      resize = lib.lookupFunction<_ResizeC, _ResizeD>('imgc_resize_rgb');
      lastError =
          lib.lookupFunction<_LastErrorC, _LastErrorD>('imgc_last_error');
    } catch (e) {
      throw StateError('the runner exports no image conversion core, the '
          'lot 514 links it into the executable: $e');
    }
    return ImageConvertClient._(probe, decode, convert, convertPlan, encode,
        encodePlan, injectMetadata, injectPngMetadata, resizePlan, resize,
        lastError);
  }

  String _error() {
    final p = _lastError();
    if (p == ffi.nullptr) return '';
    return p.cast<Utf8>().toDartString();
  }

  void _refuse(int code, String operation) {
    throw ImageConvertException(code, '$operation: ${_error()}');
  }

  void _validateConvert(ImageConvertRequest request) {
    if (request.quality < 1 || request.quality > 100) {
      throw ArgumentError.value(request.quality, 'quality');
    }
    if (request.maxSide < 0) {
      throw ArgumentError.value(request.maxSide, 'maxSide');
    }
  }

  void _validateEncode(ImageConvertRequest request) {
    _validateConvert(request);
    if (request.maxSide != 0) {
      throw ArgumentError.value(request.maxSide, 'maxSide');
    }
  }

  ffi.Pointer<ImgcConvertParamsNative> _convertParams(
      NativeBufferScope scope, ImageConvertRequest request) {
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
    return params;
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

  /// Lot 530: the pure capacity plan of the conversion, no pixel
  /// walks. The target dims and the conservative output bound answer
  /// before the allocation, the encode runs once.
  ImageConvertPlan convertPlan(Uint8List bytes, ImageConvertRequest request) {
    _validateConvert(request);
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(bytes.length);
      nativeView(src, bytes.length, bytes.length).setAll(0, bytes);
      final params = _convertParams(scope, request);
      final outWidth = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final outHeight = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final outMaxBytes = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final rc = _convertPlan(src, bytes.length, params, outWidth,
          outHeight, outMaxBytes);
      if (rc != imgcOk) _refuse(rc, 'imgc_convert_plan');
      final w = outWidth.value;
      final h = outHeight.value;
      final maxBytes = outMaxBytes.value;
      if (w <= 0 || h <= 0 || maxBytes <= 0) {
        throw StateError('the native convert plan answered $w x $h, '
            '$maxBytes bytes');
      }
      return ImageConvertPlan(w, h, maxBytes);
    } finally {
      scope.close();
    }
  }

  /// Converts the bytes. The plan answers the target dims and a
  /// conservative bound first, one guarded allocation follows, and
  /// the answer owns its bytes: the policy exclusions never reach it.
  Uint8List convert(Uint8List bytes, ImageConvertRequest request) {
    _validateConvert(request);
    final plan = convertPlan(bytes, request);
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(bytes.length);
      nativeView(src, bytes.length, bytes.length).setAll(0, bytes);
      final params = _convertParams(scope, request);
      final outLen = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      var capacity = nativeCapacity(plan.maxBytes, 0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done = _convert(src, bytes.length, params, dst, capacity, outLen);
      if (done == imgcErrShortBuffer) {
        /* the plan and the encode disagreed: the bounded retry follows */
        capacity = nativeCapacity(outLen.value, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done = _convert(src, bytes.length, params, dst, capacity, outLen);
      }
      if (done != imgcOk) _refuse(done, 'imgc_convert');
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

  /// Lot 530: the pure capacity plan of the raw encode. The
  /// conservative output bound answers before the allocation, the
  /// encode runs once.
  ImageEncodePlan encodePlan(Uint8List rgb, int width, int height,
      ImageConvertRequest request) {
    _validateEncode(request);
    if (width <= 0 || height <= 0) {
      throw ArgumentError.value(width, 'width');
    }
    final expected = nativeProduct(<int>[width, height, 3], 0x7fffffff);
    if (rgb.length != expected) {
      throw ArgumentError.value(rgb.length, 'rgb');
    }
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(rgb.length);
      nativeView(src, rgb.length, rgb.length).setAll(0, rgb);
      final params = _convertParams(scope, request);
      final outMaxBytes = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final rc = _encodePlan(src, width, height, width * 3, params,
          outMaxBytes);
      if (rc != imgcOk) _refuse(rc, 'imgc_encode_rgb_plan');
      final maxBytes = outMaxBytes.value;
      if (maxBytes <= 0) {
        throw StateError('the native encode plan answered $maxBytes bytes');
      }
      return ImageEncodePlan(maxBytes);
    } finally {
      scope.close();
    }
  }

  /// Lot 518: encodes packed RGB, the output road of the realignment.
  /// the realignment output: the deskewed pixels ride the one encoder
  /// of the app. The plan answers the conservative bound first, then
  /// one guarded allocation, then the encode. maxSide never walks:
  /// the raw encode keeps the native size, the ceiling of a plan
  /// rides imgc_convert.
  Uint8List encodeRgb(Uint8List rgb, int width, int height,
      ImageConvertRequest request) {
    final plan = encodePlan(rgb, width, height, request);
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(rgb.length);
      nativeView(src, rgb.length, rgb.length).setAll(0, rgb);
      final params = _convertParams(scope, request);
      final outLen = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      var capacity = nativeCapacity(plan.maxBytes, 0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done = _encodeRgb(src, width, height, width * 3, params, dst,
          capacity, outLen);
      if (done == imgcErrShortBuffer) {
        capacity = nativeCapacity(outLen.value, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done = _encodeRgb(src, width, height, width * 3, params, dst,
            capacity, outLen);
      }
      if (done != imgcOk) _refuse(done, 'imgc_encode_rgb');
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

  /// Lot 531: reapplies the metadata policy after a raw RGB encode.
  /// The native core reads the source JPEG, scales the EXIF resolution
  /// to the encoded answer and injects the kept segments. A source
  /// without kept metadata answers a copy of [jpeg].
  Uint8List injectJpegMetadata(Uint8List jpeg, Uint8List source,
      {bool keepIcc = true}) {
    if (jpeg.length < 4) {
      throw ArgumentError.value(jpeg.length, 'jpeg');
    }
    if (source.length < 4) {
      throw ArgumentError.value(source.length, 'source');
    }
    final scope = NativeBufferScope();
    try {
      final jpegPtr = scope.allocate<ffi.Uint8>(jpeg.length);
      nativeView(jpegPtr, jpeg.length, jpeg.length).setAll(0, jpeg);
      final sourcePtr = scope.allocate<ffi.Uint8>(source.length);
      nativeView(sourcePtr, source.length, source.length).setAll(0, source);
      final outLen = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final keep = keepIcc ? 1 : 0;
      var need = _injectMetadata(jpegPtr, jpeg.length, sourcePtr, source.length,
          keep, ffi.nullptr, 0, outLen);
      if (need < 0) _refuse(need, 'imgc_inject_jpeg_metadata');
      var capacity = nativeCapacity(need, 0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done = _injectMetadata(jpegPtr, jpeg.length, sourcePtr, source.length,
          keep, dst, capacity, outLen);
      if (done == imgcErrShortBuffer) {
        /* the capacity probe and the injection disagreed: one bounded
           retry, the same guard as the other native roads */
        capacity = nativeCapacity(outLen.value, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done = _injectMetadata(jpegPtr, jpeg.length, sourcePtr, source.length,
            keep, dst, capacity, outLen);
      }
      if (done != imgcOk) _refuse(done, 'imgc_inject_jpeg_metadata');
      final size = outLen.value;
      nativeCount(size, capacity);
      if (size <= 0) {
        throw StateError(
            'the native metadata injection answered $size bytes');
      }
      return Uint8List.fromList(nativeView(dst, size, capacity));
    } finally {
      scope.close();
    }
  }

  /// Lot 532: the same metadata policy after a raw RGB PNG encode.
  /// The native core builds iCCP, pHYs and eXIf from the source JPEG,
  /// scales the resolution to the encoded PNG and inserts the chunks.
  Uint8List injectPngMetadata(Uint8List png, Uint8List source,
      {bool keepIcc = true}) {
    if (png.length < 33) {
      throw ArgumentError.value(png.length, 'png');
    }
    if (source.length < 4) {
      throw ArgumentError.value(source.length, 'source');
    }
    final scope = NativeBufferScope();
    try {
      final pngPtr = scope.allocate<ffi.Uint8>(png.length);
      nativeView(pngPtr, png.length, png.length).setAll(0, png);
      final sourcePtr = scope.allocate<ffi.Uint8>(source.length);
      nativeView(sourcePtr, source.length, source.length).setAll(0, source);
      final outLen = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final keep = keepIcc ? 1 : 0;
      var need = _injectPngMetadata(pngPtr, png.length, sourcePtr,
          source.length, keep, ffi.nullptr, 0, outLen);
      if (need < 0) _refuse(need, 'imgc_inject_png_metadata');
      var capacity = nativeCapacity(need, 0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done = _injectPngMetadata(pngPtr, png.length, sourcePtr,
          source.length, keep, dst, capacity, outLen);
      if (done == imgcErrShortBuffer) {
        capacity = nativeCapacity(outLen.value, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done = _injectPngMetadata(pngPtr, png.length, sourcePtr, source.length,
            keep, dst, capacity, outLen);
      }
      if (done != imgcOk) _refuse(done, 'imgc_inject_png_metadata');
      final size = outLen.value;
      nativeCount(size, capacity);
      if (size <= 0) {
        throw StateError(
            'the native PNG metadata injection answered $size bytes');
      }
      return Uint8List.fromList(nativeView(dst, size, capacity));
    } finally {
      scope.close();
    }
  }

  void _validateResize(ImageResizeRequest request) {
    if (request.mode < imgcResizeNone || request.mode > imgcResizePaper) {
      throw ArgumentError.value(request.mode, 'mode');
    }
    if (request.value < 0) {
      throw ArgumentError.value(request.value, 'value');
    }
    if (request.value2 < 0) {
      throw ArgumentError.value(request.value2, 'value2');
    }
    if (request.value3 < 0) {
      throw ArgumentError.value(request.value3, 'value3');
    }
    if (request.filter < imgcResizeFilterAuto ||
        request.filter > imgcResizeFilterLanczos3) {
      throw ArgumentError.value(request.filter, 'filter');
    }
    if (request.colorSpace < imgcResizeColorSrgb ||
        request.colorSpace > imgcResizeColorLinear) {
      throw ArgumentError.value(request.colorSpace, 'colorSpace');
    }
  }

  ffi.Pointer<ImgcResizeParamsNative> _resizeParams(
      NativeBufferScope scope, ImageResizeRequest request) {
    final params = scope.allocate<ImgcResizeParamsNative>(
        ffi.sizeOf<ImgcResizeParamsNative>());
    final p = params.ref;
    p.mode = request.mode;
    p.value = request.value;
    p.value2 = request.value2;
    p.value3 = request.value3;
    p.filter = request.filter;
    p.colorSpace = request.colorSpace;
    for (var i = 0; i < 2; i++) {
      p.reserved[i] = 0;
    }
    return params;
  }

  /// Lot 520: the pure target plan of the resize, no pixel walks.
  /// The preview of the tool answers with the same math the resize
  /// runs: the ratio survives every mode, the enlargement answers
  /// an honest ask.
  ImageResizePlan resizePlan(
      int srcWidth, int srcHeight, ImageResizeRequest request) {
    if (srcWidth <= 0 || srcHeight <= 0) {
      throw ArgumentError.value(srcWidth, 'srcWidth');
    }
    _validateResize(request);
    final scope = NativeBufferScope();
    try {
      final params = _resizeParams(scope, request);
      final outWidth = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final outHeight = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final rc =
          _resizePlan(srcWidth, srcHeight, params, outWidth, outHeight);
      if (rc != imgcOk) _refuse(rc, 'imgc_resize_plan');
      return ImageResizePlan(outWidth.value, outHeight.value);
    } finally {
      scope.close();
    }
  }

  /// Lot 520: resizes packed RGB, the shared road of the
  /// conversion tool and of the PDF editor. The plan answers the
  /// target dims first, then one guarded allocation, then the
  /// resize; a short buffer answers one bounded retry. The answer
  /// owns its bytes and its dims.
  ImageConvertPixels resizeRgb(
      ImageConvertPixels pixels, ImageResizeRequest request) {
    if (pixels.width <= 0 ||
        pixels.height <= 0 ||
        pixels.rgb.length != nativeProduct(<int>[pixels.width, pixels.height, 3], 0x7fffffff) ||
        pixels.stride != pixels.width * 3) {
      throw ArgumentError.value(pixels.rgb.length, 'rgb');
    }
    _validateResize(request);
    final plan = resizePlan(pixels.width, pixels.height, request);
    final scope = NativeBufferScope();
    try {
      final src = scope.allocate<ffi.Uint8>(pixels.rgb.length);
      nativeView(src, pixels.rgb.length, pixels.rgb.length)
          .setAll(0, pixels.rgb);
      final params = _resizeParams(scope, request);
      final outLen = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final outWidth = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final outHeight = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      var capacity = nativeCapacity(
          nativeProduct(<int>[plan.width, plan.height, 3], 0x7fffffff),
          0x7fffffff);
      var dst = scope.allocate<ffi.Uint8>(capacity);
      var done = _resizeRgb(src, pixels.width, pixels.height,
          pixels.width * 3, params, dst, capacity, outLen, outWidth,
          outHeight);
      if (done == imgcErrShortBuffer) {
        /* the capacity plan and the resize disagreed: the bounded retry follows */
        capacity = nativeCapacity(outLen.value, 0x7fffffff);
        dst = scope.replace<ffi.Uint8>(dst, capacity);
        done = _resizeRgb(src, pixels.width, pixels.height,
            pixels.width * 3, params, dst, capacity, outLen, outWidth,
            outHeight);
      }
      if (done != imgcOk) _refuse(done, 'imgc_resize_rgb');
      final size = outLen.value;
      nativeCount(size, capacity);
      final w = outWidth.value;
      final h = outHeight.value;
      if (size <= 0 || w <= 0 || h <= 0 ||
          size != nativeProduct(<int>[w, h, 3], 0x7fffffff)) {
        throw StateError('the native resize answered $w x $h, '
            '$size bytes: not packed RGB');
      }
      final rgb = Uint8List.fromList(nativeView(dst, size, capacity));
      return ImageConvertPixels(rgb, w, h, w * 3);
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
