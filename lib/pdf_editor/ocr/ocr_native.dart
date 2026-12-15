/* Lot 403: the FFI binding of the native OCR core ( lot 402 ): the
   exports of native/pdf_ocr/pdf_ocr_native.cpp, linked into the
   runner ( see windows/runner/CMakeLists.txt and
   linux/runner/CMakeLists.txt ), resolved on
   DynamicLibrary.process() the way the cryptography of
   crypt_primitives_native.dart walks. The core answers the whole
   pipeline ( the det prep, the det post, the band splitter, the
   rec prep, the argmax, the CTC greedy decode and the yml
   dictionary ) and the onnxruntime rides the two callbacks: the
   sessions of ocr_onnx.dart answer them, the core never links the
   runtime itself. nativeRecognizeWords() answers null when the
   symbol is absent ( the CI runner, the web target ): the worker
   refuses its build, the pure Dart twins of the lots 335-399 are
   gone. No allocation crosses the boundary: every call hands its
   input and output buffers, the malloc of package:ffi carries
   them, and a callback never throws ( a Dart exception never
   crosses the FFI boundary, the trampolines answer a code ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert' show utf8;
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Float32List, Uint8List;

import 'package:ffi/ffi.dart' show malloc;

/* PdfoBox of the C header: int x, y, w, h then double score, the
   dart:ffi struct walks the layout of the C ABI */
final class PdfoBoxNative extends ffi.Struct {
  @ffi.Int32()
  external int x;

  @ffi.Int32()
  external int y;

  @ffi.Int32()
  external int w;

  @ffi.Int32()
  external int h;

  @ffi.Double()
  external double score;
}

/* PdfoWord of the C header: the box in the coordinates of the
   page, the mean confidence of its steps and the bytes of its
   text inside the text buffer */
final class PdfoWordNative extends ffi.Struct {
  @ffi.Int32()
  external int x;

  @ffi.Int32()
  external int y;

  @ffi.Int32()
  external int w;

  @ffi.Int32()
  external int h;

  @ffi.Double()
  external double score;

  @ffi.Int32()
  external int textOff;

  @ffi.Int32()
  external int textLen;
}

/* int f(void* ctx, const float* chw, int w, int h, float* out,
   int outCap, int* outW, int* outH) */
typedef PdfoDetFnC = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Float>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef PdfoDetFnD = int Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    int,
    int,
    ffi.Pointer<ffi.Float>,
    int,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);

/* int f(void* ctx, const float* chw, int w, int h, float* out,
   int outCap, int* steps, int* classes) */
typedef PdfoRecFnC = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Float>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef PdfoRecFnD = int Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    int,
    int,
    ffi.Pointer<ffi.Float>,
    int,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);

/* int pdfo_recognize_rgb(const uint8_t* rgb, int w, int h,
   const char* yml, PdfoDetFn det, void* detCtx, PdfoRecFn rec,
   void* recCtx, PdfoWord* words, int wordsCap, char* textBuf,
   int textCap, int* wordsNeeded, int* textNeeded) */
typedef PdfoRecognizeC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.Pointer<ffi.NativeFunction<PdfoDetFnC>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.NativeFunction<PdfoRecFnC>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<PdfoWordNative>,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef PdfoRecognizeD = int Function(
    ffi.Pointer<ffi.Uint8>,
    int,
    int,
    ffi.Pointer<ffi.Uint8>,
    ffi.Pointer<ffi.NativeFunction<PdfoDetFnC>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.NativeFunction<PdfoRecFnC>>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<PdfoWordNative>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);

/// The logits of one recognition frame, row major
/// [steps][classes].
typedef RecOut = ({Float32List data, int steps, int classes});

/// The synchronous inference of the two models, the callbacks the
/// native core calls mid-pipeline: the detection answers the
/// probability map of its input, the recognition answers the
/// logits of its frame. The sessions of ocr_onnx.dart implement
/// it, a callback never awaits.
abstract class OcrNativeInference {
  /// The probability map of the detection model over [chw] shaped
  /// [1, 3, h, w], row major [h][w].
  Float32List detSync(Float32List chw, int w, int h);

  /// The logits of the recognition model over [chw] shaped
  /// [1, 3, h, w].
  RecOut recSync(Float32List chw, int w, int h);
}

/// One recognized word of the native core: the decoded text, the
/// mean confidence of its steps and its box in the coordinates of
/// the page.
typedef NativeOcrWord
    = ({String text, double score, int x, int y, int w, int h});

/// The whole native pipeline as a closure over the resolved
/// symbol.
typedef NativeRecognizeFn = List<NativeOcrWord> Function(
    Uint8List rgb, int width, int height, String yml,
    OcrNativeInference infer);

/* the generous first buffers: the core answers -1 when they fall
   short, the counts of the refusal size the retry ( a page of
   text never approaches the caps, the pipeline walks once ) */
const int kNativeWordsCap = 8192;
const int kNativeTextCap = 1 << 20;

/* the ctx the core hands back to the callbacks: the sentinel of
   the inference of ONE call, the worker walks one recognize at a
   time */
final ffi.Pointer<ffi.Void> _ctxSlot =
    malloc<ffi.Uint8>().cast<ffi.Void>();
final Map<int, OcrNativeInference> _inferByCtx =
    <int, OcrNativeInference>{};

int _detTrampoline(
    ffi.Pointer<ffi.Void> ctx,
    ffi.Pointer<ffi.Float> chw,
    int w,
    int h,
    ffi.Pointer<ffi.Float> out,
    int outCap,
    ffi.Pointer<ffi.Int32> outW,
    ffi.Pointer<ffi.Int32> outH) {
  final infer = _inferByCtx[ctx.address];
  if (infer == null) return -2;
  try {
    if (w <= 0 || h <= 0 || outCap < w * h) return -1;
    final prob = infer.detSync(chw.asTypedList(3 * w * h), w, h);
    if (prob.length != w * h) return -1;
    out.asTypedList(w * h).setAll(0, prob);
    outW.value = w;
    outH.value = h;
    return 0;
  } catch (_) {
    /* a Dart exception never crosses the FFI boundary */
    return -3;
  }
}

int _recTrampoline(
    ffi.Pointer<ffi.Void> ctx,
    ffi.Pointer<ffi.Float> chw,
    int w,
    int h,
    ffi.Pointer<ffi.Float> out,
    int outCap,
    ffi.Pointer<ffi.Int32> steps,
    ffi.Pointer<ffi.Int32> classes) {
  final infer = _inferByCtx[ctx.address];
  if (infer == null) return -2;
  try {
    final r = infer.recSync(chw.asTypedList(3 * w * h), w, h);
    final n = r.steps * r.classes;
    if (r.steps <= 0 || r.classes <= 0 || r.data.length < n) {
      return -1;
    }
    if (outCap < n) return -1;
    out.asTypedList(n).setAll(0, r.data);
    steps.value = r.steps;
    classes.value = r.classes;
    return 0;
  } catch (_) {
    return -3;
  }
}

NativeRecognizeFn? _recognizeCache;
bool _recognizeDone = false;

/// Resolves the native OCR core on the process library. Null
/// when the symbol is absent ( the CI runner, the web target ):
/// the worker then refuses its build.
NativeRecognizeFn? nativeRecognizeWords() {
  if (!_recognizeDone) {
    _recognizeDone = true;
    _recognizeCache = _lookupRecognize();
  }
  return _recognizeCache;
}

NativeRecognizeFn? _lookupRecognize() {
  try {
    final lib = ffi.DynamicLibrary.process();
    final call = lib
        .lookupFunction<PdfoRecognizeC, PdfoRecognizeD>('pdfo_recognize_rgb');
    final detFn =
        ffi.Pointer.fromFunction<PdfoDetFnC>(_detTrampoline, -3);
    final recFn =
        ffi.Pointer.fromFunction<PdfoRecFnC>(_recTrampoline, -3);
    return (Uint8List rgb, int width, int height, String yml,
        OcrNativeInference infer) {
      if (width <= 0 || height <= 0 ||
          rgb.length != width * height * 3) {
        throw ArgumentError('the page answers ${width}x$height for '
            '${rgb.length} rgb bytes');
      }
      final rgbP = malloc<ffi.Uint8>(rgb.length);
      final ymlBytes = utf8.encode(yml);
      final ymlP = malloc<ffi.Uint8>(ymlBytes.length + 1);
      final wordsNeededP = malloc<ffi.Int32>();
      final textNeededP = malloc<ffi.Int32>();
      var wordsP = malloc<PdfoWordNative>(kNativeWordsCap);
      var textP = malloc<ffi.Uint8>(kNativeTextCap);
      try {
        rgbP.asTypedList(rgb.length).setAll(0, rgb);
        ymlP.asTypedList(ymlBytes.length + 1).setAll(0, ymlBytes);
        /* the NUL closes the yml, the C parser walks a c string */
        ymlP[ymlBytes.length] = 0;
        wordsNeededP.value = 0;
        textNeededP.value = 0;
        _inferByCtx[_ctxSlot.address] = infer;
        var capWords = kNativeWordsCap;
        var capText = kNativeTextCap;
        var rc = call(rgbP, width, height, ymlP, detFn, _ctxSlot,
            recFn, _ctxSlot, wordsP, capWords, textP, capText,
            wordsNeededP, textNeededP);
        if (rc == -1) {
          /* the caps fell short, the counts of the refusal size
             the retry, the pipeline walks a second time */
          final needWords = wordsNeededP.value;
          final needText = textNeededP.value;
          malloc.free(wordsP);
          malloc.free(textP);
          capWords = needWords > 0 ? needWords : 1;
          capText = needText > 0 ? needText : 1;
          wordsP = malloc<PdfoWordNative>(capWords);
          textP = malloc<ffi.Uint8>(capText);
          rc = call(rgbP, width, height, ymlP, detFn, _ctxSlot,
              recFn, _ctxSlot, wordsP, capWords, textP, capText,
              wordsNeededP, textNeededP);
        }
        if (rc < 0) {
          throw StateError('the native OCR core answered $rc');
        }
        final textView = textP.asTypedList(capText);
        final out = <NativeOcrWord>[];
        for (var i = 0; i < rc; i++) {
          final wp = wordsP.elementAt(i).ref;
          final off = wp.textOff;
          final len = wp.textLen;
          if (off < 0 || len < 0 || off + len > capText) {
            throw StateError('the native word $i answers the bytes '
                '$off+$len of a text buffer of $capText');
          }
          out.add((
            text: utf8.decode(textView.sublist(off, off + len)),
            score: wp.score,
            x: wp.x,
            y: wp.y,
            w: wp.w,
            h: wp.h,
          ));
        }
        return out;
      } finally {
        _inferByCtx.remove(_ctxSlot.address);
        malloc.free(rgbP);
        malloc.free(ymlP);
        malloc.free(wordsNeededP);
        malloc.free(textNeededP);
        malloc.free(wordsP);
        malloc.free(textP);
      }
    };
  } catch (_) {
    /* the CI runner carries no native OCR: the worker refuses */
    return null;
  }
}
