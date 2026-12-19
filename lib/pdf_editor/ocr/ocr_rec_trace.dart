/* Lots 483-486: optional recognition diagnostics. The native core lends
   the crop metadata and the normalized CHW frame to this module. The
   trace is off by default; when enabled it writes cheap stage markers.
   A second opt-in hashes the exact frame bytes before the result goes
   to design-debug.log. It never changes preprocessing, inference or
   decoding, and no diagnostic exception crosses the FFI callback.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;

import 'package:crypto/crypto.dart' show sha256;
import 'package:lestang_outils/core/design_log.dart' show designDebugLog;
import 'package:lestang_outils/core/native_buffer.dart'
    show nativeProduct, nativeView;

/* lot 495: the optional hash never turns a malformed frame into an
   unbounded typed view. The byte product is bounded by kOcrRecTraceMaxBytes. */
const int kOcrRecTraceMaxBytes = 256 << 20;

/// The exact CHW byte count, checked before any pointer view is built.
int ocrRecFrameByteCount(int recW, int recH) =>
    nativeProduct([3, recW, recH, 4], kOcrRecTraceMaxBytes);

/* PdfoRecTrace of the C header: six int32 fields, in ABI order. */
final class PdfoRecTraceNative extends ffi.Struct {
  @ffi.Int32()
  external int x;

  @ffi.Int32()
  external int y;

  @ffi.Int32()
  external int w;

  @ffi.Int32()
  external int h;

  @ffi.Int32()
  external int attempt;

  @ffi.Int32()
  external int fallback;
}

bool _ocrRecTraceEnabled = false;
bool _ocrRecTraceHashEnabled = false;

void setOcrRecTraceEnabled(bool enabled) {
  _ocrRecTraceEnabled = enabled;
  if (!enabled) _ocrRecTraceHashEnabled = false;
}

/* Lot 486: the frame hash is a second opt-in. The cheap markers must
   stay usable without walking the CHW bytes. The measured VM named
   TypedListBase.setRange, which the crypto chunk copy also uses. */
void setOcrRecTraceHashEnabled(bool enabled) {
  _ocrRecTraceHashEnabled = enabled && _ocrRecTraceEnabled;
}

/* Lot 484: stage markers localize a timeout before the first hash. */
void traceOcrStage(
    String stage, String phase, int w, int h, int code) {
  if (!_ocrRecTraceEnabled) return;
  try {
    designDebugLog('ocr stage trace: stage=$stage phase=$phase '
        'size=${w}x$h code=$code');
  } catch (e) {
    try {
      designDebugLog('ocr stage trace refused: $e');
    } catch (_) {
      /* diagnostics never cross the callback */
    }
  }
}

/* The begin line deliberately does not hash: it must stay cheap and
   identify the crop while its inference is still running. */
void traceOcrRecBegin(
    ffi.Pointer<PdfoRecTraceNative> trace, int recW, int recH) {
  if (!_ocrRecTraceEnabled) return;
  try {
    final t = trace.ref;
    designDebugLog(
        'ocr rec begin: box=${t.x},${t.y},${t.w},${t.h} '
        'recW=$recW recH=$recH attempt=${t.attempt} '
        'fallback=${t.fallback}');
  } catch (e) {
    try {
      designDebugLog('ocr rec trace refused: $e');
    } catch (_) {
      /* diagnostics never cross the callback */
    }
  }
}

void traceOcrRec(
    ffi.Pointer<PdfoRecTraceNative> trace,
    ffi.Pointer<ffi.Float> chw,
    int recW,
    int recH,
    int code,
    int steps,
    int classes,
    int length) {
  if (!_ocrRecTraceEnabled) return;
  try {
    final t = trace.ref;
    final hash = _ocrRecTraceHashEnabled
        ? _hashOcrRecFrame(chw, recW, recH)
        : 'off';
    designDebugLog(
        'ocr rec trace: box=${t.x},${t.y},${t.w},${t.h} '
        'recW=$recW recH=$recH code=$code steps=$steps '
        'classes=$classes length=$length attempt=${t.attempt} '
        'fallback=${t.fallback} hash=$hash');
  } catch (e) {
    try {
      designDebugLog('ocr rec trace refused: $e');
    } catch (_) {
      /* diagnostics never cross the callback */
    }
  }
}

String _hashOcrRecFrame(
    ffi.Pointer<ffi.Float> chw, int recW, int recH) {
  final count = ocrRecFrameByteCount(recW, recH);
  final bytes = nativeView(chw.cast<ffi.Uint8>(), count, count);
  return sha256.convert(bytes).toString();
}
