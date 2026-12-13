/* Lot 374: the FFI contract pins. The CryptScheme ordinals are the
   contract with the C++ core ( the .h documents 1 rc4_40, 2 rc4_128,
   3 aes128, 4 aes256R5, 5 aes256R6 ): inserting a value in the Dart enum
   shifts every following ordinal and the native side would silently
   decrypt with the wrong scheme ( RC4 has no integrity check, the
   garbage would pass ). The first test pins the ordinals everywhere
   ( the CI runner included ), the second compares the native object key
   against the pure Dart twin on every scheme when the symbols resolve
   ( desktop only, early return on the CI runner ).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart' show rc4;
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart'
    show nativeDecryptStream, nativeDecryptStreamAuto, nativeObjectKey;

/* int pdfc_rc4(key, keylen, in, n, out) */
typedef _Rc4C = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Pointer<ffi.Uint8>);
typedef _Rc4D = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Uint8>);

/* int pdfc_u_2a(pw32, id0, id0Len, key, keyLen, r, out, outLen) */
typedef _U2aC = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Int32, ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.UintPtr>);
typedef _U2aD = int Function(ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Uint8>, int, int, ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.UintPtr>);

/* int pdfc_decrypt_o(ok, okLen, o, oLen, r, out, outCap) */
typedef _DecOC = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Pointer<ffi.Uint8>, ffi.UintPtr, ffi.Int32, ffi.Pointer<ffi.Uint8>, ffi.Size);
typedef _DecOD = int Function(ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Uint8>, int, int, ffi.Pointer<ffi.Uint8>, int);

/* int pdfc_decrypt_stream(scheme, key, keyLen, raw, n, outBuf, outLen) */
typedef _DecStreamC = ffi.Int32 Function(ffi.Int32, ffi.Pointer<ffi.Uint8>,
    ffi.UintPtr, ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Pointer<ffi.Uint8>>, ffi.Pointer<ffi.UintPtr>);
typedef _DecStreamD = int Function(int, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, int, ffi.Pointer<ffi.Pointer<ffi.Uint8>>,
    ffi.Pointer<ffi.UintPtr>);

/* int pdfc_hash_2b(pw, pwLen, salt, udata, udataLen, out32) */
typedef _Hash2bC = ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, ffi.UintPtr,
    ffi.Pointer<ffi.Uint8>);
typedef _Hash2bD = int Function(ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>, ffi.Pointer<ffi.Uint8>, int,
    ffi.Pointer<ffi.Uint8>);

EncryptInfo encOfLen(CryptScheme s, int lengthBytes) => EncryptInfo(
      filter: 'Standard',
      v: (s == CryptScheme.aes256R5 || s == CryptScheme.aes256R6) ? 5 : 2,
      r: 6,
      p: -4,
      lengthBytes: lengthBytes,
      encryptMetadata: true,
      cfm: '',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(0),
      o: Uint8List(0),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: Uint8List(16),
      scheme: s,
    );

EncryptInfo encOf(CryptScheme s) => EncryptInfo(
      filter: 'Standard',
      v: (s == CryptScheme.aes256R5 || s == CryptScheme.aes256R6) ? 5 : 2,
      r: 6,
      p: -4,
      lengthBytes:
          (s == CryptScheme.aes256R5 || s == CryptScheme.aes256R6) ? 32 : 16,
      encryptMetadata: true,
      cfm: '',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(0),
      o: Uint8List(0),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: Uint8List(16),
      scheme: s,
    );

void main() {
  test('the CryptScheme ordinals pin the C++ contract (1..5)', () {
    expect(CryptScheme.none.index, 0);
    expect(CryptScheme.rc4_40.index, 1);
    expect(CryptScheme.rc4_128.index, 2);
    expect(CryptScheme.aes128.index, 3);
    expect(CryptScheme.aes256R5.index, 4);
    expect(CryptScheme.aes256R6.index, 5);
    expect(CryptScheme.pubSec.index, 6);
    expect(CryptScheme.unknown.index, 7);
  });

  test('the native object key matches the Dart twin on every scheme', () {
    final nat = nativeObjectKey();
    if (nat == null) return; /* the CI runner carries no native symbols */
    final fk = Uint8List.fromList(List<int>.filled(32, 0xAB));
    for (final s in [
      CryptScheme.rc4_40,
      CryptScheme.rc4_128,
      CryptScheme.aes128,
      CryptScheme.aes256R5,
      CryptScheme.aes256R6,
    ]) {
      final e = encOf(s);
      final a = nat(e.scheme.index, e.lengthBytes, fk, 42, 3);
      final b = objectKeyOfDart(e, fk, 42, 3);
      expect(a, isNotNull, reason: 'scheme ${s.index} must resolve natively');
      expect(a, b, reason: 'scheme ${s.index}: native != Dart twin');
    }
  });

  test('an empty key refuses on the pure Dart twins (lot 375, CI too)', () {
    expect(rc4(const <int>[], [1, 2, 3]), Uint8List.fromList([0, 0, 0]));
    final e = encOf(CryptScheme.rc4_128);
    expect(
        decryptStreamWithKey(e, Uint8List(0), Uint8List.fromList([1, 2, 3])),
        isNull);
  });

  test('a zero key length answers -1 natively, never a SIGFPE (lot 375)', () {
    if (nativeObjectKey() == null) return; /* the CI runner has no native symbols */
    final ds = nativeDecryptStream();
    expect(ds, isNotNull);
    expect(
        ds!(CryptScheme.rc4_128.index, Uint8List(0), Uint8List.fromList([1, 2, 3])),
        isNull,
        reason: 'pdfc_decrypt_stream with keyLen 0 must answer -1, not crash');
    final da = nativeDecryptStreamAuto();
    expect(da, isNotNull);
    expect(
        da!(CryptScheme.rc4_128.index, 16, Uint8List(0), 42, 3,
            Uint8List.fromList([1, 2, 3])),
        isNull,
        reason: 'pdfc_decrypt_stream_auto with fkLen 0 must answer -1');
    /* the raw export itself: pdfc_rc4(keylen=0) -> -1 and the process lives */
    final lib = ffi.DynamicLibrary.process();
    final rc4c = lib.lookupFunction<_Rc4C, _Rc4D>('pdfc_rc4');
    final keyP = malloc<ffi.Uint8>(1);
    final inP = malloc<ffi.Uint8>(3);
    final outP = malloc<ffi.Uint8>(3);
    try {
      inP.asTypedList(3).setAll(0, [1, 2, 3]);
      expect(rc4c(keyP, 0, inP, 3, outP), -1);
    } finally {
      malloc.free(keyP);
      malloc.free(inP);
      malloc.free(outP);
    }
  });

  test('a malformed /Length is clamped like the C++ core (lot 376, CI too)', () {
    expect(clampLengthBytes(2, 124999999), 16);
    expect(clampLengthBytes(2, -5), 5);
    expect(clampLengthBytes(2, 16), 16);
    expect(clampLengthBytes(2, 5), 5);
    expect(clampLengthBytes(4, 16), 16);
    expect(clampLengthBytes(5, 999), 32);
    /* the object key never leaves 1..16 bytes, no RangeError */
    final fk = Uint8List.fromList(List<int>.filled(32, 0xAB));
    for (final lb in [-10, 0, 5, 16, 124999999]) {
      final e = encOfLen(CryptScheme.rc4_128, lb);
      final k = objectKeyOfDart(e, fk, 42, 3);
      expect(k.length >= 1 && k.length <= 16, isTrue, reason: 'lengthBytes=$lb');
    }
  });

  test('a malformed AES object key refuses, no ArgumentError (lot 376, CI too)', () {
    final e = encOfLen(CryptScheme.aes128, 0); /* keep = 5 bytes */
    final fk = Uint8List.fromList(List<int>.filled(16, 0xAB));
    final objKey = objectKeyOfDart(e, fk, 42, 3);
    expect(objKey.length, 5);
    final raw = Uint8List.fromList(List<int>.filled(48, 0x42));
    expect(decryptStreamWithKey(e, objKey, raw), isNull);
  });

  test('a truncated /U or /O in R5/R6 refuses, no RangeError (lot 377, CI too)', () {
    EncryptInfo r6with(int uLen, int oLen) => EncryptInfo(
          filter: 'Standard',
          v: 5,
          r: 6,
          p: -4,
          lengthBytes: 32,
          encryptMetadata: true,
          cfm: '',
          stmF: 'StdCF',
          strF: 'StdCF',
          u: Uint8List(uLen),
          o: Uint8List(oLen),
          ue: Uint8List(32),
          oe: Uint8List(32),
          perms: Uint8List(16),
          id0: Uint8List(16),
          scheme: CryptScheme.aes256R6,
        );
    for (final n in [0, 31, 32, 40, 47]) {
      final e = r6with(n, 48);
      expect(e.hasWellFormedEntries, isFalse, reason: 'u=$n');
      expect(() => validateUserPasswordDart(e, 'pw'), returnsNormally);
      expect(validateUserPasswordDart(e, 'pw'), isFalse);
      expect(() => validateOwnerPasswordDart(e, 'pw'), returnsNormally);
      expect(validateOwnerPasswordDart(e, 'pw'), isFalse);
      expect(checkPasswordOfDart(e, 'pw').fileKey, isNull);
    }
    final ok = r6with(48, 48);
    expect(ok.hasWellFormedEntries, isTrue);
    expect(() => validateUserPasswordDart(ok, 'pw'), returnsNormally);
    expect(validateUserPasswordDart(ok, 'pw'), isFalse); /* wrong pw, no throw */
  });

  test('giant decimal numbers clamp like atol, no FormatException (lot 377, CI too)', () {
    final e = encOf(CryptScheme.rc4_128);
    final fk = Uint8List.fromList(List<int>.filled(16, 0xAB));
    final pdf = [
      '%PDF-1.4',
      '99999999999999999999 0 obj',
      '<< /Length 99999999999999999999 >>',
      'stream',
      'AAAAAAAAAAAAAAAA',
      'endstream',
      'endobj',
      'trailer',
      '<< /Size 2 /Root 1 0 R /Encrypt 9 0 R >>',
      'startxref',
      '99999999999999999999999999',
      '%%EOF',
      '',
    ].join('\n');
    final bytes = Uint8List.fromList(utf8.encode(pdf));
    expect(() => decryptPdfBytesDart(e, fk, bytes), returnsNormally);
  });

  test('a key length above 16 answers -1 natively, ki[16] never overflows (lot 378)', () {
    if (nativeObjectKey() == null) return; /* the CI runner has no native symbols */
    final lib = ffi.DynamicLibrary.process();
    final u2a = lib.lookupFunction<_U2aC, _U2aD>('pdfc_u_2a');
    final decO = lib.lookupFunction<_DecOC, _DecOD>('pdfc_decrypt_o');
    final pwP = malloc<ffi.Uint8>(32);
    final idP = malloc<ffi.Uint8>(16);
    final keyP = malloc<ffi.Uint8>(100);
    final oP = malloc<ffi.Uint8>(48);
    final outP = malloc<ffi.Uint8>(32);
    final lenP = malloc<ffi.UintPtr>();
    try {
      expect(u2a(pwP, idP, 16, keyP, 100, 6, outP, lenP), -1,
          reason: 'pdfc_u_2a keyLen 100 must answer -1, not overflow ki[16]');
      expect(decO(keyP, 100, oP, 48, 6, outP, 32), -1,
          reason: 'pdfc_decrypt_o okLen 100 must answer -1, not overflow ki[16]');
    } finally {
      malloc.free(pwP);
      malloc.free(idP);
      malloc.free(keyP);
      malloc.free(oP);
      malloc.free(outP);
      malloc.free(lenP);
    }
  });

  test('lot 379: keyLen above 32 answers -1, a 200-byte password hashes as its head', () {
    if (nativeObjectKey() == null) return; /* the CI runner has no native symbols */
    final lib = ffi.DynamicLibrary.process();
    final dec =
        lib.lookupFunction<_DecStreamC, _DecStreamD>('pdfc_decrypt_stream');
    final h2b = lib.lookupFunction<_Hash2bC, _Hash2bD>('pdfc_hash_2b');
    final keyP = malloc<ffi.Uint8>(40);
    final rawP = malloc<ffi.Uint8>(32);
    final outP = malloc<ffi.Pointer<ffi.Uint8>>();
    final lenP = malloc<ffi.UintPtr>();
    final pwP = malloc<ffi.Uint8>(200);
    final saltP = malloc<ffi.Uint8>(8);
    final h1 = malloc<ffi.Uint8>(32);
    final h2 = malloc<ffi.Uint8>(32);
    try {
      expect(dec(2, keyP, 33, rawP, 32, outP, lenP), -1,
          reason: 'keyLen 33 must answer -1, never read past the key');
      for (var i = 0; i < 200; i++) {
        pwP[i] = 65;
      }
      for (var i = 0; i < 8; i++) {
        saltP[i] = i;
      }
      expect(h2b(pwP, 200, saltP, ffi.nullptr, 0, h1), 0);
      expect(h2b(pwP, 127, saltP, ffi.nullptr, 0, h2), 0);
      expect(h1.asTypedList(32), h2.asTypedList(32),
          reason: 'the 200-byte password must hash as its 127-byte head');
    } finally {
      for (final p in [keyP, rawP, pwP, saltP, h1, h2]) {
        malloc.free(p);
      }
      malloc.free(outP);
      malloc.free(lenP);
    }
  });

  test('lot 379: hash2B clamps the password to 127 bytes like the C++ core', () {
    final salt = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
    final long = List<int>.filled(200, 65);
    final head = List<int>.filled(127, 65);
    expect(hash2B(long, salt, const []), hash2B(head, salt, const []));
  });
}
