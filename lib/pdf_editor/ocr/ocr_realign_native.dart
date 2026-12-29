/* Lot 629 WP3: FFI binding of the native realign word geometry. The C++
   core moves every word quadrilateral with the forward deskew affine and
   converts pixels to PDF points through pdf_units. Dart only serializes
   the words, preserves their metadata and displays the returned polygons.
   */
import 'dart:ffi' as ffi;

import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeAllocationBytes;

import 'ocr_text.dart' show PageOcrWord;
import 'ocr_worker_protocol.dart' show OcrRealignResult;

final class PdfRealignGeometryNative extends ffi.Struct {
  @ffi.Double()
  external double sourceWidth;
  @ffi.Double()
  external double sourceHeight;
  @ffi.Double()
  external double sourcePageWidthPt;
  @ffi.Double()
  external double sourcePageHeightPt;
  @ffi.Double()
  external double outputWidth;
  @ffi.Double()
  external double outputHeight;
  @ffi.Double()
  external double outputPageWidthPt;
  @ffi.Double()
  external double outputPageHeightPt;
}

final class PdfRealignWordNative extends ffi.Struct {
  @ffi.Double()
  external double x;
  @ffi.Double()
  external double y;
  @ffi.Double()
  external double w;
  @ffi.Double()
  external double h;
  @ffi.Array(8)
  external ffi.Array<ffi.Double> quad;
  @ffi.Int32()
  external int hasQuad;
}

final class PdfPlacedWordNative extends ffi.Struct {
  @ffi.Int32()
  external int sourceIndex;
  @ffi.Double()
  external double x;
  @ffi.Double()
  external double y;
  @ffi.Double()
  external double w;
  @ffi.Double()
  external double h;
  @ffi.Array(8)
  external ffi.Array<ffi.Double> quad;
}

typedef _RealignTransformC = ffi.Int32 Function(
    ffi.Pointer<PdfRealignGeometryNative>,
    ffi.Pointer<ffi.Double>,
    ffi.Pointer<PdfRealignWordNative>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<PdfPlacedWordNative>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>);
typedef _RealignTransformD = int Function(
    ffi.Pointer<PdfRealignGeometryNative>,
    ffi.Pointer<ffi.Double>,
    ffi.Pointer<PdfRealignWordNative>,
    int,
    int,
    ffi.Pointer<PdfPlacedWordNative>,
    int,
    ffi.Pointer<ffi.Int32>);

class RealignNative {
  RealignNative._(this._transform);

  final _RealignTransformD _transform;

  static RealignNative open() => RealignNative._(
      ffi.DynamicLibrary.process().lookupFunction<_RealignTransformC,
          _RealignTransformD>('pdfo_realign_transform_words'));

  List<PageOcrWord> transformWords(List<PageOcrWord> words,
      OcrRealignResult result) {
    final transform = result.toDeskewed;
    if (words.isEmpty || !result.applied || transform == null) return words;
    if (transform.length != 6 || transform.any((v) => !v.isFinite)) {
      throw ArgumentError.value(
          transform, 'toDeskewed', 'expected six finite affine values');
    }
    final input = <PageOcrWord>[
      for (final w in words) if (w.text.isNotEmpty) w
    ];
    if (input.isEmpty) return const <PageOcrWord>[];
    final scope = NativeBufferScope();
    try {
      final geometry = scope.allocate<PdfRealignGeometryNative>(
          ffi.sizeOf<PdfRealignGeometryNative>());
      final g = geometry.ref;
      g.sourceWidth = result.sourceWidth.toDouble();
      g.sourceHeight = result.sourceHeight.toDouble();
      g.sourcePageWidthPt = result.sourcePageWidthPt;
      g.sourcePageHeightPt = result.sourcePageHeightPt;
      g.outputWidth = result.outputWidth.toDouble();
      g.outputHeight = result.outputHeight.toDouble();
      g.outputPageWidthPt = result.outputPageWidthPt;
      g.outputPageHeightPt = result.outputPageHeightPt;

      final matrix = scope.allocate<ffi.Double>(6 * ffi.sizeOf<ffi.Double>());
      for (var i = 0; i < 6; i++) {
        matrix[i] = transform[i];
      }

      final wordsP = scope.allocate<PdfRealignWordNative>(nativeAllocationBytes(
          input.length, ffi.sizeOf<PdfRealignWordNative>()));
      for (var i = 0; i < input.length; i++) {
        final source = input[i];
        final w = wordsP.elementAt(i).ref;
        w.x = source.x;
        w.y = source.y;
        w.w = source.w;
        w.h = source.h;
        final quad = source.quad;
        final hasQuad = quad != null &&
            quad.length == 8 &&
            quad.every((v) => v.isFinite);
        w.hasQuad = hasQuad ? 1 : 0;
        for (var j = 0; j < 8; j++) {
          w.quad[j] = hasQuad ? quad[j] : 0.0;
        }
      }

      final out = scope.allocate<PdfPlacedWordNative>(nativeAllocationBytes(
          input.length, ffi.sizeOf<PdfPlacedWordNative>()));
      final outCount = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final rc = _transform(geometry, matrix, wordsP, input.length,
          input.length, out, input.length, outCount);
      if (rc != 0) {
        throw StateError('native realign word transform answered $rc');
      }
      final count = outCount.value;
      if (count < 0 || count > input.length) {
        throw StateError('native realign word count $count');
      }
      return [
        for (var i = 0; i < count; i++) () {
          final p = out.elementAt(i).ref;
          final source = input[p.sourceIndex];
          return PageOcrWord(
            source.text,
            p.x,
            p.y,
            p.w,
            p.h,
            quad: [for (var j = 0; j < 8; j++) p.quad[j]],
            lineId: source.lineId,
            lineIndex: source.lineIndex,
            paragraphBreakBefore: source.paragraphBreakBefore,
          );
        }(),
      ];
    } finally {
      scope.close();
    }
  }
}

RealignNative? _realignCache;
bool _realignDone = false;

/// Null when the runner does not export the realign boundary, notably on the
/// pure Dart CI runner and on the web target.
RealignNative? nativeRealign() {
  if (!_realignDone) {
    _realignDone = true;
    try {
      _realignCache = RealignNative.open();
    } catch (_) {
      _realignCache = null;
    }
  }
  return _realignCache;
}

/// Moves [words] into the applied deskewed page of [result]. The geometry is
/// entirely native; when the runner has no realign export, the historical
/// words are returned untouched.
List<PageOcrWord> ocrRealignWordsNative(List<PageOcrWord> words,
    OcrRealignResult result) {
  final native = nativeRealign();
  if (native == null) return words;
  return native.transformWords(words, result);
}
