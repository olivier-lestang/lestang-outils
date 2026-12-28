part of 'crypt_primitives_native.dart';

/* Module: the native crypt session and its last-error channel.
   This shared-library part keeps session handles and private FFI typedefs
   encapsulated while the entry point retains the existing public API. */

/* ---------------------------------------------------------------- */
/*  Lot 411: the SESSION, the file key never in Dart.                */
/*  Every export above hands the key BACK to this process ( the      */
/*  check password answers it, the two passes take it ), so the heap */
/*  of the Dart isolate carried the secret of the document for the   */
/*  whole session. The four exports below keep it in the core: this  */
/*  file hands a password and gets a handle, and the handle names a  */
/*  key no Dart byte ever holds.                                     */
/* ---------------------------------------------------------------- */

/* uint64_t pdfc_session_open(scheme, r, lengthBytes, p, encryptMetadata,
   u, uLen, o, oLen, ue, ueLen, oe, oeLen, id0, id0Len, pw, pwLen,
   &userOk, &ownerOk) */
typedef _SessOpenC = ffi.Uint64 Function(
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);
typedef _SessOpenD = int Function(
    int,
    int,
    int,
    int,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.Int32>);

/* int pdfc_session_decrypt_file(h, inPath, inPathLen, outPath, outPathLen,
   &allClear) */
typedef _SessFileC = ffi.Int32 Function(
    ffi.Uint64,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Int32>);
/* lot 411: the handle is an int on the Dart side, like every native
   integer of a ...D typedef ( the rule of the lot 374 at the head of this
   file ): ffi.Uint64 only lives in the ...C signature */
typedef _SessFileD = int Function(int, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Int32>);

/* int pdfc_session_decrypt_stream(h, obj, gen, raw, n, &outBuf, &outLen,
   &fallbackUsed) */
typedef _SessStreamC = ffi.Int32 Function(
    ffi.Uint64,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>);
typedef _SessStreamD = int Function(
    int,
    int,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>);

/* int pdfc_session_close(h) */
typedef _SessCloseC = ffi.Int32 Function(ffi.Uint64);
typedef _SessCloseD = int Function(int);

/* int pdfc_session_locked(h), lot 494 */
typedef _SessLockedC = ffi.Int32 Function(ffi.Uint64);
typedef _SessLockedD = int Function(int);

/// One session of the C++ core, seen from Dart: a handle and the three
/// calls that use it. The key the handle names never crosses the
/// boundary, so this object is a name and not a secret: a crash dump of
/// the isolate carries an integer where the lots before carried the file
/// key of the document.
class CryptNativeSession {
  CryptNativeSession._(this.handle, this._file, this._stream, this._close,
      {this.lockedCall});

  /// The handle of the core: 0 never reaches an instance, the open
  /// answers null instead.
  final int handle;

  final ({bool wrote, bool allClear})? Function(
      int handle, String inPath, String outPath) _file;
  final Uint8List? Function(int handle, int obj, int gen, Uint8List raw)
      _stream;
  final int Function(int handle) _close;

  /// lot 494: the read of the lock of the key pages, null when the
  /// export is absent ( a runner built before this lot ).
  final int Function(int handle)? lockedCall;

  bool _closed = false;

  /// The file to file pass of the lot 405 with the key of this session:
  /// null on a bad argument or an IO failure, [wrote] false on a refusal.
  ({bool wrote, bool allClear})? decryptFile(String inPath, String outPath) {
    if (_closed) return null;
    return _file(handle, inPath, outPath);
  }

  /// One stream under the object key of algorithm 3.1, derived by the
  /// core ( the /Contents of a signature ): null when the bytes refuse
  /// ( the tag of an AES-GCM stream does not authenticate, the PKCS#7
  /// padding is wrong ) or when the session is closed.
  Uint8List? decryptStream(int obj, int gen, Uint8List raw) {
    if (_closed) return null;
    return _stream(handle, obj, gen, raw);
  }

  /// Releases the key of the core. Closing twice is a no-op of this side,
  /// so the [finally] of a caller never has to know whether another path
  /// already closed the session.
  void close() {
    if (_closed || handle == 0) return;
    _closed = true;
    _close(handle);
  }

  /// lot 494: what the OS answered for the pages of the key. True when
  /// VirtualLock or mlock took, false when it refused, null when the
  /// export is absent or the handle is unknown.
  bool? get keyLocked {
    final call = lockedCall;
    if (call == null || _closed) return null;
    final rc = call(handle);
    return rc < 0 ? null : rc == 1;
  }
}

/// True when the four exports of the session resolve in this process: the
/// render worker says so once at start, next to `crypt native: true`.
bool nativeCryptSessionAvailable() {
  try {
    final lib = _coreLibrary();
    return lib.providesSymbol('pdfc_session_open') &&
        lib.providesSymbol('pdfc_session_decrypt_file') &&
        lib.providesSymbol('pdfc_session_decrypt_stream') &&
        lib.providesSymbol('pdfc_session_close');
  } catch (_) {
    /* the web target carries no library at all */
    return false;
  }
}

/// Resolves the four exports of the session and opens one: the password
/// check of the lots 369-382 runs in the core, and the file key it derives
/// stays there. Null when a symbol is absent ( the CI runner, the web
/// target, a runner built by the lots before ), when the password opens
/// nothing, or when the core refused the arguments: the caller then
/// refuses the copy ( lot 612: the Dart twin left ).
///
/// [pw] is the bytes of the revision ( passwordBytesFor ), never the raw
/// UTF-8 of a String: the core pads and truncates, it never re-encodes.
CryptNativeSession? nativeCryptSessionOpen(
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
    Uint8List pw) {
  try {
    final lib = _coreLibrary();
    final openCall =
        lib.lookupFunction<_SessOpenC, _SessOpenD>('pdfc_session_open');
    final fileCall = lib
        .lookupFunction<_SessFileC, _SessFileD>('pdfc_session_decrypt_file');
    final streamCall = lib.lookupFunction<_SessStreamC, _SessStreamD>(
        'pdfc_session_decrypt_stream');
    final closeCall =
        lib.lookupFunction<_SessCloseC, _SessCloseD>('pdfc_session_close');
    final secureFree =
        lib.lookupFunction<_FreeSecureC, _FreeSecureD>('pdfc_free_secure');
    final free = lib.lookupFunction<_FreeC, _FreeD>('pdfc_free');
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
      final h = openCall(scheme, r, lengthBytes, p, encryptMetadata ? 1 : 0,
          uP, u.length, oP, o.length, ueP, ue.length, oeP, oe.length, id0P,
          id0.length, pwP, pw.length, userP, ownerP);
      if (h == 0) return null;
      return _sessionFrom(h, fileCall, streamCall, closeCall, secureFree, free);
    } finally {
      bufs.free();
    }
  } catch (_) {
    /* a missing symbol, a refused argument: the caller refuses */
    return null;
  }
}

/// Builds the object around a live handle with the calls already
/// resolved: the password open of the lot 411 and the adopted key of the
/// lot 432 walk THIS body, so an adoption can never drift from an open on
/// a closure, a buffer or a wipe.
CryptNativeSession _sessionFrom(
    int h,
    _SessFileD fileCall,
    _SessStreamD streamCall,
    _SessCloseD closeCall,
    _FreeSecureD secureFree,
    _FreeD free) {
  /* lot 494: one optional read, shared by the password open and the
     adopted key, so the two paths cannot drift apart. */
  int Function(int)? lockedCall;
  try {
    lockedCall = _coreLibrary()
        .lookupFunction<_SessLockedC, _SessLockedD>('pdfc_session_locked');
  } catch (_) {
    lockedCall = null;
  }
  return CryptNativeSession._(
      h,
      (int handle, String inPath, String outPath) {
    final b = _FfiBuffers();
    try {
      /* the paths travel as UTF-8 bytes, the core converts them to
         UTF-16 behind the boundary ( pdfcWidePath, lot 410 ) */
      final inB = utf8.encode(inPath);
      final outB = utf8.encode(outPath);
      final inP = b.bytes(inB.length);
      final outP = b.bytes(outB.length);
      final clearP = b.outInt();
      inP.asTypedList(inB.length).setAll(0, inB);
      outP.asTypedList(outB.length).setAll(0, outB);
      clearP.value = 0;
      final rc = fileCall(
          handle, inP, inB.length, outP, outB.length, clearP);
      if (rc < 0) return null;
      return (wrote: rc == 0, allClear: clearP.value != 0);
    } finally {
      b.free();
    }
  }, (int handle, int obj, int gen, Uint8List raw) {
    final b = _FfiBuffers();
    try {
      final rawP = b.bytes(raw.length);
      final outP = b.outBytes();
      final lenP = b.outSize();
      final fbP = b.outInt();
      rawP.asTypedList(raw.length).setAll(0, raw);
      outP.value = ffi.nullptr;
      lenP.value = 0;
      fbP.value = 0;
      final rc = streamCall(handle, obj, gen, rawP, raw.length, outP,
          lenP, fbP);
      final p = outP.value;
      final n = lenP.value;
      if (rc != 0) {
        if (p != ffi.nullptr) {
          _releaseCryptStream(p, n, raw.length, secureFree, free);
        }
        return null;
      }
      return copyCryptStreamBuffer(p, n, raw.length, secureFree, free);
    } finally {
      b.free();
    }
  }, (int handle) => closeCall(handle), lockedCall: lockedCall);
}

/* uint64_t pdfc_session_adopt(scheme, lengthBytes, encryptMetadata, fk,
   fkLen) */
typedef _SessAdoptC = ffi.Uint64 Function(
    ffi.Int32, ffi.Int32, ffi.Int32, ffi.Pointer<ffi.Uint8>, ffi.UintPtr);
typedef _SessAdoptD = int Function(
    int, int, int, ffi.Pointer<ffi.Uint8>, int);

/// lot 432: one session of the core opened from the FILE KEY the check of
/// the lots 369-382 already derived, so an opening pays 2.B once instead
/// of twice. Null when the export is absent ( a runner built by the lots
/// before ), when the core refused the key, or when it is longer than the
/// 32 bytes a file key can be: the caller falls back to
/// [nativeCryptSessionOpen] with the password.
CryptNativeSession? nativeCryptSessionAdopt(
    int scheme, int lengthBytes, bool encryptMetadata, Uint8List fk) {
  if (fk.isEmpty || fk.length > 32) return null;
  try {
    final lib = _coreLibrary();
    final adoptCall =
        lib.lookupFunction<_SessAdoptC, _SessAdoptD>('pdfc_session_adopt');
    final fileCall = lib
        .lookupFunction<_SessFileC, _SessFileD>('pdfc_session_decrypt_file');
    final streamCall = lib.lookupFunction<_SessStreamC, _SessStreamD>(
        'pdfc_session_decrypt_stream');
    final closeCall =
        lib.lookupFunction<_SessCloseC, _SessCloseD>('pdfc_session_close');
    final secureFree =
        lib.lookupFunction<_FreeSecureC, _FreeSecureD>('pdfc_free_secure');
    final free = lib.lookupFunction<_FreeC, _FreeD>('pdfc_free');
    final bufs = _FfiBuffers();
    try {
      final fkP = bufs.bytes(fk.length);
      fkP.asTypedList(fk.length).setAll(0, fk);
      final h = adoptCall(
          scheme, lengthBytes, encryptMetadata ? 1 : 0, fkP, fk.length);
      if (h == 0) return null;
      return _sessionFrom(h, fileCall, streamCall, closeCall, secureFree, free);
    } finally {
      bufs.free();
    }
  } catch (_) {
    /* a missing symbol, a refused key: the password path decides */
    return null;
  }
}

/* lot 496: the session _ex variant adds the real allocation capacity. */
typedef _SessPdfExC = ffi.Int32 Function(
    ffi.Uint64,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.UintPtr>);
typedef _SessPdfExD = int Function(
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>,
    ffi.Pointer<ffi.UintPtr>);

/// lot 433: the WHOLE document in memory, decrypted with the key of a live
/// session, the ciphertext read by the core. Null when the export is absent
/// ( a core older than this lot ), when the handle is unknown or closed,
/// when the file cannot be read or when the pass refuses it: the caller
/// then keeps its file pass.
///
/// [bytes] is a copy of the core's buffer, which this call wipes and frees
/// before it answers: the clear text lives in exactly one [Uint8List] and
/// in no file.
({Uint8List bytes, bool allClear})? nativeCryptSessionClearBytes(
    int handle, String inPath) {
  try {
    final lib = _coreLibrary();
    final call = lib.lookupFunction<_SessPdfExC, _SessPdfExD>(
        'pdfc_session_decrypt_pdf_ex');
    final freeSecure =
        lib.lookupFunction<_FreeSecureC, _FreeSecureD>('pdfc_free_secure');
    final free = lib.lookupFunction<_FreeC, _FreeD>('pdfc_free');
    final inB = utf8.encode(inPath);
    final bufs = _FfiBuffers();
    try {
      final inP = bufs.bytes(inB.length);
      inP.asTypedList(inB.length).setAll(0, inB);
      final outP = bufs.outBytes();
      final lenP = bufs.outSize();
      final capP = bufs.outSize();
      final clearP = bufs.outInt();
      outP.value = ffi.nullptr;
      lenP.value = 0;
      capP.value = 0;
      clearP.value = 0;
      final rc =
          call(handle, inP, inB.length, outP, lenP, clearP, capP);
      final buf = outP.value;
      final len = lenP.value;
      final capacity = capP.value;
      /* lot 496: test rc BEFORE the Dart allocation or copy. Every exit
         releases a returned buffer, and freeSecure always sits in the
         helper's finally so a Dart copy failure cannot leak clear bytes. */
      if (rc != 0) {
        if (buf != ffi.nullptr) {
          _releaseCryptDocument(buf, capacity, freeSecure, free);
        }
        return null;
      }
      final bytes =
          copyCryptDocumentBuffer(buf, len, capacity, freeSecure, free);
      if (bytes == null) return null;
      return (bytes: bytes, allClear: clearP.value != 0);
    } finally {
      bufs.free();
    }
  } catch (_) {
    /* a missing symbol, a refused file: the file pass answers */
    return null;
  }
}

/* ---------------------------------------------------------------- */
/*  Lot 431: the reason of the last trapped exception.                */
/*  A refused argument and a thrown std::string used to read the same  */
/*  from here ( one -1 ). The core names the export now, the caller    */
/*  puts that name in its log and clears the message.                  */
/* ---------------------------------------------------------------- */

/* const char *pdfc_last_error(void) */
typedef _LastErrorC = ffi.Pointer<ffi.Uint8> Function();
typedef _LastErrorD = ffi.Pointer<ffi.Uint8> Function();

/* void pdfc_last_error_clear(void) */
typedef _LastErrorClearC = ffi.Void Function();
typedef _LastErrorClearD = void Function();

/// The message of the last exception the core trapped on THIS thread, or
/// null when nothing threw since the last clear, when the runner carries
/// no core, or when that core is older than the lot 431. The message
/// names the export alone, never an argument: a path or a password has no
/// business in a log. [clear] forgets it once read, so a later refusal of
/// an argument cannot show a stale reason.
String? cryptCoreLastError({bool clear = true}) {
  try {
    final lib = _coreLibrary();
    final read =
        lib.lookupFunction<_LastErrorC, _LastErrorD>('pdfc_last_error');
    final p = read();
    if (p == ffi.nullptr) return null;
    final bytes = <int>[];
    for (var i = 0; i < 512; i++) {
      final b = p[i];
      if (b == 0) break;
      bytes.add(b);
    }
    if (clear) {
      final forget =
          lib.lookupFunction<_LastErrorClearC, _LastErrorClearD>(
              'pdfc_last_error_clear');
      forget();
    }
    return bytes.isEmpty ? null : utf8.decode(bytes, allowMalformed: true);
  } catch (_) {
    /* a runner of the lots before, the web target: no message to read */
    return null;
  }
}
