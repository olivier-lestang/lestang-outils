/* Thin Dart FFI adapter for the portable C++ PDF renderer.
   The confined worker owns this object. C++ owns document handles, PDFium
   buffers and pixel production; Dart only transports arguments and validates
   the descriptor and exact sidecar size. No render fallback lives here. */
part of 'pdf_worker_main.dart';

final class _PortableRenderContextNative extends ffi.Opaque {}
final class _PortableRenderDocumentNative extends ffi.Opaque {}

final class _PortableRenderRequestNative extends ffi.Struct {
  @ffi.Double()
  external double scale;
  @ffi.Double()
  external double cropX;
  @ffi.Double()
  external double cropY;
  @ffi.Double()
  external double cropWidth;
  @ffi.Double()
  external double cropHeight;
  external ffi.Pointer<Utf8> outputPath;
  @ffi.Int32()
  external int pageIndex;
  @ffi.Int32()
  external int rotationQuarterTurns;
  @ffi.Int32()
  external int annotations;
}

final class _PortableTileInfoNative extends ffi.Struct {
  @ffi.Int32()
  external int width;
  @ffi.Int32()
  external int height;
  @ffi.Int32()
  external int stride;
  @ffi.Int32()
  external int bytes;
  @ffi.Int32()
  external int format;
  @ffi.Int32()
  external int orientation;
}

typedef _PortableContextCreateC = ffi.Pointer<_PortableRenderContextNative>
    Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, ffi.Int32);
typedef _PortableContextCreateD = ffi.Pointer<_PortableRenderContextNative>
    Function(ffi.Pointer<Utf8>, ffi.Pointer<Utf8>, int);
typedef _PortableContextDisposeC = ffi.Void Function(
    ffi.Pointer<_PortableRenderContextNative>);
typedef _PortableContextDisposeD = void Function(
    ffi.Pointer<_PortableRenderContextNative>);
typedef _PortableOpenFileC = ffi.Pointer<_PortableRenderDocumentNative>
    Function(
        ffi.Pointer<_PortableRenderContextNative>,
        ffi.Pointer<Utf8>,
        ffi.Pointer<Utf8>,
        ffi.Pointer<Utf8>,
        ffi.Int32);
typedef _PortableOpenFileD = ffi.Pointer<_PortableRenderDocumentNative>
    Function(
        ffi.Pointer<_PortableRenderContextNative>,
        ffi.Pointer<Utf8>,
        ffi.Pointer<Utf8>,
        ffi.Pointer<Utf8>,
        int);
typedef _PortableOpenMemoryC = ffi.Pointer<_PortableRenderDocumentNative>
    Function(
        ffi.Pointer<_PortableRenderContextNative>,
        ffi.Pointer<ffi.Void>,
        ffi.Uint64,
        ffi.Pointer<Utf8>,
        ffi.Pointer<Utf8>,
        ffi.Int32);
typedef _PortableOpenMemoryD = ffi.Pointer<_PortableRenderDocumentNative>
    Function(
        ffi.Pointer<_PortableRenderContextNative>,
        ffi.Pointer<ffi.Void>,
        int,
        ffi.Pointer<Utf8>,
        ffi.Pointer<Utf8>,
        int);
typedef _PortableDocumentCloseC = ffi.Int32 Function(
    ffi.Pointer<_PortableRenderDocumentNative>,
    ffi.Pointer<Utf8>,
    ffi.Int32);
typedef _PortableDocumentCloseD = int Function(
    ffi.Pointer<_PortableRenderDocumentNative>,
    ffi.Pointer<Utf8>,
    int);
typedef _PortableRenderTileC = ffi.Int32 Function(
    ffi.Pointer<_PortableRenderContextNative>,
    ffi.Pointer<_PortableRenderDocumentNative>,
    ffi.Pointer<_PortableRenderRequestNative>,
    ffi.Pointer<_PortableTileInfoNative>,
    ffi.Pointer<Utf8>,
    ffi.Int32);
typedef _PortableRenderTileD = int Function(
    ffi.Pointer<_PortableRenderContextNative>,
    ffi.Pointer<_PortableRenderDocumentNative>,
    ffi.Pointer<_PortableRenderRequestNative>,
    ffi.Pointer<_PortableTileInfoNative>,
    ffi.Pointer<Utf8>,
    int);

class _PortableRenderException implements Exception {
  const _PortableRenderException(this.message, [this.code]);
  final String message;
  final int? code;

  @override
  String toString() => code == null ? message : '$message (native code $code)';
}

class _PortableRenderSource {
  _PortableRenderSource(this.path, this.bytes, this.passwordBytes);
  final String path;
  final Uint8List? bytes;
  Uint8List passwordBytes;
}

class _PortableTileDescriptor {
  const _PortableTileDescriptor(this.width, this.height, this.stride, this.bytes);
  final int width;
  final int height;
  final int stride;
  final int bytes;
}

void _zeroPortableBytes(Uint8List? bytes) {
  if (bytes == null) return;
  for (var i = 0; i < bytes.length; i++) {
    bytes[i] = 0;
  }
}

class _PortablePdfRenderNative {
  final Map<String, _PortableRenderSource> _sources =
      <String, _PortableRenderSource>{};
  final Map<String, ffi.Pointer<_PortableRenderDocumentNative>> _documents =
      <String, ffi.Pointer<_PortableRenderDocumentNative>>{};
  ffi.Pointer<_PortableRenderContextNative>? _context;
  String? _contextError;

  late final ffi.DynamicLibrary _process = ffi.DynamicLibrary.process();
  late final _PortableContextCreateD _createContext =
      _process.lookupFunction<_PortableContextCreateC, _PortableContextCreateD>(
          'LestangPdfRenderContextCreate');
  late final _PortableContextDisposeD _disposeContext = _process
      .lookupFunction<_PortableContextDisposeC, _PortableContextDisposeD>(
          'LestangPdfRenderContextDispose');
  late final _PortableOpenFileD _openFile =
      _process.lookupFunction<_PortableOpenFileC, _PortableOpenFileD>(
          'LestangPdfDocumentOpenFile');
  late final _PortableOpenMemoryD _openMemory =
      _process.lookupFunction<_PortableOpenMemoryC, _PortableOpenMemoryD>(
          'LestangPdfDocumentOpenMemory');
  late final _PortableDocumentCloseD _closeDocument = _process
      .lookupFunction<_PortableDocumentCloseC, _PortableDocumentCloseD>(
          'LestangPdfDocumentClose');
  late final _PortableRenderTileD _renderTile =
      _process.lookupFunction<_PortableRenderTileC, _PortableRenderTileD>(
          'LestangPdfRenderTile');

  String _errorText(ffi.Pointer<ffi.Uint8> error) =>
      error.cast<Utf8>().toDartString();

  ffi.Pointer<_PortableRenderContextNative> _ensureContext() {
    final current = _context;
    if (current != null) return current;
    final previousError = _contextError;
    if (previousError != null) {
      throw _PortableRenderException(previousError);
    }
    final error = calloc<ffi.Uint8>(512);
    try {
      final created = _createContext(ffi.nullptr, error.cast<Utf8>(), 512);
      if (created == ffi.nullptr) {
        final message = _errorText(error);
        _contextError = message.isEmpty ? 'portable PDFium open refused' : message;
        throw _PortableRenderException(_contextError!);
      }
      _context = created;
      return created;
    } on _PortableRenderException {
      rethrow;
    } catch (e) {
      _contextError = 'portable PDFium binding refused: $e';
      throw _PortableRenderException(_contextError!);
    } finally {
      calloc.free(error);
    }
  }

  ffi.Pointer<Utf8> _nativePassword(Uint8List bytes) {
    final output = calloc<ffi.Uint8>(bytes.length + 1);
    output.asTypedList(bytes.length).setAll(0, bytes);
    return output.cast<Utf8>();
  }

  void _freeNativePassword(ffi.Pointer<Utf8> password, int length) {
    _zeroPortableBytes(password.cast<ffi.Uint8>().asTypedList(length));
    calloc.free(password);
  }

  void remember(String path, {Uint8List? bytes, required String password}) {
    close(path);
    _sources[path] = _PortableRenderSource(
        path, bytes, Uint8List.fromList(utf8.encode(password)));
  }

  ffi.Pointer<_PortableRenderDocumentNative> _document(String path) {
    final existing = _documents[path];
    if (existing != null) return existing;
    final source = _sources[path];
    if (source == null) {
      throw _PortableRenderException('portable render source is not open: $path');
    }
    final context = _ensureContext();
    final error = calloc<ffi.Uint8>(512);
    final password = _nativePassword(source.passwordBytes);
    final passwordLength = source.passwordBytes.length;
    ffi.Pointer<_PortableRenderDocumentNative> opened = ffi.nullptr;
    try {
      final bytes = source.bytes;
      if (bytes == null) {
        final nativePath = source.path.toNativeUtf8(allocator: calloc);
        try {
          opened = _openFile(context, nativePath, password, error.cast<Utf8>(), 512);
        } finally {
          calloc.free(nativePath);
        }
      } else {
        final nativeBytes = calloc<ffi.Uint8>(bytes.length);
        try {
          nativeBytes.asTypedList(bytes.length).setAll(0, bytes);
          opened = _openMemory(context, nativeBytes.cast<ffi.Void>(), bytes.length,
              password, error.cast<Utf8>(), 512);
        } finally {
          _zeroPortableBytes(nativeBytes.asTypedList(bytes.length));
          calloc.free(nativeBytes);
        }
      }
      if (opened == ffi.nullptr) {
        final message = _errorText(error);
        throw _PortableRenderException(
            message.isEmpty ? 'portable document open refused: $path' : message);
      }
      _documents[path] = opened;
      _zeroPortableBytes(source.passwordBytes);
      source.passwordBytes = Uint8List(0);
      return opened;
    } finally {
      _freeNativePassword(password, passwordLength);
      calloc.free(error);
    }
  }

  _PortableTileDescriptor renderTile(
      String path,
      int pageIndex,
      double scale,
      int rotation,
      List<double> crop,
      bool annotations,
      String outputPath) {
    if (crop.length != 4) {
      throw const _PortableRenderException('the portable raw route requires a crop');
    }
    final context = _ensureContext();
    final document = _document(path);
    final request = calloc<_PortableRenderRequestNative>();
    final info = calloc<_PortableTileInfoNative>();
    final error = calloc<ffi.Uint8>(512);
    final nativeOutput = outputPath.toNativeUtf8(allocator: calloc);
    try {
      request.ref.scale = scale;
      request.ref.cropX = crop[0];
      request.ref.cropY = crop[1];
      request.ref.cropWidth = crop[2];
      request.ref.cropHeight = crop[3];
      request.ref.outputPath = nativeOutput;
      request.ref.pageIndex = pageIndex;
      request.ref.rotationQuarterTurns = rotation;
      request.ref.annotations = annotations ? 1 : 0;
      final code = _renderTile(
          context, document, request, info, error.cast<Utf8>(), 512);
      if (code != 0) {
        final message = _errorText(error);
        throw _PortableRenderException(
            message.isEmpty ? 'portable render refused: $path' : message, code);
      }
      final tile = info.ref;
      if (tile.width < 1 ||
          tile.height < 1 ||
          tile.stride != tile.width * 4 ||
          tile.bytes != tile.stride * tile.height ||
          tile.format != 4 ||
          tile.orientation != 1) {
        throw const _PortableRenderException('invalid portable BGRA descriptor');
      }
      if (File(outputPath).lengthSync() != tile.bytes) {
        throw const _PortableRenderException('portable BGRA sidecar size mismatch');
      }
      return _PortableTileDescriptor(
          tile.width, tile.height, tile.stride, tile.bytes);
    } catch (_) {
      try {
        File(outputPath).deleteSync();
      } catch (_) {
        // The request id is unique; a partial sidecar is never answered.
      }
      rethrow;
    } finally {
      calloc.free(nativeOutput);
      calloc.free(error);
      calloc.free(info);
      calloc.free(request);
    }
  }

  void close(String path) {
    final source = _sources.remove(path);
    final document = _documents.remove(path);
    Object? failure;
    if (document != null) {
      final error = calloc<ffi.Uint8>(512);
      try {
        final code = _closeDocument(document, error.cast<Utf8>(), 512);
        if (code != 0) {
          failure = _PortableRenderException(_errorText(error), code);
        }
      } catch (e) {
        failure = e;
      } finally {
        calloc.free(error);
      }
    }
    if (source != null) {
      _zeroPortableBytes(source.bytes);
      _zeroPortableBytes(source.passwordBytes);
    }
    if (failure != null) throw failure;
  }

  void dispose() {
    Object? failure;
    final paths = <String>{..._sources.keys, ..._documents.keys};
    for (final path in paths) {
      try {
        close(path);
      } catch (e) {
        failure ??= e;
      }
    }
    final context = _context;
    _context = null;
    if (context != null) _disposeContext(context);
    if (failure != null) throw failure;
  }
}
