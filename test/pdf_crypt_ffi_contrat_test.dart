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
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart'
    show nativeObjectKey;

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
}
