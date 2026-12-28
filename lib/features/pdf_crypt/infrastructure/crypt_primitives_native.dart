/* The FFI binding of the C++ core ( lot 367 ): the exports of
   native/pdf_crypt/pdf_crypt_native.cpp, linked into the runner ( see
   windows/runner/CMakeLists.txt and linux/runner/CMakeLists.txt ),
   resolved on DynamicLibrary.process() like the libc calls of
   pdf_editor/io/file_lock.dart. nativeCryptPrimitives() answers
   null when a symbol is absent ( the CI runner, the web target ): the
   caller then refuses ( lot 612: the Dart twins left ). No allocation crosses
   the boundary: every call hands its input and output buffers, the
   malloc of package:ffi carries them ( lot 379: malloc answers a
   non-null pointer or throws OutOfMemoryError, so a failed allocation
   never reaches the C side as a null buffer ).
   lot 380: the password buffer handed to pdfc_check_password is the
   bytes of the revision, encoded by the domain ( passwordBytesFor ):
   32 padded PDFDocEncoding bytes for R2-R5, the UTF-8 of the SASLprep
   form for R6. The core never re-encodes, so this binding must never
   hand it the raw UTF-8 of the string either.
   lot 390: every buffer this file takes is zeroed before it goes back
   to the allocator, and a decrypted document leaves through
   pdfc_free_secure: the answer of a pass is a secret, not free for the
   process to read. The four resolvers are memoized, they walked the
   symbol table of the process on every single call.
      lot 410: the CI builds this same core as a SHARED library ( the
   runner links it into its own executable, where no test can reach
   it ) and hands the path in PDFC_LIB, so the typedefs below meet
   the real symbols on a Linux runner. Unset in the app.
   lot 496: whole-document _ex exports return the real allocation capacity;
   stream answers are bounded by their ciphertext. Every native buffer is
   released on all paths and no untrusted length reaches a secure wipe.
    */
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'crypt_primitives.dart';

part 'crypt_native_session.dart';

/* Lot 374: in a Dart typedef ( the ...D side ) every native integer is
   declared int, NEVER ffi.UintPtr: ffi.UintPtr only exists in the C
   signature ( the ...C side ), and lookupFunction requires D to be a
   subtype of C ( CI red otherwise: must_be_a_subtype ). The Dart int is
   64-bit even on a 32-bit platform; only a buffer > 2^31 on a 32-bit
   platform would overflow the native size_t, impossible with that RAM. */

/* int f(const uint8_t* in, size_t n, uint8_t* out) */
typedef _HashC = ffi.Int32 Function(
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Pointer<ffi.Uint8>);
typedef _HashD = int Function(
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Uint8>);

/* int f(const uint8_t* key, size_t keylen, const uint8_t* in, size_t n, uint8_t* out) */
typedef _Rc4C = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Pointer<ffi.Uint8>);
typedef _Rc4D = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Uint8>);

/* int f(const uint8_t* key, int keybits, const uint8_t iv[16], const uint8_t* in, size_t n, uint8_t* out) */
typedef _AesC = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>);
typedef _AesD = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>);

/* lot 389: the buffers of ONE FFI call, taken here and released by
   [free]. The closures below used to malloc their buffers BEFORE the
   try that frees them: an OutOfMemoryError on the second allocation
   leaked the first one for the life of the process ( a huge /Length
   turns the allocation of a stream buffer into exactly that case on a
   memory-tight target ). Every allocation now rides inside the try and
   a failure frees the head of the list. */
class _FfiBuffers {
  final List<ffi.Pointer<ffi.Void>> _taken = <ffi.Pointer<ffi.Void>>[];
  /* lot 390: the byte length of each buffer, so that releasing one can
     zero it first. A freed block kept the password, the file key or the
     clear text of a stream until something else took it. */
  final List<int> _sizes = <int>[];

  ffi.Pointer<ffi.Uint8> bytes(int n) {
    final size = n > 0 ? n : 1;
    final p = malloc<ffi.Uint8>(size);
    _taken.add(p.cast<ffi.Void>());
    _sizes.add(size);
    return p;
  }

  ffi.Pointer<ffi.Pointer<ffi.Uint8>> outBytes() => _take(
      malloc<ffi.Pointer<ffi.Uint8>>(), ffi.sizeOf<ffi.Pointer<ffi.Uint8>>());

  ffi.Pointer<ffi.UintPtr> outSize() =>
      _take(malloc<ffi.UintPtr>(), ffi.sizeOf<ffi.UintPtr>());

  ffi.Pointer<ffi.Int32> outInt() =>
      _take(malloc<ffi.Int32>(), ffi.sizeOf<ffi.Int32>());

  ffi.Pointer<T> _take<T extends ffi.NativeType>(ffi.Pointer<T> p, int size) {
    _taken.add(p.cast<ffi.Void>());
    _sizes.add(size);
    return p;
  }

  /* lot 390: hand ONE buffer back before [free] would: the copy of a
     500 MB file has no business waiting for the answer to be copied. */
  void release(ffi.Pointer<ffi.Uint8> p) {
    final v = p.cast<ffi.Void>();
    final i = _taken.indexOf(v);
    if (i < 0) return;
    _zeroAndFree(v, _sizes[i]);
    _taken.removeAt(i);
    _sizes.removeAt(i);
  }

  void free() {
    for (var i = 0; i < _taken.length; i++) {
      _zeroAndFree(_taken[i], _sizes[i]);
    }
    _taken.clear();
    _sizes.clear();
  }

  void _zeroAndFree(ffi.Pointer<ffi.Void> p, int size) {
    /* lot 390: the wipe goes through the native pointer the allocator is
       about to take back, not through a Dart field of a dead object ( the
       optimizer is free to drop that store ) */
    p.cast<ffi.Uint8>().asTypedList(size).fillRange(0, size, 0);
    malloc.free(p);
  }
}

/// Resolves the C++ core on the process library. Null when the
/// symbols are absent: the caller then refuses ( lot 612 ).
/* Lot 410: the shared library the CI hands, when it hands one. The
   runner links the core into its own executable: no test of the Dart
   suite can reach those symbols, so the CI compiles the same
   native/pdf_crypt/pdf_crypt_native.cpp as libpdfc.so and exports
   PDFC_LIB. Every resolution below walks through _coreLibrary(), the
   memoized lookups included, so the typedefs of this file meet the
   real symbols on the runner. Unset in the app, where the process
   carries the core. */
ffi.DynamicLibrary? _coreOverride;

/// Attaches [lib] as the core of every following resolution ( the CI
/// of the lot 410 ). Call it before the first resolution: the lookups
/// below are memoized for the life of the process.
void attachCryptCoreLibrary(ffi.DynamicLibrary? lib) {
  _coreOverride = lib;
}

/// True when the process executable itself exports the crypt core
/// ( the desktop and the workers link it ): the local shared library
/// of a test run then never shadows the linked core.
bool _processCarriesCore() {
  try {
    ffi.DynamicLibrary.process().lookupFunction<_HashC, _HashD>('pdfc_md5');
    return true;
  } catch (_) {
    /* the process carries no core: the local library may answer */
    return false;
  }
}

/// The shared library of a local `flutter test`, built by
/// tools/build_pdfc_test_lib.ps1 under build/ : a plain test run
/// exports no PDFC_LIB, so the suite resolves the core here instead of
/// refusing on every vector. The core walks its own sources under
/// native/pdf_crypt ( the .cpp and its .inc includes ) : a library
/// older than any of them is refused, so the suite never runs against
/// a stale core ( rebuild the library instead ). Null when no library
/// is built : the caller refuses honestly as before.
String? _localTestCorePath() {
  final os = io.Platform.operatingSystem;
  final ext = os == 'windows' ? 'dll' : os == 'macos' ? 'dylib' : 'so';
  final lib = io.File('build/libpdfc.$ext');
  if (!lib.existsSync()) return null;
  final built = lib.statSync().modified;
  final sources = io.Directory('native/pdf_crypt');
  if (sources.existsSync()) {
    for (final entity in sources.listSync(recursive: true)) {
      if (entity is io.File && entity.statSync().modified.isAfter(built)) {
        return null;
      }
    }
  }
  return lib.absolute.path;
}

ffi.DynamicLibrary _coreLibrary() {
  final attached = _coreOverride;
  if (attached != null) return attached;
  final env = io.Platform.environment['PDFC_LIB'] ?? '';
  if (env.isNotEmpty) {
    return _coreOverride = ffi.DynamicLibrary.open(env);
  }
  if (_processCarriesCore()) return ffi.DynamicLibrary.process();
  final local = _localTestCorePath();
  if (local != null) return _coreOverride = ffi.DynamicLibrary.open(local);
  return ffi.DynamicLibrary.process();
}

/// The library the core resolves in: the one the CI attaches ( PDFC_LIB )
/// or the process of the app. A test that binds an export itself walks
/// through it too, otherwise its own lookup answers null on the runner
/// while the binding above already resolved.
ffi.DynamicLibrary cryptCoreLibrary() => _coreLibrary();

CryptPrimitives? nativeCryptPrimitives() {
  try {
    final lib = _coreLibrary();
    final md5 =
        lib.lookupFunction<_HashC, _HashD>('pdfc_md5');
    final sha256 =
        lib.lookupFunction<_HashC, _HashD>('pdfc_sha256');
    final sha384 =
        lib.lookupFunction<_HashC, _HashD>('pdfc_sha384');
    final sha512 =
        lib.lookupFunction<_HashC, _HashD>('pdfc_sha512');
    final rc4 = lib.lookupFunction<_Rc4C, _Rc4D>('pdfc_rc4');
    final enc =
        lib.lookupFunction<_AesC, _AesD>('pdfc_aes_cbc_encrypt');
    final dec =
        lib.lookupFunction<_AesC, _AesD>('pdfc_aes_cbc_decrypt');
    return _NativeCryptPrimitives(md5, sha256, sha384, sha512, rc4, enc, dec);
  } catch (_) {
    /* the CI runner carries no native crypt: the caller refuses */
    return null;
  }
}

class _NativeCryptPrimitives implements CryptPrimitives {
  _NativeCryptPrimitives(this._md5, this._sha256, this._sha384, this._sha512,
      this._rc4, this._enc, this._dec);

  final _HashD _md5;
  final _HashD _sha256;
  final _HashD _sha384;
  final _HashD _sha512;
  final _Rc4D _rc4;
  final _AesD _enc;
  final _AesD _dec;

  static Uint8List _hash(_HashD f, List<int> data, int outLen) {
    final n = data.length;
    final bufs = _FfiBuffers();
    try {
      final inP = bufs.bytes(n);
      final outP = bufs.bytes(outLen);
      inP.asTypedList(n).setAll(0, data);
      final rc = f(inP, n, outP);
      if (rc != 0) throw StateError('pdfc hash failed (rc=$rc)');
      return Uint8List.fromList(outP.asTypedList(outLen));
    } finally {
      bufs.free();
    }
  }

  @override
  Uint8List md5(List<int> data) => _hash(_md5, data, 16);

  @override
  Uint8List sha256(List<int> data) => _hash(_sha256, data, 32);

  @override
  Uint8List sha384(List<int> data) => _hash(_sha384, data, 48);

  @override
  Uint8List sha512(List<int> data) => _hash(_sha512, data, 64);

  @override
  Uint8List rc4(List<int> key, List<int> data) {
    /* lot 375: an empty key refuses ( the C++ export answers -1 on keylen 0, a SIGFPE otherwise ) */
    if (key.isEmpty) return Uint8List(data.length);
    final n = data.length;
    final bufs = _FfiBuffers();
    try {
      final keyP = bufs.bytes(key.length);
      final inP = bufs.bytes(n);
      final outP = bufs.bytes(n);
      keyP.asTypedList(key.length).setAll(0, key);
      inP.asTypedList(n).setAll(0, data);
      final rc = _rc4(keyP, key.length, inP, n, outP);
      if (rc != 0) throw StateError('pdfc rc4 failed (rc=$rc)');
      return Uint8List.fromList(outP.asTypedList(n));
    } finally {
      bufs.free();
    }
  }

  static Uint8List _aes(
      _AesD f, List<int> key, List<int> iv, List<int> data) {
    if (data.length % 16 != 0) {
      throw ArgumentError('AES-CBC data must be a multiple of 16 bytes');
    }
    final n = data.length;
    final bufs = _FfiBuffers();
    try {
      final keyP = bufs.bytes(key.length);
      final ivP = bufs.bytes(16);
      final inP = bufs.bytes(n);
      final outP = bufs.bytes(n);
      keyP.asTypedList(key.length).setAll(0, key);
      ivP.asTypedList(16).setAll(0, iv);
      inP.asTypedList(n).setAll(0, data);
      final rc = f(keyP, key.length * 8, ivP, inP, n, outP);
      if (rc != 0) throw StateError('pdfc aes failed (rc=$rc)');
      return Uint8List.fromList(outP.asTypedList(n));
    } finally {
      bufs.free();
    }
  }

  @override
  Uint8List aesCbcEncrypt(List<int> key, List<int> iv, List<int> data) =>
      _aes(_enc, key, iv, data);

  @override
  Uint8List aesCbcDecrypt(List<int> key, List<int> iv, List<int> data) =>
      _aes(_dec, key, iv, data);
}

/* lot 496: the _ex variant adds the real allocation capacity. Keeping a new
   export preserves the old ABI for older Dart callers. */
typedef _DecryptPdfExC = ffi.Int32 Function(
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.UintPtr>);
typedef _DecryptPdfExD = int Function(
    int,
    int,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.UintPtr>);
typedef _FreeC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _FreeD = void Function(ffi.Pointer<ffi.Void>);
/* lot 390: void pdfc_free_secure(void* p, size_t n) */
typedef _FreeSecureC = ffi.Void Function(ffi.Pointer<ffi.Void>, ffi.UintPtr);
typedef _FreeSecureD = void Function(ffi.Pointer<ffi.Void>, int);

/// Release callbacks used by the checked native-buffer copies below.
typedef CryptFreeNative = void Function(ffi.Pointer<ffi.Void> pointer);
typedef CryptSecureFreeNative = void Function(
    ffi.Pointer<ffi.Void> pointer, int byteCount);

/// Copy strategy injectable by failure tests. Production callers omit it.
typedef CryptBufferCopy = Uint8List Function(
    ffi.Pointer<ffi.Uint8> pointer, int length);

Uint8List _copyCryptBytes(ffi.Pointer<ffi.Uint8> pointer, int length) =>
    Uint8List.fromList(pointer.asTypedList(length));

/// Absolute sanity bound for a native document allocation. Normal application
/// files are far below it; the bound rejects corrupted `size_t` metadata before
/// it can become a huge read or wipe. It is not a defence against a malicious
/// native core, which already shares the process address space.
const int kMaxNativeDocumentCapacity = 2 * 1024 * 1024 * 1024;

/// Validates a native logical length against a buffer capacity fixed by Dart.
/// Keeping this check in one helper makes the fixed-size key buffers and their
/// failure tests follow the same contract.
bool cryptFixedLengthValid(int length, int capacity) =>
    length >= 0 && capacity >= 0 && length <= capacity;

void _releaseCryptDocument(
    ffi.Pointer<ffi.Uint8> pointer,
    int capacity,
    CryptSecureFreeNative? secureFree,
    CryptFreeNative free,
) {
  /* The _ex ABI reports the real allocation capacity. Never use the
     logical length to wipe: a corrupted length must not become an
     out-of-bounds write. A non-null document allocation holds at least one
     byte and must stay below the sanity bound. If its capacity is invalid,
     plain free is the only memory-safe release left; the caller rejects the
     answer. This cannot make a malicious native core safe, but it keeps a
     corrupted metadata value from turning into an out-of-bounds wipe. */
  if (capacity > 0 &&
      capacity <= kMaxNativeDocumentCapacity &&
      secureFree != null) {
    secureFree(pointer.cast<ffi.Void>(), capacity);
  } else {
    free(pointer.cast<ffi.Void>());
  }
}

/// Copies a whole-document answer only when `0 <= length <= capacity` and
/// the separately reported `_ex` capacity passes the absolute sanity bound.
/// The buffer is released on every path. A bad length is never used for the
/// wipe. Returns null for a null pointer or inconsistent native metadata.
Uint8List? copyCryptDocumentBuffer(
  ffi.Pointer<ffi.Uint8> pointer,
  int length,
  int capacity,
  CryptSecureFreeNative? secureFree,
  CryptFreeNative free, {
  CryptBufferCopy? copier,
}) {
  if (pointer == ffi.nullptr) return null;
  final valid = length >= 0 &&
      capacity > 0 &&
      capacity <= kMaxNativeDocumentCapacity &&
      length <= capacity;
  try {
    if (!valid) return null;
    return (copier ?? _copyCryptBytes)(pointer, length);
  } finally {
    _releaseCryptDocument(pointer, capacity, secureFree, free);
  }
}

void _releaseCryptStream(
    ffi.Pointer<ffi.Uint8> pointer,
    int length,
    int inputLength,
    CryptSecureFreeNative? secureFree,
    CryptFreeNative free) {
  /* Every supported crypt filter produces at most its input size. The
     allocation itself is exactly length bytes (one for an empty answer),
     so only a validated length may reach secureFree. */
  if (length >= 0 && inputLength >= 0 && length <= inputLength) {
    if (secureFree != null) {
      secureFree(pointer.cast<ffi.Void>(), length);
      return;
    }
  }
  free(pointer.cast<ffi.Void>());
}

/// Copies a decrypted stream bounded by its ciphertext length. Invalid
/// native metadata is rejected and released with plain free, never with
/// an untrusted wipe length. Valid clear buffers are wiped before free.
Uint8List? copyCryptStreamBuffer(
  ffi.Pointer<ffi.Uint8> pointer,
  int length,
  int inputLength,
  CryptSecureFreeNative? secureFree,
  CryptFreeNative free, {
  CryptBufferCopy? copier,
}) {
  if (pointer == ffi.nullptr) return null;
  final valid = length >= 0 && inputLength >= 0 && length <= inputLength;
  try {
    if (!valid) return null;
    return (copier ?? _copyCryptBytes)(pointer, length);
  } finally {
    _releaseCryptStream(pointer, length, inputLength, secureFree, free);
  }
}

/// The answer of the native whole-file pass.
typedef PdfcDecryptResult = ({Uint8List bytes, bool allClear});

/// The whole-file pass of the C++ core, as a closure over the resolved
/// symbols ( the desktop path Olivier mandates: all the cryptography in
/// C++ ). Null when the symbols are absent ( the CI runner, the web
/// target ): the caller then refuses the copy ( lot 612 ).
typedef PdfcDecryptFn = PdfcDecryptResult? Function(int scheme,
    int lengthBytes, bool encryptMetadata, Uint8List fileKey, Uint8List bytes);

/* lot 390: the resolution, kept. A whole-file pass looked the symbols up
   again on every call, and a stream pass one per stream. */
PdfcDecryptFn? _decryptPdfCache;
bool _decryptPdfDone = false;

PdfcDecryptFn? nativeDecryptPdf() {
  if (!_decryptPdfDone) {
    _decryptPdfDone = true;
    _decryptPdfCache = _lookupDecryptPdf();
  }
  return _decryptPdfCache;
}

PdfcDecryptFn? _lookupDecryptPdf() {
  try {
    final lib = _coreLibrary();
    final call = lib.lookupFunction<_DecryptPdfExC, _DecryptPdfExD>(
        'pdfc_decrypt_pdf_ex');
    final free = lib.lookupFunction<_FreeC, _FreeD>('pdfc_free');
    /* lot 390: the answer of a pass is a decrypted document. The core
       hands it malloc'd and the binding released it with a bare free:
       the clear text stayed readable in the block until the next
       allocation took it. pdfc_free_secure zeroes, then releases; a
       binary that predates the symbol still walks with the plain free
       rather than failing the pass. */
    _FreeSecureD? freeSecure;
    try {
      freeSecure =
          lib.lookupFunction<_FreeSecureC, _FreeSecureD>('pdfc_free_secure');
    } catch (_) {
      freeSecure = null;
    }
    return (int scheme, int lengthBytes, bool encryptMetadata,
        Uint8List fileKey, Uint8List bytes) {
      final bufs = _FfiBuffers();
      try {
        final fkP = bufs.bytes(fileKey.length);
        final inP = bufs.bytes(bytes.length);
        final outP = bufs.outBytes();
        final lenP = bufs.outSize();
        final capP = bufs.outSize();
        final clearP = bufs.outInt();
        fkP.asTypedList(fileKey.length).setAll(0, fileKey);
        inP.asTypedList(bytes.length).setAll(0, bytes);
        /* lot 390: a core that fails before writing its answer must not
           leave an uninitialised address for the copy below */
        outP.value = ffi.nullptr;
        lenP.value = 0;
        capP.value = 0;
        clearP.value = 0;
        final rc = call(
            scheme, lengthBytes, encryptMetadata ? 1 : 0, fkP, fileKey.length,
            inP, bytes.length, outP, lenP, clearP, capP);
        /* lot 390: the copy of the ciphertext has done its work, it goes
           back zeroed NOW: a 500 MB document used to hold two copies of
           itself until the end of the call */
        bufs.release(inP);
        final n = lenP.value;
        final capacity = capP.value;
        final p = outP.value;
        /* lot 496: an error answer is never copied, but a pointer the core
           nevertheless returned still has to be released. */
        if (rc != 0) {
          if (p != ffi.nullptr) {
            _releaseCryptDocument(p, capacity, freeSecure, free);
          }
          return null;
        }
        final data = copyCryptDocumentBuffer(p, n, capacity, freeSecure, free);
        if (data == null) return null;
        return (bytes: data, allClear: clearP.value != 0);
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    /* the CI runner carries no native crypt: the caller refuses */
    return null;
  }
}

/* ---------------------------------------------------------------- */
/*  Lot 405: the whole-file pass FILE TO FILE.                        */
/* ---------------------------------------------------------------- */

/* int pdfc_decrypt_pdf_file(int scheme, int lengthBytes, int encryptMetadata,
   const uint8_t* fileKey, size_t fileKeyLen,
   const uint8_t* inPath, size_t inPathLen,
   const uint8_t* outPath, size_t outPathLen, int* allClear) */
typedef _DecryptFileC = ffi.Int32 Function(
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Int32>);
typedef _DecryptFileD = int Function(
    int,
    int,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Int32>);

/// The answer of the file-to-file pass: [wrote] when the clear copy landed
/// on the disk, [allClear] when every stream was cleared. A refusal writes
/// nothing, so it answers wrote false and allClear false; a null answer is
/// a bad argument or an IO failure.
typedef PdfcDecryptFileResult = ({bool wrote, bool allClear});

/// The file-to-file pass of the C++ core, as a closure over the resolved
/// symbol. Null when the symbol is absent ( the CI runner, the web target,
/// a runner built by the lots before ): the caller keeps the bytes pass.
typedef PdfcDecryptFileFn = PdfcDecryptFileResult? Function(int scheme,
    int lengthBytes, bool encryptMetadata, Uint8List fileKey, String inPath,
    String outPath);

PdfcDecryptFileFn? _decryptPdfFileCache;
bool _decryptPdfFileDone = false;

PdfcDecryptFileFn? nativeDecryptPdfFile() {
  if (!_decryptPdfFileDone) {
    _decryptPdfFileDone = true;
    _decryptPdfFileCache = _lookupDecryptPdfFile();
  }
  return _decryptPdfFileCache;
}

PdfcDecryptFileFn? _lookupDecryptPdfFile() {
  try {
    final lib = _coreLibrary();
    final call = lib.lookupFunction<_DecryptFileC, _DecryptFileD>(
        'pdfc_decrypt_pdf_file');
    return (int scheme, int lengthBytes, bool encryptMetadata,
        Uint8List fileKey, String inPath, String outPath) {
      final bufs = _FfiBuffers();
      try {
        final fkP = bufs.bytes(fileKey.length);
        /* the paths travel as UTF-8 bytes: the core opens them itself, the
           accents of a folder ride as they are ( Windows converts to
           UTF-16 behind the boundary, see pdfcWidePath ) */
        final inB = utf8.encode(inPath);
        final outB = utf8.encode(outPath);
        final inP = bufs.bytes(inB.length);
        final outP = bufs.bytes(outB.length);
        final clearP = bufs.outInt();
        fkP.asTypedList(fileKey.length).setAll(0, fileKey);
        inP.asTypedList(inB.length).setAll(0, inB);
        outP.asTypedList(outB.length).setAll(0, outB);
        clearP.value = 0;
        final rc = call(scheme, lengthBytes, encryptMetadata ? 1 : 0, fkP,
            fileKey.length, inP, inB.length, outP, outB.length, clearP);
        /* 0 = a copy was written, 1 = the pass refused the file ( nothing
           was written ), -1 = the arguments or the disk */
        if (rc < 0) return null;
        return (wrote: rc == 0, allClear: clearP.value != 0);
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    /* the CI runner carries no native crypt: the bytes pass answers */
    return null;
  }
}

/* ---------------------------------------------------------------- */
/*  Lot 369: the standard security handler of the C++ core ( the
    desktop path Olivier mandates ): algorithm 2.A, the /UE /OE /Perms
    unwraps and the password check as closures over the resolved
    symbols. Each answers null when its symbol is absent ( the CI
    runner, the web target ): the caller then refuses ( lot 612: the
    Dart twins of the domain left ). No allocation crosses the
    boundary except the malloc'd stream buffers, released inside with
    pdfc_free. */

/* lot 390: the binding of pdfc_hash_2b is gone. Nothing ever resolved
   it ( lot 612: the Dart walk of the R6/R7 hash left with the twins,
   the C++ core computes algorithm 2.B inside pdfc_check_password ),
   and a resolver no caller asks for is a second path that can drift
   from the one the tests pin. When the core does need the native 2.B,
   the closure comes back with its first caller, not before. */

/* int pdfc_check_password( scheme, r, lengthBytes, p, encryptMetadata,
   u, uLen, o, oLen, ue, ueLen, oe, oeLen, id0, id0Len, pw, pwLen,
   &userOk, &ownerOk, fileKey, &fileKeyLen, fileKeyCap ) */
typedef _CheckPwC = ffi.Int32 Function(
    ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Int32>, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.UintPtr>, ffi.UintPtr);
typedef _CheckPwD = int Function(
    int, int, int, int, int,
    ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Int32>, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.UintPtr>, int);

/// The answer of one password check of the C++ core: which side the
/// password opens and the file key when it does. Never the password.
typedef CheckPasswordResult = ({bool userOk, bool ownerOk, Uint8List? fileKey});

/// The signature of the native password check.
typedef CheckPasswordFn = CheckPasswordResult? Function(
    int scheme,
    int r,
    int lengthBytes,
    int p,
    bool encryptMetadata,
    Uint8List u,
    Uint8List o,
    Uint8List ue,
    Uint8List oe,
    Uint8List id0,
    Uint8List pw);

/// The whole password check of the C++ core ( algorithms 2.A/2.B, the
/// /UE /OE unwrap ), as a closure over the resolved symbol. Null when
/// the symbol is absent ( the CI runner, the web target ): the
/// caller refuses the check ( lot 612 ).
CheckPasswordFn? _checkPasswordCache;
bool _checkPasswordDone = false;

CheckPasswordFn? nativeCheckPassword() {
  if (!_checkPasswordDone) {
    _checkPasswordDone = true;
    _checkPasswordCache = _lookupCheckPassword();
  }
  return _checkPasswordCache;
}

CheckPasswordFn? _lookupCheckPassword() {
  try {
    final lib = _coreLibrary();
    final call =
        lib.lookupFunction<_CheckPwC, _CheckPwD>('pdfc_check_password');
    return (int scheme, int r, int lengthBytes, int p, bool encryptMetadata,
        Uint8List u, Uint8List o, Uint8List ue, Uint8List oe, Uint8List id0,
        Uint8List pw) {
      final bufs = _FfiBuffers();
      try {
        ffi.Pointer<ffi.Uint8> put(List<int> b) {
          final q = bufs.bytes(b.length);
          q.asTypedList(b.length).setAll(0, b);
          return q;
        }
        final uP = put(u);
        final oP = put(o);
        final ueP = put(ue);
        final oeP = put(oe);
        final id0P = put(id0);
        final pwP = put(pw);
        final userP = bufs.outInt();
        final ownerP = bufs.outInt();
        final fkP = bufs.bytes(32);
        final fkLenP = bufs.outSize();
        /* lot 382: the capacity of the file key buffer rides in the
           call like the other exports ( the core refuses a buffer that
           cannot hold the 32 bytes of an AES-256 key ) */
        final rc = call(scheme, r, lengthBytes, p, encryptMetadata ? 1 : 0,
            uP, u.length, oP, o.length, ueP, ue.length, oeP, oe.length, id0P,
            id0.length, pwP, pw.length, userP, ownerP, fkP, fkLenP, 32);
        if (rc != 0) return null;
        final n = fkLenP.value;
        /* lot 496: the core received a 32-byte capacity; its answer must
           never read beyond that fixed buffer, even if outLen is corrupt. */
        if (!cryptFixedLengthValid(n, 32)) return null;
        return (
          userOk: userP.value != 0,
          ownerOk: ownerP.value != 0,
          fileKey: n == 0 ? null : Uint8List.fromList(fkP.asTypedList(n)),
        );
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    return null;
  }
}

/* int pdfc_object_key(scheme, lengthBytes, fk, fkLen, obj, gen, out,
   outCap, &outLen) */
typedef _PermsC = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _PermsD = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);

/// The /Perms proof of the C++ core. Null when the symbol is absent or
/// no 'adb' mark rides in the decoded block.
({int p, bool encryptMetadata})? Function(Uint8List fileKey,
    Uint8List perms)? nativeDecryptPerms() {
  try {
    final lib = _coreLibrary();
    final call =
        lib.lookupFunction<_PermsC, _PermsD>('pdfc_decrypt_perms');
    return (Uint8List fileKey, Uint8List perms) {
      final bufs = _FfiBuffers();
      try {
        final fkP = bufs.bytes(fileKey.length);
        final pP = bufs.bytes(perms.length);
        final outP = bufs.outInt();
        final metaP = bufs.outInt();
        fkP.asTypedList(fileKey.length).setAll(0, fileKey);
        pP.asTypedList(perms.length).setAll(0, perms);
        final rc =
            call(fkP, fileKey.length, pP, perms.length, outP, metaP);
        if (rc != 0) return null;
        return (p: outP.value, encryptMetadata: metaP.value != 0);
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    return null;
  }
}

