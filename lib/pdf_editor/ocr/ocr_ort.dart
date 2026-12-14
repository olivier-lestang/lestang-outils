/* Lot 338: the C bindings of the onnxruntime, the FFI table of the
   OCR runner. The entry point stays OrtGetApiBase, GetApi(21)
   answers the table of the API 21 and the layout of every entry the
   runner touches was pinned against the headers 1.21.0 and 1.32.0
   of microsoft/onnxruntime: the table only appends, an index never
   moves. The telemetry drops on the environment, the errors read
   through GetErrorMessage and no handle ever leaks: every release
   entry sits beside its create. SPDX-License-Identifier: MIT. */
import 'dart:convert' show utf8;
import 'dart:ffi' as ffi;
import 'dart:io' show Directory, File, Platform;
import 'dart:typed_data' show Float32List, Uint8List;

import 'package:ffi/ffi.dart' show malloc;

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
  final view = p.asTypedList(bytes.length + 1);
  view.setAll(0, bytes);
  view[bytes.length] = 0;
  return p;
}

String _readCString(ffi.Pointer<ffi.Uint8> p) {
  var n = 0;
  while (p[n] != 0) {
    n++;
  }
  return utf8.decode(p.asTypedList(n));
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
    final logid = _newCString('lestang-ocr');
    final env = malloc<ffi.Pointer<ffi.Void>>();
    final allocator = malloc<ffi.Pointer<ffi.Void>>();
    final mem = malloc<ffi.Pointer<ffi.Void>>();
    try {
      _check(_createEnv(2, logid, env));
      _env = env.value;
      _check(_disableTelemetry(_env!));
      _check(_getAllocator(allocator));
      _allocator = allocator.value;
      _check(_createCpuMemoryInfo(0, 0, mem));
      _memoryInfo = mem.value;
    } catch (_) {
      close();
      rethrow;
    } finally {
      malloc.free(logid);
      malloc.free(env);
      malloc.free(allocator);
      malloc.free(mem);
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
    final code = _getErrorCode(status);
    final message = _readCString(_getErrorMessage(status));
    _releaseStatus(status);
    throw StateError('onnxruntime $code: $message');
  }

  /// Builds one session from the model bytes: one intra thread, the
  /// names of the graph answered by the runtime, the ONNX file
  /// never parses here.
  OrtModelSession sessionFromBytes(Uint8List model) {
    final native = malloc<ffi.Uint8>(model.length);
    native.asTypedList(model.length).setAll(0, model);
    final options = malloc<ffi.Pointer<ffi.Void>>();
    final session = malloc<ffi.Pointer<ffi.Void>>();
    try {
      _check(_createSessionOptions(options));
      _check(_setIntraOpThreads(options.value, 1));
      _check(_createSessionFromArray(
          _env!, native, model.length, options.value, session));
      _releaseSessionOptions(options.value);
      options.value = ffi.nullptr;
      final s = OrtModelSession._(this, session.value);
      s._loadNames();
      return s;
    } catch (_) {
      if (options.value != ffi.nullptr) {
        _releaseSessionOptions(options.value);
      }
      if (session.value != ffi.nullptr) _releaseSession(session.value);
      rethrow;
    } finally {
      malloc.free(native);
      malloc.free(options);
      malloc.free(session);
    }
  }

  /// Reads one output value: the dims, the float type and a Dart
  /// owned copy of the data.
  OrtTensor _readTensor(OrtHandle value) {
    final info = malloc<ffi.Pointer<ffi.Void>>();
    try {
      _check(_getTensorTypeAndShape(value, info));
      try {
        _check(_getTensorElementType(info.value, _typeOut));
        if (_typeOut.value != 1) {
          throw StateError('the tensor answers the type '
              '${_typeOut.value}, the float 1 was wanted');
        }
        _check(_getDimensionsCount(info.value, _countOut));
        if (_countOut.value < 1) {
          throw StateError('the tensor answers no dims');
        }
        final dims = malloc<ffi.Int64>(_countOut.value);
        try {
          _check(_getDimensions(info.value, dims, _countOut.value));
          var n = 1;
          final shape = <int>[];
          for (var i = 0; i < _countOut.value; i++) {
            final d = dims[i];
            if (d <= 0) {
              throw StateError('the tensor answers the dims '
                  '${shape.join(' x ')}');
            }
            shape.add(d);
            n *= d;
          }
          final data = malloc<ffi.Pointer<ffi.Void>>();
          try {
            _check(_getTensorMutableData(value, data));
            final view = data.value.cast<ffi.Float>().asTypedList(n);
            return OrtTensor(Float32List.fromList(view), shape);
          } finally {
            malloc.free(data);
          }
        } finally {
          malloc.free(dims);
        }
      } finally {
        _releaseTensorInfo(info.value);
      }
    } finally {
      malloc.free(info);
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

  /// The output names of the graph, the recognition head picks
  /// its ctc by name.
  late final List<String> outputNames;

  void _loadNames() {
    final ort = _ort;
    final count = malloc<ffi.IntPtr>();
    final name = malloc<ffi.Pointer<ffi.Uint8>>();
    try {
      ort._check(ort._getInputCount(_session, count));
      if (count.value != 1) {
        throw StateError('the graph answers ${count.value} inputs, '
            'one was wanted');
      }
      ort._check(
          ort._getInputName(_session, 0, ort._allocator!, name));
      _inputNames.add(name.value);
      ort._check(ort._getOutputCount(_session, count));
      final strings = <String>[];
      for (var i = 0; i < count.value; i++) {
        ort._check(
            ort._getOutputName(_session, i, ort._allocator!, name));
        _outputNames.add(name.value);
        strings.add(_readCString(name.value));
      }
      outputNames = List.unmodifiable(strings);
    } catch (_) {
      _freeNames();
      rethrow;
    } finally {
      malloc.free(count);
      malloc.free(name);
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

  /// Releases the session and the names of its graph.
  void close() {
    _freeNames();
    _ort._releaseSession(_session);
  }

  /// Runs the model on [data] shaped [inputShape] and answers the
  /// tensors of the [outputs] indexes of the graph.
  List<OrtTensor> run(
      Float32List data, List<int> inputShape, List<int> outputs) {
    final ort = _ort;
    for (final o in outputs) {
      if (o < 0 || o >= _outputNames.length) {
        throw RangeError('the output $o sits outside the graph');
      }
    }
    final native = malloc<ffi.Float>(data.length);
    native.asTypedList(data.length).setAll(0, data);
    final shape = malloc<ffi.Int64>(inputShape.length);
    for (var i = 0; i < inputShape.length; i++) {
      shape[i] = inputShape[i];
    }
    final inNames = malloc<ffi.Pointer<ffi.Uint8>>();
    final inValues = malloc<ffi.Pointer<ffi.Void>>();
    final tensor = malloc<ffi.Pointer<ffi.Void>>();
    final outNames = malloc<ffi.Pointer<ffi.Uint8>>(outputs.length);
    final outValues = malloc<ffi.Pointer<ffi.Void>>(outputs.length);
    try {
      ort._check(ort._createTensor(ort._memoryInfo!, native.cast(),
          data.lengthInBytes, shape, inputShape.length, 1, tensor));
      inNames.value = _inputNames[0];
      inValues.value = tensor.value;
      for (var i = 0; i < outputs.length; i++) {
        outNames[i] = _outputNames[outputs[i]];
        outValues[i] = ffi.nullptr;
      }
      ort._check(ort._run(_session, ffi.nullptr, inNames, inValues, 1,
          outNames, outputs.length, outValues));
      final out = <OrtTensor>[];
      for (var i = 0; i < outputs.length; i++) {
        final t = ort._readTensor(outValues[i]);
        ort._releaseValue(outValues[i]);
        outValues[i] = ffi.nullptr;
        out.add(t);
      }
      return out;
    } finally {
      if (tensor.value != ffi.nullptr) {
        ort._releaseValue(tensor.value);
      }
      for (var i = 0; i < outputs.length; i++) {
        if (outValues[i] != ffi.nullptr) {
          ort._releaseValue(outValues[i]);
        }
      }
      malloc.free(native);
      malloc.free(shape);
      malloc.free(inNames);
      malloc.free(inValues);
      malloc.free(tensor);
      malloc.free(outNames);
      malloc.free(outValues);
    }
  }
}
