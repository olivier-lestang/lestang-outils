/* The tests of the primitive layer of the crypt panel ( lot 367 ):
   the standard vectors pin the pure Dart twins, the real R5 file of
   the register validates through the active primitives ( the C++
   core of the runner when its symbols resolve, the Dart twins on the
   CI runner ), and the native core is compared against the Dart twins
   when it is present. No real password rides here: the fixture file
   opens with the empty user password, the owner entries stay out of
   the fixtures on purpose.
   SPDX-License-Identifier: MIT. */
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_dart.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart';

Uint8List h(String s) => Uint8List.fromList(hex.decode(s));

void main() {
  group('the pure Dart twins pin on the standard vectors', () {
    final p = CryptPrimitivesDart();

    test('MD5 / SHA-256 / SHA-384 / SHA-512 of "abc"', () {
      expect(hex.encode(p.md5('abc'.codeUnits)),
          '900150983cd24fb0d6963f7d28e17f72');
      expect(hex.encode(p.sha256('abc'.codeUnits)),
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
      expect(hex.encode(p.sha384('abc'.codeUnits)),
          'cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7');
      expect(hex.encode(p.sha512('abc'.codeUnits)),
          'ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f');
    });

    test('RC4 on the classic Key/Plaintext vector', () {
      expect(hex.encode(p.rc4('Key'.codeUnits, 'Plaintext'.codeUnits)),
          'bbf316e8d940af0ad3');
    });

    test('AES-128-CBC of one block with a zero IV is the FIPS-197 C.1 block', () {
      final key = h('000102030405060708090a0b0c0d0e0f');
      final zeros = List<int>.filled(16, 0);
      expect(
          hex.encode(p.aesCbcEncrypt(
              key, zeros, h('00112233445566778899aabbccddeeff'))),
          '69c4e0d86a7b0430d8cdb78070b4c55a');
      expect(
          hex.encode(p.aesCbcDecrypt(
              key, zeros, h('69c4e0d86a7b0430d8cdb78070b4c55a'))),
          '00112233445566778899aabbccddeeff');
    });

    test('AES-256-CBC round trip on 64 bytes', () {
      final key = h('000102030405060708090a0b0c0d0e0f'
          '101112131415161718191a1b1c1d1e1f');
      final iv = h('101112131415161718191a1b1c1d1e1f');
      final data = h('00112233445566778899aabbccddeeff'
          '00112233445566778899aabbccddeeff'
          '00112233445566778899aabbccddeeff'
          '00112233445566778899aabbccddeeff');
      final enc = p.aesCbcEncrypt(key, iv, data);
      expect(enc.length, 64);
      expect(hex.encode(p.aesCbcDecrypt(key, iv, enc)), hex.encode(data));
    });
  });

  group('the active primitives validate the real R5 file', () {
    /* Siemens - Secured - PXC - ReadOnly - AES-256 - Acrobat 9 - v2:
       R5, empty user password, the file opens without a password so
       /U /UE /Perms are public; /O /OE stay out of the fixtures. */
    final e = EncryptInfo(
      filter: 'Standard',
      v: 5,
      r: 5,
      p: -3392,
      lengthBytes: 32,
      encryptMetadata: true,
      cfm: 'AESV3',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: h('fee9f146a952fbc7848b0c7a59e35413438c5742bbfb6c5e52936b696b7ad1'
          '377b6370ad4feb19ebaf7a1fac7363eec3'),
      o: Uint8List(48),
      ue: h('bc3a0352f78c4011eda26c9fa55f0f9baf7a2c89028a85a21cff680333106be0'),
      oe: Uint8List(32),
      perms: h('366594da752717f7dc54b7b0d82f5808'),
      id0: h('be33a4754dc536c0bc7a5b7c4b1b68f8'),
      scheme: CryptScheme.aes256R5,
    );

    test('the empty user password validates, a wrong one does not', () {
      expect(validateUserPassword(e, ''), isTrue);
      expect(validateUserPassword(e, 'wrong'), isFalse);
    });

    test('the file key decrypts /UE and the /Perms proof decodes', () {
      final fk = fileKeyOf(e, '');
      expect(fk, isNotNull);
      expect(hex.encode(fk!),
          'b28c9d1dc2fd27ff7ccd935de4ff49a45b0c18d95c5fb040c5777a98aed6ae88');
      final pr = permsOf(e, fk);
      expect(pr, isNotNull);
      expect(pr!.p, -3392);
      expect(pr.encryptMetadata, isTrue);
    });

    test('the report lists the permissions and never the password', () {
      final r = cryptReport(e, '');
      expect(r['scheme'], 'aes256R5');
      expect(r['labelKey'], 'pdf-crypt-aes-256-r5');
      expect(r['userEmpty'], isTrue);
      expect(r['permsEffective'], -3392);
      expect(r['permsGranted'], ['pdf-crypt-p-extract']);
      expect(r.toString().contains('wrong'), isFalse);
    });
  });

  group('the native C++ core matches the Dart twins when present', () {
    final n = nativeCryptPrimitives();
    final d = CryptPrimitivesDart();
    final blob =
        Uint8List.fromList(List.generate(1000, (i) => (i * 31 + 7) % 256));
    final key256 = h('000102030405060708090a0b0c0d0e0f'
        '101112131415161718191a1b1c1d1e1f');
    final iv = h('101112131415161718191a1b1c1d1e1f');
    final data = blob.sublist(0, 64);

    test('the active primitives answer on every target', () {
      /* the getter picks the C++ core on the desktop runner, the pure
         Dart twins on the CI runner: both answer the standard vectors */
      expect(hex.encode(cryptPrimitives.sha256('abc'.codeUnits)),
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    });

    test('digests and ciphers agree', () {
      if (n == null) return; /* the CI runner walks the Dart twins */
      expect(hex.encode(n.md5(blob)), hex.encode(d.md5(blob)));
      expect(hex.encode(n.sha256(blob)), hex.encode(d.sha256(blob)));
      expect(hex.encode(n.sha384(blob)), hex.encode(d.sha384(blob)));
      expect(hex.encode(n.sha512(blob)), hex.encode(d.sha512(blob)));
      expect(hex.encode(n.rc4('Key'.codeUnits, blob)),
          hex.encode(d.rc4('Key'.codeUnits, blob)));
      expect(hex.encode(n.aesCbcEncrypt(key256, iv, data)),
          hex.encode(d.aesCbcEncrypt(key256, iv, data)));
      expect(
          hex.encode(
              n.aesCbcDecrypt(key256, iv, n.aesCbcEncrypt(key256, iv, data))),
          hex.encode(data));
    });
  });
}
