/* Lot 503: FFI binding for the native lower-edge deskew estimator and its
   single-owner RGB page cache. The cache returns a borrowed RGB view and an
   owning pointer. Only the owner is released, in a finally path by the worker.
    */
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:ffi/ffi.dart' show Utf8, Utf8Pointer;
import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeAllocationBytes, nativeCount, nativeProduct,
    nativeView;

import 'ocr_native.dart' show NativeOcrWord, PdfoWordNative;

const int deskewStatusOk = 0;

final class PdfoDeskewOptionsNative extends ffi.Struct {
  @ffi.Double()
  external double minAngleDeg;
  @ffi.Double()
  external double maxAngleDeg;
  @ffi.Double()
  external double coarseStepDeg;
  @ffi.Double()
  external double fineStepDeg;
  @ffi.Double()
  external double marginFraction;
  @ffi.Double()
  external double consensusToleranceDeg;
  @ffi.Int32()
  external int luminanceThreshold;
  @ffi.Int32()
  external int analysisMaxSide;
  @ffi.Int32()
  external int minInlierZones;
  @ffi.Int32()
  external int maxAnalysisMb;
}

final class PdfoDeskewResultNative extends ffi.Struct {
  @ffi.Int32()
  external int status;
  @ffi.Int32()
  external int validZones;
  @ffi.Int32()
  external int inlierZones;
  @ffi.Int32()
  external int analysisWidth;
  @ffi.Int32()
  external int analysisHeight;
  @ffi.Int32()
  external int angleEvaluations;
  @ffi.Int32()
  external int reserved0;
  @ffi.Int32()
  external int reserved1;
  @ffi.Double()
  external double angleDeg;
  @ffi.Double()
  external double correctionDeg;
  @ffi.Double()
  external double varianceDeg2;
  @ffi.Double()
  external double dispersionDeg;
  @ffi.Double()
  external double inlierWeightRatio;
  @ffi.Array(6)
  external ffi.Array<ffi.Double> zoneAngleDeg;
  @ffi.Array(6)
  external ffi.Array<ffi.Double> zoneVarianceDeg2;
  @ffi.Array(6)
  external ffi.Array<ffi.Double> zoneWeight;
  @ffi.Array(6)
  external ffi.Array<ffi.Double> zoneScore;
  @ffi.Array(6)
  external ffi.Array<ffi.Int32> zoneLineCount;
  @ffi.Array(6)
  external ffi.Array<ffi.Int32> zoneValid;
  @ffi.Array(6)
  external ffi.Array<ffi.Int32> zoneInlier;
}

final class PdfoQuadWordNative extends ffi.Struct {
  @ffi.Double()
  external double x0;
  @ffi.Double()
  external double y0;
  @ffi.Double()
  external double x1;
  @ffi.Double()
  external double y1;
  @ffi.Double()
  external double x2;
  @ffi.Double()
  external double y2;
  @ffi.Double()
  external double x3;
  @ffi.Double()
  external double y3;
  @ffi.Double()
  external double score;
  @ffi.Int32()
  external int textOff;
  @ffi.Int32()
  external int textLen;
}

/// Central search options. The native default range [-5, +5] can fall
/// back to the two outer ranges up to +/-15 degrees; custom ranges stay
/// single-stage. The FFI struct is intentionally unchanged.
class DeskewOptions {
  const DeskewOptions({
    this.minAngleDeg = -5.0,
    this.maxAngleDeg = 5.0,
    this.coarseStepDeg = 1.0,
    this.fineStepDeg = 0.1,
    this.marginFraction = 0.05,
    this.consensusToleranceDeg = 0.0,
    this.luminanceThreshold = 140,
    this.analysisMaxSide = 1100,
    this.minInlierZones = 3,
    this.maxAnalysisMb = 16,
  });

  final double minAngleDeg;
  final double maxAngleDeg;
  final double coarseStepDeg;
  final double fineStepDeg;
  final double marginFraction;
  final double consensusToleranceDeg;
  final int luminanceThreshold;
  final int analysisMaxSide;
  final int minInlierZones;
  final int maxAnalysisMb;
}

class DeskewZone {
  const DeskewZone({
    required this.angleDeg,
    required this.varianceDeg2,
    required this.weight,
    required this.score,
    required this.lineCount,
    required this.valid,
    required this.inlier,
  });

  final double angleDeg;
  final double varianceDeg2;
  final double weight;
  final double score;
  final int lineCount;
  final bool valid;
  final bool inlier;
}

class DeskewEstimate {
  const DeskewEstimate({
    required this.status,
    required this.validZones,
    required this.inlierZones,
    required this.analysisWidth,
    required this.analysisHeight,
    required this.angleEvaluations,
    required this.angleDeg,
    required this.correctionDeg,
    required this.varianceDeg2,
    required this.dispersionDeg,
    required this.inlierWeightRatio,
    required this.zones,
  });

  final int status;
  final int validZones;
  final int inlierZones;
  final int analysisWidth;
  final int analysisHeight;
  final int angleEvaluations;
  final double angleDeg;
  final double correctionDeg;
  final double varianceDeg2;
  final double dispersionDeg;
  final double inlierWeightRatio;
  final List<DeskewZone> zones;

  /// A positive status is a safe refusal, not an exception. Corrections inside
  /// the inclusive +/-0.3° deadband need no resampling.
  bool get canApply =>
      status == deskewStatusOk &&
      correctionDeg.abs() > 0.3 &&
      correctionDeg.isFinite;
}

class DeskewQuad {
  const DeskewQuad(this.x0, this.y0, this.x1, this.y1, this.x2, this.y2,
      this.x3, this.y3);

  final double x0;
  final double y0;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double x3;
  final double y3;
}

typedef _DeskewNativeFree = void Function(ffi.Pointer<ffi.Void>);

/// One native RGB page. [rgb] is a view owned by [_owner], not a copy.
class DeskewPageCache {
  DeskewPageCache._(
    ffi.Pointer<ffi.Uint8> rgbPointer,
    ffi.Pointer<ffi.Void> owner,
    this.width,
    this.height,
    this.stride,
    this.cap,
    this.toDeskewed,
    this.toOriginal,
    this._free,
  )   : _owner = owner,
        _rgb = nativeView(rgbPointer, cap, cap);

  ffi.Pointer<ffi.Void> _owner;
  final Uint8List _rgb;
  final _DeskewNativeFree _free;
  bool _disposed = false;

  final int width;
  final int height;
  final int stride;
  final int cap;
  final List<double> toDeskewed;
  final List<double> toOriginal;

  bool get disposed => _disposed;

  Uint8List get rgb {
    if (_disposed) {
      throw StateError('the deskew page cache was already released');
    }
    return _rgb;
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final owner = _owner;
    _owner = ffi.nullptr;
    if (owner != ffi.nullptr) _free(owner);
  }
}

typedef _DefaultOptionsC = ffi.Int32 Function(
    ffi.Pointer<PdfoDeskewOptionsNative>);
typedef _DefaultOptionsD = int Function(
    ffi.Pointer<PdfoDeskewOptionsNative>);
typedef _EstimateC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<PdfoDeskewOptionsNative>,
    ffi.Pointer<PdfoDeskewResultNative>);
typedef _EstimateD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    int,
    int,
    int,
    ffi.Pointer<PdfoDeskewOptionsNative>,
    ffi.Pointer<PdfoDeskewResultNative>);
typedef _CacheC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Double,
    ffi.Int32,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.Pointer<ffi.Void>>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Double>,
    ffi.Pointer<ffi.Double>);
typedef _CacheD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    int,
    int,
    int,
    double,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.Pointer<ffi.Void>>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Double>,
    ffi.Pointer<ffi.Double>);
typedef _TransformC = ffi.Int32 Function(
    ffi.Pointer<ffi.Double>,
    ffi.Pointer<PdfoWordNative>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<PdfoQuadWordNative>,
    ffi.Int32);
typedef _TransformD = int Function(
    ffi.Pointer<ffi.Double>,
    ffi.Pointer<PdfoWordNative>,
    int,
    int,
    ffi.Pointer<PdfoQuadWordNative>,
    int);
typedef _FreeC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _FreeD = void Function(ffi.Pointer<ffi.Void>);
typedef _LastErrorC = ffi.Pointer<ffi.Uint8> Function();
typedef _LastErrorD = ffi.Pointer<ffi.Uint8> Function();

class DeskewNative {
  DeskewNative._(
    this._defaultOptions,
    this._estimate,
    this._cache,
    this._transform,
    this._free,
    this._lastError,
  );

  final _DefaultOptionsD _defaultOptions;
  final _EstimateD _estimate;
  final _CacheD _cache;
  final _TransformD _transform;
  final _FreeD _free;
  final _LastErrorD _lastError;

  static DeskewNative open() {
    final lib = ffi.DynamicLibrary.process();
    return DeskewNative._(
      lib.lookupFunction<_DefaultOptionsC, _DefaultOptionsD>(
          'pdfo_deskew_default_options'),
      lib.lookupFunction<_EstimateC, _EstimateD>('pdfo_deskew_estimate_rgb_ex'),
      lib.lookupFunction<_CacheC, _CacheD>('pdfo_deskew_cache_rgb_ex'),
      lib.lookupFunction<_TransformC, _TransformD>(
          'pdfo_deskew_transform_words'),
      lib.lookupFunction<_FreeC, _FreeD>('pdfo_deskew_free'),
      lib.lookupFunction<_LastErrorC, _LastErrorD>('pdfo_deskew_last_error'),
    );
  }

  String get lastError {
    final p = _lastError();
    if (p == ffi.nullptr) return '';
    return p.cast<Utf8>().toDartString();
  }

  DeskewOptions defaultOptions() {
    final scope = NativeBufferScope();
    try {
      final out = scope.allocate<PdfoDeskewOptionsNative>(
          ffi.sizeOf<PdfoDeskewOptionsNative>());
      final rc = _defaultOptions(out);
      if (rc != deskewStatusOk) {
        throw StateError('native deskew defaults answered $rc: $lastError');
      }
      final o = out.ref;
      return DeskewOptions(
        minAngleDeg: o.minAngleDeg,
        maxAngleDeg: o.maxAngleDeg,
        coarseStepDeg: o.coarseStepDeg,
        fineStepDeg: o.fineStepDeg,
        marginFraction: o.marginFraction,
        consensusToleranceDeg: o.consensusToleranceDeg,
        luminanceThreshold: o.luminanceThreshold,
        analysisMaxSide: o.analysisMaxSide,
        minInlierZones: o.minInlierZones,
        maxAnalysisMb: o.maxAnalysisMb,
      );
    } finally {
      scope.close();
    }
  }

  DeskewEstimate estimate(Uint8List rgb, int width, int height,
      [DeskewOptions options = const DeskewOptions()]) {
    final expected = nativeProduct([width, height, 3], 0x7fffffff);
    if (rgb.length != expected) {
      throw ArgumentError('the RGB page answers ${rgb.length} bytes, '
          '$expected were wanted');
    }
    final scope = NativeBufferScope();
    try {
      final rgbP = scope.allocate<ffi.Uint8>(rgb.length);
      nativeView(rgbP, rgb.length, rgb.length).setAll(0, rgb);
      final optionsP = scope.allocate<PdfoDeskewOptionsNative>(
          ffi.sizeOf<PdfoDeskewOptionsNative>());
      final o = optionsP.ref;
      o.minAngleDeg = options.minAngleDeg;
      o.maxAngleDeg = options.maxAngleDeg;
      o.coarseStepDeg = options.coarseStepDeg;
      o.fineStepDeg = options.fineStepDeg;
      o.marginFraction = options.marginFraction;
      o.consensusToleranceDeg = options.consensusToleranceDeg;
      o.luminanceThreshold = options.luminanceThreshold;
      o.analysisMaxSide = options.analysisMaxSide;
      o.minInlierZones = options.minInlierZones;
      o.maxAnalysisMb = options.maxAnalysisMb;
      final resultP = scope.allocate<PdfoDeskewResultNative>(
          ffi.sizeOf<PdfoDeskewResultNative>());
      final rc = _estimate(rgbP, width, height, width * 3, rgb.length,
          optionsP, resultP);
      if (rc < 0) {
        throw StateError('native deskew estimate answered $rc: $lastError');
      }
      final r = resultP.ref;
      if (r.status != rc) {
        throw StateError('native deskew status mismatch: $rc versus ${r.status}');
      }
      return DeskewEstimate(
        status: r.status,
        validZones: r.validZones,
        inlierZones: r.inlierZones,
        analysisWidth: r.analysisWidth,
        analysisHeight: r.analysisHeight,
        angleEvaluations: r.angleEvaluations,
        angleDeg: r.angleDeg,
        correctionDeg: r.correctionDeg,
        varianceDeg2: r.varianceDeg2,
        dispersionDeg: r.dispersionDeg,
        inlierWeightRatio: r.inlierWeightRatio,
        zones: [
          for (var i = 0; i < 6; i++)
            DeskewZone(
              angleDeg: r.zoneAngleDeg[i],
              varianceDeg2: r.zoneVarianceDeg2[i],
              weight: r.zoneWeight[i],
              score: r.zoneScore[i],
              lineCount: r.zoneLineCount[i],
              valid: r.zoneValid[i] != 0,
              inlier: r.zoneInlier[i] != 0,
            ),
        ],
      );
    } finally {
      scope.close();
    }
  }

  DeskewPageCache createCache(Uint8List rgb, int width, int height,
      double correctionDeg,
      {int maxCacheMb = 256}) {
    final expected = nativeProduct([width, height, 3], 0x7fffffff);
    if (rgb.length != expected) {
      throw ArgumentError('the RGB page answers ${rgb.length} bytes, '
          '$expected were wanted');
    }
    final scope = NativeBufferScope();
    var transferred = false;
    ffi.Pointer<ffi.Void> owner = ffi.nullptr;
    try {
      final rgbP = scope.allocate<ffi.Uint8>(rgb.length);
      nativeView(rgbP, rgb.length, rgb.length).setAll(0, rgb);
      final rgbOut = scope.allocate<ffi.Pointer<ffi.Uint8>>(
          ffi.sizeOf<ffi.Pointer<ffi.Uint8>>());
      final ownerOut = scope.allocate<ffi.Pointer<ffi.Void>>(
          ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      final widthOut =
          scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final heightOut =
          scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final strideOut =
          scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final capOut = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final forward = scope.allocate<ffi.Double>(6 * ffi.sizeOf<ffi.Double>());
      final inverse = scope.allocate<ffi.Double>(6 * ffi.sizeOf<ffi.Double>());
      final rc = _cache(
        rgbP,
        width,
        height,
        width * 3,
        rgb.length,
        correctionDeg,
        maxCacheMb,
        rgbOut,
        ownerOut,
        widthOut,
        heightOut,
        strideOut,
        capOut,
        forward,
        inverse,
      );
      if (rc != deskewStatusOk) {
        throw StateError('native deskew cache answered $rc: $lastError');
      }
      owner = ownerOut.value;
      final rgbPointer = rgbOut.value;
      final cacheWidth = widthOut.value;
      final cacheHeight = heightOut.value;
      final cacheStride = strideOut.value;
      final cacheCap = capOut.value;
      if (owner == ffi.nullptr || rgbPointer == ffi.nullptr) {
        throw StateError('native deskew cache returned a null owner or RGB view');
      }
      final packedCap = nativeProduct([cacheWidth, cacheHeight, 3], 0x7fffffff);
      if (cacheStride != cacheWidth * 3 || cacheCap != packedCap) {
        throw StateError('native deskew cache is not packed RGB: '
            '${cacheWidth}x$cacheHeight stride=$cacheStride cap=$cacheCap');
      }
      final result = DeskewPageCache._(
        rgbPointer,
        owner,
        cacheWidth,
        cacheHeight,
        cacheStride,
        cacheCap,
        [for (var i = 0; i < 6; i++) forward[i]],
        [for (var i = 0; i < 6; i++) inverse[i]],
        _free,
      );
      transferred = true;
      return result;
    } finally {
      if (!transferred && owner != ffi.nullptr) _free(owner);
      scope.close();
    }
  }

  List<DeskewQuad> transformWords(
      List<NativeOcrWord> words, List<double> toOriginal) {
    if (toOriginal.length != 6 ||
        toOriginal.any((v) => !v.isFinite)) {
      throw ArgumentError('the inverse deskew transform needs six finite values');
    }
    if (words.isEmpty) return const [];
    final scope = NativeBufferScope();
    try {
      final transform = scope.allocate<ffi.Double>(6 * ffi.sizeOf<ffi.Double>());
      for (var i = 0; i < 6; i++) {
        transform[i] = toOriginal[i];
      }
      final wordsP = scope.allocate<PdfoWordNative>(nativeAllocationBytes(
          words.length, ffi.sizeOf<PdfoWordNative>()));
      for (var i = 0; i < words.length; i++) {
        final w = wordsP.elementAt(i).ref;
        final source = words[i];
        w.x = source.x;
        w.y = source.y;
        w.w = source.w;
        w.h = source.h;
        w.score = source.score;
        w.textOff = 0;
        w.textLen = 0;
      }
      final out = scope.allocate<PdfoQuadWordNative>(nativeAllocationBytes(
          words.length, ffi.sizeOf<PdfoQuadWordNative>()));
      final rc = _transform(transform, wordsP, words.length, words.length, out,
          words.length);
      if (rc < 0) {
        throw StateError('native deskew word transform answered $rc: $lastError');
      }
      nativeCount(rc, words.length);
      if (rc != words.length) {
        throw StateError('native deskew transformed $rc of ${words.length} words');
      }
      return [
        for (var i = 0; i < rc; i++)
          () {
            final q = out.elementAt(i).ref;
            return DeskewQuad(q.x0, q.y0, q.x1, q.y1, q.x2, q.y2, q.x3, q.y3);
          }(),
      ];
    } finally {
      scope.close();
    }
  }
}

DeskewNative? _deskewCache;
bool _deskewDone = false;

/// Null when the runner does not export the deskew boundary, notably on the
/// pure Dart CI runner and on the web target.
DeskewNative? nativeDeskew() {
  if (!_deskewDone) {
    _deskewDone = true;
    try {
      _deskewCache = DeskewNative.open();
    } catch (_) {
      _deskewCache = null;
    }
  }
  return _deskewCache;
}
