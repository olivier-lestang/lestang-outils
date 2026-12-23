/* Lot 582: the pdf_crypt family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (4 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';
import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/aes.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart';
import 'dart:convert';
import 'dart:ffi' as ffi;
import 'package:ffi/ffi.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_dart.dart';

// original file: pdf_crypt_test.dart ( declarations hoisted, lot 582 )
Uint8List h(String s) => Uint8List.fromList(hex.decode(s));

EncryptInfo info({
  required CryptScheme scheme,
  required int v,
  required int r,
  required int p,
  required String u,
  required String o,
  String ue = '',
  String oe = '',
  String perms = '',
  String id0 = '0123456789abcdeffedcba9876543210',
  int lengthBytes = 16,
  String cfm = 'V2',
  bool encryptMetadata = true,
}) =>
    EncryptInfo(
      filter: 'Standard',
      v: v,
      r: r,
      p: p,
      lengthBytes: lengthBytes,
      encryptMetadata: encryptMetadata,
      cfm: cfm,
      stmF: 'StdCF',
      strF: 'StdCF',
      u: h(u),
      o: h(o),
      ue: h(ue),
      oe: h(oe),
      perms: h(perms),
      id0: h(id0),
      scheme: scheme,
    );

// original file: pdf_crypt_ffi_contrat_test.dart ( declarations hoisted, lot 582 )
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
      v: s == CryptScheme.aesGcm
          ? 6
          : (s == CryptScheme.aes256R5 || s == CryptScheme.aes256R6)
              ? 5
              : 2,
      r: s == CryptScheme.aesGcm ? 7 : 6,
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
      v: s == CryptScheme.aesGcm
          ? 6
          : (s == CryptScheme.aes256R5 || s == CryptScheme.aes256R6)
              ? 5
              : 2,
      r: s == CryptScheme.aesGcm ? 7 : 6,
      p: -4,
      lengthBytes: (s == CryptScheme.aes256R5 ||
              s == CryptScheme.aes256R6 ||
              s == CryptScheme.aesGcm)
          ? 32
          : 16,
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

// original file: pdf_crypt_primitives_test.dart ( declarations hoisted, lot 582 )
Uint8List _primitivesh(String s) => Uint8List.fromList(hex.decode(s));

// original file: pdf_crypt_stream_test.dart ( declarations hoisted, lot 582 )
Uint8List _streamh(String s) => Uint8List.fromList(hex.decode(s));

EncryptInfo _streaminfo(CryptScheme scheme, int lengthBytes, {bool meta = true}) => EncryptInfo(
      filter: 'Standard',
      v: scheme == CryptScheme.aes128 ? 4 : 5,
      r: scheme == CryptScheme.aes128 ? 4 : 6,
      p: -3392,
      lengthBytes: lengthBytes,
      encryptMetadata: meta,
      cfm: scheme == CryptScheme.aes128 ? 'AESV2' : 'AESV3',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(48),
      o: Uint8List(48),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: _streamh('0123456789abcdeffedcba9876543210'),
      scheme: scheme,
    );

void main() {
  group('pdf crypt', () {
    // original file: pdf_crypt_test.dart
    /* The tests of the crypt panel ( lot 367 ): the pure AES and RC4
       pinned on the FIPS-197 and classic vectors, the R2-R4 ( 2.A ),
       R5 ( the simple SHA-256 of Acrobat 9 ) and R6 ( algorithm 2.B )
       password validations pinned on vectors an independent
       implementation generated, the /Perms proof, the dictionary parser
       and the report. The test passwords ( user123 / owner456 ) are
       public fixtures, no real password rides here.
       SPDX-License-Identifier: MIT. */
    group('AES ( FIPS-197 )', () {
      test('AES-128 block, FIPS-197 C.1', () {
        final aes = Aes(h('000102030405060708090a0b0c0d0e0f'));
        expect(
            hex.encode(
                aes.encryptBlock(h('00112233445566778899aabbccddeeff'))),
            '69c4e0d86a7b0430d8cdb78070b4c55a');
        expect(
            hex.encode(aes
                .decryptBlock(h('69c4e0d86a7b0430d8cdb78070b4c55a'))),
            '00112233445566778899aabbccddeeff');
      });

      test('AES-192 and AES-256 all-zero blocks', () {
        expect(hex.encode(Aes(List.filled(24, 0)).encryptBlock(List.filled(16, 0))),
            'aae06992acbf52a3e8f4a96ec9300bd7');
        expect(
            hex.encode(Aes(List.filled(32, 0)).encryptBlock(List.filled(16, 0))),
            'dc95c078a2408989ad48a21492842087');
        expect(
            hex.encode(Aes(List.filled(32, 0))
                .decryptBlock(h('dc95c078a2408989ad48a21492842087'))),
            '00000000000000000000000000000000');
      });

      test('CBC no padding round trip', () {
        final key = h('000102030405060708090a0b0c0d0e0f');
        final iv = h('101112131415161718191a1b1c1d1e1f');
        final data = h('00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff');
        final enc = Aes.cbcEncrypt(key, iv, data);
        expect(enc.length, 32);
        expect(hex.encode(Aes.cbcDecrypt(key, iv, enc)), hex.encode(data));
      });
    });

    group('RC4', () {
      test('the classic Key/Plaintext vector', () {
        expect(hex.encode(rc4('Key'.codeUnits, 'Plaintext'.codeUnits)),
            'bbf316e8d940af0ad3');
      });
    });

    /* Vectors generated by an independent implementation ( AES + RC4 +
       hashlib ): id0 0123456789abcdeffedcba9876543210, P -3392, user
       user123, owner owner456. The R4 /U /O, the R4 file key and the R5
       /Perms were regenerated with the Node mirror of the algorithm ( the
       first Python pass was wrong ): /U R4 carries 32 bytes, only the
       first 16 are computed. The referenced-parser skeleton carries
       /EncryptMetadata false, so its /U is the meta=false vector.
       lot 380: the /UE of R6 and the /OE of R5 were regenerated with the
       formulas of the standard ( algorithms 3.8 and 3.9, the qpdf
       reference ): /UE hashes the U KEY salt alone with no 48 byte /U,
       /OE hashes the O KEY salt o[40:48]. The lot 369 values came from a
       mirror of the code itself and pinned the two wrong salts. */
    /* lot 380: the R2 key derivation had NO fixture at all, and it was
       wrong ( the hash skipped /O, /P and /ID ). These vectors were
       computed from the algorithms 3.2 / 3 / 4 of the standard with an
       independent Python pass ( hashlib MD5 + RC4 ), not from this code. */
    group('R2 ( 40-bit RC4 )', () {
      final e = info(
        scheme: CryptScheme.rc4_40,
        v: 1,
        r: 2,
        p: -3392,
        cfm: 'V2',
        lengthBytes: 5,
        u: '2e8b5121f2266eb7fd826570dc64bef705a3a4a6845a46eec10af6249b91b030',
        o: 'c63252ef6cec9d155b3fd98e1f183d6995709044e08ebe1c6ac676d673d65ae9',
      );

      test('the user password validates, a wrong one does not', () {
        expect(validateUserPassword(e, 'user123'), isTrue);
        expect(validateUserPassword(e, 'wrong'), isFalse);
      });

      test('the owner password validates', () {
        expect(validateOwnerPassword(e, 'owner456'), isTrue);
        expect(validateOwnerPassword(e, 'user123'), isFalse);
      });

      test('the file key carries 5 bytes, the same on both sides', () {
        final fkUser = fileKeyOf(e, 'user123');
        final fkOwner = fileKeyOf(e, 'owner456');
        expect(hex.encode(fkUser!), '05502ea2c2');
        expect(hex.encode(fkOwner!), hex.encode(fkUser));
        expect(fileKeyOf(e, 'wrong'), isNull);
      });
    });

    group('R4 ( algorithm 2.A )', () {
      final e = info(
        scheme: CryptScheme.aes128,
        v: 4,
        r: 4,
        p: -3392,
        cfm: 'AESV2',
        lengthBytes: 16,
        u: '5fc5815bad5ebab25d2869d7ea99a47800112233445566778899aabbccddeeff',
        o: 'ee8e487f033c93f5a3650c8f0dd9df16181d7e5bf5059679346ec108c25cbfee',
      );

      test('the user password validates, a wrong one does not', () {
        expect(validateUserPassword(e, 'user123'), isTrue);
        expect(validateUserPassword(e, 'wrong'), isFalse);
      });

      test('the owner password validates', () {
        expect(validateOwnerPassword(e, 'owner456'), isTrue);
        expect(validateOwnerPassword(e, 'user123'), isFalse);
      });

      test('the file key of the user and of the owner match', () {
        final fkUser = fileKeyOf(e, 'user123');
        final fkOwner = fileKeyOf(e, 'owner456');
        expect(hex.encode(fkUser!), 'e5d6062d12792a4fb8ba63830cc5b2c2');
        expect(hex.encode(fkOwner!), hex.encode(fkUser));
        expect(fileKeyOf(e, 'wrong'), isNull);
      });
    });

    group('R5 ( the simple SHA-256 of Acrobat 9 )', () {
      final e = info(
        scheme: CryptScheme.aes256R5,
        v: 5,
        r: 5,
        p: -3392,
        cfm: 'AESV3',
        lengthBytes: 32,
        u: '0e405a98d7a45042d907b16e266d36aa0e2ce92f70504a1c28830f341348724caabbccddeeff0011deadbeefcafe0123',
        o: 'e7e5bca7a76f5ed3a4c56680d14e022718b51d800ef8ce09bca35f309752ffdf11223344556677880011223344556677',
        ue: '5defffb043374f34d8d305b4acc6edc07c955c94d88743ce0e5cf2b427c33645',
        oe: 'f62596023f80f926a979e4e3dc29c4b7033797cc550f0ef182e6e9818f4a41c3',
        perms: '4d58b2d6fa8ee714eae7f6f04cf2eba4',
      );

      test('the user and owner passwords validate', () {
        expect(validateUserPassword(e, 'user123'), isTrue);
        expect(validateUserPassword(e, 'wrong'), isFalse);
        expect(validateOwnerPassword(e, 'owner456'), isTrue);
        expect(validateOwnerPassword(e, 'user123'), isFalse);
      });

      test('the file key decrypts /UE and /OE to the same key', () {
        final fk = fileKeyOf(e, 'user123');
        expect(hex.encode(fk!), '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f');
        expect(hex.encode(fileKeyOf(e, 'owner456')!), hex.encode(fk));
      });

      test('the /Perms proof decodes P and the metadata flag', () {
        final pr = permsOf(e, fileKeyOf(e, 'user123')!);
        expect(pr, isNotNull);
        expect(pr!.p, -3392);
        expect(pr.encryptMetadata, isTrue);
      });
    });

    group('R6 ( algorithm 2.B )', () {
      final e = info(
        scheme: CryptScheme.aes256R6,
        v: 5,
        r: 6,
        p: -3392,
        cfm: 'AESV3',
        lengthBytes: 32,
        u: '290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae100112233445566778899aabbccddeeff',
        o: '4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8',
        ue: '84d50f1ad2f60732fe137d095a2437b26127671fd7d16710c163521a1e00e22d',
        oe: 'c00c8a503bfc20c78d3b0cc08e340b44ddee6c7a7529b57f835e639d52883582',
        perms: '4d58b2d6fa8ee714eae7f6f04cf2eba4',
      );

      test('the user and owner passwords validate', () {
        expect(validateUserPassword(e, 'user123'), isTrue);
        expect(validateUserPassword(e, 'wrong'), isFalse);
        expect(validateOwnerPassword(e, 'owner456'), isTrue);
        expect(validateOwnerPassword(e, 'user123'), isFalse);
      });

      test('the file key decrypts /UE and the /Perms proof decodes', () {
        final fk = fileKeyOf(e, 'user123');
        expect(fk, isNotNull);
        expect(hex.encode(fk!), '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f');
        expect(hex.encode(fileKeyOf(e, 'owner456')!), hex.encode(fk));
        final pr = permsOf(e, fk);
        expect(pr, isNotNull);
        expect(pr!.p, -3392);
      });

      test('hash2B answers 32 bytes and stops after 64 rounds at least', () {
        final out = hash2B('user123'.codeUnits,
            h('0011223344556677'), Uint8List(0));
        expect(out.length, 32);
      });

      test('2.B answers the /U of the fixture ( AES-128, lot 382 )', () {
        /* the rounds are AES-128-CBC, key K[0..16), IV K[16..32): the
           lot 369-381 code ran AES-256 and answered
           566265ce85461e93bcb58d7c9650ce9677180df5f16084ac0cc61f32b376b378 */
        final out = hash2B('user123'.codeUnits,
            h('0011223344556677'), Uint8List(0));
        expect(hex.encode(out),
            '290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae1');
        /* the owner side hashes the 48 byte /U as the udata of /O */
        final o = hash2B('owner456'.codeUnits, h('a1a2a3a4a5a6a7a8'),
            h('290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae1'
                '00112233445566778899aabbccddeeff'));
        expect(hex.encode(o),
            '4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2');
      });
    });

    /* lot 382: /V 6 /R 7 /CFM /AESV4 ( ISO/TS 32003 ). The password
       algorithms are the R6 ones, so the fixture of the R6 group above
       answers the same /U, /O, /UE, /OE and /Perms: only the stream
       cipher changes ( AES-GCM, test/pdf_crypt_stream_test.dart ). */
    group('R7 ( AES-GCM )', () {
      final e = info(
        scheme: CryptScheme.aesGcm,
        v: 6,
        r: 7,
        p: -3392,
        cfm: 'AESV4',
        lengthBytes: 32,
        u: '290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae100112233445566778899aabbccddeeff',
        o: '4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8',
        ue: '84d50f1ad2f60732fe137d095a2437b26127671fd7d16710c163521a1e00e22d',
        oe: 'c00c8a503bfc20c78d3b0cc08e340b44ddee6c7a7529b57f835e639d52883582',
        perms: '4d58b2d6fa8ee714eae7f6f04cf2eba4',
      );

      test('the scheme reads V6 / AESV4, and nothing else at V6', () {
        expect(schemeOf(filter: 'Standard', v: 6, r: 7, cfm: 'AESV4'),
            CryptScheme.aesGcm);
        expect(schemeOf(filter: 'Standard', v: 6, r: 7, cfm: 'AESV3'),
            CryptScheme.unknown);
        expect(schemeOf(filter: 'Standard', v: 6, r: 6, cfm: 'AESV4'),
            CryptScheme.unknown);
        expect(cryptLabelKeyOf(CryptScheme.aesGcm), 'pdf-crypt-aes-gcm');
      });

      test('an /Encrypt dictionary of V6 / R7 / AESV4 parses', () {
        const skel = '<< /Filter /Standard /V 6 /R 7 /Length 256 /P -3392 '
            '/CF << /StdCF << /CFM /AESV4 /Length 32 >> >> /StmF /StdCF /StrF /StdCF '
            '/U <290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae100112233445566778899aabbccddeeff> '
            '/O <4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8> '
            '/UE <84d50f1ad2f60732fe137d095a2437b26127671fd7d16710c163521a1e00e22d> '
            '/OE <c00c8a503bfc20c78d3b0cc08e340b44ddee6c7a7529b57f835e639d52883582> >>';
        final parsed = parseEncrypt(
            'trailer << /Encrypt $skel >>', h('0123456789abcdeffedcba9876543210'));
        expect(parsed, isNotNull);
        expect(parsed!.scheme, CryptScheme.aesGcm);
        expect(parsed.r, 7);
        expect(parsed.cfm, 'AESV4');
        expect(parsed.lengthBytes, 32);
        expect(validateUserPassword(parsed, 'user123'), isTrue);
      });

      test('the user and owner passwords validate with the R6 algorithms', () {
        expect(validateUserPassword(e, 'user123'), isTrue);
        expect(validateUserPassword(e, 'wrong'), isFalse);
        expect(validateOwnerPassword(e, 'owner456'), isTrue);
        expect(validateOwnerPassword(e, 'user123'), isFalse);
      });

      test('the file key unwraps /UE and the /Perms proof decodes', () {
        final fk = fileKeyOf(e, 'user123');
        expect(fk, isNotNull);
        expect(hex.encode(fk!),
            '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f');
        expect(hex.encode(fileKeyOf(e, 'owner456')!), hex.encode(fk));
        final pr = permsOf(e, fk);
        expect(pr, isNotNull);
        expect(pr!.p, -3392);
        expect(pr.encryptMetadata, isTrue);
      });
    });

    group('permissions', () {
      test('P -3392 grants only the accessibility extraction', () {
        expect(grantedPermissionKeys(-3392), ['pdf-crypt-p-extract']);
        expect(deniedPermissionKeys(-3392), contains('pdf-crypt-p-print'));
        expect(deniedPermissionKeys(-3392), contains('pdf-crypt-p-copy'));
      });

      test('P -4 grants every listed permission', () {
        expect(grantedPermissionKeys(-4).length, kPermissionBits.length);
        expect(deniedPermissionKeys(-4), isEmpty);
      });
    });

    group('parser', () {
      test('id0Of reads the first /ID element', () {
        expect(hex.encode(id0Of('trailer << /ID [<BE33A4754DC536C0BC7A5B7C4B1B68F8> <00>] >>')),
            'be33a4754dc536c0bc7a5b7c4b1b68f8');
      });

      test('an inline /Encrypt dictionary parses', () {
        const skel = '<< /Filter /Standard /V 5 /R 6 /Length 256 /P -3392 '
            '/CF << /StdCF << /CFM /AESV3 /Length 32 >> >> /StmF /StdCF /StrF /StdCF '
            '/U <290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae100112233445566778899aabbccddeeff> '
            '/O <4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8> >>';
        final e = parseEncrypt('trailer << /Encrypt $skel >>', h('0123456789abcdeffedcba9876543210'));
        expect(e, isNotNull);
        expect(e!.scheme, CryptScheme.aes256R6);
        expect(e.r, 6);
        expect(e.p, -3392);
        expect(e.lengthBytes, 32);
        expect(e.cfm, 'AESV3');
        expect(e.u.length, 48);
        expect(cryptLabelKeyOf(e.scheme), 'pdf-crypt-aes-256-r6');
      });

      test('a referenced /Encrypt object parses, /EncryptMetadata survives', () {
        const skel = '66 0 obj\n<< /Filter /Standard /V 4 /R 4 /Length 128 /P -3392 '
            '/EncryptMetadata false /CF << /StdCF << /CFM /AESV2 /Length 16 >> >> '
            '/O <ee8e487f033c93f5a3650c8f0dd9df16181d7e5bf5059679346ec108c25cbfee> '
            '/U <8979e605bb8ec0abad6fff8384ce7e8700112233445566778899aabbccddeeff> >>\nendobj\n'
            'trailer << /Encrypt 66 0 R /ID [<0123456789abcdeffedcba9876543210> <00>] >>';
        final e = parseEncrypt(skel);
        expect(e, isNotNull);
        expect(e!.scheme, CryptScheme.aes128);
        expect(e.encryptMetadata, isFalse);
        expect(e.cfm, 'AESV2');
        expect(validateUserPassword(e, 'user123'), isTrue);
      });

      test('/EncryptMetadata never matches the /Encrypt scan', () {
        final e = parseEncrypt('trailer << /EncryptMetadata false >>');
        expect(e, isNull);
      });

      test('PubSec answers the certificate scheme', () {
        expect(
            schemeOf(
                filter: 'Adobe.PPKMS', v: 5, r: 6, cfm: 'AESV3'),
            CryptScheme.pubSec);
        expect(schemeOf(filter: 'Standard', v: 1, r: 2, cfm: ''),
            CryptScheme.rc4_40);
        expect(schemeOf(filter: 'Standard', v: 2, r: 3, cfm: ''),
            CryptScheme.rc4_128);
        expect(schemeOf(filter: 'Standard', v: 5, r: 5, cfm: 'AESV3'),
            CryptScheme.aes256R5);
      });
    });

    group('report', () {
      test('the report carries no password and answers the open mode', () {
        final e = parseEncrypt(
            'trailer << /Encrypt << /Filter /Standard /V 5 /R 6 /Length 256 /P -3392 /U <290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae100112233445566778899aabbccddeeff> '
            '/O <4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8> >> >>');
        final r = cryptReport(e!, 'user123');
        expect(r['labelKey'], 'pdf-crypt-aes-256-r6');
        expect(r['userValid'], isTrue);
        expect(r['ownerValid'], isFalse);
        expect(r.toString().contains('user123'), isFalse);
        final r2 = cryptReport(e, 'owner456');
        expect(r2['ownerValid'], isTrue);
        expect(r2.toString().contains('owner456'), isFalse);
      });
    });

    group('C++ core vs Dart twin ( desktop only )', () {
      const fkV3hex =
          '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
      final r4 = info(
        scheme: CryptScheme.aes128,
        v: 4,
        r: 4,
        p: -3392,
        cfm: 'AESV2',
        lengthBytes: 16,
        u: '5fc5815bad5ebab25d2869d7ea99a47800112233445566778899aabbccddeeff',
        o: 'ee8e487f033c93f5a3650c8f0dd9df16181d7e5bf5059679346ec108c25cbfee',
      );
      final r5 = info(
        scheme: CryptScheme.aes256R5,
        v: 5,
        r: 5,
        p: -3392,
        cfm: 'AESV3',
        lengthBytes: 32,
        u: '0e405a98d7a45042d907b16e266d36aa0e2ce92f70504a1c28830f341348724caabbccddeeff0011deadbeefcafe0123',
        o: 'e7e5bca7a76f5ed3a4c56680d14e022718b51d800ef8ce09bca35f309752ffdf11223344556677880011223344556677',
        ue: '5defffb043374f34d8d305b4acc6edc07c955c94d88743ce0e5cf2b427c33645',
        oe: 'f62596023f80f926a979e4e3dc29c4b7033797cc550f0ef182e6e9818f4a41c3',
        perms: '4d58b2d6fa8ee714eae7f6f04cf2eba4',
      );
      final r6 = info(
        scheme: CryptScheme.aes256R6,
        v: 5,
        r: 6,
        p: -3392,
        cfm: 'AESV3',
        lengthBytes: 32,
        u: '290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae100112233445566778899aabbccddeeff',
        o: '4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2a1a2a3a4a5a6a7a8b1b2b3b4b5b6b7b8',
        ue: '84d50f1ad2f60732fe137d095a2437b26127671fd7d16710c163521a1e00e22d',
        oe: 'c00c8a503bfc20c78d3b0cc08e340b44ddee6c7a7529b57f835e639d52883582',
        perms: '4d58b2d6fa8ee714eae7f6f04cf2eba4',
      );

      test('checkPasswordOf answers the Dart twin on R4/R5/R6', () {
        final native = nativeCheckPassword();
        if (native == null) return; /* the CI runner carries no native crypt */
        for (final e in [r4, r5, r6]) {
          for (final pw in ['user123', 'owner456', 'wrong']) {
            final n = checkPasswordOf(e, pw);
            final d = checkPasswordOfDart(e, pw);
            expect(n.userOk, d.userOk, reason: 'userOk pw=$pw');
            expect(n.ownerOk, d.ownerOk, reason: 'ownerOk pw=$pw');
            expect(n.fileKey == null, d.fileKey == null, reason: 'fk pw=$pw');
            if (d.fileKey != null) {
              expect(hex.encode(n.fileKey!), hex.encode(d.fileKey!),
                  reason: 'fk bytes pw=$pw');
            }
          }
        }
      });

      test('the wrappers route through checkPasswordOf', () {
        expect(validateUserPassword(r6, 'user123'), isTrue);
        expect(validateOwnerPassword(r6, 'owner456'), isTrue);
        expect(fileKeyOf(r6, 'wrong'), isNull);
        expect(hex.encode(fileKeyOf(r6, 'user123')!), fkV3hex);
      });

      test('permsOf and objectKeyOf answer the Dart twin', () {
        if (nativeDecryptPerms() == null || nativeObjectKey() == null) return;
        final fk = fileKeyOf(r5, 'user123')!;
        expect(permsOf(r5, fk), permsOfDart(r5, fk));
        expect(permsOf(r5, fk)!.p, -3392);
        expect(hex.encode(objectKeyOf(r6, h(fkV3hex), 12, 0)),
            hex.encode(objectKeyOfDart(r6, h(fkV3hex), 12, 0)));
      });
    });
  });

  group('pdf crypt ffi contrat', () {
    // original file: pdf_crypt_ffi_contrat_test.dart
    /* Lot 374: the FFI contract pins. The CryptScheme ordinals are the
       contract with the C++ core ( the .h documents 1 rc4_40, 2 rc4_128,
       3 aes128, 4 aes256R5, 5 aes256R6, 6 pubSec, 7 unknown, 8 aesGcm ): inserting
       a value in the Dart enum
       shifts every following ordinal and the native side would silently
       decrypt with the wrong scheme ( RC4 has no integrity check, the
       garbage would pass ). The first test pins the ordinals everywhere
       ( the CI runner included ), the second compares the native object key
       against the pure Dart twin on every scheme when the symbols resolve
       ( desktop only, early return on the CI runner ).
       SPDX-License-Identifier: MIT. */
    test('the CryptScheme ordinals pin the C++ contract (0..8)', () {
      expect(CryptScheme.none.index, 0);
      expect(CryptScheme.rc4_40.index, 1);
      expect(CryptScheme.rc4_128.index, 2);
      expect(CryptScheme.aes128.index, 3);
      expect(CryptScheme.aes256R5.index, 4);
      expect(CryptScheme.aes256R6.index, 5);
      expect(CryptScheme.pubSec.index, 6);
      expect(CryptScheme.unknown.index, 7);
      expect(CryptScheme.aesGcm.index, 8);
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
        CryptScheme.aesGcm,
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
      final lib = cryptCoreLibrary();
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
        expect(k.isNotEmpty && k.length <= 16, isTrue, reason: 'lengthBytes=$lb');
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
      final lib = cryptCoreLibrary();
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
      final lib = cryptCoreLibrary();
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

    /* lot 380: the bytes of a password, one encoding per revision, read
       by the C++ core and by the Dart twin alike */
    EncryptInfo rev(int r, CryptScheme s) => EncryptInfo(
          filter: 'Standard',
          v: r >= 5 ? 5 : 2,
          r: r,
          p: -4,
          lengthBytes: r >= 5 ? 32 : 16,
          encryptMetadata: true,
          cfm: r >= 5 ? 'AESV3' : 'AESV2',
          stmF: 'StdCF',
          strF: 'StdCF',
          u: Uint8List(48),
          o: Uint8List(48),
          ue: Uint8List(32),
          oe: Uint8List(32),
          perms: Uint8List(16),
          id0: Uint8List(16),
          scheme: s,
        );

    test('lot 380: passwordBytesFor encodes the revision once for both cores', () {
      final r4 = rev(4, CryptScheme.aes128);
      final r5 = rev(5, CryptScheme.aes256R5);
      final r6 = rev(6, CryptScheme.aes256R6);

      /* R4: PDFDocEncoding, the é of 'café' is the single byte 0xE9, the
         28 bytes after it are the padding string */
      final cafe4 = passwordBytesFor(r4, 'café');
      expect(cafe4.length, 32);
      expect(cafe4.sublist(0, 4), [0x63, 0x61, 0x66, 0xE9]);
      expect(cafe4.sublist(4), kPdfPad.sublist(0, 28));

      /* R4: Cyrillic has no PDFDocEncoding form at all, the UTF-8 rides
         ( the producer that wrote such a file stored the UTF-8 bytes ) */
      final priv = passwordBytesFor(r4, 'Привет');
      expect(priv.length, 32);
      expect(priv.sublist(0, 12), utf8.encode('Привет'));
      expect(priv.sublist(12), kPdfPad.sublist(0, 20));

      /* R5/R6: the UTF-8 of the SASLprep form, never padded */
      expect(passwordBytesFor(r6, 'café'), utf8.encode('café'));
      expect(passwordBytesFor(r5, 'café'), utf8.encode('café'));
      expect(passwordBytesFor(r6, '密码'), utf8.encode('密码'));
      expect(passwordBytesFor(r6, '密码').length, 6);
      expect(passwordBytesFor(r6, 'Пароль'), utf8.encode('Пароль'));
      /* a decomposed é folds to the composed one ( SASLprep, table B.1 ) */
      expect(passwordBytesFor(r6, 'e\u0301'), [0xC3, 0xA9]);

      expect(isPdfDocEncodable('café'), isTrue);
      expect(isPdfDocEncodable('€'), isTrue);
      expect(isPdfDocEncodable('Привет'), isFalse);
      expect(isPdfDocEncodable('密码'), isFalse);
    });

    test('lot 380: a non-ASCII password opens an R6 file through both cores', () {
      final fk = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
      final e6 = rev(6, CryptScheme.aes256R6);
      final raw = {
        for (final pw in ['café', 'Пароль', '密码'])
          pw: passwordBytesFor(e6, pw)
      };
      for (final pw in ['café', 'Пароль', '密码']) {
        final bytes = raw[pw]!;
        final uvs = Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8]);
        final uks = Uint8List.fromList([9, 10, 11, 12, 13, 14, 15, 16]);
        final ovs = Uint8List.fromList([21, 22, 23, 24, 25, 26, 27, 28]);
        final oks = Uint8List.fromList([31, 32, 33, 34, 35, 36, 37, 38]);
        final hu = hash2B(bytes, uvs, const []);
        final u = Uint8List(48)
          ..setRange(0, 32, hu)
          ..setRange(32, 40, uvs)
          ..setRange(40, 48, uks);
        final ue = cryptPrimitives.aesCbcEncrypt(
            hash2B(bytes, uks, const []), List.filled(16, 0), fk);
        final ho = hash2B(bytes, ovs, u);
        final o = Uint8List(48)
          ..setRange(0, 32, ho)
          ..setRange(32, 40, ovs)
          ..setRange(40, 48, oks);
        final oe = cryptPrimitives.aesCbcEncrypt(
            hash2B(bytes, oks, u), List.filled(16, 0), fk);
        final e = EncryptInfo(
          filter: 'Standard',
          v: 5,
          r: 6,
          p: -4,
          lengthBytes: 32,
          encryptMetadata: true,
          cfm: 'AESV3',
          stmF: 'StdCF',
          strF: 'StdCF',
          u: u,
          o: o,
          ue: ue,
          oe: oe,
          perms: Uint8List(16),
          id0: Uint8List(16),
          scheme: CryptScheme.aes256R6,
        );
        /* the twin and the C++ core ( when its symbols resolve ) read the
           SAME bytes: before lot 380 the FFI call handed the raw UTF-8 and
           the desktop refused a file the twin opened */
        expect(validateUserPasswordDart(e, pw), isTrue, reason: pw);
        expect(validateOwnerPasswordDart(e, pw), isTrue, reason: pw);
        final check = checkPasswordOf(e, pw);
        expect(check.userOk, isTrue, reason: pw);
        expect(check.fileKey, fk, reason: pw);
        expect(validateUserPasswordDart(e, '${pw}x'), isFalse, reason: pw);
      }
    });
  });

  group('pdf crypt primitives', () {
    // original file: pdf_crypt_primitives_test.dart
    /* The tests of the primitive layer of the crypt panel ( lot 367 ):
       the standard vectors pin the pure Dart twins, the real R5 file of
       the register validates through the active primitives ( the C++
       core of the runner when its symbols resolve, the Dart twins on the
       CI runner ), and the native core is compared against the Dart twins
       when it is present. No real password rides here: the fixture file
       opens with the empty user password, the owner entries stay out of
       the fixtures on purpose.
       SPDX-License-Identifier: MIT. */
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
        final key = _primitivesh('000102030405060708090a0b0c0d0e0f');
        final zeros = List<int>.filled(16, 0);
        expect(
            hex.encode(p.aesCbcEncrypt(
                key, zeros, _primitivesh('00112233445566778899aabbccddeeff'))),
            '69c4e0d86a7b0430d8cdb78070b4c55a');
        expect(
            hex.encode(p.aesCbcDecrypt(
                key, zeros, _primitivesh('69c4e0d86a7b0430d8cdb78070b4c55a'))),
            '00112233445566778899aabbccddeeff');
      });

      test('AES-256-CBC round trip on 64 bytes', () {
        final key = _primitivesh('000102030405060708090a0b0c0d0e0f'
            '101112131415161718191a1b1c1d1e1f');
        final iv = _primitivesh('101112131415161718191a1b1c1d1e1f');
        final data = _primitivesh('00112233445566778899aabbccddeeff'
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
        u: _primitivesh('fee9f146a952fbc7848b0c7a59e35413438c5742bbfb6c5e52936b696b7ad1'
            '377b6370ad4feb19ebaf7a1fac7363eec3'),
        o: Uint8List(48),
        ue: _primitivesh('bc3a0352f78c4011eda26c9fa55f0f9baf7a2c89028a85a21cff680333106be0'),
        oe: Uint8List(32),
        perms: _primitivesh('366594da752717f7dc54b7b0d82f5808'),
        id0: _primitivesh('be33a4754dc536c0bc7a5b7c4b1b68f8'),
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
      final key256 = _primitivesh('000102030405060708090a0b0c0d0e0f'
          '101112131415161718191a1b1c1d1e1f');
      final iv = _primitivesh('101112131415161718191a1b1c1d1e1f');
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
  });

  group('pdf crypt stream', () {
    // original file: pdf_crypt_stream_test.dart
    /* The stream decryption tests of the crypt panel ( lot 367 ):
       the per-object key ( algorithm 3.1 ) and the AES-CBC / RC4
       decryption pinned on vectors an independent implementation
       ( node:crypto ) generated, then REGENERATED at the lot 381 from the
       formulas of ISO 32000-2 in Python ( the lots 367-380 vectors had been
       produced from the code they test, so they froze the bug: AESV3 without
       a derivation, AESV2 without the 'sAlT' salt ), plus the whole-file
       decrypted copy. No real password rides here.
       SPDX-License-Identifier: MIT. */
    /* Vectors of node:crypto: AESV3 fileKey 000102..1f, object 12
       generation 0, AES-256-CBC( IV at the head, PKCS#7 ). */
    const fkV3 = '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f';
    /* lot 381: algorithm 3.1 gives an AESV3 file the FILE KEY as the
       object key, so the vector IS the file key whatever obj and gen say */
    const objKeyV3 = fkV3;
    const streamV3 =
        'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
        '385943a36d4b3eab0c37ad18f684f62b6f4f9a67795831b2ac4876e1057da61f3aee7bd8d33a9a58a085cdbf3bcbba5517fd6a3367d32b61e48b22d51658800a';
    const plainV3 =
        '48656c6c6f205044462073747265616d2c2074686973206973206120736563726574207061676520636f6e74656e7421';

    /* AESV2 ( R4 ) and RC4 ( R3 ): fileKey of the R4 vector, object 7
       generation 3. AESV2 salts the hash with 'sAlT'
       ( MD5( fk || 07 00 00 || 03 00 || sAlT )[:16], lot 381 ), the RC4
       filters do not ( MD5( fk || 07 00 00 || 03 00 )[:16] ). */
    const fkV2 = '707010458019885b5df41cfea1e224c8';
    const objKeyV2 = '16488bdcff77a9d0582f2ebedf96eb61';
    const objKeyRc4 = 'a5402672a9afc2aad1578dbb0a9b49e6';
    const streamV2 =
        'b0b1b2b3b4b5b6b7b8b9babbbcbdbebf'
        'e03415b1e3485ee2d6b17e5cbfa120e1548977477d14502e3343c3be29e40a97';
    const plainV2 = '41455356322073656372657420636f6e74656e742e';
    const streamR =
        '5916e412967b6e1842319954b3eee05c1b4178836be6055938e0e5cd86871da48249ffc6d2';
    const plainR =
        '5243342073656372657420636f6e74656e742c206e6f204956206e6f2070616464696e672e';

    /* The stream the lots 367-380 called the 'PXC v2 R5' trap: it was
       encrypted with the FILE KEY, which is exactly the object key of
       algorithm 3.1 for an AESV3 file ( lot 381: no fallback needed ). */
    const fkPXC = 'b28c9d1dc2fd27ff7ccd935de4ff49a45b0c18d95c5fb040c5777a98aed6ae88';
    const streamP =
        'c0c1c2c3c4c5c6c7c8c9cacbcccdcecf'
        '693aa4f4a7ecfa6869991ee9eece4732f40176abd2f22081cc0a43b2775d406115c14d47a8338b91158a78c42ccedc398341a0678c552ebab36cdd8ce72e37a2';
    const plainP =
        '5058432076322066616c6c6261636b20636f6e74656e742c20656e63727970746564207769746820746865207261772066696c65206b65792e';
    /* S7: a stream whose DECRYPTED content spells '/Encrypt 9 0 R' */
    const streamS7 =
        'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf'
        '6a70f4d3fe4cd695157ea617d93e40a7e76833aada20cca708663a089f05f0ead07b961163cb38fa2a5449724ba513e6';
    const plainS7 = 'stream keeps /Encrypt 9 0 R inside, pad!';

    /* lot 382: the AES-GCM vector of the /AESV4 crypt filter ( V6/R7,
       ISO/TS 32003 ), produced OUTSIDE this code ( NIST SP 800-38D GHASH
       and CTR, verified on the test cases 3 and 15 of the GCM
       specification ). File key 000102..1f ( fkV3 ), IV 0102030405060708090a0b0c,
       the serialized stream being IV || ciphertext || tag with no padding.
       native/pdf_crypt/pdf_crypt_smoke.cpp pins the very same bytes. */
    const gcmStream =
        '0102030405060708090a0b0c'
        '4d8f36b983b4a0c20a82103362768b456e639596fe1e70acd27f984abef73396a9'
        'a3d8924ec58df8d58cd98aabaf9d33ead7'
        '1975f9f3b8c4d69dbb207a182c979ff8';
    const gcmPlain =
        '48656c6c6f205044462073747265616d2c207468697320697320616e204145'
        '532d47434d207061676520636f6e74656e7421';

    group('object key ( algorithm 3.1 )', () {
      test('AESV3 ( R5/R6 ): the object key IS the file key ( lot 381 )', () {
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        final k = objectKeyOf(e, _streamh(fkV3), 12, 0);
        expect(hex.encode(k), objKeyV3);
        expect(k.length, 32);
        /* no derivation: the object and generation numbers change nothing */
        expect(hex.encode(objectKeyOf(e, _streamh(fkV3), 42, 7)), objKeyV3);
        expect(hex.encode(objectKeyOfDart(e, _streamh(fkV3), 42, 7)), objKeyV3);
        final e5 = _streaminfo(CryptScheme.aes256R5, 32);
        expect(hex.encode(objectKeyOf(e5, _streamh(fkV3), 12, 0)), objKeyV3);
      });

      test('AESV2 salts the MD5 with sAlT, RC4 does not ( lot 381 )', () {
        final e = _streaminfo(CryptScheme.aes128, 16);
        expect(hex.encode(objectKeyOf(e, _streamh(fkV2), 7, 3)), objKeyV2);
        expect(hex.encode(objectKeyOfDart(e, _streamh(fkV2), 7, 3)), objKeyV2);
        final r = _streaminfo(CryptScheme.rc4_128, 16);
        expect(hex.encode(objectKeyOf(r, _streamh(fkV2), 7, 3)), objKeyRc4);
        expect(hex.encode(objectKeyOfDart(r, _streamh(fkV2), 7, 3)), objKeyRc4);
      });

      test('AES-GCM ( V6/R7 ): the object key IS the file key ( lot 382 )', () {
        final e = _streaminfo(CryptScheme.aesGcm, 32);
        final k = objectKeyOf(e, _streamh(fkV3), 12, 0);
        expect(hex.encode(k), fkV3);
        expect(k.length, 32);
        expect(hex.encode(objectKeyOfDart(e, _streamh(fkV3), 42, 7)), fkV3);
      });

      test('both keep min( n + 5, 16 ) bytes ( lot 376 )', () {
        final a = _streaminfo(CryptScheme.aes128, 16);
        expect(objectKeyOf(a, _streamh(fkV2), 7, 3).length, 16);
        /* a /Length of 20 still clamps to 16, a /Length of 5 answers 10 */
        expect(objectKeyOf(_streaminfo(CryptScheme.aes128, 20), _streamh(fkV2), 7, 3).length,
            16);
        expect(objectKeyOf(_streaminfo(CryptScheme.rc4_40, 5), _streamh(fkV2), 7, 3).length, 10);
      });
    });

    group('stream decryption', () {
      test('AESV3: IV at the head, PKCS#7 stripped', () {
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        final d = decryptStreamAuto(e, _streamh(fkV3), 12, 0, _streamh(streamV3));
        expect(d, isNotNull);
        expect(d!.fallbackUsed, isFalse);
        expect(hex.encode(d.content), plainV3);
      });

      test('AESV2 ( R4 )', () {
        final e = _streaminfo(CryptScheme.aes128, 16);
        final d = decryptStreamAuto(e, _streamh(fkV2), 7, 3, _streamh(streamV2));
        expect(d, isNotNull);
        expect(d!.fallbackUsed, isFalse);
        expect(hex.encode(d.content), plainV2);
      });

      test('RC4 ( R3 ): the whole stream, no IV no padding', () {
        final e = _streaminfo(CryptScheme.rc4_128, 16);
        final d = decryptStreamAuto(e, _streamh(fkV2), 7, 3, _streamh(streamR));
        expect(d, isNotNull);
        expect(hex.encode(d!.content), plainR);
      });

      test('the PXC v2 R5 stream answers the STANDARD key ( lot 381 )', () {
        final e = _streaminfo(CryptScheme.aes256R5, 32);
        /* the object key of an AESV3 file is the file key, so the vector
           encrypted with the raw key decrypts with the standard one */
        final std = decryptStreamWithKey(
            e, objectKeyOf(e, _streamh(fkPXC), 42, 0), _streamh(streamP));
        expect(std, isNotNull);
        expect(hex.encode(std!), plainP);
        final d = decryptStreamAuto(e, _streamh(fkPXC), 42, 0, _streamh(streamP));
        expect(d, isNotNull);
        expect(d!.fallbackUsed, isFalse);
        expect(hex.encode(d.content), plainP);
      });
    });

    group('AES-GCM ( lot 382 )', () {
      test('the tag authenticates and the keystream answers the plaintext', () {
        final e = _streaminfo(CryptScheme.aesGcm, 32);
        final d = decryptStreamAuto(e, _streamh(fkV3), 12, 0, _streamh(gcmStream));
        expect(d, isNotNull);
        expect(d!.fallbackUsed, isFalse);
        expect(hex.encode(d.content), gcmPlain);
        /* the pure Dart twin agrees with the native core on this vector */
        final twin = decryptStreamAutoDart(e, _streamh(fkV3), 12, 0, _streamh(gcmStream));
        expect(twin, isNotNull);
        expect(hex.encode(twin!.content), gcmPlain);
      });

      test('a tampered tag, a wrong key and a short stream refuse', () {
        final e = _streaminfo(CryptScheme.aesGcm, 32);
        final badTag = _streamh(gcmStream);
        badTag[badTag.length - 1] ^= 0x01;
        expect(decryptStreamAuto(e, _streamh(fkV3), 12, 0, badTag), isNull);
        final badBody = _streamh(gcmStream);
        badBody[13] ^= 0x01;
        expect(decryptStreamAuto(e, _streamh(fkV3), 12, 0, badBody), isNull);
        final wrongKey = _streamh(fkV3);
        wrongKey[0] ^= 0x01;
        expect(decryptStreamAuto(e, wrongKey, 12, 0, _streamh(gcmStream)), isNull);
        /* 28 bytes is the shortest serialized stream: IV 12 + tag 16 */
        expect(decryptStreamAuto(e, _streamh(fkV3), 12, 0, _streamh(gcmStream).sublist(0, 27)),
            isNull);
      });
    });

    group('whole-file decrypted copy', () {
      test('clears the streams, rewrites /Length, blanks /Encrypt, appends a fresh xref', () {
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        const head = '%PDF-1.7\n'
            '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final res = decryptPdfBytes(e, _streamh(fkV3), pdf);
        final out = latin1.decode(res.bytes);
        expect(res.allStreamsClear, isTrue);
        /* the stream of object 12 reads in the clear */
        expect(out.contains('Hello PDF stream, this is a secret page content!'),
            isTrue);
        /* the /Length rides the decrypted width, same digits width */
        expect(RegExp(r'/Length 48').hasMatch(out), isTrue);
        /* the /Encrypt entry of the trailer is blanked */
        expect(out.contains('/Encrypt'), isFalse);
        /* the AES stream shrank by 32 bytes: a fresh xref + trailer were
           appended ( incremental update ) with the recalculated offsets */
        final obj1 = head.indexOf('1 0 obj');
        final obj12 = head.indexOf('12 0 obj');
        expect(out.contains('${obj1.toString().padLeft(10, '0')} 00000 n'),
            isTrue);
        expect(out.contains('${obj12.toString().padLeft(10, '0')} 00000 n'),
            isTrue);
        final xrefPos = pdf.length - (80 - 48);
        expect(out.endsWith('startxref\n$xrefPos\n%%EOF\n'), isTrue);
      });

      test('AES-GCM: the stream reads in the clear, /Length and xref follow',
          () {
        final e = _streaminfo(CryptScheme.aesGcm, 32);
        const head = '%PDF-1.7\n'
            '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 78 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(gcmStream),
          ...latin1.encode(tail),
        ]);
        final res = decryptPdfBytes(e, _streamh(fkV3), pdf);
        final out = latin1.decode(res.bytes);
        expect(res.allStreamsClear, isTrue);
        expect(
            out.contains('Hello PDF stream, this is an AES-GCM page content!'),
            isTrue);
        /* 78 bytes of ciphertext answer 50 clear bytes, same digits width */
        expect(RegExp(r'/Length 50').hasMatch(out), isTrue);
        expect(out.contains('/Encrypt'), isFalse);
        /* the stream shrank by 28 bytes: a fresh xref follows */
        final xrefPos = pdf.length - 28;
        expect(out.endsWith('startxref\n$xrefPos\n%%EOF\n'), isTrue);
      });

      test('a fake stream inside a plain string changes nothing', () {
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        const head = '%PDF-1.7\n'
            '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '5 0 obj\n<< /Title (voir stream ici) >>\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final res = decryptPdfBytes(e, _streamh(fkV3), pdf);
        final out = latin1.decode(res.bytes);
        expect(res.allStreamsClear, isTrue);
        expect(out.contains('Hello PDF stream, this is a secret page content!'),
            isTrue);
        /* the string that carries the fake keyword is preserved verbatim */
        expect(out.contains('(voir stream ici)'), isTrue);
        expect(out.contains('/Encrypt'), isFalse);
      });

      test('an indirect /Length is resolved, the reference becomes a number',
          () {
        /* lot 407: this test pinned the OLD rule ( 'the original bytes back,
           /Encrypt kept' ). The audit listed the refusals that touch real
           files and an indirect /Length was the first of them: the value is
           now read from the object the reference names, and the 6 bytes of
           the reference become a direct number of the SAME width. */
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        const head = '%PDF-1.7\n'
            '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 13 0 R >>\nstream\n';
        const tail = '\nendstream\nendobj\n13 0 obj\n80\nendobj\n'
            'trailer\n<< /Size 14 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final res = decryptPdfBytes(e, _streamh(fkV3), pdf);
        expect(res.allStreamsClear, isTrue);
        final out = latin1.decode(res.bytes);
        expect(out.contains('Hello PDF stream, this is a secret page content!'),
            isTrue);
        expect(out.contains('/Length 13 0 R'), isFalse);
        final lt = out.indexOf('/Length ');
        expect(lt, greaterThan(0));
        /* '13 0 R' was 6 bytes and '48' keeps 6: the four spared characters
           pad with spaces, the separator before >> is untouched */
        expect(out.substring(lt + 8, lt + 14), '48    ');
        /* the object that held the value is untouched, /Encrypt is blanked */
        expect(out.contains('13 0 obj\n80\nendobj'), isTrue);
        expect(out.contains('/Encrypt'), isFalse);
      });

      test('EncryptMetadata false: the metadata stream is copied verbatim', () {
        final e = _streaminfo(CryptScheme.aes256R6, 32, meta: false);
        final clearMeta =
            '<x:xmpmeta>clear metadata, not encrypted</x:xmpmeta>'
                .padRight(80);
        const head = '%PDF-1.7\n'
            '1 0 obj\n<< /Type /Catalog /Pages 2 0 R /Metadata 14 0 R >>\n'
            'endobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        final tail = '\nendstream\nendobj\n'
            '14 0 obj\n<< /Type /Metadata /Length 80 >>\nstream\n'
            '$clearMeta'
            '\nendstream\nendobj\n'
            'trailer\n<< /Size 15 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final res = decryptPdfBytes(e, _streamh(fkV3), pdf);
        final out = latin1.decode(res.bytes);
        expect(res.allStreamsClear, isTrue);
        expect(out.contains('Hello PDF stream, this is a secret page content!'),
            isTrue);
        /* the clear metadata stream is never decrypted, copied verbatim */
        expect(
            out.contains(
                '<x:xmpmeta>clear metadata, not encrypted</x:xmpmeta>'),
            isTrue);
        expect(out.contains('/Encrypt'), isFalse);
      });
      test('S5: a double object header, the last one wins the xref', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Type /Dummy >>\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        expect(out.contains(latin1.decode(_streamh(plainV3))), isTrue);
        final first12 = out.indexOf('12 0 obj\n<< /Type /Dummy >>');
        final second12 =
            RegExp(r'12 0 obj\n<< /Length \d+ >>').firstMatch(out)!.start;
        expect(second12, greaterThan(first12));
        final xref = out.substring(out.lastIndexOf('\nxref\n') + 1);
        final rows = RegExp(r'^(\d{10}) (\d{5}) ([nf]) $', multiLine: true)
            .allMatches(xref)
            .toList();
        expect(rows.length, 13); /* objects 0..12 */
        /* the xref row of object 12 points at the LAST header */
        expect(rows[12].group(1), second12.toString().padLeft(10, '0'));
      });

      test('S6: an empty stream (/Length 0) is copied verbatim, no veto', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '13 0 obj\n<< /Length 0 >>\nstream\n\nendstream\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 14 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        expect(out.contains(latin1.decode(_streamh(plainV3))), isTrue);
        expect(out.contains('/Length 0'), isTrue);
      });

      test('S7: /Encrypt inside a decrypted stream content survives', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 64 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamS7),
          ...latin1.encode(tail),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        expect(out.contains(plainS7), isTrue);
        /* only the in-stream one: the trailer one is blanked */
        expect(out.split('/Encrypt').length - 1, 1);
        expect(out.contains('/Length 40'), isTrue);
      });

      test('S8: a previous xref STREAM, the appended trailer carries /XRefStm', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const mid = '\nendstream\nendobj\n'
            '20 0 obj\n<< /Type /XRef /Length 0 >>\nstream\n\nendstream\nendobj\n'
            'trailer\n<< /Size 21 /Root 1 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
        final headB = latin1.encode(head);
        final midB = latin1.encode(mid);
        final prev = headB.length + 80 + midB.length;
        final pdf = Uint8List.fromList([
          ...headB,
          ..._streamh(streamV3),
          ...midB,
          ...latin1.encode('startxref\n$prev\n%%EOF\n'),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        expect(out.contains(latin1.decode(_streamh(plainV3))), isTrue);
        expect(out.contains('/XRefStm $prev'), isTrue);
        expect(out.contains('/Prev $prev'), isTrue);
      });

      test('S9: the C++ core answers the same bytes as the Dart twin ( desktop only )', () {
        final native = nativeDecryptPdf();
        if (native == null) return; /* the CI runner carries no native crypt */
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        final r = native(e.scheme.index, e.lengthBytes, e.encryptMetadata,
            _streamh(fkV3), pdf);
        if (r == null) {
          fail('the native pass did not answer');
        }
        final d = decryptPdfBytesDart(e, _streamh(fkV3), pdf);
        expect(r.allClear, d.allStreamsClear);
        expect(r.bytes, d.bytes);
      });
      test('S10: /CFM /None routes the streams plain, copied verbatim', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        final o48 = 'ab' * 48;
        final u48 = 'cd' * 32;
        final trailer = '\nendstream\nendobj\ntrailer\n'
            '<< /Size 13 /Root 1 0 R /Encrypt << /Filter /Standard /V 2 /R 3 /Length 40 '
            '/CF << /StdCF << /CFM /None >> >> /StmF /StdCF /StrF /StdCF '
            '/O <$o48> /U <$u48> >> >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(trailer),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        /* the stream is plain already: verbatim, NOT decrypted */
        expect(out.contains(String.fromCharCodes(_streamh(streamV3))), isTrue);
        expect(out.split('/Encrypt').length - 1, 0);
      });

      test('S11: a /Length that counts the EOL before endstream still decrypts', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 81 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        expect(out.contains(latin1.decode(_streamh(plainV3))), isTrue);
        expect(out.contains('/Length 48'), isTrue);
      });

      test('S12: an object stream (/ObjStm) refuses the whole-file copy', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '15 0 obj\n<< /Type /ObjStm /N 1 /First 8 /Length 0 >>\nstream\n\nendstream\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 16 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isFalse);
        expect(r.bytes, pdf); /* the ORIGINAL bytes come back */
      });

      test('S16: a /Length of 1000..1016 keeps its width, a giant /Gen clamps', () {
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        final fk = _streamh(fkV3);
        final objKey = objectKeyOf(e, fk, 12, 0);
        final iv = Uint8List.fromList(List<int>.generate(16, (i) => 0xA0 + i));
        final plain =
            Uint8List.fromList(List<int>.generate(976, (i) => 65 + (i % 26)));
        /* PKCS#7 of a full block: 976 + 16 = 992 bytes of ciphertext, so
           the stream is 16 + 992 = 1008 bytes and /Length wears 4 digits
           while the decrypted content wears 3 ( the pad of the lot 372
           rewrite was broken exactly there ) */
        final ct = cryptPrimitives.aesCbcEncrypt(
            objKey, iv, [...plain, ...List.filled(16, 16)]);
        final stream = Uint8List.fromList([...iv, ...ct]);
        expect(stream.length, 1008);
        const head = '%PDF-1.7\n'
            '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 1008 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            '4 999999 obj\n<< /Type /X >>\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList(
            [...latin1.encode(head), ...stream, ...latin1.encode(tail)]);
        final r = decryptPdfBytesDart(e, fk, pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        /* the content reads in the clear */
        expect(out.contains(latin1.decode(plain)), isTrue);
        /* the token keeps its 12 bytes: '/Length' + 2 spaces + '976', the
           lot 372 line wrote '/Length @@{ * pad}976' ( 9 bytes too long ) */
        expect(out.contains('/Length  976'), isTrue);
        expect(out.contains('@@'), isFalse);
        expect(out.contains('/Length 1008'), isFalse);
        /* one row per object, 20 bytes each, and the row of 12 points at
           the very header of 12 ( the lot 372 offsets were 9 bytes off ) */
        final xrefIdx = out.lastIndexOf('\nxref\n') + 1;
        final rows = RegExp(r'^(\d{10}) (\d{5}) ([nf]) $', multiLine: true)
            .allMatches(out.substring(xrefIdx))
            .toList();
        expect(rows.length, 13);
        expect(rows[0].group(3), 'f');
        expect(rows[12].group(1),
            out.indexOf('12 0 obj').toString().padLeft(10, '0'));
        expect(rows[12].group(3), 'n');
        /* the giant generation of object 4 is clamped to 65535 */
        expect(rows[4].group(2), '65535');
        expect(rows[4].group(1),
            out.indexOf('4 999999 obj').toString().padLeft(10, '0'));
        expect(rows[4].group(3), 'n');
      });

      test('S13: a /ID in literal strings survives in the appended trailer', () {
        const head = '1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n'
            '12 0 obj\n<< /Length 80 >>\nstream\n';
        const tail = '\nendstream\nendobj\n'
            'trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R /ID (abc)(def) >>\n'
            'startxref\n999\n%%EOF\n';
        final pdf = Uint8List.fromList([
          ...latin1.encode(head),
          ..._streamh(streamV3),
          ...latin1.encode(tail),
        ]);
        final r = decryptPdfBytesDart(_streaminfo(CryptScheme.aes256R6, 32), _streamh(fkV3), pdf);
        expect(r.allStreamsClear, isTrue);
        final out = latin1.decode(r.bytes);
        expect(out.contains(latin1.decode(_streamh(plainV3))), isTrue);
        expect(out.contains('/ID (abc)(def)'), isTrue);
      });

      test('S14: a certificate-locked signed file answers its flags', () {
        final o48 = 'ab' * 48;
        final u48 = 'cd' * 48;
        final skel = 'trailer\n<< /Size 13 /Root 1 0 R /ByteRange [0 10 20 30] '
            '/Encrypt << /Filter /Adobe.PPKLite /V 5 /R 6 /Length 32 /P -3392 '
            '/CF << /StdCF << /CFM /AESV3 >> >> /StmF /StdCF /StrF /StdCF '
            '/O <$o48> /U <$u48> /OE <$o48> /UE <$u48> '
            '/Perms <$o48> >> '
            '/ID [<0123456789abcdeffedcba9876543210> <00>] >>\n';
        final rep = cryptReportOf(skel, 'whatever');
        expect(rep, isNotNull);
        expect(rep!['certificateLocked'], isTrue);
        expect(rep['filter'], 'Adobe.PPKLite');
        expect(rep['signed'], isTrue);
      });

      test('S15: the C++ stream core answers the Dart twin ( desktop only )', () {
        final native = nativeDecryptStreamAuto();
        final nativeKey = nativeObjectKey();
        if (native == null || nativeKey == null) {
          return; /* the CI runner carries no native crypt */
        }
        final e = _streaminfo(CryptScheme.aes256R6, 32);
        final rn = native(
            e.scheme.index, e.lengthBytes, _streamh(fkV3), 12, 0, _streamh(streamV3));
        final rd = decryptStreamAutoDart(e, _streamh(fkV3), 12, 0, _streamh(streamV3));
        if (rn == null || rd == null) {
          fail('the native stream core did not answer');
        }
        expect(rn.fallbackUsed, isFalse);
        expect(hex.encode(rn.content), plainV3);
        expect(hex.encode(rn.content), hex.encode(rd.content));
        final e2 = _streaminfo(CryptScheme.aes256R5, 32);
        final rp = native(
            e2.scheme.index, e2.lengthBytes, _streamh(fkPXC), 42, 0, _streamh(streamP));
        final dp = decryptStreamAutoDart(e2, _streamh(fkPXC), 42, 0, _streamh(streamP));
        if (rp == null || dp == null) {
          fail('the native AESV3 stream of the PXC vector did not answer');
        }
        expect(rp.fallbackUsed, isFalse);
        expect(rp.fallbackUsed, dp.fallbackUsed);
        expect(hex.encode(rp.content), plainP);
        expect(hex.encode(rp.content), hex.encode(dp.content));
        final k1 = nativeKey(e.scheme.index, e.lengthBytes, _streamh(fkV3), 12, 0);
        if (k1 == null) fail('the native object key did not answer');
        expect(hex.encode(k1), objKeyV3);
        expect(hex.encode(k1), hex.encode(objectKeyOfDart(e, _streamh(fkV3), 12, 0)));
      });
    });
  });
}
