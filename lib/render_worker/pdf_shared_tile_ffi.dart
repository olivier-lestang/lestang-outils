// Windows shared tile lease. The native runner owns the unnamed section and
// its mapped view; Dart receives a bounded view only after a ready header has
// passed the native generation, state, capacity and metadata checks.
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

const int pdfSharedTileHeaderBytes = 128;
const int _pdfSharedTileMaxBytes = 32 * 1024 * 1024;

// Allocation bound for the portable physical crop. Page clipping can only
// reduce this extent, so an excessive upper bound receives the maximum section
// and the C++ core remains the authority on the exact extent and its refusal.
// The requested double scale is never lowered to make a tile fit.
int? nativeSharedCapacityFor(List<double>? crop, double scale) {
  if (crop == null || crop.length != 4 ||
      !scale.isFinite || scale < 0.01 || scale > 100.0) {
    return null;
  }
  for (var i = 0; i < 4; i++) {
    if (!crop[i].isFinite) return null;
  }
  if (crop[0] < 0 || crop[1] < 0 || crop[2] <= 0 || crop[3] <= 0) {
    return null;
  }
  final scaledWidth = crop[2] * scale;
  final scaledHeight = crop[3] * scale;
  if (!scaledWidth.isFinite || !scaledHeight.isFinite) return null;
  if (scaledWidth < 0.5 || scaledHeight < 0.5) return null;
  if (scaledWidth > 4096.5 || scaledHeight > 4096.5) {
    return _pdfSharedTileMaxBytes;
  }
  final width = scaledWidth.round();
  final height = scaledHeight.round();
  if (width < 1 || height < 1) return null;
  final pixels = width * height;
  final bytes = pixels * 4;
  if (width > 4096 || height > 4096 || pixels > 5000000 ||
      bytes > _pdfSharedTileMaxBytes) {
    return _pdfSharedTileMaxBytes;
  }
  return bytes;
}

final class _NativeTileInfo extends Struct {
  @Int32()
  external int width;
  @Int32()
  external int height;
  @Int32()
  external int stride;
  @Int32()
  external int bytes;
  @Int32()
  external int format;
  @Int32()
  external int orientation;
}

/// Immutable descriptor copied out of the native ready header.
class PdfSharedTileDescriptor {
  const PdfSharedTileDescriptor(this.width, this.height, this.stride,
      this.bytes, this.format, this.orientation);

  final int width;
  final int height;
  final int stride;
  final int bytes;
  final int format;
  final int orientation;
}

typedef _CreateNative = Pointer<Void> Function(
    Uint64, Pointer<Char>, Int32);
typedef _CreateDart = Pointer<Void> Function(int, Pointer<Char>, int);
typedef _DisposeNative = Void Function(Pointer<Void>);
typedef _DisposeDart = void Function(Pointer<Void>);
typedef _HandleNative = Uint64 Function(Pointer<Void>);
typedef _HandleDart = int Function(Pointer<Void>);
typedef _ViewNative = Pointer<Void> Function(Pointer<Void>);
typedef _ViewDart = Pointer<Void> Function(Pointer<Void>);
typedef _ViewBytesNative = Uint64 Function(Pointer<Void>);
typedef _ViewBytesDart = int Function(Pointer<Void>);
typedef _ReserveNative = Int32 Function(Pointer<Void>, Uint32, Uint64,
    Pointer<Uint32>, Pointer<Char>, Int32);
typedef _ReserveDart = int Function(Pointer<Void>, int, int,
    Pointer<Uint32>, Pointer<Char>, int);
typedef _ReadReadyNative = Int32 Function(Pointer<Void>, Uint32, Uint32,
    Pointer<_NativeTileInfo>, Pointer<Char>, Int32);
typedef _ReadReadyDart = int Function(Pointer<Void>, int, int,
    Pointer<_NativeTileInfo>, Pointer<Char>, int);
typedef _ReleaseNative = Void Function(Pointer<Void>);
typedef _ReleaseDart = void Function(Pointer<Void>);

class _SharedTileApi {
  _SharedTileApi(DynamicLibrary library)
      : create = library.lookupFunction<_CreateNative, _CreateDart>(
            'LestangPdfSharedTileCreate'),
        dispose = library.lookupFunction<_DisposeNative, _DisposeDart>(
            'LestangPdfSharedTileDispose'),
        handle = library.lookupFunction<_HandleNative, _HandleDart>(
            'LestangPdfSharedTileHandle'),
        view = library.lookupFunction<_ViewNative, _ViewDart>(
            'LestangPdfSharedTileView'),
        viewBytes = library.lookupFunction<_ViewBytesNative, _ViewBytesDart>(
            'LestangPdfSharedTileViewBytes'),
        reserve = library.lookupFunction<_ReserveNative, _ReserveDart>(
            'LestangPdfSharedTileReserve'),
        readReady = library.lookupFunction<_ReadReadyNative, _ReadReadyDart>(
            'LestangPdfSharedTileReadReady'),
        release = library.lookupFunction<_ReleaseNative, _ReleaseDart>(
            'LestangPdfSharedTileRelease');

  final _CreateDart create;
  final _DisposeDart dispose;
  final _HandleDart handle;
  final _ViewDart view;
  final _ViewBytesDart viewBytes;
  final _ReserveDart reserve;
  final _ReadReadyDart readReady;
  final _ReleaseDart release;
}

/// One owned section lease. dispose is idempotent and invalidates every view
/// previously returned by [pixelsFor], so consumers must finish first.
class PdfSharedTileSection {
  PdfSharedTileSection._(this._api, this._native, this.capacity)
      : handle = _api.handle(_native),
        viewBytes = _api.viewBytes(_native);

  static _SharedTileApi? _cachedApi;

  static _SharedTileApi get _sharedApi {
    if (!Platform.isWindows) {
      throw UnsupportedError('shared PDF tiles require the Windows runner');
    }
    return _cachedApi ??= _SharedTileApi(DynamicLibrary.process());
  }

  final _SharedTileApi _api;
  final Pointer<Void> _native;
  final int capacity;
  final int handle;
  final int viewBytes;
  int _generation = 0;
  int _request = 0;
  bool _disposed = false;

  static PdfSharedTileSection create(int pixelCapacity) {
    final error = calloc<Char>(2048);
    try {
      final native = _sharedApi.create(pixelCapacity, error, 2048);
      if (native == nullptr) {
        throw StateError(_message(error, 'the shared tile was refused'));
      }
      return PdfSharedTileSection._(_sharedApi, native, pixelCapacity);
    } finally {
      calloc.free(error);
    }
  }

  int reserve(int request) {
    _checkLive();
    if (request <= 0) throw ArgumentError.value(request, 'request');
    final generation = calloc<Uint32>();
    final error = calloc<Char>(2048);
    try {
      final status = _api.reserve(
          _native, request, capacity, generation, error, 2048);
      if (status != 0) {
        throw StateError(_message(error, 'the shared tile reserve failed'));
      }
      _generation = generation.value;
      _request = request;
      return _generation;
    } finally {
      calloc.free(generation);
      calloc.free(error);
    }
  }

  Map<String, dynamic> requestFields(int childHandle) {
    _checkLive();
    if (childHandle <= 0 || _generation == 0 || _request == 0) {
      throw StateError('the shared tile request is not reserved');
    }
    return <String, dynamic>{
      'handle': childHandle.toString(),
      'bytes': viewBytes.toString(),
      'generation': _generation,
      'request': _request,
      'ownsHandle': true,
      'offset': pdfSharedTileHeaderBytes.toString(),
      'capacity': capacity.toString(),
    };
  }

  PdfSharedTileDescriptor readReady() {
    _checkLive();
    final info = calloc<_NativeTileInfo>();
    final error = calloc<Char>(2048);
    try {
      final status = _api.readReady(
          _native, _request, _generation, info, error, 2048);
      if (status != 0) {
        throw StateError(_message(error, 'the shared tile is not ready'));
      }
      final result = PdfSharedTileDescriptor(info.ref.width, info.ref.height,
          info.ref.stride, info.ref.bytes, info.ref.format, info.ref.orientation);
      if (result.bytes <= 0 || result.bytes > capacity ||
          pdfSharedTileHeaderBytes + result.bytes > viewBytes) {
        throw StateError('the ready shared tile exceeds its lease');
      }
      return result;
    } finally {
      calloc.free(info);
      calloc.free(error);
    }
  }

  Uint8List pixelsFor(PdfSharedTileDescriptor descriptor) {
    _checkLive();
    if (descriptor.bytes <= 0 || descriptor.bytes > capacity) {
      throw StateError('the shared tile descriptor exceeds its lease');
    }
    final view = _api.view(_native);
    if (view == nullptr) throw StateError('the shared tile view is absent');
    final bytes = view.cast<Uint8>().asTypedList(viewBytes);
    return Uint8List.sublistView(bytes, pdfSharedTileHeaderBytes,
        pdfSharedTileHeaderBytes + descriptor.bytes);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _api.release(_native);
    _api.dispose(_native);
  }

  void _checkLive() {
    if (_disposed) throw StateError('the shared tile lease is disposed');
  }

  static String _message(Pointer<Char> error, String fallback) {
    final text = error.cast<Utf8>().toDartString();
    return text.isEmpty ? fallback : text;
  }
}
