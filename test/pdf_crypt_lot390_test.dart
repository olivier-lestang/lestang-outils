/* The pitfalls the lot 390 audit found on the crypt side: the object
   header of the Dart twin ( a '/Producer (12 0 obj)' used to own the
   stream of object 3, the object key came out of object 12 and an RC4
   stream decoded to garbage that no padding test can catch ), the
   coverage of the fresh xref ( a /Size past the objects of the file used
   to veto every pass: it now keeps every object it found ), the RC4
   object key bounds of both cores, the /U /O bound and the wipes of the
   password bytes. The native twin pins the same decoy, the same table
   and the same bound in native/pdf_crypt/pdf_crypt_smoke.cpp.
   No real password rides here: the file key is a fixed vector.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/wipe_bytes.dart';
import 'package:lestang_outils/features/pdf_crypt/infrastructure/crypt_primitives.dart';

Uint8List _fk(int n) =>
    Uint8List.fromList(List<int>.generate(n, (int i) => 0x10 + i));

const List<int> _id0 = <int>[
  0x01, 0x23, 0x45, 0x67, 0x89, 0xab, 0xcd, 0xef,
  0xfe, 0xdc, 0xba, 0x98, 0x76, 0x54, 0x32, 0x10,
];

/* RC4-128 ( /V 2 /R 3, /CFM /V2 ). */
EncryptInfo _rc4({Uint8List? u, Uint8List? o}) => EncryptInfo(
      filter: 'Standard',
      v: 2,
      r: 3,
      p: -3392,
      lengthBytes: 16,
      encryptMetadata: true,
      cfm: 'V2',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: u ?? Uint8List(32),
      o: o ?? Uint8List(32),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: Uint8List.fromList(_id0),
      scheme: CryptScheme.rc4_128,
    );

/* AES-128 ( /V 4 /R 4, /CFM /AESV2 ): the object key is the MD5 salted
   with 'sAlT'. */
EncryptInfo _aes() => EncryptInfo(
      filter: 'Standard',
      v: 4,
      r: 4,
      p: -3392,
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
      id0: Uint8List.fromList(_id0),
      scheme: CryptScheme.aes128,
    );

void main() {
  test('a decoy header in a /Producer string never owns a stream', () {
    final e = _rc4();
    final fk = _fk(16);
    /* the stream belongs to object 3: 976 bytes of 'A' under the key of
       object 3, and the dictionary carries the text of object 12 */
    final ct = rc4(objectKeyOfDart(e, fk, 3, 0), latin1.encode('A' * 976));
    final pdf = StringBuffer()
      ..write('%PDF-1.4\n')
      ..write('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')
      ..write('2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n')
      ..write('3 0 obj\n<< /Length 976 /Producer (12 0 obj) >>\nstream\n')
      ..write(latin1.decode(ct))
      ..write('\nendstream\nendobj\n')
      ..write('trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n')
      ..write('startxref\n0\n%%EOF\n');
    final res = decryptPdfBytesDart(
        e, fk, Uint8List.fromList(latin1.encode(pdf.toString())));
    final out = latin1.decode(res.bytes);
    expect(res.allStreamsClear, isTrue);
    /* the key of object 3 cleared the stream; the key of object 12 would
       have decoded 976 bytes of noise */
    expect(out, contains('A' * 976));
    /* the decoy is the text of the dictionary, it survives untouched */
    expect(out, contains('(12 0 obj)'));
  });

  test('a /Size past the objects of the file keeps every object found', () {
    final e = _aes();
    final fk = _fk(16);
    final iv = Uint8List.fromList(List<int>.generate(16, (int i) => 0xA0 + i));
    final padded = Uint8List(16)
      ..setAll(0, latin1.encode('A' * 8))
      ..fillRange(8, 16, 8);
    final ct = cryptPrimitives.aesCbcEncrypt(objectKeyOfDart(e, fk, 3, 0), iv, padded);
    /* the declared /Length is the ciphertext ( 32 ), the clear text is 8
       bytes: the copy moves, so the fresh table is written, and it
       declares twelve objects for the three the file carries. The veto
       of the first draft refused such a file, which is the common case:
       the three objects found keep a used row. */
    final pdf = StringBuffer()
      ..write('%PDF-1.4\n')
      ..write('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')
      ..write('2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n')
      ..write('3 0 obj\n<< /Length 32 >>\nstream\n')
      ..write(latin1.decode(iv))
      ..write(latin1.decode(ct))
      ..write('\nendstream\nendobj\n')
      ..write('trailer\n<< /Size 12 /Root 1 0 R /Encrypt 9 0 R >>\n')
      ..write('startxref\n0\n%%EOF\n');
    final bytes = Uint8List.fromList(latin1.encode(pdf.toString()));
    final res = decryptPdfBytesDart(e, fk, bytes);
    final out = latin1.decode(res.bytes);
    expect(res.allStreamsClear, isTrue);
    expect(out, isNot(equals(pdf.toString())));
    /* the fresh table covers the /Size declared, the gaps are free rows */
    expect(out, contains('xref\n0 12\n'));
    expect(out, contains('65535 f'));
    /* the three objects of the file keep a used row */
    expect(out, contains(' n \n'));
    expect(out, contains('A' * 8));
  });

  test('an RC4 object key stays within 5 and 16 bytes', () {
    final e = _rc4();
    final raw = latin1.encode('a stream of eight bytes');
    final short = decryptStreamWithKey(e, Uint8List(3), raw);
    final long = decryptStreamWithKey(e, Uint8List(17), raw);
    final good = decryptStreamWithKey(e, _fk(16), raw);
    expect(short, isNull);
    expect(long, isNull);
    expect(good, isNotNull);
  });

  test('an /U or /O past 4096 bytes refuses like the native core', () {
    final ok = _rc4();
    final wide = _rc4(u: Uint8List(4097), o: Uint8List(4097));
    expect(ok.hasWellFormedEntries, isTrue);
    expect(wide.hasWellFormedEntries, isFalse);
    expect(validateUserPasswordDart(wide, 'x'), isFalse);
    expect(validateOwnerPasswordDart(wide, 'x'), isFalse);
  });

  test('a password buffer of the caller survives a check', () {
    final e = _rc4();
    final b = passwordBytesFor(e, 'secret');
    expect(b.any((int v) => v != 0), isTrue);
    /* the check derives its own copies, the buffer of the caller is not
       one of them: the test of the lot 380 builds an /U from such a
       buffer and reads it after a check ( the automatic wipe of the
       first draft zeroed it under its own feet ) */
    expect(validateUserPasswordDart(e, 'secret'), isFalse);
    expect(b.any((int v) => v != 0), isTrue);
  });

  test('the wipe covers the buffers of one entry point', () {
    final e = _rc4();
    late Uint8List b;
    withPasswordScope(() {
      b = passwordBytesFor(e, 'secret');
      expect(b.any((int v) => v != 0), isTrue);
    });
    /* the scope is over: the padded bytes left with it */
    expect(b.every((int v) => v == 0), isTrue);
  });

  test('wipeBytes zeroes the buffer in place', () {
    final b = Uint8List.fromList(<int>[1, 2, 3, 4]);
    wipeBytes(b);
    expect(b, equals(Uint8List(4)));
  });
}
