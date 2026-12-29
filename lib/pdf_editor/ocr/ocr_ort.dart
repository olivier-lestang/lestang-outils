/* Lot 338: the C bindings of the onnxruntime, the FFI table of the
   OCR runner. The entry point stays OrtGetApiBase, GetApi(21)
   answers the table of the API 21 and the layout of every entry the
   runner touches was pinned against the headers 1.21.0 and 1.32.0
   of microsoft/onnxruntime: the table only appends, an index never
   moves. The telemetry drops on the environment, the errors read
   through GetErrorMessage and no handle ever leaks: every release
   entry sits beside its create.  */
import 'dart:convert' show utf8;
import 'dart:ffi' as ffi;
import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data' show Float32List, Uint8List;

import 'package:ffi/ffi.dart' show malloc;
import 'package:lestang_outils/core/native_buffer.dart'
    show NativeBufferScope, nativeAllocationBytes, nativeProduct, nativeView;

/* lot 495: hostile runtime answers stay bounded before they size a
   Dart allocation or a typed view. Normal OCR tensors are far below
   the 512 MiB ceiling; the worker memory policy remains unchanged. */
const int kOrtMaxCStringBytes = 64 * 1024;
const int kOrtMaxDims = 16;
const int kOrtMaxGraphInputs = 16;
const int kOrtMaxGraphOutputs = 64;
const int kOrtMaxTensorBytes = 512 << 20;

/// An opaque handle of the onnxruntime C API.
typedef OrtHandle = ffi.Pointer<ffi.Void>;

/// The status of one call, null when the call succeeds.
typedef OrtStatusPtr = ffi.Pointer<ffi.Void>;

/// The shared library of the platform: the OCR_ORT_LIB of the
/// environment pins an absolute path ( the CI of the lot 338 ),
/// the platforms answer their default name.
String ortLibraryName() {
  final pinned = Platform.environment['OCR_ORT_LIB'];
  if (pinned != null && pinned.isNotEmpty) return pinned;
  if (Platform.isWindows) return 'onnxruntime.dll';
  if (Platform.isMacOS) return 'libonnxruntime.dylib';
  return 'libonnxruntime.so';
}

/// The candidate paths of the shared library, the most reliable
/// first: the folder of the running executable ( the confined child
/// of the OCR reads its own folder, the per build copy of the bundle
/// that the launcher lays inside its container profile ), then the
/// path pinned by OCR_ORT_LIB, then the working folder ( the tests
/// and the runs of the repository ).
///
/// Lot 393: the bare name alone resolved against the working folder,
/// a copy the child of the Windows AppContainer cannot read: the
/// loader answered "error code 5" and the engine never built, so the
/// OCR of the desktop never worked once.
/// Lot 395: the pin of OCR_ORT_LIB carries an ABSOLUTE path, and the
/// folders of the exe and of the run joined that path to their own:
/// the copy that sits beside the exe was never probed and the worker
/// kept refusing. The folders now join the bare FILE NAME, the pin
/// walks as the absolute path it is.
List<String> ortLibraryCandidates() {
  final sep = Platform.pathSeparator;
  final file = ortLibraryName().split(sep).last;
  final out = <String>[];
  void add(String dir) {
    if (dir.isEmpty) return;
    final p = dir.endsWith(sep) ? '$dir$file' : '$dir$sep$file';
    if (!out.contains(p)) out.add(p);
  }

  final exe = Platform.resolvedExecutable;
  final cut = exe.lastIndexOf(sep);
  if (cut > 0) add(exe.substring(0, cut));
  final pinned = Platform.environment['OCR_ORT_LIB'];
  if (pinned != null && pinned.isNotEmpty && !out.contains(pinned)) {
    out.add(pinned);
  }
  try {
    add(Directory.current.path);
  } on Object {
    /* a vanished working folder answers nothing */
  }
  return out;
}

/// The first line of a refusal: the stack belongs to the log of the
/// run alone.
String ortFirstLine(Object error) => error.toString().split('\n').first;

/// Opens the library of the OCR: the first candidate present wins,
/// the bare name walks last ( the folders of the system ), the
/// refusal names every path it tried.
ffi.DynamicLibrary openOrtLibrary() {
  final tried = <String>[];
  for (final p in ortLibraryCandidates()) {
    if (!File(p).existsSync()) {
      tried.add('$p ( absent )');
      continue;
    }
    try {
      return ffi.DynamicLibrary.open(p);
    } on Object catch (e) {
      tried.add('$p ( ${ortFirstLine(e)} )');
    }
  }
  final name = ortLibraryName();
  try {
    return ffi.DynamicLibrary.open(name);
  } on Object catch (e) {
    tried.add('$name ( ${ortFirstLine(e)} )');
  }
  final story = tried.join(' ; ');
  throw StateError('the onnxruntime never loaded, tried: $story');
}

/* the c strings of the runtime walk the utf8 of dart:convert,
   the helpers of package:ffi answered differently across its
   versions, the walk stays home */
ffi.Pointer<ffi.Uint8> _newCString(String s) {
  final bytes = utf8.encode(s);
  final p = malloc<ffi.Uint8>(bytes.length + 1);
  try {
    final view = p.asTypedList(bytes.length + 1);
    view.setAll(0, bytes);
    view[bytes.length] = 0;
    return p;
  } catch (_) {
    malloc.free(p);
    rethrow;
  }
}

/// Reads a runtime string only through its NUL, never past [capacity].
/// A missing NUL is a malformed runtime answer, not a reason to scan
/// the process memory until a chance zero byte.
String _readCString(ffi.Pointer<ffi.Uint8> p,
    {int capacity = kOrtMaxCStringBytes}) {
  if (p == ffi.nullptr) {
    throw StateError('the onnxruntime answers a null string');
  }
  var n = 0;
  while (n < capacity && p[n] != 0) {
    n++;
  }
  if (n == capacity) {
    throw StateError('the onnxruntime string exceeds $capacity bytes');
  }
  return utf8.decode(nativeView(p, n, capacity));
}

/// One output tensor of a run: the float data and the dims.
class OrtTensor {
  OrtTensor(this.data, this.dims);

  /// The tensor data, row major.
  final Float32List data;

  /// The dims of the tensor, the batch included when the graph
  /// answers one.
  final List<int> dims;
}

/// One output tensor borrowed from the runtime. The pointer stays
/// valid until the session releases the OrtValue that owns it.
class OrtTensorPointer {
  OrtTensorPointer(this.data, this.length, this.dims);

  /// The floats of the runtime, row major, never copied into Dart.
  final ffi.Pointer<ffi.Float> data;

  /// The number of floats the dims describe.
  final int length;

  /// The dims of the tensor, the batch included when the graph
  /// answers one.
  final List<int> dims;
}

/// One input of the graph: its runtime name and its index, in the
/// order the runtime answers them. Lot 620: the layout graph answers
/// two inputs, image and scale_factor, the single input sessions of
/// the detection and the recognition keep walking index 0.
class OrtModelInput {
  const OrtModelInput(this.name, this.index);

  /// The name the Run call expects.
  final String name;

  /// The index of the input in the graph.
  final int index;
}

/// One input tensor of a multi input run: the floats already in
/// native memory, their length and their shape. The bytes stay owned
/// by the caller for the duration of the synchronous Run.
class OrtModelInputBuffer {
  const OrtModelInputBuffer(this.data, this.length, this.shape);

  /// The floats of the caller, row major, never copied into Dart.
  final ffi.Pointer<ffi.Float> data;

  /// The number of floats the shape describes.
  final int length;

  /// The dims of the tensor, the batch included.
  final List<int> shape;
}

/* the native signatures of the entries the runner walks, the index
   of every entry answers the struct OrtApi of the pinned headers */

typedef _GetApiC = ffi.Pointer<ffi.Void> Function(ffi.UnsignedInt);
typedef _GetApiD = OrtHandle Function(int);
typedef _VersionC = ffi.Pointer<ffi.Uint8> Function();
typedef _VersionD = ffi.Pointer<ffi.Uint8> Function();
typedef _GetErrorCodeC = ffi.Int32 Function(ffi.Pointer<ffi.Void>);
typedef _GetErrorCodeD = int Function(OrtStatusPtr);
typedef _GetErrorMessageC =
    ffi.Pointer<ffi.Uint8> Function(ffi.Pointer<ffi.Void>);
typedef _GetErrorMessageD =
    ffi.Pointer<ffi.Uint8> Function(OrtStatusPtr);
typedef _CreateEnvC = OrtStatusPtr Function(ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _CreateEnvD = OrtStatusPtr Function(int,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _StatusHandleC =
    OrtStatusPtr Function(ffi.Pointer<ffi.Void>);
typedef _StatusHandleD = OrtStatusPtr Function(OrtHandle);
typedef _StatusHandleIntC =
    OrtStatusPtr Function(ffi.Pointer<ffi.Void>, ffi.Int32);
typedef _StatusHandleIntD = OrtStatusPtr Function(OrtHandle, int);
typedef _CreateSessionFromArrayC = OrtStatusPtr Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Uint8>,
    ffi.IntPtr,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _CreateSessionFromArrayD = OrtStatusPtr Function(
    OrtHandle,
    ffi.Pointer<ffi.Uint8>,
    int,
    OrtHandle,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _RunC = OrtStatusPtr Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.Pointer<ffi.Void>>,
    ffi.IntPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.IntPtr,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _RunD = OrtStatusPtr Function(
    OrtHandle,
    OrtHandle,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.Pointer<ffi.Void>>,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _OutHandleC =
    OrtStatusPtr Function(ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _OutHandleD =
    OrtStatusPtr Function(ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _ValueOutC = OrtStatusPtr Function(ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _ValueOutD = OrtStatusPtr Function(OrtHandle,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _IntPtrOutC = OrtStatusPtr Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.IntPtr>);
typedef _IntPtrOutD = OrtStatusPtr Function(
    OrtHandle, ffi.Pointer<ffi.IntPtr>);
typedef _NameC = OrtStatusPtr Function(ffi.Pointer<ffi.Void>, ffi.IntPtr,
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Pointer<ffi.Uint8>>);
typedef _NameD = OrtStatusPtr Function(OrtHandle, int, OrtHandle,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>);
typedef _TensorC = OrtStatusPtr Function(
    ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Void>,
    ffi.IntPtr,
    ffi.Pointer<ffi.Int64>,
    ffi.IntPtr,
    ffi.Int32,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _TensorD = OrtStatusPtr Function(
    OrtHandle,
    OrtHandle,
    int,
    ffi.Pointer<ffi.Int64>,
    int,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _DataC = OrtStatusPtr Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _DataD = OrtStatusPtr Function(
    OrtHandle, ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _Int32OutC = OrtStatusPtr Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Int32>);
typedef _Int32OutD = OrtStatusPtr Function(
    OrtHandle, ffi.Pointer<ffi.Int32>);
typedef _DimsC = OrtStatusPtr Function(ffi.Pointer<ffi.Void>,
    ffi.Pointer<ffi.Int64>, ffi.IntPtr);
typedef _DimsD = OrtStatusPtr Function(
    OrtHandle, ffi.Pointer<ffi.Int64>, int);
typedef _MemInfoC = OrtStatusPtr Function(ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _MemInfoD = OrtStatusPtr Function(int, int,
    ffi.Pointer<ffi.Pointer<ffi.Void>>);
typedef _AllocFreeC = OrtStatusPtr Function(
    ffi.Pointer<ffi.Void>, ffi.Pointer<ffi.Void>);
typedef _AllocFreeD = OrtStatusPtr Function(OrtHandle, OrtHandle);
typedef _ReleaseC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _ReleaseD = void Function(OrtHandle);

/// The onnxruntime behind the OCR: one environment with the
/// telemetry off, the default allocator of the runtime and one cpu
/// memory info, shared by every session.
class OcrOrt {
  OcrOrt._(this.version);

  /// The version string of the loaded library.
  final String version;

  /* the typed entries of the table, the factory binds them */
  late final _GetErrorCodeD _getErrorCode;
  late final _GetErrorMessageD _getErrorMessage;
  late final _CreateEnvD _createEnv;
  late final _StatusHandleD _disableTelemetry;
  late final _CreateSessionFromArrayD _createSessionFromArray;
  late final _RunD _run;
  late final _OutHandleD _createSessionOptions;
  late final _StatusHandleIntD _setIntraOpThreads;
  late final _IntPtrOutD _getInputCount;
  late final _IntPtrOutD _getOutputCount;
  late final _NameD _getInputName;
  late final _NameD _getOutputName;
  late final _TensorD _createTensor;
  late final _DataD _getTensorMutableData;
  late final _Int32OutD _getTensorElementType;
  late final _IntPtrOutD _getDimensionsCount;
  late final _DimsD _getDimensions;
  late final _ValueOutD _getTensorTypeAndShape;
  late final _MemInfoD _createCpuMemoryInfo;
  late final _AllocFreeD _allocatorFree;
  late final _OutHandleD _getAllocator;
  late final _ReleaseD _releaseEnv;
  late final _ReleaseD _releaseStatus;
  late final _ReleaseD _releaseMemoryInfo;
  late final _ReleaseD _releaseSession;
  late final _ReleaseD _releaseValue;
  late final _ReleaseD _releaseTensorInfo;
  late final _ReleaseD _releaseSessionOptions;

  /* the shared handles, null until the factory builds them */
  OrtHandle? _env;
  OrtHandle? _allocator;
  OrtHandle? _memoryInfo;

  /// Opens the shared library of the platform and answers the API
  /// 21 table with one environment inside, the telemetry off.
  factory OcrOrt.open() {
    final lib = openOrtLibrary();
    final base = lib
        .lookupFunction<
            ffi.Pointer<ffi.Void> Function(),
            OrtHandle Function()>('OrtGetApiBase')();
    /* OrtApiBase answers GetApi first, GetVersionString second */
    final baseSlots = base.cast<ffi.Pointer<ffi.Void>>();
    final table = baseSlots[0]
        .cast<ffi.NativeFunction<_GetApiC>>()
        .asFunction<_GetApiD>()(21);
    if (table == ffi.nullptr) {
      throw StateError(
          'the onnxruntime answers no API 21 ( >= 1.21 wanted )');
    }
    final version = baseSlots[1]
        .cast<ffi.NativeFunction<_VersionC>>()
        .asFunction<_VersionD>()();
    final ort = OcrOrt._(_readCString(version));
    ort._bind(table);
    ort._start();
    return ort;
  }

  /* the indices of the table, pinned against the headers */
  void _bind(OrtHandle table) {
    final api = table.cast<ffi.Pointer<ffi.Void>>();
    _getErrorCode = api[1]
        .cast<ffi.NativeFunction<_GetErrorCodeC>>()
        .asFunction<_GetErrorCodeD>();
    _getErrorMessage = api[2]
        .cast<ffi.NativeFunction<_GetErrorMessageC>>()
        .asFunction<_GetErrorMessageD>();
    _createEnv = api[3]
        .cast<ffi.NativeFunction<_CreateEnvC>>()
        .asFunction<_CreateEnvD>();
    _disableTelemetry = api[6]
        .cast<ffi.NativeFunction<_StatusHandleC>>()
        .asFunction<_StatusHandleD>();
    _createSessionFromArray = api[8]
        .cast<ffi.NativeFunction<_CreateSessionFromArrayC>>()
        .asFunction<_CreateSessionFromArrayD>();
    _run = api[9]
        .cast<ffi.NativeFunction<_RunC>>()
        .asFunction<_RunD>();
    _createSessionOptions = api[10]
        .cast<ffi.NativeFunction<_OutHandleC>>()
        .asFunction<_OutHandleD>();
    _setIntraOpThreads = api[24]
        .cast<ffi.NativeFunction<_StatusHandleIntC>>()
        .asFunction<_StatusHandleIntD>();
    _getInputCount = api[30]
        .cast<ffi.NativeFunction<_IntPtrOutC>>()
        .asFunction<_IntPtrOutD>();
    _getOutputCount = api[31]
        .cast<ffi.NativeFunction<_IntPtrOutC>>()
        .asFunction<_IntPtrOutD>();
    _getInputName = api[36]
        .cast<ffi.NativeFunction<_NameC>>()
        .asFunction<_NameD>();
    _getOutputName = api[37]
        .cast<ffi.NativeFunction<_NameC>>()
        .asFunction<_NameD>();
    _createTensor = api[49]
        .cast<ffi.NativeFunction<_TensorC>>()
        .asFunction<_TensorD>();
    _getTensorMutableData = api[51]
        .cast<ffi.NativeFunction<_DataC>>()
        .asFunction<_DataD>();
    _getTensorElementType = api[60]
        .cast<ffi.NativeFunction<_Int32OutC>>()
        .asFunction<_Int32OutD>();
    _getDimensionsCount = api[61]
        .cast<ffi.NativeFunction<_IntPtrOutC>>()
        .asFunction<_IntPtrOutD>();
    _getDimensions = api[62]
        .cast<ffi.NativeFunction<_DimsC>>()
        .asFunction<_DimsD>();
    _getTensorTypeAndShape = api[65]
        .cast<ffi.NativeFunction<_ValueOutC>>()
        .asFunction<_ValueOutD>();
    _createCpuMemoryInfo = api[69]
        .cast<ffi.NativeFunction<_MemInfoC>>()
        .asFunction<_MemInfoD>();
    _allocatorFree = api[76]
        .cast<ffi.NativeFunction<_AllocFreeC>>()
        .asFunction<_AllocFreeD>();
    _getAllocator = api[78]
        .cast<ffi.NativeFunction<_OutHandleC>>()
        .asFunction<_OutHandleD>();
    _releaseEnv = api[92]
        .cast<ffi.NativeFunction<_ReleaseC>>()
        .asFunction<_ReleaseD>();
    _releaseStatus = api[93]
        .cast<ffi.NativeFunction<_ReleaseC>>()
        .asFunction<_ReleaseD>();
    _releaseMemoryInfo = api[94]
        .cast<ffi.NativeFunction<_ReleaseC>>()
        .asFunction<_ReleaseD>();
    _releaseSession = api[95]
        .cast<ffi.NativeFunction<_ReleaseC>>()
        .asFunction<_ReleaseD>();
    _releaseValue = api[96]
        .cast<ffi.NativeFunction<_ReleaseC>>()
        .asFunction<_ReleaseD>();
    _releaseTensorInfo = api[99]
        .cast<ffi.NativeFunction<_ReleaseC>>()
        .asFunction<_ReleaseD>();
    _releaseSessionOptions = api[100]
        .cast<ffi.NativeFunction<_ReleaseC>>()
        .asFunction<_ReleaseD>();
  }

  /* the environment answers, the handles walk out with their
     release on every path */
  void _start() {
    final scope = NativeBufferScope();
    try {
      final logid = scope.own(_newCString('lestang-ocr'));
      final env = scope.allocate<ffi.Pointer<ffi.Void>>(ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      final allocator = scope.allocate<ffi.Pointer<ffi.Void>>(ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      final mem = scope.allocate<ffi.Pointer<ffi.Void>>(ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      env.value = ffi.nullptr;
      allocator.value = ffi.nullptr;
      mem.value = ffi.nullptr;
      var status = _createEnv(2, logid, env);
      _env = env.value;
      _check(status);
      _check(_disableTelemetry(_env!));
      status = _getAllocator(allocator);
      _allocator = allocator.value;
      _check(status);
      status = _createCpuMemoryInfo(0, 0, mem);
      _memoryInfo = mem.value;
      _check(status);
    } catch (_) {
      close();
      rethrow;
    } finally {
      scope.close();
    }
  }

  /// Releases the shared handles, the default allocator stays: the
  /// runtime owns it.
  void close() {
    final mem = _memoryInfo;
    if (mem != null) {
      _releaseMemoryInfo(mem);
      _memoryInfo = null;
    }
    final env = _env;
    if (env != null) {
      _releaseEnv(env);
      _env = null;
    }
  }

  /// Throws with the code and the message of a failed status, the
  /// release walks before the throw.
  void _check(OrtStatusPtr status) {
    if (status == ffi.nullptr) return;
    try {
      final code = _getErrorCode(status);
      final message = _readCString(_getErrorMessage(status));
      throw StateError('onnxruntime $code: $message');
    } finally {
      /* the status is released even when reading its message fails */
      _releaseStatus(status);
    }
  }

  /// Builds one session from the model bytes: one intra thread, the
  /// names of the graph answered by the runtime, the ONNX file
  /// never parses here.
  OrtModelSession sessionFromBytes(Uint8List model) {
    if (model.isEmpty) {
      throw ArgumentError('the ONNX model answers no bytes');
    }
    final scope = NativeBufferScope();
    var optionsValue = ffi.nullptr.cast<ffi.Void>();
    var sessionValue = ffi.nullptr.cast<ffi.Void>();
    try {
      final native = scope.allocate<ffi.Uint8>(model.length);
      final options = scope.allocate<ffi.Pointer<ffi.Void>>(ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      final session = scope.allocate<ffi.Pointer<ffi.Void>>(ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      options.value = ffi.nullptr;
      session.value = ffi.nullptr;
      native.asTypedList(model.length).setAll(0, model);
      var status = _createSessionOptions(options);
      optionsValue = options.value;
      _check(status);
      _check(_setIntraOpThreads(options.value, 1));
      status = _createSessionFromArray(
          _env!, native, model.length, options.value, session);
      sessionValue = session.value;
      _check(status);
      _releaseSessionOptions(options.value);
      options.value = ffi.nullptr;
      optionsValue = ffi.nullptr;
      final s = OrtModelSession._(this, session.value);
      s._loadNames();
      return s;
    } catch (_) {
      if (optionsValue != ffi.nullptr) {
        _releaseSessionOptions(optionsValue);
      }
      if (sessionValue != ffi.nullptr) _releaseSession(sessionValue);
      rethrow;
    } finally {
      scope.close();
    }
  }

  /// Reads one output value: the dims, the float type and a Dart
  /// owned copy of the data. The OCR path walks _readTensorPointer
  /// instead ( lot 481 ); this entry keeps the old API compatible.
  OrtTensor _readTensor(OrtHandle value) {
    final borrowed = _readTensorPointer(value);
    return OrtTensor(
      Float32List.fromList(borrowed.data.asTypedList(borrowed.length)),
      borrowed.dims,
    );
  }

  /// Reads the tensor the runtime owns without copying its floats.
  /// The pointer stays valid until the caller releases [value].
  OrtTensorPointer _readTensorPointer(OrtHandle value) {
    final scope = NativeBufferScope();
    var infoValue = ffi.nullptr.cast<ffi.Void>();
    try {
      final info = scope.allocate<ffi.Pointer<ffi.Void>>(ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      info.value = ffi.nullptr;
      final status = _getTensorTypeAndShape(value, info);
      infoValue = info.value;
      _check(status);
      _check(_getTensorElementType(info.value, _typeOut));
      if (_typeOut.value != 1) {
        throw StateError('the tensor answers the type '
            '${_typeOut.value}, the float 1 was wanted');
      }
      _check(_getDimensionsCount(info.value, _countOut));
      final rank = _countOut.value;
      if (rank < 1 || rank > kOrtMaxDims) {
        throw StateError('the tensor answers the rank $rank');
      }
      final dims = scope.allocate<ffi.Int64>(nativeAllocationBytes(
          rank, ffi.sizeOf<ffi.Int64>()));
      _check(_getDimensions(info.value, dims, rank));
      final shape = <int>[];
      for (var i = 0; i < rank; i++) {
        final d = dims[i];
        if (d <= 0) {
          throw StateError('the tensor answers a non-positive dim $d');
        }
        shape.add(d);
      }
      final n = nativeProduct(shape, kOrtMaxTensorBytes ~/ 4);
      final data = scope.allocate<ffi.Pointer<ffi.Void>>(ffi.sizeOf<ffi.Pointer<ffi.Void>>());
      data.value = ffi.nullptr;
      _check(_getTensorMutableData(value, data));
      final pointer = data.value.cast<ffi.Float>();
      if (pointer == ffi.nullptr) {
        throw StateError('the tensor answers a null data pointer');
      }
      return OrtTensorPointer(pointer, n, shape);
    } finally {
      if (infoValue != ffi.nullptr) _releaseTensorInfo(infoValue);
      scope.close();
    }
  }

  /* the scratch slots of _readTensor, one allocation per read
     would answer the same bytes */
  static final _typeOut = malloc<ffi.Int32>();
  static final _countOut = malloc<ffi.IntPtr>();
}

/// One loaded model of the runtime: the session handle and the
/// names of its graph, the names stay alive with the session.
class OrtModelSession {
  OrtModelSession._(this._ort, this._session);

  final OcrOrt _ort;
  final OrtHandle _session;
  final List<ffi.Pointer<ffi.Uint8>> _inputNames = [];
  final List<ffi.Pointer<ffi.Uint8>> _outputNames = [];

  /// The output lent by the last runPointerBorrowed, null when no
  /// borrowed float is alive. The worker runs one inference at a time.
  OrtHandle? _borrowedOutput;

  /// lot 495: close is idempotent, a repeated worker shutdown never
  /// releases the same session or name twice.
  bool _closed = false;

  /// The output names of the graph, the recognition head picks
  /// its ctc by name.
  late final List<String> outputNames;

  /// The inputs of the graph, in the runtime order. One entry for
  /// the detection and the recognition, two for the layout model
  /// of the lot 620.
  late final List<OrtModelInput> inputs;

  void _loadNames() {
    final ort = _ort;
    final scope = NativeBufferScope();
    try {
      final count = scope.allocate<ffi.IntPtr>(ffi.sizeOf<ffi.IntPtr>());
      final name = scope.allocate<ffi.Pointer<ffi.Uint8>>(ffi.sizeOf<ffi.Pointer<ffi.Uint8>>());
      name.value = ffi.nullptr;
      ort._check(ort._getInputCount(_session, count));
      final inputCount = count.value;
      if (inputCount < 1 || inputCount > kOrtMaxGraphInputs) {
        throw StateError('the graph answers $inputCount inputs');
      }
      final inputStrings = <String>[];
      for (var i = 0; i < inputCount; i++) {
        name.value = ffi.nullptr;
        final inputStatus =
            ort._getInputName(_session, i, ort._allocator!, name);
        if (name.value != ffi.nullptr) _inputNames.add(name.value);
        ort._check(inputStatus);
        inputStrings.add(_readCString(name.value));
      }
      inputs = List.unmodifiable([
        for (var i = 0; i < inputCount; i++)
          OrtModelInput(inputStrings[i], i)
      ]);
      ort._check(ort._getOutputCount(_session, count));
      if (count.value < 1 || count.value > kOrtMaxGraphOutputs) {
        throw StateError('the graph answers ${count.value} outputs');
      }
      final strings = <String>[];
      for (var i = 0; i < count.value; i++) {
        name.value = ffi.nullptr;
        final outputStatus =
            ort._getOutputName(_session, i, ort._allocator!, name);
        if (name.value != ffi.nullptr) _outputNames.add(name.value);
        ort._check(outputStatus);
        strings.add(_readCString(name.value));
      }
      outputNames = List.unmodifiable(strings);
    } catch (_) {
      _freeNames();
      rethrow;
    } finally {
      scope.close();
    }
  }

  void _freeNames() {
    final allocator = _ort._allocator!;
    for (final n in _inputNames) {
      _ort._allocatorFree(allocator, n.cast());
    }
    _inputNames.clear();
    for (final n in _outputNames) {
      _ort._allocatorFree(allocator, n.cast());
    }
    _outputNames.clear();
  }

  /// Releases the borrowed output, the session and the names.
  void close() {
    if (_closed) return;
    _closed = true;
    try {
      releaseBorrowed();
    } finally {
      try {
        _freeNames();
      } finally {
        _ort._releaseSession(_session);
      }
    }
  }

  /// Releases the output lent by runPointerBorrowed. Its data pointer
  /// must not be read after this call.
  void releaseBorrowed() {
    final value = _borrowedOutput;
    if (value == null) return;
    _borrowedOutput = null;
    _ort._releaseValue(value);
  }

  /// Runs the model on [data] shaped [inputShape] and answers the
  /// tensors of the [outputs] indexes of the graph. The floats are
  /// COPIED into the memory of the runtime first: a caller that
  /// already holds them in native memory walks [runPointer] and pays
  /// no input copy ( lot 479 ), or [runPointerBorrowed] and pays no
  /// output copy either ( lot 481 ).
  List<OrtTensor> run(
      Float32List data, List<int> inputShape, List<int> outputs) {
    final native = malloc<ffi.Float>(data.length);
    try {
      native.asTypedList(data.length).setAll(0, data);
      return runPointer(native, data.length, inputShape, outputs);
    } finally {
      malloc.free(native);
    }
  }

  /// Lot 479: runs the model on the [length] floats of [data], already
  /// in native memory, and answers Dart owned copies of the [outputs].
  /// The input tensor POINTS at the bytes of the caller, so a band of
  /// the detector and a whole A4 page never pay the second input copy
  /// the lot 338 `run` made. The output copy remains for compatibility;
  /// the OCR walks [runPointerBorrowed] since lot 481. The input buffer
  /// belongs to the caller and must outlive the Run, which is synchronous.
  List<OrtTensor> runPointer(ffi.Pointer<ffi.Float> data, int length,
      List<int> inputShape, List<int> outputs) {
    final values = _runPointerHandles(data, length, inputShape, outputs);
    try {
      final out = <OrtTensor>[];
      for (final value in values) {
        out.add(_ort._readTensor(value));
      }
      return out;
    } finally {
      for (final value in values) {
        _ort._releaseValue(value);
      }
    }
  }

  /// Lot 481: runs one output and LENDS its tensor to the caller. The
  /// input points at [data] as in runPointer, and the output pointer
  /// points at the floats the runtime allocated for its real shape.
  /// No Float32List and no native output buffer is built. The pointer
  /// stays valid until releaseBorrowed, the next borrowed run or close.
  OrtTensorPointer runPointerBorrowed(ffi.Pointer<ffi.Float> data,
      int length, List<int> inputShape, int output) {
    releaseBorrowed();
    final values = _runPointerHandles(data, length, inputShape, [output]);
    final value = values[0];
    try {
      final out = _ort._readTensorPointer(value);
      _borrowedOutput = value;
      return out;
    } catch (_) {
      _ort._releaseValue(value);
      rethrow;
    }
  }

  /// Runs the graph and answers its output handles. The caller owns
  /// them on success; this helper releases them on every failed path.
  List<OrtHandle> _runPointerHandles(ffi.Pointer<ffi.Float> data,
      int length, List<int> inputShape, List<int> outputs) {
    if (inputs.length != 1) {
      throw StateError('the graph answers ${inputs.length} inputs, '
          'use runMulti');
    }
    return _runHandles([
      OrtModelInputBuffer(data, length, List<int>.from(inputShape))
    ], outputs);
  }

  /// Lot 620: runs a multi input graph, one [OrtModelInputBuffer]
  /// per graph input in the index order of [inputs], and answers
  /// Dart owned copies of the [outputs]. The single input API of
  /// the detection and the recognition is unchanged.
  List<OrtTensor> runMulti(List<OrtModelInputBuffer> buffers,
      List<int> outputs) {
    final values = _runHandles(buffers, outputs);
    try {
      final out = <OrtTensor>[];
      for (final value in values) {
        out.add(_ort._readTensor(value));
      }
      return out;
    } finally {
      for (final value in values) {
        _ort._releaseValue(value);
      }
    }
  }

  /// Runs the graph and answers its output handles for [buffers].
  /// The caller owns them on success; this helper releases them on
  /// every failed path. Single input callers walk
  /// _runPointerHandles.
  List<OrtHandle> _runHandles(List<OrtModelInputBuffer> buffers,
      List<int> outputs) {
    final ort = _ort;
    if (_closed) throw StateError('the model session is closed');
    if (buffers.length != inputs.length) {
      throw ArgumentError('the graph answers ${inputs.length} inputs, '
          '${buffers.length} buffers answered');
    }
    if (outputs.isEmpty || outputs.length > kOrtMaxGraphOutputs) {
      throw RangeError('the graph answers ${outputs.length} asked outputs');
    }
    for (final o in outputs) {
      if (o < 0 || o >= _outputNames.length) {
        throw RangeError('the output $o sits outside the graph');
      }
    }
    for (final b in buffers) {
      if (b.length <= 0 || b.length > kOrtMaxTensorBytes ~/ 4) {
        throw RangeError('the input answers ${b.length} floats');
      }
      if (b.data == ffi.nullptr) {
        throw ArgumentError('the input answers a null pointer');
      }
      if (b.shape.isEmpty || b.shape.length > kOrtMaxDims) {
        throw RangeError('the input answers the rank ${b.shape.length}');
      }
      final expected = nativeProduct(b.shape, kOrtMaxTensorBytes ~/ 4);
      if (expected != b.length) {
        throw ArgumentError('the input shape ${b.shape.join(' x ')} '
            'describes $expected floats, not ${b.length}');
      }
      /* the byte size is checked before it crosses the IntPtr ABI */
      nativeProduct([b.length, 4], kOrtMaxTensorBytes);
    }
    final scope = NativeBufferScope();
    final outHandles = List<OrtHandle>.filled(outputs.length, ffi.nullptr);
    final tensors = List<OrtHandle>.filled(buffers.length, ffi.nullptr);
    var success = false;
    try {
      final count = buffers.length;
      final inNames = scope.allocate<ffi.Pointer<ffi.Uint8>>(
          nativeAllocationBytes(
              count, ffi.sizeOf<ffi.Pointer<ffi.Uint8>>()));
      final inValues = scope.allocate<ffi.Pointer<ffi.Void>>(
          nativeAllocationBytes(
              count, ffi.sizeOf<ffi.Pointer<ffi.Void>>()));
      final outNames =
          scope.allocate<ffi.Pointer<ffi.Uint8>>(nativeAllocationBytes(
          outputs.length, ffi.sizeOf<ffi.Pointer<ffi.Uint8>>()));
      final outValues =
          scope.allocate<ffi.Pointer<ffi.Void>>(nativeAllocationBytes(
          outputs.length, ffi.sizeOf<ffi.Pointer<ffi.Void>>()));
      for (var i = 0; i < count; i++) {
        inNames[i] = ffi.nullptr;
        inValues[i] = ffi.nullptr;
      }
      for (var i = 0; i < outputs.length; i++) {
        outValues[i] = ffi.nullptr;
      }
      for (var i = 0; i < count; i++) {
        final b = buffers[i];
        final shape = scope.allocate<ffi.Int64>(nativeAllocationBytes(
            b.shape.length, ffi.sizeOf<ffi.Int64>()));
        for (var j = 0; j < b.shape.length; j++) {
          shape[j] = b.shape[j];
        }
        final tensor = scope.allocate<ffi.Pointer<ffi.Void>>(
            ffi.sizeOf<ffi.Pointer<ffi.Void>>());
        tensor.value = ffi.nullptr;
        /* the bytes of the CALLER, floats of four bytes each:
           the runtime reads them, it never owns them ( lot 479 ) */
        ort._check(ort._createTensor(ort._memoryInfo!, b.data.cast(),
            b.length * 4, shape, b.shape.length, 1, tensor));
        tensors[i] = tensor.value;
        inNames[i] = _inputNames[i];
        inValues[i] = tensors[i];
      }
      for (var i = 0; i < outputs.length; i++) {
        outNames[i] = _outputNames[outputs[i]];
      }
      final runStatus = ort._run(_session, ffi.nullptr, inNames, inValues,
          count, outNames, outputs.length, outValues);
      for (var i = 0; i < outputs.length; i++) {
        outHandles[i] = outValues[i];
      }
      ort._check(runStatus);
      final values = <OrtHandle>[];
      for (var i = 0; i < outputs.length; i++) {
        if (outHandles[i] == ffi.nullptr) {
          throw StateError('the runtime answers no output $i');
        }
        values.add(outHandles[i]);
      }
      success = true;
      return values;
    } finally {
      for (final tensor in tensors) {
        if (tensor != ffi.nullptr) ort._releaseValue(tensor);
      }
      if (!success) {
        for (final value in outHandles) {
          if (value != ffi.nullptr) ort._releaseValue(value);
        }
      }
      /* the floats of the caller are never freed here */
      scope.close();
    }
  }

}
