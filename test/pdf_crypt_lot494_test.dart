/* Lot 494: the hardening of the crypt boundary, read on the sources:
   the scheme codes of the two sides, the measurable lock of the key
   pages and the allocator rule. SPDX-License-Identifier: MIT. */
import 'dart:io' show File;

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart'
    show CryptScheme;

String _read(String p) => File(p).readAsStringSync();

void main() {
  final head = _read('native/pdf_crypt/pdf_crypt_native.h');
  final cpp = _read('native/pdf_crypt/pdf_crypt_native.cpp');
  final binding =
      _read('lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart');
  final worker = _read('lib/render_worker/pdf_worker_main.dart');

  test('the Dart codes are the constants of the header', () {
    final defs = RegExp(r'#define PDFC_SCHEME_([A-Z0-9_]+) (\d+)')
        .allMatches(head)
        .map((m) => (m[1]!, int.parse(m[2]!)))
        .toList();
    expect(defs.length, 9);
    const byName = <String, CryptScheme>{
      'NONE': CryptScheme.none,
      'RC4_40': CryptScheme.rc4_40,
      'RC4_128': CryptScheme.rc4_128,
      'AES128': CryptScheme.aes128,
      'AES256R5': CryptScheme.aes256R5,
      'AES256R6': CryptScheme.aes256R6,
      'PUBSEC': CryptScheme.pubSec,
      'UNKNOWN': CryptScheme.unknown,
      'AESGCM': CryptScheme.aesGcm,
    };
    for (final (name, code) in defs) {
      expect(byName[name]!.code, code, reason: 'PDFC_SCHEME_$name');
    }
  });

  test('no native boundary reads the ordinal of the enum any more', () {
    final domain = _read('lib/features/pdf_crypt/domain/pdf_crypt.dart');
    final streams =
        _read('lib/features/pdf_crypt/domain/src/stream_crypt.dart');
    expect(domain, isNot(contains('.scheme.index')));
    expect(streams, isNot(contains('.scheme.index')));
    expect(domain, contains('.scheme.code'));
  });

  test('the lock of the key pages is measurable', () {
    expect(head, contains('PDFC_EXPORT int pdfc_session_locked(uint64_t h);'));
    expect(cpp, contains('PDFC_EXPORT int pdfc_session_locked(uint64_t h) {'));
    expect(binding, contains("('pdfc_session_locked')"));
    expect(binding, contains('keyLocked'));
    expect(worker, contains("crypt['keyLocked']"));
  });

  test('the allocator rule is written and the binding keeps it', () {
    expect(head, contains('pdfc_free or pdfc_free_secure'));
    expect(head, contains('/MD'));
    expect(head, contains('/MT'));
    final frees = RegExp(r"'(pdfc_free[a-z_]*)'")
        .allMatches(binding)
        .map((m) => m[1]!)
        .toSet();
    expect(frees, isNotEmpty);
    for (final f in frees) {
      expect(f == 'pdfc_free' || f == 'pdfc_free_secure', true,
          reason: 'a buffer of the core released by $f');
    }
  });
}
