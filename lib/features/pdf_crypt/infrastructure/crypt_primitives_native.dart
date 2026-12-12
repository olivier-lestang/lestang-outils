/* The FFI binding of the C++ core ( lot 367 ): the exports of
   native/pdf_crypt/pdf_crypt_native.cpp, linked into the runner ( see
   windows/runner/CMakeLists.txt and linux/runner/CMakeLists.txt ),
   resolved on DynamicLibrary.process() like the libc calls of
   pdf_editor_v2/io/file_lock.dart. nativeCryptPrimitives() answers
   null when a symbol is absent ( the CI runner, the web target ): the
   caller then falls back on the pure Dart twins. No allocation crosses
   the boundary: every call hands its input and output buffers, the
   malloc of package:ffi carries them.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'crypt_primitives.dart';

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
    final inP = malloc<ffi.Uint8>(n == 0 ? 1 : n);
    final outP = malloc<ffi.Uint8>(outLen);
    try {
      inP.asTypedList(n).setAll(0, data);
      final rc = f(inP, n, outP);
      if (rc != 0) throw StateError('pdfc hash failed (rc=$rc)');
      return Uint8List.fromList(outP.asTypedList(outLen));
    } finally {
      malloc.free(inP);
      malloc.free(outP);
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
    final n = data.length;
    final keyP = malloc<ffi.Uint8>(key.length);
    final inP = malloc<ffi.Uint8>(n == 0 ? 1 : n);
    final outP = malloc<ffi.Uint8>(n == 0 ? 1 : n);
    try {
      keyP.asTypedList(key.length).setAll(0, key);
      inP.asTypedList(n).setAll(0, data);
      final rc = _rc4(keyP, key.length, inP, n, outP);
      if (rc != 0) throw StateError('pdfc rc4 failed (rc=$rc)');
      return Uint8List.fromList(outP.asTypedList(n));
    } finally {
      malloc.free(keyP);
      malloc.free(inP);
      malloc.free(outP);
    }
  }

  static Uint8List _aes(
      _AesD f, List<int> key, List<int> iv, List<int> data) {
    if (data.length % 16 != 0) {
      throw ArgumentError('AES-CBC data must be a multiple of 16 bytes');
    }
    final n = data.length;
    final keyP = malloc<ffi.Uint8>(key.length);
    final ivP = malloc<ffi.Uint8>(16);
    final inP = malloc<ffi.Uint8>(n == 0 ? 1 : n);
    final outP = malloc<ffi.Uint8>(n == 0 ? 1 : n);
    try {
      keyP.asTypedList(key.length).setAll(0, key);
      ivP.asTypedList(16).setAll(0, iv);
      inP.asTypedList(n).setAll(0, data);
      final rc = f(keyP, key.length * 8, ivP, inP, n, outP);
      if (rc != 0) throw StateError('pdfc aes failed (rc=$rc)');
      return Uint8List.fromList(outP.asTypedList(n));
    } finally {
      malloc.free(keyP);
      malloc.free(ivP);
      malloc.free(inP);
      malloc.free(outP);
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
      final fkP = malloc<ffi.Uint8>(fileKey.length);
      final inP = malloc<ffi.Uint8>(bytes.length);
      final outP = malloc<ffi.Pointer<ffi.Uint8>>();
      final lenP = malloc<ffi.UintPtr>();
      final clearP = malloc<ffi.Int32>();
      try {
        fkP.asTypedList(fileKey.length).setAll(0, fileKey);
        inP.asTypedList(bytes.length).setAll(0, bytes);
        final rc = call(
            scheme, lengthBytes, encryptMetadata ? 1 : 0, fkP, fileKey.length,
            inP, bytes.length, outP, lenP, clearP);
        if (rc != 0) return null;
        final n = lenP.value;
        final p = outP.value;
        final data = Uint8List.fromList(p.asTypedList(n));
        free(p.cast<ffi.Void>());
        return (bytes: data, allClear: clearP.value != 0);
      } finally {
        malloc.free(fkP);
        malloc.free(inP);
        malloc.free(outP);
        malloc.free(lenP);
        malloc.free(clearP);
      }
    };
  } catch (_) {
    /* the CI runner carries no native crypt: the Dart twin walks */
    return null;
  }
}
