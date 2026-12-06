/* The tests of the skeleton of the PDF ( lot 217, R2 ): the
   content of a stream dies at its boundary, the object streams
   ride inflated, the markers of the binary noise never reach the
   scan. Pure Dart on the VM, the zlib stays in memory.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io' show ZLibEncoder;
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart'
    show scanDocInfo;
import 'package:lestang_outils/pdf_editor/render_worker/pdf_skeleton.dart';

void main() {
  group('pdfSkeleton', () {
    test('the content of a stream dies, its noise with it', () {
      const raw = '1 0 obj\n<< /Type /Catalog >>\nendobj\n'
          '2 0 obj\n<< /Length 24 >>\nstream\n'
          'D3/JSoZq7n4SFHc4Et21h5ua\nendstream\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      /* the trigramte base64 never reaches the scanner */
      expect(skel.contains('/JS'), isFalse);
      final i = scanDocInfo(skel);
      expect(i.javascript, isFalse);
      expect(i.encrypted, isFalse);
    });

    test('a true dictionary key in the structure survives', () {
      const raw = '1 0 obj\n<< /Type /Catalog /OpenAction 5 0 R >>\n'
          'endobj\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      final i = scanDocInfo(skel);
      expect(i.openAction, isTrue);
    });

    test('an embedded encryption marker inside a content dies',
        () {
      const raw = '1 0 obj\n<< /Length 12 >>\nstream\n'
          'xx/Encrypt yy\nendstream\n'
          '2 0 obj\n<< /Type /XRef >>\nendobj\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      expect(scanDocInfo(skel).encrypted, isFalse);
    });

    test('the object stream rides inflated, its title reads',
        () {
      const body = '<< /Title (Alice) >>';
      final packed = ZLibEncoder().convert(body.codeUnits);
      final raw = '1 0 obj\n<< /Type /ObjStm /Length '
          '${packed.length} >>\nstream\n';
      final bytes = raw.codeUnits + packed;
      /* the endstream word walks after the packed bytes */
      final full = '${latin1.decode(bytes)}\nendstream\n';
      final skel = pdfSkeleton(
          full, bytes + '\nendstream\n'.codeUnits);
      expect(scanDocInfo(skel).title, 'Alice');
    });

    test('an uncompressed object stream walks as its raw text',
        () {
      const raw = '1 0 obj\n<< /Type /ObjStm /Length 19 >>\n'
          'stream\n<< /Title (Bob) >>\nendstream\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      expect(scanDocInfo(skel).title, 'Bob');
    });

    test('the word endstream inside a payload never truncates '
        'the walk ( /Length bounds )', () {
      const payload = 'abc endstream /JS def';
      const raw = '1 0 obj\n<< /Length ${payload.length} >>\n'
          'stream\n$payload\nendstream\n'
          '2 0 obj\n<< /Type /Catalog /OpenAction 1 0 R >>\n'
          'endobj\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      final i = scanDocInfo(skel);
      expect(i.javascript, isFalse);
      expect(i.openAction, isTrue);
    });

    test('a stream without a declared length walks to its '
        'endstream', () {
      const raw = '1 0 obj\n<< /Filter /FlateDecode >>\n'
          'stream\nzzzz/JSzzzz\nendstream\n'
          '2 0 obj\n<< /Producer (P) >>\nendobj\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      final i = scanDocInfo(skel);
      expect(i.javascript, isFalse);
      expect(i.producer, 'P');
    });

    test('the tail of a word never opens a stream', () {
      const raw = '1 0 obj\n<< /Type /Deepstream >>\n'
          '<< /Length2 40 >>\nendobj\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      expect(scanDocInfo(skel).encrypted, isFalse);
    });

    test('a stream right after >> opens ( Adobe PDF Library )',
        () {
      const payload = 'zz/JSzz';
      const raw = '1 0 obj\r<</Filter/FlateDecode/Length '
          '${payload.length}>>stream\r\n$payload\rendstream\r'
          '2 0 obj\r<</Title (Erin)>>\rendobj\r';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      final i = scanDocInfo(skel);
      expect(i.javascript, isFalse);
      expect(i.title, 'Erin');
    });

    test('an indirect length falls back to the endstream word',
        () {
      const raw = '1 0 obj\n<< /Length 7 0 R >>\n'
          'stream\n/JS noise\nendstream\n'
          '2 0 obj\n<< /Title (Carol) >>\nendobj\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      final i = scanDocInfo(skel);
      expect(i.javascript, isFalse);
      expect(i.title, 'Carol');
    });

    test('a file with no stream answers its whole text', () {
      const raw = '1 0 obj\n<< /Title (Dora) >>\nendobj\n';
      final skel = pdfSkeleton(raw, raw.codeUnits);
      expect(scanDocInfo(skel).title, 'Dora');
    });

    test('the scan window keeps the small files whole', () {
      final b = List<int>.generate(100, (i) => i);
      expect(scanWindow(b, head: 8, tail: 4), b);
    });

    test('the scan window caps the head and the tail', () {
      final b = List<int>.generate(100, (i) => i);
      final w = scanWindow(b, head: 8, tail: 4);
      expect(w.length, 12);
      expect(w.sublist(0, 8), b.sublist(0, 8));
      expect(w.sublist(8), b.sublist(96));
    });

    test('the capped window keeps the trailer, drops the middle', () {
      final head = '1 0 obj\n<< >> endobj\n'.codeUnits;
      final tail = 'trailer\n<< /Encrypt 5 0 R >>'.codeUnits;
      final mid = '/JS'.codeUnits;
      final b = [...head, ...List.filled(64, 65), ...mid, ...tail];
      final w = scanWindow(b, head: head.length, tail: tail.length);
      final skel = pdfSkeleton(String.fromCharCodes(w), w);
      final i = scanDocInfo(skel);
      expect(i.encrypted, isTrue);
      expect(i.javascript, isFalse);
    });
  });
}
