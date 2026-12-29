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
   gone. Lot 481: the input stays in the native memory of the core
   and every output is BORROWED from the runtime, so no Float32List
   copy crosses the boundary. The session keeps each output alive
   until the next inference or the end of the page, and a callback
   never throws ( a Dart exception never crosses the FFI boundary,
   the trampolines answer a code ).
    */
import 'dart:convert' show utf8;
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:ffi/ffi.dart' show malloc;
import 'package:lestang_outils/core/design_log.dart' show designDebugLog;
import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeAllocationBytes, nativeCapacity, nativeCount,
    nativeProduct,
    nativeView;

import 'ocr_rec_trace.dart'
    show PdfoRecTraceNative, traceOcrRec, traceOcrRecBegin, traceOcrStage;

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

/// Layout of PdfoPageTiming in pdf_ocr_native.h. All durations are microseconds.
final class PdfoPageTimingNative extends ffi.Struct {
  @ffi.Int64()
  external int totalUs;
  @ffi.Int64()
  external int dictionaryUs;
  @ffi.Int64()
  external int detectionPreprocessUs;
  @ffi.Int64()
  external int detectionInferenceUs;
  @ffi.Int64()
  external int detectionPostprocessUs;
  @ffi.Int64()
  external int recognitionPreprocessUs;
  @ffi.Int64()
  external int recognitionInferenceUs;
  @ffi.Int64()
  external int recognitionDecodeUs;
  @ffi.Int64()
  external int outputUs;
  @ffi.Int32()
  external int detectionTiles;
  @ffi.Int32()
  external int detectionBoxes;
  @ffi.Int32()
  external int recognitionFrames;
  @ffi.Int32()
  external int recognitionFallbacks;
  @ffi.Int32()
  external int words;
  @ffi.Int32()
  external int status;
}

/* int f(void* ctx, const float* chw, int w, int h,
   const float** out, int* outLength, int* outW, int* outH) */
typedef PdfoDetFnC = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Pointer<ffi.Float>>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef PdfoDetFnD = int Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    int,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Float>>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);

/* int f(void* ctx, const float* chw, int w, int h,
   const float** out, int* outLength, int* steps, int* classes,
   const PdfoRecTrace* trace) */
typedef PdfoRecFnC = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Pointer<ffi.Float>>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<PdfoRecTraceNative>);
typedef PdfoRecFnD = int Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Float>,
    int,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Float>>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<PdfoRecTraceNative>);

/* int pdfo_recognize_rgb_ex(const uint8_t* rgb, int w, int h,
   int rgbCap, const char* yml, int ymlCap, PdfoDetFn det, void* detCtx,
   PdfoRecFn rec, void* recCtx, PdfoWord* words, int wordsCap,
   char* textBuf, int textCap, int* wordsNeeded, int* textNeeded).
   Lot 497: rgbCap and ymlCap are bytes; ymlCap includes the NUL. */
typedef PdfoRecognizeC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.Int32,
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
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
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

/// The probability map lent by the detection session.
typedef DetOut = ({ffi.Pointer<ffi.Float> data, int length});

/// The logits of one recognition frame, row major [steps][classes],
/// lent by the recognition session.
typedef RecOut = ({
  ffi.Pointer<ffi.Float> data,
  int length,
  int steps,
  int classes,
});

/// The synchronous inference of the two models, the callbacks the
/// native core calls mid-pipeline: the detection answers the
/// probability map of its input, the recognition answers the
/// logits of its frame. The sessions of ocr_onnx.dart implement
/// it, a callback never awaits. Every output is borrowed and stays
/// valid until releaseOutputs or the next inference.
abstract class OcrNativeInference {
  /// The probability map of the detection model over the 3 * h * w
  /// floats [chw] shaped [1, 3, h, w], row major [h][w]. Lot 479:
  /// the input arrives as the POINTER the core holds. Lot 481: the
  /// output leaves as the pointer of the runtime, without a copy.
  DetOut detSync(ffi.Pointer<ffi.Float> chw, int w, int h);

  /// The logits of the recognition model over the 3 * h * w floats
  /// [chw] shaped [1, 3, h, w], with their real steps and classes.
  RecOut recSync(ffi.Pointer<ffi.Float> chw, int w, int h);

  /// Releases every output lent by the two sessions.
  void releaseOutputs();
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
/* lot 495: only a malformed native count approaches these ceilings.
   Normal pages keep the first buffers above; the retry can never turn
   a corrupted count into an unbounded allocation. */
const int kNativeWordsMaxCap = 1 << 20;
const int kNativeTextMaxCap = 64 << 20;

/* the ctx the core hands back to the callbacks: the sentinel of
   the inference of ONE call, the worker walks one recognize at a
   time */
final ffi.Pointer<ffi.Void> _ctxSlot =
    malloc<ffi.Uint8>().cast<ffi.Void>();
final Map<int, OcrNativeInference> _inferByCtx =
    <int, OcrNativeInference>{};

/* lot 476: the reason of the last refusal of a callback. A trampoline
   can only answer a code, and a bare -3 hid the whole measure of the
   probe: the exception text lands here, in the design log, and inside
   the StateError the caller reports, so the report of a page says WHY
   the models refused and never only that they did. */
String? _lastInferError;

int _detTrampoline(
    ffi.Pointer<ffi.Void> ctx,
    ffi.Pointer<ffi.Float> chw,
    int w,
    int h,
    ffi.Pointer<ffi.Pointer<ffi.Float>> out,
    ffi.Pointer<ffi.Int32> outLength,
    ffi.Pointer<ffi.Int32> outW,
    ffi.Pointer<ffi.Int32> outH) {
  traceOcrStage('det', 'begin', w, h, 0);
  final infer = _inferByCtx[ctx.address];
  if (infer == null) {
    traceOcrStage('det', 'end', w, h, -2);
    return -2;
  }
  try {
    if (w <= 0 || h <= 0) {
      traceOcrStage('det', 'end', w, h, -1);
      return -1;
    }
    final prob = infer.detSync(chw, w, h);
    final expected = nativeProduct([w, h], 0x7fffffff);
    if (prob.length != expected || prob.data == ffi.nullptr) {
      traceOcrStage('det', 'end', w, h, -1);
      return -1;
    }
    out.value = prob.data;
    outLength.value = prob.length;
    outW.value = w;
    outH.value = h;
    traceOcrStage('det', 'end', w, h, 0);
    return 0;
  } catch (e) {
    /* a Dart exception never crosses the FFI boundary, the code -3
       answers instead and the text of the exception reaches the log
       and the caller ( lot 476, the first run of the probe ) */
    _lastInferError = 'detector ${w}x$h: $e';
    designDebugLog('ocr native: the $_lastInferError');
    traceOcrStage('det', 'end', w, h, -3);
    return -3;
  }
}

int _recTrampoline(
    ffi.Pointer<ffi.Void> ctx,
    ffi.Pointer<ffi.Float> chw,
    int w,
    int h,
    ffi.Pointer<ffi.Pointer<ffi.Float>> out,
    ffi.Pointer<ffi.Int32> outLength,
    ffi.Pointer<ffi.Int32> steps,
    ffi.Pointer<ffi.Int32> classes,
    ffi.Pointer<PdfoRecTraceNative> trace) {
  traceOcrRecBegin(trace, w, h);
  final infer = _inferByCtx[ctx.address];
  if (infer == null) {
    traceOcrRec(trace, chw, w, h, -2, 0, 0, 0);
    return -2;
  }
  try {
    final r = infer.recSync(chw, w, h);
    traceOcrStage('rec', 'return', w, h, 0);
    var n = -1;
    if (r.steps > 0 && r.classes > 0) {
      try {
        n = nativeProduct([r.steps, r.classes], 0x7fffffff);
      } catch (_) {
        /* the malformed answer below keeps the -6 contract */
      }
    }
    if (r.steps <= 0 ||
        r.classes <= 0 ||
        n < 0 ||
        r.length != n ||
        r.data == ffi.nullptr) {
      /* -1 is reserved for the short output buffers of the native
         call. A malformed tensor answers -6 and says what was wrong,
         instead of disappearing into the old 320 fallback ( lot 482 ). */
      _lastInferError = 'reader ${w}x$h: malformed output '
          'steps=${r.steps} classes=${r.classes} length=${r.length} '
          'null=${r.data == ffi.nullptr}';
      designDebugLog('ocr native: the $_lastInferError');
      traceOcrRec(
          trace, chw, w, h, -6, r.steps, r.classes, r.length);
      return -6;
    }
    out.value = r.data;
    outLength.value = r.length;
    steps.value = r.steps;
    classes.value = r.classes;
    traceOcrRec(trace, chw, w, h, 0, r.steps, r.classes, r.length);
    return 0;
  } catch (e) {
    _lastInferError = 'reader ${w}x$h: $e';
    designDebugLog('ocr native: the $_lastInferError');
    traceOcrRec(trace, chw, w, h, -3, 0, 0, 0);
    return -3;
  }
}

typedef _LastErrorC = ffi.Pointer<ffi.Char> Function();
typedef _LastErrorD = ffi.Pointer<ffi.Char> Function();

/* lot 492: the reason of the last refusal of the calling thread, in
   the fixed buffer of the core. Never null, never freed, valid until
   the next export of the same thread: read it before any other call. */
String _coreLastError() {
  try {
    final p = ffi.DynamicLibrary.process()
        .lookupFunction<_LastErrorC, _LastErrorD>('pdfo_last_error')();
    if (p == ffi.nullptr) return '';
    final bytes = p.cast<ffi.Uint8>();
    var n = 0;
    while (n < 160 && bytes[n] != 0) {
      n++;
    }
    return n == 0 ? '' : utf8.decode(nativeView(bytes, n, 160));
  } catch (_) {
    return '';
  }
}

String _coreDetail() {
  final e = _coreLastError();
  return e.isEmpty ? '' : ': $e';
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
        .lookupFunction<PdfoRecognizeC, PdfoRecognizeD>('pdfo_recognize_rgb_ex');
    final detFn =
        ffi.Pointer.fromFunction<PdfoDetFnC>(_detTrampoline, -3);
    final recFn =
        ffi.Pointer.fromFunction<PdfoRecFnC>(_recTrampoline, -3);
    return (Uint8List rgb, int width, int height, String yml,
        OcrNativeInference infer) {
      traceOcrStage('page', 'begin', width, height, 0);
      /* lot 495: the scope exists before the FIRST allocation. An
         allocation failure releases every earlier buffer, and replace
         forgets the old retry buffer before allocating its successor. */
      final scope = NativeBufferScope();
      var active = false;
      try {
        if (width <= 0 || height <= 0) {
          throw ArgumentError('the page answers ${width}x$height');
        }
        final rgbBytes = nativeProduct([width, height, 3], 0x7fffffff);
        if (rgb.length != rgbBytes) {
          throw ArgumentError('the page answers ${width}x$height for '
              '${rgb.length} rgb bytes, $rgbBytes were wanted');
        }
        final rgbP = scope.allocate<ffi.Uint8>(rgb.length);
        final ymlBytes = utf8.encode(yml);
        final ymlP = scope.allocate<ffi.Uint8>(ymlBytes.length + 1);
        final wordsNeededP = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
        final textNeededP = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
        var wordsP = scope.allocate<PdfoWordNative>(nativeAllocationBytes(
          kNativeWordsCap, ffi.sizeOf<PdfoWordNative>()));
        var textP = scope.allocate<ffi.Uint8>(kNativeTextCap);
        rgbP.asTypedList(rgb.length).setAll(0, rgb);
        ymlP.asTypedList(ymlBytes.length + 1).setAll(0, ymlBytes);
        /* the NUL closes the yml, the C parser walks a c string */
        ymlP[ymlBytes.length] = 0;
        wordsNeededP.value = 0;
        textNeededP.value = 0;
        _inferByCtx[_ctxSlot.address] = infer;
        active = true;
        /* the refusal of THIS page, never the one of the page before */
        _lastInferError = null;
        var capWords = kNativeWordsCap;
        var capText = kNativeTextCap;
        var rc = call(rgbP, width, height, rgb.length, ymlP,
            ymlBytes.length + 1, detFn, _ctxSlot,
            recFn, _ctxSlot, wordsP, capWords, textP, capText,
            wordsNeededP, textNeededP);
        traceOcrStage('page', 'return', width, height, rc);
        if (rc == -1) {
          /* Only short output buffers answer -1. The core maps a
             callback -1 to -6 ( lot 482 ), so an inference error can
             never trigger this retry. The counts size the second walk
             and nativeCapacity refuses a corrupted huge count. */
          capWords = nativeCapacity(
              wordsNeededP.value, kNativeWordsMaxCap);
          capText = nativeCapacity(textNeededP.value, kNativeTextMaxCap);
          wordsP = scope.replace(wordsP, nativeAllocationBytes(
          capWords, ffi.sizeOf<PdfoWordNative>()));
          textP = scope.replace(textP, capText);
          traceOcrStage('page', 'retry', width, height, rc);
          rc = call(rgbP, width, height, rgb.length, ymlP,
              ymlBytes.length + 1, detFn, _ctxSlot,
              recFn, _ctxSlot, wordsP, capWords, textP, capText,
              wordsNeededP, textNeededP);
          traceOcrStage('page', 'return', width, height, rc);
        }
        if (rc < 0) {
          throw StateError('the native OCR core answered $rc'
              '${_lastInferError == null ? '' : ': $_lastInferError'}'
              '${_coreDetail()}');
        }
        /* lot 492: the core caps its answer at the capacity and answers
           -1 when the buffer is short. Dart verifies it all the same
           ( defense in depth ): a count above the allocation would read
           past the buffer, on the retry path too, where capWords is the
           needWords of the first walk. */
        nativeCount(rc, capWords);
        final out = <NativeOcrWord>[];
        for (var i = 0; i < rc; i++) {
          final wp = wordsP.elementAt(i).ref;
          final off = wp.textOff;
          final len = wp.textLen;
          if (off < 0 || len < 0 || len > capText ||
              off > capText - len) {
            throw StateError('the native word $i answers the bytes '
                '$off+$len of a text buffer of $capText');
          }
          final bytes = nativeView(textP, off + len, capText);
          out.add((
            text: utf8.decode(bytes.sublist(off, off + len)),
            score: wp.score,
            x: wp.x,
            y: wp.y,
            w: wp.w,
            h: wp.h,
          ));
        }
        return out;
      } finally {
        if (active) {
          try {
            infer.releaseOutputs();
          } catch (e) {
            /* a release failure must not hide the words of the page */
            designDebugLog('ocr native: the output release answered $e');
          }
          _inferByCtx.remove(_ctxSlot.address);
        }
        scope.close();
      }
    };
  } catch (_) {
    /* the CI runner carries no native OCR: the worker refuses */
    return null;
  }
}

/* lot 476: the cap of ONE inference of the detector, the one lever
   the measure of a page needed ( see pdfo_set_det_cap of the C
   header ). The probe of ocr_probe.dart pins it in the worker it
   spawns, the app never calls the setter: the default of the core,
   the 1568 of the tiles of the lot 424, answers every click. */
typedef _DetCapC = ffi.Void Function(ffi.Int32);
typedef _DetCapD = void Function(int);

bool? _detCapReady;

/// Pins the cap of the detector of the native core, in pixels of one
/// inference, and answers false when the symbol is absent ( the CI
/// runner, the web target ) so the caller keeps the default of the
/// core instead of guessing at it.
bool setNativeDetCap(int cap) {
  if (_detCapReady == false) return false;
  try {
    ffi.DynamicLibrary.process()
        .lookupFunction<_DetCapC, _DetCapD>('pdfo_set_det_cap')(cap);
    _detCapReady = true;
    return true;
  } catch (_) {
    _detCapReady = false;
    return false;
  }
}

/* The physical dimensions of the page currently decoded. The symbol is
   optional on targets without the native OCR core. */
typedef _SetPageGeometryC = ffi.Void Function(ffi.Double, ffi.Double);
typedef _SetPageGeometryD = void Function(double, double);
bool? _pageGeometryReady;

bool setNativePageGeometry(double widthPt, double heightPt) {
  if (_pageGeometryReady == false) return false;
  try {
    ffi.DynamicLibrary.process()
        .lookupFunction<_SetPageGeometryC, _SetPageGeometryD>(
            'pdfo_set_page_geometry')(widthPt, heightPt);
    _pageGeometryReady = true;
    return true;
  } catch (_) {
    _pageGeometryReady = false;
    return false;
  }
}

/* Optional per-page native timing. The symbols are absent on targets that do
   not link the OCR core; both functions fail closed and leave the page result
   untouched. */
typedef _SetPageTimingC = ffi.Void Function(ffi.Int32);
typedef _SetPageTimingD = void Function(int);
typedef _LastPageTimingC = ffi.Int32 Function(
    ffi.Pointer<PdfoPageTimingNative>);
typedef _LastPageTimingD = int Function(
    ffi.Pointer<PdfoPageTimingNative>);

bool setNativePageTimingEnabled(bool enabled) {
  try {
    ffi.DynamicLibrary.process()
        .lookupFunction<_SetPageTimingC, _SetPageTimingD>(
            'pdfo_set_page_timing_enabled')(enabled ? 1 : 0);
    return true;
  } catch (_) {
    return false;
  }
}

/// Copies the last native snapshot without copying any recognised text.
Map<String, dynamic>? nativePageTiming() {
  try {
    final scope = NativeBufferScope();
    try {
      final p = scope.allocate<PdfoPageTimingNative>(
          ffi.sizeOf<PdfoPageTimingNative>());
      final rc = ffi.DynamicLibrary.process()
          .lookupFunction<_LastPageTimingC, _LastPageTimingD>(
              'pdfo_last_page_timing')(p);
      if (rc != 1) return null;
      final v = p.ref;
      return <String, dynamic>{
        'totalUs': v.totalUs,
        'dictionaryUs': v.dictionaryUs,
        'detectionPreprocessUs': v.detectionPreprocessUs,
        'detectionInferenceUs': v.detectionInferenceUs,
        'detectionPostprocessUs': v.detectionPostprocessUs,
        'recognitionPreprocessUs': v.recognitionPreprocessUs,
        'recognitionInferenceUs': v.recognitionInferenceUs,
        'recognitionDecodeUs': v.recognitionDecodeUs,
        'outputUs': v.outputUs,
        'detectionTiles': v.detectionTiles,
        'detectionBoxes': v.detectionBoxes,
        'recognitionFrames': v.recognitionFrames,
        'recognitionFallbacks': v.recognitionFallbacks,
        'words': v.words,
        'status': v.status,
      };
    } finally {
      scope.close();
    }
  } catch (_) {
    return null;
  }
}
