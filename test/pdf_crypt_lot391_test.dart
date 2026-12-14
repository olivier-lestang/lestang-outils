/* The two left-overs of the lot 390 audit, closed here.
   1. The whole-file pass held five copies of the document on the Dart
   side ( the input, the latin1 String, the StringBuffer, the string of
   the buffer and the encoded bytes ) and two on the C++ side ( the copy
   the walk builds and the one pdfcAppendFreshXref assigned ). The twin
   now builds its copy as BYTES, straight from the input and from the
   vectors the decryption already returned.
   2. A refusal of the native core left NO trace: the reader retried with
   the password and the panel blamed the producer, so a native bug ( the
   lot 390 poisoned struct was one ) read exactly like a hostile file.
   decryptPdfBytesWith runs the Dart twin, the reference of the desktop,
   on every native veto and answers which pass spoke.
   No real password rides here: the file key is a fixed vector.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_crypt/pdf_crypt.dart';
import 'package:lestang_outils/features/pdf_crypt/domain/src/rc4.dart';

Uint8List _fk(int n) =>
    Uint8List.fromList(List<int>.generate(n, (int i) => 0x10 + i));

const List<int> _id0 = <int>[
  0x01, 0x23, 0x45, 0x67, 0x89, 0xab, 0xcd, 0xef,
  0xfe, 0xdc, 0xba, 0x98, 0x76, 0x54, 0x32, 0x10,
];

/* RC4-128 ( /V 2 /R 3, /CFM /V2 ). */
EncryptInfo _rc4() => EncryptInfo(
      filter: 'Standard',
      v: 2,
      r: 3,
      p: -3392,
      lengthBytes: 16,
      encryptMetadata: true,
      cfm: 'V2',
      stmF: 'StdCF',
      strF: 'StdCF',
      u: Uint8List(32),
      o: Uint8List(32),
      ue: Uint8List(0),
      oe: Uint8List(0),
      perms: Uint8List(0),
      id0: Uint8List.fromList(_id0),
      scheme: CryptScheme.rc4_128,
    );

/// A one stream document whose stream belongs to object 3: 976 bytes of
/// 'A' under the RC4 key of that object, a matching direct /Length ( so
/// nothing moves and no fresh table is written ) and the /Encrypt entry
/// of the trailer to blank.
Uint8List _rc4Doc(EncryptInfo e, Uint8List fk) {
  final ct = rc4(objectKeyOfDart(e, fk, 3, 0), latin1.encode('A' * 976));
  final pdf = StringBuffer()
    ..write('%PDF-1.4\n')
    ..write('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n')
    ..write('3 0 obj\n<< /Length 976 >>\nstream\n')
    ..write(latin1.decode(ct))
    ..write('\nendstream\nendobj\n')
    ..write('trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n')
    ..write('startxref\n0\n%%EOF\n');
  return Uint8List.fromList(latin1.encode(pdf.toString()));
}

/// A document whose stream declares an INDIRECT /Length: the walk keeps
/// it as it lies and vetoes the whole pass, on both cores, whatever the
/// key is. The refusal is therefore deterministic.
Uint8List _refusingDoc() {
  final pdf = StringBuffer()
    ..write('%PDF-1.4\n')
    ..write('3 0 obj\n<< /Length 9 0 R >>\nstream\n')
    ..write('x' * 40)
    ..write('\nendstream\nendobj\n')
    ..write('trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n')
    ..write('startxref\n0\n%%EOF\n');
  return Uint8List.fromList(latin1.encode(pdf.toString()));
}

void main() {
  test('a core that clears answers its own copy, untouched', () {
    final bytes = _rc4Doc(_rc4(), _fk(16));
    final mine = Uint8List.fromList(<int>[1, 2, 3]);
    final res = decryptPdfBytesWith(
        (EncryptInfo e, Uint8List fk, Uint8List b) =>
            (bytes: mine, allClear: true),
        _rc4(),
        _fk(16),
        bytes);
    expect(res.engine, 'native');
    expect(res.allStreamsClear, isTrue);
    expect(identical(res.bytes, mine), isTrue);
  });

  test('a core that throws leaves the twin alone', () {
    final bytes = _rc4Doc(_rc4(), _fk(16));
    final res = decryptPdfBytesWith(
        (EncryptInfo e, Uint8List fk, Uint8List b) =>
            throw StateError('no core'),
        _rc4(),
        _fk(16),
        bytes);
    expect(res.engine, 'dart');
    expect(res.allStreamsClear, isTrue);
    expect(latin1.decode(res.bytes), contains('A' * 976));
  });

  test('a native veto the twin clears answers the twin copy', () {
    final bytes = _rc4Doc(_rc4(), _fk(16));
    final res = decryptPdfBytesWith(
        (EncryptInfo e, Uint8List fk, Uint8List b) =>
            (bytes: b, allClear: false),
        _rc4(),
        _fk(16),
        bytes);
    /* a native bug: the old path answered the refusal and the file was
       blamed, the twin knows better and its answer is the one that ships */
    expect(res.engine, 'dart-after-native-veto');
    expect(res.allStreamsClear, isTrue);
    final out = latin1.decode(res.bytes);
    expect(out, contains('A' * 976));
    /* the /Encrypt entry is blanked at its own width */
    expect(out, isNot(contains('/Encrypt')));
    expect(out, contains('/Size 4 /Root 1 0 R'));
    expect(out, contains('startxref'));
  });

  test('a native veto the twin shares answers the caller bytes', () {
    final bytes = _refusingDoc();
    final res = decryptPdfBytesWith(
        (EncryptInfo e, Uint8List fk, Uint8List b) =>
            (bytes: Uint8List.fromList(b), allClear: false),
        _rc4(),
        _fk(16),
        bytes);
    /* the two passes agree: the file really resists, /Encrypt stays and
       pdfium retries with the password. The copy the core made leaves at
       once, the caller's own bytes go back */
    expect(res.engine, 'native+dart');
    expect(res.allStreamsClear, isFalse);
    expect(identical(res.bytes, bytes), isTrue);
    expect(latin1.decode(res.bytes), contains('/Encrypt 9 0 R'));
  });

  test('a document with no stream comes back byte for byte', () {
    final plain = Uint8List.fromList(latin1.encode('%PDF-1.4\n'
        '1 0 obj\n<< /Type /Catalog >>\nendobj\n'
        'trailer\n<< /Size 2 /Root 1 0 R >>\n%%EOF\n'));
    final res = decryptPdfBytesDart(_rc4(), _fk(16), plain);
    expect(res.allStreamsClear, isTrue);
    expect(res.engine, 'dart');
    expect(res.bytes, equals(plain));
  });
}
