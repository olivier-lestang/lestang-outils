/* The FFI binding of the C++ core ( lot 367 ): the exports of
   native/pdf_crypt/pdf_crypt_native.cpp, linked into the runner ( see
   windows/runner/CMakeLists.txt and linux/runner/CMakeLists.txt ),
   resolved on DynamicLibrary.process() like the libc calls of
   pdf_editor/io/file_lock.dart. nativeCryptPrimitives() answers
   null when a symbol is absent ( the CI runner, the web target ): the
   caller then falls back on the pure Dart twins. No allocation crosses
   the boundary: every call hands its input and output buffers, the
   malloc of package:ffi carries them ( lot 379: malloc answers a
   non-null pointer or throws OutOfMemoryError, so a failed allocation
   never reaches the C side as a null buffer ).
   lot 380: the password buffer handed to pdfc_check_password is the
   bytes of the revision, encoded by the domain ( passwordBytesFor ):
   32 padded PDFDocEncoding bytes for R2-R5, the UTF-8 of the SASLprep
   form for R6. The core never re-encodes, so this binding must never
   hand it the raw UTF-8 of the string either.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'crypt_primitives.dart';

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

  ffi.Pointer<ffi.Uint8> bytes(int n) {
    final p = malloc<ffi.Uint8>(n > 0 ? n : 1);
    _taken.add(p.cast<ffi.Void>());
    return p;
  }

  ffi.Pointer<ffi.Pointer<ffi.Uint8>> outBytes() {
    final p = malloc<ffi.Pointer<ffi.Uint8>>();
    _taken.add(p.cast<ffi.Void>());
    return p;
  }

  ffi.Pointer<ffi.UintPtr> outSize() {
    final p = malloc<ffi.UintPtr>();
    _taken.add(p.cast<ffi.Void>());
    return p;
  }

  ffi.Pointer<ffi.Int32> outInt() {
    final p = malloc<ffi.Int32>();
    _taken.add(p.cast<ffi.Void>());
    return p;
  }

  void free() {
    for (final p in _taken) {
      malloc.free(p);
    }
    _taken.clear();
  }
}

/// Resolves the C++ core on the process library. Null when the
/// symbols are absent: the pure Dart twins then answer.
CryptPrimitives? nativeCryptPrimitives() {
  try {
    final lib = ffi.DynamicLibrary.process();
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
    /* the CI runner carries no native crypt: the Dart twins walk */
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
    /* lot 375: an empty key refuses like the pure twin ( the C++ export answers -1 on keylen 0, a SIGFPE otherwise ) */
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

/* int pdfc_decrypt_pdf(int scheme, int lengthBytes, int encryptMetadata,
   const uint8_t* fileKey, size_t fileKeyLen, const uint8_t* in, size_t inLen,
   uint8_t** outBuf, size_t* outLen, int* allClear) */
typedef _DecryptPdfC = ffi.Int32 Function(
    ffi.Int32,
    ffi.Int32,
    ffi.Int32,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>);
typedef _DecryptPdfD = int Function(
    int,
    int,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Uint8>,
    int,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>);
typedef _FreeC = ffi.Void Function(ffi.Pointer<ffi.Void>);
typedef _FreeD = void Function(ffi.Pointer<ffi.Void>);

/// The answer of the native whole-file pass.
typedef PdfcDecryptResult = ({Uint8List bytes, bool allClear});

/// The whole-file pass of the C++ core, as a closure over the resolved
/// symbols ( the desktop path Olivier mandates: all the cryptography in
/// C++ ). Null when the symbols are absent ( the CI runner, the web
/// target ): the Dart twin of stream_crypt.dart then walks.
typedef PdfcDecryptFn = PdfcDecryptResult? Function(int scheme,
    int lengthBytes, bool encryptMetadata, Uint8List fileKey, Uint8List bytes);

PdfcDecryptFn? nativeDecryptPdf() {
  try {
    final lib = ffi.DynamicLibrary.process();
    final call =
        lib.lookupFunction<_DecryptPdfC, _DecryptPdfD>('pdfc_decrypt_pdf');
    final free = lib.lookupFunction<_FreeC, _FreeD>('pdfc_free');
    return (int scheme, int lengthBytes, bool encryptMetadata,
        Uint8List fileKey, Uint8List bytes) {
      final bufs = _FfiBuffers();
      try {
        final fkP = bufs.bytes(fileKey.length);
        final inP = bufs.bytes(bytes.length);
        final outP = bufs.outBytes();
        final lenP = bufs.outSize();
        final clearP = bufs.outInt();
        fkP.asTypedList(fileKey.length).setAll(0, fileKey);
        inP.asTypedList(bytes.length).setAll(0, bytes);
        final rc = call(
            scheme, lengthBytes, encryptMetadata ? 1 : 0, fkP, fileKey.length,
            inP, bytes.length, outP, lenP, clearP);
        if (rc != 0) return null;
        final n = lenP.value;
        final p = outP.value;
        try {
          final data = Uint8List.fromList(p.asTypedList(n));
          return (bytes: data, allClear: clearP.value != 0);
        } finally {
          /* lot 374: the malloc'd buffer leaves even when the copy throws */
          free(p.cast<ffi.Void>());
        }
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    /* the CI runner carries no native crypt: the Dart twin walks */
    return null;
  }
}

/* ---------------------------------------------------------------- */
/*  Lot 369: the standard security handler of the C++ core ( the
    desktop path Olivier mandates ): algorithm 2.B, 2.A, the /UE /OE
    /Perms unwraps, the object key and the stream decryption as
    closures over the resolved symbols. Each answers null when its
    symbol is absent ( the CI runner, the web target ): the pure Dart
    twins of the domain then walk. No allocation crosses the boundary
    except the malloc'd stream buffers, released inside with
    pdfc_free. */

/* int pdfc_hash_2b(pw, pwLen, salt8, udata, udataLen, out32) */
typedef _Hash2bC = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>);
typedef _Hash2bD = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>);

/// Algorithm 2.B ( the R6 hash ) of the C++ core, 32 bytes out.
Uint8List Function(Uint8List pw, Uint8List salt8, Uint8List udata)?
    nativeHash2b() {
  try {
    final lib = ffi.DynamicLibrary.process();
    final call = lib.lookupFunction<_Hash2bC, _Hash2bD>('pdfc_hash_2b');
    return (Uint8List pw, Uint8List salt8, Uint8List udata) {
      final bufs = _FfiBuffers();
      try {
        final pwP = bufs.bytes(pw.length);
        final saltP = bufs.bytes(8);
        final uP = bufs.bytes(udata.length);
        final outP = bufs.bytes(32);
        pwP.asTypedList(pw.length).setAll(0, pw);
        saltP.asTypedList(8).setAll(0, salt8);
        uP.asTypedList(udata.length).setAll(0, udata);
        final rc = call(pwP, pw.length, saltP, uP, udata.length, outP);
        if (rc != 0) throw StateError('pdfc_hash_2b refused');
        return Uint8List.fromList(outP.asTypedList(32));
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    return null;
  }
}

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
/// the symbol is absent ( the CI runner, the web target ): the Dart
/// twin then walks.
CheckPasswordFn? nativeCheckPassword() {
  try {
    final lib = ffi.DynamicLibrary.process();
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
typedef _ObjKeyC = ffi.Int32 Function(ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Pointer<ffi.UintPtr>);
typedef _ObjKeyD = int Function(int, int, ffi.Pointer<ffi.Uint8>, int, int,
    int, ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.UintPtr>);

/// Algorithm 3.1 of the C++ core: the object key of one object, at its
/// real length ( lot 382: 10 bytes for RC4-40, 16 for AESV2 and
/// RC4-128, the 32 bytes of the file key for AESV3 and AES-GCM; the
/// wrapper used to answer 32 bytes whatever the scheme, so an AES-128
/// signature string decrypted in AES-256 with 16 bytes of uninitialised
/// heap and an RC4 one ran with a key twice too long ).
Uint8List? Function(int scheme, int lengthBytes, Uint8List fileKey,
    int objNum, int genNum)? nativeObjectKey() {
  try {
    final lib = ffi.DynamicLibrary.process();
    final call = lib.lookupFunction<_ObjKeyC, _ObjKeyD>('pdfc_object_key');
    return (int scheme, int lengthBytes, Uint8List fileKey, int objNum,
        int genNum) {
      /* lot 382: the core refuses an empty or oversized file key,
         never let malloc( 0 ) reach asTypedList here */
      if (fileKey.isEmpty || fileKey.length > 32) return null;
      final bufs = _FfiBuffers();
      try {
        final fkP = bufs.bytes(fileKey.length);
        final outP = bufs.bytes(32);
        final lenP = bufs.outSize();
        fkP.asTypedList(fileKey.length).setAll(0, fileKey);
        lenP.value = 0;
        final rc = call(scheme, lengthBytes, fkP, fileKey.length, objNum,
            genNum, outP, 32, lenP);
        if (rc != 0) return null;
        final n = lenP.value;
        if (n == 0 || n > 32) return null;
        return Uint8List.fromList(outP.asTypedList(n));
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    return null;
  }
}

/* int pdfc_decrypt_stream(scheme, key, keyLen, raw, n, &outBuf, &outLen) */
typedef _DecStreamC = ffi.Int32 Function(ffi.Int32, ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr, ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>, ffi.Pointer<ffi.UintPtr>);
typedef _DecStreamD = int Function(int, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>);

/// One stream decrypted by the C++ core. Null when the bytes refuse
/// or the symbol is absent; the malloc'd buffer is released inside.
Uint8List? Function(int scheme, Uint8List key, Uint8List raw)?
    nativeDecryptStream() {
  try {
    final lib = ffi.DynamicLibrary.process();
    final call =
        lib.lookupFunction<_DecStreamC, _DecStreamD>('pdfc_decrypt_stream');
    final free = lib.lookupFunction<_FreeC, _FreeD>('pdfc_free');
    return (int scheme, Uint8List key, Uint8List raw) {
      final bufs = _FfiBuffers();
      try {
        final keyP = bufs.bytes(key.length);
        final inP = bufs.bytes(raw.length);
        final outP = bufs.outBytes();
        final lenP = bufs.outSize();
        keyP.asTypedList(key.length).setAll(0, key);
        inP.asTypedList(raw.length).setAll(0, raw);
        final rc =
            call(scheme, keyP, key.length, inP, raw.length, outP, lenP);
        if (rc != 0) return null; /* 1 refuses, -1 bad args */
        final n = lenP.value;
        final p = outP.value;
        try {
          return Uint8List.fromList(p.asTypedList(n));
        } finally {
          /* lot 374: the malloc'd buffer leaves even when the copy throws */
          free(p.cast<ffi.Void>());
        }
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    return null;
  }
}

/* int pdfc_decrypt_stream_auto(scheme, lengthBytes, fk, fkLen, obj, gen,
   raw, n, &outBuf, &outLen, &fallbackUsed) */
typedef _DecAutoC = ffi.Int32 Function(ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Int32, ffi.Int32,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>, ffi.Pointer<ffi.UintPtr>,
    ffi.Pointer<ffi.Int32>);
typedef _DecAutoD = int Function(int, int, ffi.Pointer<ffi.Uint8>, int, int,
    int, ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>, ffi.Pointer<ffi.Int32>);

/// The answer of the native stream decryption.
typedef DecStreamAutoResult = ({Uint8List content, bool fallbackUsed});

/// One stream decrypted by the C++ core with the object key derived
/// inside ( algorithm 3.1; lot 381: no raw file key fallback left, the
/// flag of the answer always reads false ). Null when nothing answers
/// or the symbol is absent.
DecStreamAutoResult? Function(int scheme, int lengthBytes, Uint8List fileKey,
    int objNum, int genNum, Uint8List raw)? nativeDecryptStreamAuto() {
  try {
    final lib = ffi.DynamicLibrary.process();
    final call = lib.lookupFunction<_DecAutoC, _DecAutoD>(
        'pdfc_decrypt_stream_auto');
    final free = lib.lookupFunction<_FreeC, _FreeD>('pdfc_free');
    return (int scheme, int lengthBytes, Uint8List fileKey, int objNum,
        int genNum, Uint8List raw) {
      final bufs = _FfiBuffers();
      try {
        final fkP = bufs.bytes(fileKey.length);
        final inP = bufs.bytes(raw.length);
        final outP = bufs.outBytes();
        final lenP = bufs.outSize();
        final fbP = bufs.outInt();
        fkP.asTypedList(fileKey.length).setAll(0, fileKey);
        inP.asTypedList(raw.length).setAll(0, raw);
        final rc = call(scheme, lengthBytes, fkP, fileKey.length, objNum,
            genNum, inP, raw.length, outP, lenP, fbP);
        if (rc != 0) return null; /* 1 nothing answered, -1 bad args */
        final n = lenP.value;
        final p = outP.value;
        try {
          final data = Uint8List.fromList(p.asTypedList(n));
          return (content: data, fallbackUsed: fbP.value != 0);
        } finally {
          /* lot 374: the malloc'd buffer leaves even when the copy throws */
          free(p.cast<ffi.Void>());
        }
      } finally {
        bufs.free();
      }
    };
  } catch (_) {
    return null;
  }
}

/* int pdfc_decrypt_perms(fileKey, fileKeyLen, perms, permsLen, &p, &meta) */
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
    final lib = ffi.DynamicLibrary.process();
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
