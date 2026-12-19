/* Lot 411: the file key never in Dart. The standard security handler
   derives the file key from the password INSIDE the core and keeps it
   there: the isolate holds a handle, and the two uses the render worker
   made of a Dart-held key ( the file pass of the lot 405, the /Contents
   of a signature of the lot 372 ) walk through it.
   The whole behaviour of the four exports ( the derivation, the padding,
   the user and owner sides, the file pass, one stream, the life of a
   handle ) is pinned by native/pdf_crypt/pdf_crypt_smoke.cpp, which the
   CI jobs `native` and `native-msvc` run on a real file of the disk.
   This file pins what only Dart can see: the names the binding resolves,
   the shape of the signature decryption when no key rides, and the fact
   that a password which opens nothing answers no session instead of a
   handle nobody closes.
   SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'dart:typed_data';

import 'package:convert/convert.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives_native.dart'
    show nativeCryptSessionAvailable, nativeCryptSessionClearBytes,
    nativeCryptSessionOpen;
import 'package:lestang_outils/features/pdf_signature/pdf_signature.dart'
    show decryptSignatureContents;

Uint8List h(String s) => Uint8List.fromList(hex.decode(s));

const List<String> _kExports = <String>[
  /* lot 432: the adopted key opens a session too */
  'pdfc_session_adopt',
  'pdfc_session_open',
  'pdfc_session_decrypt_file',
  'pdfc_session_decrypt_pdf',
  'pdfc_session_decrypt_pdf_ex', // lot 496
  'pdfc_session_decrypt_stream',
  'pdfc_session_close',
  'pdfc_session_locked', // lot 494
];

/* an R4 /Encrypt with an /U and an /O of zeros: the derivation walks, the
   comparison answers nothing, the core hands no key */
EncryptInfo info() => EncryptInfo(
      filter: 'Standard',
      v: 4,
      r: 4,
      p: -4,
      lengthBytes: 16,
      encryptMetadata: true,
      cfm: 'AESV2',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(32),
      o: Uint8List(32),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: h('0123456789abcdeffedcba9876543210'),
      scheme: CryptScheme.aes128,
    );

void main() {
  test('lot 411: the header publishes the exports of the session', () {
    final header =
        File('native/pdf_crypt/pdf_crypt_native.h').readAsStringSync();
    for (final String name in _kExports) {
      expect(header.contains('$name('), isTrue,
          reason: '$name: the core must publish it');
    }
  });

  test('lot 411: the binding resolves exactly the exports of the core', () {
    final src = File(
            'lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart')
        .readAsStringSync();
    final looked = RegExp(r"'pdfc_session_[a-z_]+'")
        .allMatches(src)
        .map((RegExpMatch m) => m.group(0)!.replaceAll("'", ''))
        .toSet();
    /* The legacy entry remains in _kExports to pin the public header, but
       lot 496 deliberately resolves only the capacity-checked _ex variant.
       Keeping the old symbol exported preserves ABI compatibility without
       requiring a second, unchecked lookup in the Dart binding. */
    final expected = _kExports
        .where((String name) => name != 'pdfc_session_decrypt_pdf')
        .toList();
    expect(looked.toList()..sort(), expected..sort(),
        reason: 'a name the core does not carry is a lookup that never '
            'resolves, and the session silently keeps the key in Dart');
  });

  test('lot 411: a password that opens nothing answers no session', () {
    final path = Platform.environment['PDFC_LIB'] ?? '';
    /* the CI runner alone carries a core as a shared library ( the lot
       410 ); the app resolves it in its own process and the twins answer
       everywhere else */
    if (path.isEmpty) return;
    /* lot 433: an unknown handle answers nothing, never a buffer */
    expect(nativeCryptSessionClearBytes(0, 'x.pdf'), isNull);
    expect(nativeCryptSessionClearBytes(424242, 'x.pdf'), isNull);
    expect(nativeCryptSessionAvailable(), isTrue,
        reason: 'the shared library of the CI carries the four exports');
    final e = info();
    /* a zeroed /U and /O never validate: the core derives, compares and
       answers 0, so no handle is ever created and no registry row leaks */
    expect(openCryptSession(e, 'secret'), isNull);
    expect(openCryptSession(e, ''), isNull);
    expect(
        nativeCryptSessionOpen(e.scheme.index, e.r, e.lengthBytes, e.p,
            e.encryptMetadata, e.u, e.o, e.ue, e.oe, e.id0, Uint8List(0)),
        isNull,
        reason: 'an empty password buffer is a bad argument, not a crash');
  });

  test('lot 411: no key and no core leaves the /Contents untouched', () {
    final raw = <Map<String, dynamic>>[
      <String, dynamic>{'num': 3, 'gen': 0, 'contents': '00112233'},
    ];
    final out = decryptSignatureContents(raw, info(), null);
    expect(out.first['contents'], '00112233',
        reason: 'the caller that holds no key gets the ciphertext back, '
            'it never gets a half decrypted string');
  });

  test('lot 411: the /Contents decryption asks the core, never a key', () {
    var calls = 0;
    var seenObj = -1;
    var seenGen = -1;
    final raw = <Map<String, dynamic>>[
      <String, dynamic>{'num': 7, 'gen': 2, 'contents': '00112233'},
      <String, dynamic>{'num': 9, 'gen': 0, 'contents': 'not hex'},
    ];
    final out = decryptSignatureContents(raw, info(), null,
        viaCore: (int objNum, int genNum, Uint8List c) {
      calls++;
      seenObj = objNum;
      seenGen = genNum;
      expect(c.length, 4, reason: 'the raw hex decodes before the call');
      return Uint8List.fromList(<int>[0xAA, 0xBB]);
    });
    expect(calls, 1, reason: 'the second string is not hex: no call');
    expect(seenObj, 7);
    expect(seenGen, 2);
    expect(out.first['contents'], 'aabb');
    expect(out.last['contents'], 'not hex',
        reason: 'a string the core never reads comes back as it was');
  });
}
