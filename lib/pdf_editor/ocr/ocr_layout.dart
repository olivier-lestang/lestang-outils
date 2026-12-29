/* Lot 623: PP-DocLayout inference and the native layout boundary.
   The recognition models keep their existing runner. This file owns only
   the optional layout session, its two graph inputs and the conversion of
   detected text zones into the native coverage input. */
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:ffi/ffi.dart' show Utf8, Utf8Pointer;
import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeAllocationBytes, nativeProduct, nativeView;

import 'ocr_native.dart' show PdfoBoxNative;
import 'ocr_ort.dart';

const int kOcrLayoutSide = 480;
const int kOcrLayoutMaxBlocks = 512;

final class PdfoLayoutOptionsNative extends ffi.Struct {
  @ffi.Double()
  external double scoreThreshold;

  @ffi.Int32()
  external int keepTopK;

  @ffi.Double()
  external double minRegionWidth;

  @ffi.Double()
  external double minRegionHeight;
}

final class PdfoLayoutBlockNative extends ffi.Struct {
  @ffi.Int32()
  external int classId;

  @ffi.Double()
  external double score;

  @ffi.Double()
  external double left;

  @ffi.Double()
  external double top;

  @ffi.Double()
  external double right;

  @ffi.Double()
  external double bottom;
}

typedef _LayoutDefaultC = ffi.Int32 Function(
    ffi.Pointer<PdfoLayoutOptionsNative>);
typedef _LayoutDefaultD = int Function(
    ffi.Pointer<PdfoLayoutOptionsNative>);
typedef _LayoutPreprocessC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>, ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Float>, ffi.Int32, ffi.Pointer<ffi.Float>);
typedef _LayoutPreprocessD = int Function(
    ffi.Pointer<ffi.Uint8>, int, int, int, int,
    ffi.Pointer<ffi.Float>, int, ffi.Pointer<ffi.Float>);
typedef _LayoutParseC = ffi.Int32 Function(
    ffi.Pointer<ffi.Float>, ffi.Int32, ffi.Int32, ffi.Int32,
    ffi.Pointer<PdfoLayoutOptionsNative>,
    ffi.Pointer<PdfoLayoutBlockNative>, ffi.Int32);
typedef _LayoutParseD = int Function(
    ffi.Pointer<ffi.Float>, int, int, int,
    ffi.Pointer<PdfoLayoutOptionsNative>,
    ffi.Pointer<PdfoLayoutBlockNative>, int);
typedef _LayoutLastErrorC = ffi.Pointer<ffi.Uint8> Function();
typedef _LayoutLastErrorD = ffi.Pointer<ffi.Uint8> Function();

class _OcrLayoutNative {
  _OcrLayoutNative._(this._defaultOptions, this._preprocess, this._parse,
      this._lastError);

  final _LayoutDefaultD _defaultOptions;
  final _LayoutPreprocessD _preprocess;
  final _LayoutParseD _parse;
  final _LayoutLastErrorD _lastError;

  static _OcrLayoutNative open() {
    final lib = ffi.DynamicLibrary.process();
    return _OcrLayoutNative._(
      lib.lookupFunction<_LayoutDefaultC, _LayoutDefaultD>(
          'pdfo_layout_default_options'),
      lib.lookupFunction<_LayoutPreprocessC, _LayoutPreprocessD>(
          'pdfo_layout_preprocess_rgb'),
      lib.lookupFunction<_LayoutParseC, _LayoutParseD>(
          'pdfo_layout_parse_boxes'),
      lib.lookupFunction<_LayoutLastErrorC, _LayoutLastErrorD>(
          'pdfo_layout_last_error'),
    );
  }

  String get error {
    final p = _lastError();
    if (p == ffi.nullptr) return '';
    return p.cast<Utf8>().toDartString();
  }
}

/// One PP-Layout zone in page pixels.
class OcrLayoutBlock {
  const OcrLayoutBlock({
    required this.classId,
    required this.score,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final int classId;
  final double score;
  final double left;
  final double top;
  final double right;
  final double bottom;
}

/// The integer coverage box accepted by the native OCR core. Priority is
/// carried in the native box score: paragraph titles and their text merge
/// first, while page numbers stay neutral.
class NativeLayoutBox {
  const NativeLayoutBox(this.x, this.y, this.w, this.h,
      [this.priority = 0.0]);

  final int x;
  final int y;
  final int w;
  final int h;
  final double priority;
}

/* Image-like classes do not become text recognition bands. Tables and
   formulas stay, because their printed text still has to be read. */
const Set<int> _ocrLayoutNonTextClasses = <int>{1, 16, 18, 20, 21};

bool ocrLayoutIsTextBlock(OcrLayoutBlock block) =>
    !_ocrLayoutNonTextClasses.contains(block.classId);

/* Page numbers are small header/footer zones, not paragraph content.
   They stay in the coverage plan, but contribute no merge priority. */
bool ocrLayoutIsPageNumberBlock(
    OcrLayoutBlock block, int width, int height) {
  if (width <= 0 || height <= 0 ||
      !block.left.isFinite ||
      !block.top.isFinite ||
      !block.right.isFinite ||
      !block.bottom.isFinite) {
    return false;
  }
  const candidates = <int>{2, 3, 13, 15, 19, 22};
  if (!candidates.contains(block.classId)) return false;
  final w = block.right - block.left;
  final h = block.bottom - block.top;
  if (w <= 0 || h <= 0) return false;
  final nearEdge = block.top <= height * 0.10 ||
      block.bottom >= height * 0.90;
  final small = w <= width * 0.35 && h <= height * 0.045;
  return nearEdge && small;
}

/// Merge priority carried by the native box score. A paragraph title and
/// its paragraph text merge before other pairs; page numbers stay at zero.
double ocrLayoutMergePriority(
    OcrLayoutBlock block, int width, int height) {
  if (ocrLayoutIsPageNumberBlock(block, width, height)) return 0.0;
  switch (block.classId) {
    case 0:
      return 5.0; // paragraph_title
    case 2:
    case 4:
    case 5:
      return 4.0; // text, abstract, content
    default:
      return 2.0;
  }
}

int _ocrLayoutClamp(int value, int low, int high) {
  if (value < low) return low;
  if (value > high) return high;
  return value;
}

/// Converts and clamps the text zones to the native page-pixel boxes.
List<NativeLayoutBox> ocrLayoutNativeBoxes(
    Iterable<OcrLayoutBlock> blocks, int width, int height) {
  if (width <= 0 || height <= 0) return const <NativeLayoutBox>[];
  final out = <NativeLayoutBox>[];
  for (final block in blocks) {
    if (!ocrLayoutIsTextBlock(block) ||
        !block.left.isFinite ||
        !block.top.isFinite ||
        !block.right.isFinite ||
        !block.bottom.isFinite) {
      continue;
    }
    final x0 = _ocrLayoutClamp(block.left.floor(), 0, width - 1);
    final y0 = _ocrLayoutClamp(block.top.floor(), 0, height - 1);
    final x1 = _ocrLayoutClamp(block.right.ceil(), 0, width);
    final y1 = _ocrLayoutClamp(block.bottom.ceil(), 0, height);
    if (x1 > x0 && y1 > y0) {
      out.add(NativeLayoutBox(
          x0,
          y0,
          x1 - x0,
          y1 - y0,
          ocrLayoutMergePriority(block, width, height)));
    }
  }
  return out;
}

typedef _SetLayoutBoxesC = ffi.Int32 Function(
    ffi.Pointer<PdfoBoxNative>, ffi.Int32);
typedef _SetLayoutBoxesD = int Function(
    ffi.Pointer<PdfoBoxNative>, int);

/// Sets the optional PP-Layout coverage input. False means that the native
/// boundary is unavailable or refused the array; the caller keeps its fallback.
bool setNativeLayoutBoxes(List<NativeLayoutBox> boxes) {
  final scope = NativeBufferScope();
  try {
    final ffi.Pointer<PdfoBoxNative> nativeBoxes = boxes.isEmpty
        ? ffi.nullptr
        : scope.allocate<PdfoBoxNative>(nativeAllocationBytes(
            boxes.length, ffi.sizeOf<PdfoBoxNative>()));
    for (var i = 0; i < boxes.length; i++) {
      final box = nativeBoxes.elementAt(i).ref;
      final source = boxes[i];
      box.x = source.x;
      box.y = source.y;
      box.w = source.w;
      box.h = source.h;
      box.score = source.priority;
    }
    final rc = ffi.DynamicLibrary.process()
        .lookupFunction<_SetLayoutBoxesC, _SetLayoutBoxesD>(
            'pdfo_set_layout_boxes')(nativeBoxes, boxes.length);
    return rc == 0;
  } catch (_) {
    return false;
  } finally {
    scope.close();
  }
}

/// The optional ONNX Runtime session of PP-DocLayout-S.
class OcrLayoutRunner {
  OcrLayoutRunner._(this._ort, this._session, this._native, this._head);

  final OcrOrt _ort;
  final OrtModelSession _session;
  final _OcrLayoutNative _native;
  final int _head;
  bool _closed = false;

  factory OcrLayoutRunner.open(Uint8List model) {
    if (model.isEmpty) throw ArgumentError('the layout model is missing');
    final ort = OcrOrt.open();
    OrtModelSession? session;
    try {
      final native = _OcrLayoutNative.open();
      session = ort.sessionFromBytes(model);
      if (session.inputs.length != 2) {
        throw StateError('the layout graph answers ${session.inputs.length} '
            'inputs, 2 were wanted');
      }
      return OcrLayoutRunner._(ort, session, native, 0);
    } catch (_) {
      try {
        session?.close();
      } finally {
        ort.close();
      }
      rethrow;
    }
  }

  String get _error => _native.error;

  /// Runs layout on one packed RGB page and answers its text zones.
  List<OcrLayoutBlock> recognize(Uint8List rgb, int width, int height) {
    if (_closed) throw StateError('the layout runner is closed');
    if (width <= 0 || height <= 0) {
      throw ArgumentError('the RGB page dimensions are invalid');
    }
    final expected = nativeProduct(<int>[width, height, 3], 0x7fffffff);
    if (rgb.length != expected) {
      throw ArgumentError('the RGB page answers ${rgb.length} bytes for '
          '${width}x$height');
    }
    final scope = NativeBufferScope();
    try {
      final rgbP = scope.allocate<ffi.Uint8>(rgb.length);
      nativeView(rgbP, rgb.length, rgb.length).setAll(0, rgb);
      const chwLength = 3 * kOcrLayoutSide * kOcrLayoutSide;
      final chw = scope.allocate<ffi.Float>(nativeAllocationBytes(
          chwLength, ffi.sizeOf<ffi.Float>()));
      final scale = scope.allocate<ffi.Float>(
          nativeAllocationBytes(2, ffi.sizeOf<ffi.Float>()));
      final options = scope.allocate<PdfoLayoutOptionsNative>(
          ffi.sizeOf<PdfoLayoutOptionsNative>());
      var rc = _native._defaultOptions(options);
      if (rc != 0) {
        throw StateError('native layout defaults answered $rc: $_error');
      }
      rc = _native._preprocess(rgbP, width, height, 3, rgb.length, chw,
          chwLength, scale);
      if (rc != 0) {
        throw StateError('native layout preprocessing answered $rc: $_error');
      }
      final outputs = _session.runMulti(<OrtModelInputBuffer>[
        OrtModelInputBuffer(chw, chwLength,
            <int>[1, 3, kOcrLayoutSide, kOcrLayoutSide]),
        OrtModelInputBuffer(scale, 2, <int>[1, 2]),
      ], <int>[_head]);
      if (outputs.length != 1) {
        throw StateError('the layout graph answered ${outputs.length} outputs');
      }
      final raw = outputs[0].data;
      if (raw.length % 6 != 0) {
        throw StateError('the layout graph answered ${raw.length} floats');
      }
      final rawP = scope.allocate<ffi.Float>(nativeAllocationBytes(
          raw.length, ffi.sizeOf<ffi.Float>()));
      rawP.asTypedList(raw.length).setAll(0, raw);
      final needed = _native._parse(rawP, raw.length, width, height, options,
          ffi.nullptr, 0);
      if (needed < 0 || needed > kOcrLayoutMaxBlocks) {
        throw StateError('native layout parsing answered $needed: $_error');
      }
      if (needed == 0) return const <OcrLayoutBlock>[];
      final blocks = scope.allocate<PdfoLayoutBlockNative>(
          nativeAllocationBytes(
              needed, ffi.sizeOf<PdfoLayoutBlockNative>()));
      final written = _native._parse(rawP, raw.length, width, height, options,
          blocks, needed);
      if (written != needed) {
        throw StateError('native layout parsing answered $written instead of '
            '$needed: $_error');
      }
      return <OcrLayoutBlock>[
        for (var i = 0; i < needed; i++)
          () {
            final block = blocks.elementAt(i).ref;
            return OcrLayoutBlock(
              classId: block.classId,
              score: block.score,
              left: block.left,
              top: block.top,
              right: block.right,
              bottom: block.bottom,
            );
          }(),
      ];
    } finally {
      scope.close();
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    try {
      _session.close();
    } finally {
      _ort.close();
    }
  }
}
