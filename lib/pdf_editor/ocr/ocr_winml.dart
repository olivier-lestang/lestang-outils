/* Lot 613: the thin Dart bridge of the native Windows ML backend.
   The OCR core and its preprocessing stay unchanged. The worker opts in
   with OCR_WINML=1; without it, OcrOnnxRunner remains the default. */
import 'dart:convert' show jsonDecode, utf8;
import 'dart:ffi' as ffi;
import 'dart:typed_data' show Uint8List;

import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeProduct, nativeView;

import 'ocr_native.dart' show DetOut, OcrNativeInference, RecOut;

const int kWinmlMaxTensorBytes = 512 << 20;

typedef _CreateC = ffi.Pointer<ffi.Void> Function(
    ffi.Pointer<ffi.Uint8>, ffi.Int32, ffi.Pointer<ffi.Uint8>, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.Int32);
typedef _CreateD = ffi.Pointer<ffi.Void> Function(
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int);
typedef _CreateBenchmarkC = ffi.Pointer<ffi.Void> Function(
    ffi.Pointer<ffi.Uint8>, ffi.Int32, ffi.Pointer<ffi.Uint8>, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.Int32, ffi.Int32);
typedef _CreateBenchmarkD = ffi.Pointer<ffi.Void> Function(
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, int);
typedef _ProviderInfoC = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Char>, ffi.Int32);
typedef _ProviderInfoD = int Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Char>, int);
typedef _DestroyC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _DestroyD = void Function(ffi.Pointer<ffi.Void>);
typedef _DetC = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Float>, ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Pointer<ffi.Float>>, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>, ffi.Pointer<ffi.Int32>);
typedef _DetD = int Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Float>, int, int,
    ffi.Pointer<ffi.Pointer<ffi.Float>>, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>, ffi.Pointer<ffi.Int32>);
typedef _RecC = ffi.Int32 Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Float>, ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Pointer<ffi.Float>>, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>, ffi.Pointer<ffi.Int32>);
typedef _RecD = int Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Float>, int, int,
    ffi.Pointer<ffi.Pointer<ffi.Float>>, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>, ffi.Pointer<ffi.Int32>);
typedef _ReleaseC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _ReleaseD = void Function(ffi.Pointer<ffi.Void>);
typedef _LastErrorC = ffi.Pointer<ffi.Char> Function();
typedef _LastErrorD = ffi.Pointer<ffi.Char> Function();

class _WinmlApi {
  _WinmlApi._(ffi.DynamicLibrary library) {
    create = library.lookupFunction<_CreateC, _CreateD>('pdfo_winml_create');
    try {
      createBenchmark = library.lookupFunction<_CreateBenchmarkC,
          _CreateBenchmarkD>('pdfo_winml_create_benchmark');
      providerInfo = library.lookupFunction<_ProviderInfoC, _ProviderInfoD>(
          'pdfo_winml_provider_info');
    } catch (_) {
      /* Older diagnostic libraries keep the production CPU entry point. */
      createBenchmark = null;
      providerInfo = null;
    }
    destroy =
        library.lookupFunction<_DestroyC, _DestroyD>('pdfo_winml_destroy');
    det = library.lookupFunction<_DetC, _DetD>('pdfo_winml_det');
    rec = library.lookupFunction<_RecC, _RecD>('pdfo_winml_rec');
    releaseOutputs = library.lookupFunction<_ReleaseC, _ReleaseD>(
        'pdfo_winml_release_outputs');
    lastError =
        library.lookupFunction<_LastErrorC, _LastErrorD>(
            'pdfo_winml_last_error');
  }

  late final _CreateD create;
  _CreateBenchmarkD? createBenchmark;
  _ProviderInfoD? providerInfo;
  late final _DestroyD destroy;
  late final _DetD det;
  late final _RecD rec;
  late final _ReleaseD releaseOutputs;
  late final _LastErrorD lastError;
}

String _errorOf(_WinmlApi api) {
  final pointer = api.lastError();
  if (pointer == ffi.nullptr) return 'unknown Windows ML error';
  final bytes = pointer.cast<ffi.Uint8>();
  var length = 0;
  while (length < 1024 && bytes[length] != 0) {
    length++;
  }
  if (length == 0) return 'unknown Windows ML error';
  return utf8.decode(nativeView(bytes, length, 1024));
}

/// The OcrNativeInference backed by the native Windows ML sessions.
class OcrWinmlRunner implements OcrNativeInference {
  OcrWinmlRunner._(this._api, this._session);

  final _WinmlApi _api;
  final ffi.Pointer<ffi.Void> _session;
  bool _closed = false;

  factory OcrWinmlRunner.open(
      {required Uint8List detModel,
      required Uint8List recModel,
      required int recClasses,
      String providerName = 'cpu',
      int deviceIndex = -1,
      bool benchmark = false}) {
    if (detModel.isEmpty || recModel.isEmpty) {
      throw ArgumentError('the ONNX model bytes are missing');
    }
    if (recClasses <= 0) {
      throw ArgumentError('recClasses must be positive');
    }
    if (benchmark && providerName == 'gpu' && deviceIndex < 0) {
      throw ArgumentError('a GPU benchmark needs an explicit device index');
    }
    final api = _WinmlApi._(ffi.DynamicLibrary.process());
    final scope = NativeBufferScope();
    try {
      final det = scope.allocate<ffi.Uint8>(detModel.length);
      final rec = scope.allocate<ffi.Uint8>(recModel.length);
      det.asTypedList(detModel.length).setAll(0, detModel);
      rec.asTypedList(recModel.length).setAll(0, recModel);
      final providerBytes = utf8.encode(providerName);
      final provider = scope.allocate<ffi.Uint8>(providerBytes.length + 1);
      provider.asTypedList(providerBytes.length + 1).setAll(0, providerBytes);
      provider[providerBytes.length] = 0;
      final ffi.Pointer<ffi.Void> session;
      if (benchmark) {
        final create = api.createBenchmark;
        if (create == null || api.providerInfo == null) {
          throw StateError('Windows ML benchmark exports are unavailable');
        }
        session = create(det, detModel.length, rec, recModel.length, provider,
            deviceIndex, recClasses);
      } else {
        session = api.create(det, detModel.length, rec, recModel.length,
            provider, recClasses);
      }
      if (session == ffi.nullptr) {
        throw StateError('Windows ML: ${_errorOf(api)}');
      }
      return OcrWinmlRunner._(api, session);
    } finally {
      scope.close();
    }
  }

  /// Provider and EP assignment diagnostics for the benchmark report.
  Map<String, dynamic> providerInfo() {
    _checkOpen();
    final info = _api.providerInfo;
    if (info == null) {
      throw StateError('Windows ML provider diagnostics are unavailable');
    }
    final scope = NativeBufferScope();
    try {
      final buffer = scope.allocate<ffi.Char>(4096);
      final needed = info(_session, buffer, 4096);
      if (needed < 0) {
        throw StateError('Windows ML: ${_errorOf(_api)}');
      }
      if (needed >= 4096) {
        throw StateError('Windows ML provider diagnostics are too large');
      }
      final bytes = buffer.cast<ffi.Uint8>().asTypedList(needed);
      return Map<String, dynamic>.from(jsonDecode(utf8.decode(bytes)));
    } finally {
      scope.close();
    }
  }

  void _checkOpen() {
    if (_closed) throw StateError('the Windows ML runner is closed');
  }

  @override
  DetOut detSync(ffi.Pointer<ffi.Float> chw, int w, int h) {
    _checkOpen();
    releaseOutputs();
    final scope = NativeBufferScope();
    try {
      final out = scope.allocate<ffi.Pointer<ffi.Float>>(
          ffi.sizeOf<ffi.Pointer<ffi.Float>>());
      final length = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final outW = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final outH = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      out.value = ffi.nullptr;
      final rc = _api.det(_session, chw, w, h, out, length, outW, outH);
      if (rc != 0) {
        throw StateError(
            'Windows ML detection $rc: ${_errorOf(_api)}');
      }
      final expected = nativeProduct([w, h], kWinmlMaxTensorBytes ~/ 4);
      if (out.value == ffi.nullptr || length.value != expected ||
          outW.value != w || outH.value != h) {
        throw StateError('Windows ML detection answered a malformed map');
      }
      return (data: out.value, length: length.value);
    } finally {
      scope.close();
    }
  }

  @override
  RecOut recSync(ffi.Pointer<ffi.Float> chw, int w, int h) {
    _checkOpen();
    releaseOutputs();
    final scope = NativeBufferScope();
    try {
      final out = scope.allocate<ffi.Pointer<ffi.Float>>(
          ffi.sizeOf<ffi.Pointer<ffi.Float>>());
      final length = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final steps = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      final classes = scope.allocate<ffi.Int32>(ffi.sizeOf<ffi.Int32>());
      out.value = ffi.nullptr;
      final rc =
          _api.rec(_session, chw, w, h, out, length, steps, classes);
      if (rc != 0) {
        throw StateError(
            'Windows ML recognition $rc: ${_errorOf(_api)}');
      }
      final expected = nativeProduct(
          [steps.value, classes.value], kWinmlMaxTensorBytes ~/ 4);
      if (out.value == ffi.nullptr || length.value != expected ||
          steps.value <= 0 || classes.value <= 0) {
        throw StateError(
            'Windows ML recognition answered malformed logits');
      }
      return (
        data: out.value,
        length: length.value,
        steps: steps.value,
        classes: classes.value,
      );
    } finally {
      scope.close();
    }
  }

  @override
  void releaseOutputs() {
    if (_closed) return;
    _api.releaseOutputs(_session);
  }

  void close() {
    if (_closed) return;
    try {
      releaseOutputs();
    } finally {
      _closed = true;
      _api.destroy(_session);
    }
  }
}
