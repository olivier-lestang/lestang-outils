/* Lot 410: the frontier between the C++ core and Dart, PROVEN on the CI.
   The runner links native/pdf_crypt/pdf_crypt_native.cpp into its own
   executable, where DynamicLibrary.process() finds the exports; no test
   of the Dart suite ever reached that library, so the typedefs of
   crypt_primitives_native.dart met a real symbol only on the machine of
   the user. The analyze job builds the same source as libpdfc.so and
   exports PDFC_LIB: this file sweeps every export the header publishes,
   pins that the binding never names one the core does not carry, and
   compares the attached core with the pure Dart twin on the published
   paths. Without PDFC_LIB it skips, the local run keeps its twins.
   SPDX-License-Identifier: MIT. */
import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_dart.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart';

void main() {
  final path = Platform.environment['PDFC_LIB'] ?? '';
  if (path.isEmpty) {
    test('the C++/Dart frontier waits for the shared library of the CI',
        () {},
        skip: 'PDFC_LIB is not set: this runner carries no native core');
    return;
  }

  final header = File('native/pdf_crypt/pdf_crypt_native.h').readAsStringSync();
  final exported = RegExp(r'PDFC_EXPORT[^(]*\b(pdfc_\w+)\s*\(')
      .allMatches(header)
      .map((RegExpMatch m) => m.group(1)!)
      .toSet();

  test('the header still publishes the 31 exports of the core', () {
    /* lot 411: the four exports of the session joined the 23 of the
       lots 367-410 */
    /* lot 431: pdfc_last_error and pdfc_last_error_clear join the 27 */
    expect(exported.length, 32, reason: 'a forgotten export is a dead lot ( lot 494: pdfc_session_locked )');
  });

  test('every export of the header resolves in the shared library', () {
    final lib = ffi.DynamicLibrary.open(path);
    for (final String name in exported) {
      expect(lib.providesSymbol(name), isTrue,
          reason: '$name: the header publishes it, the library does not');
    }
  });

  test('the binding never names an export the header does not carry', () {
    final src = File(
            'lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart')
        .readAsStringSync();
    final looked = RegExp("'pdfc_[a-z0-9_]+'")
        .allMatches(src)
        .map((RegExpMatch m) => m.group(0)!.replaceAll("'", ""))
        .toSet();
    expect(looked, isNotEmpty, reason: 'the binding resolves no symbol at all');
    for (final String name in looked) {
      expect(exported, contains(name),
          reason: '$name: the binding looks it up, the core never exports it');
    }
  });

  test('the attached core answers what the Dart twin answers', () {
    attachCryptCoreLibrary(ffi.DynamicLibrary.open(path));
    final nat = nativeCryptPrimitives();
    expect(nat, isNotNull, reason: 'the library loaded but no symbol resolved');
    final twin = CryptPrimitivesDart();
    final data = List<int>.generate(200, (int i) => (i * 7 + 3) & 0xff);
    final key = List<int>.generate(16, (int i) => i + 1);
    final iv = List<int>.generate(16, (int i) => 16 - i);
    final block = List<int>.generate(32, (int i) => (i * 11) & 0xff);
    final rc4Key = <int>[1, 2, 3, 4, 5];
    expect(nat!.md5(data), twin.md5(data));
    expect(nat.sha256(data), twin.sha256(data));
    expect(nat.sha384(data), twin.sha384(data));
    expect(nat.sha512(data), twin.sha512(data));
    expect(nat.rc4(rc4Key, data), twin.rc4(rc4Key, data));
    expect(nat.aesCbcEncrypt(key, iv, block), twin.aesCbcEncrypt(key, iv, block));
    expect(nat.aesCbcDecrypt(key, iv, block), twin.aesCbcDecrypt(key, iv, block));
  });

  test('the attached core answers the published MD5 of abc', () {
    final nat = nativeCryptPrimitives()!;
    final digest = nat.md5('abc'.codeUnits);
    expect(digest.length, 16);
    expect(digest.map((int b) => b.toRadixString(16).padLeft(2, '0')).join(),
        '900150983cd24fb0d6963f7d28e17f72');
  });
}
