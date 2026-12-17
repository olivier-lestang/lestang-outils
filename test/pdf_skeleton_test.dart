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
import 'package:lestang_outils/features/pdf_crypt/domain/pdf_crypt.dart'
    show parseEncrypt;
import 'package:lestang_outils/render_worker/pdf_skeleton.dart';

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
      final b = List<int>.generate(10, (i) => i);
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

  group('the window of the lot 460', () {
    test('the offset of the cross-reference section is read', () {
      const raw = '1 0 obj\n<< >>\nendobj\n'
          'xref\n0 2\n0000000000 65535 f \n'
          'trailer\n<< /Size 2 >>\nstartxref\n9\n%%EOF\n';
      expect(startxrefOf(raw.codeUnits), 9);
    });

    test('a tail without startxref answers null', () {
      expect(startxrefOf('not a pdf at all'.codeUnits), isNull);
      expect(startxrefOf(const <int>[]), isNull);
    });

    test('the window reaches the dictionary of an xref stream', () {
      final head = '1 0 obj\n<< /Type /Catalog >>\nendobj\n'
          .codeUnits;
      final body = List<int>.filled(200, 65);
      final dict = ('9 0 obj\n<< /Type /XRef /Size 10 /W [ 1 2 1 ] '
              '/Encrypt 11 0 R >>\nstream\n')
          .codeUnits;
      final end = ('endstream\nendobj\nstartxref\n'
              '${head.length + body.length}\n%%EOF\n')
          .codeUnits;
      final b = [...head, ...body, ...dict, ...body, ...end];
      /* the window of the lot 250 stops sixteen bytes before the
         end, the dictionary of the stream never reaches it */
      final old = scanWindow(b, head: head.length, tail: 16);
      expect(String.fromCharCodes(old).contains('/Encrypt'), isFalse);
      final w = scanWindowToXref(b, head: head.length, tail: 16);
      final skel = pdfSkeleton(String.fromCharCodes(w), w);
      expect(skel.contains('/Encrypt 11 0 R'), isTrue);
      expect(scanDocInfo(skel).encrypted, isTrue);
    });

    test('the object the trailer names is read at its place', () {
      final head = '1 0 obj\n<< /Type /Catalog >>\nendobj\n'
          .codeUnits;
      final object = ('11 0 obj\n<< /Filter /Standard /V 6 /R 7 '
              '/Length 256 /CF << /StdCF << /AuthEvent /DocOpen '
              '/Length 32 /CFM /AESV4 >> >> /StmF /StdCF /StrF '
              '/StdCF /P -1028 /U <00112233> /O <44556677> >>\n'
              'endobj\n')
          .codeUnits;
      final filler = List<int>.filled(300, 32);
      final xref = ('99 0 obj\n<< /Type /XRef /Size 100 '
              '/W [ 1 2 1 ] /Encrypt 11 0 R >>\nstream\n')
          .codeUnits;
      final end = ('endstream\nendobj\nstartxref\n'
              '${head.length + object.length + filler.length}\n'
              '%%EOF\n')
          .codeUnits;
      final b = [...head, ...object, ...filler, ...xref, ...end];
      const trailer = '99 0 obj << /Type /XRef /Encrypt 11 0 R >>';
      final piece = encryptObjectSkeleton(b, trailer);
      expect(piece, isNotNull);
      expect(piece!.contains('/CFM /AESV4'), isTrue);
      final e = parseEncrypt('$trailer\n$piece');
      expect(e, isNotNull);
      expect(e!.dictResolved, isTrue);
      expect(e.cfm, 'AESV4');
      expect(e.scheme.name, 'aesGcm');
    });

    test('a trailer with no reference answers no object', () {
      final b = 'startxref\n0\n%%EOF\n'.codeUnits;
      expect(
          encryptObjectSkeleton(b, '/Encrypt << /Filter /Standard >>'),
          isNull);
    });
  });

  group('the crypt reference of the lot 461', () {
    test('the reference answers where the bounded window stops', () {
      final head = '''
%PDF-1.7
1 0 obj
<< /Type /Catalog >>
endobj
'''.codeUnits;
      final body = List<int>.filled(4096, 32);
      final trailer = '''
trailer
<< /Size 9 /Encrypt 11 0 R /ID [<01> <02>] >>
startxref
0
%%EOF
'''.codeUnits;
      final b = [...head, ...body, ...trailer, ...List<int>.filled(512, 32)];
      /* the window of the lots 250 and 460 stops before the trailer */
      final window = scanWindow(b, head: head.length, tail: 128);
      expect(String.fromCharCodes(window).contains('/Encrypt'), isFalse);
      final at = cryptMarkerOf(b);
      expect(at, isNotNull);
      final marker = at!;
      expect(b.length - marker, greaterThan(128));
      expect(String.fromCharCodes(fragmentAround(b, marker))
          .contains('/Encrypt 11 0 R'), isTrue);
    });

    test('the decoy of a summary never masks the trailer', () {
      final decoy = '/Encrypt 3 0 R /EncryptMetadata false'.codeUnits;
      final b = [
        ...decoy,
        ...List<int>.filled(2048, 32),
        ...'''
trailer
<< /Encrypt 11 0 R >>
%%EOF
'''.codeUnits,
        ...List<int>.filled(64, 32),
      ];
      final at = cryptMarkerOf(b);
      expect(at, isNotNull);
      final marker = at!;
      expect(String.fromCharCodes(fragmentAround(b, marker, around: 24))
          .contains('/Encrypt 11 0 R'), isTrue);
      /* the second from the end is the decoy, at the head */
      expect(cryptMarkerOf(b, nth: 1), 0);
    });

    test('a name without a reference answers nothing', () {
      final b = '''
%PDF-1.7
<< /Encrypt ( abc ) /EncryptMetadata false >>
'''.codeUnits;
      expect(cryptMarkerOf(b), isNull);
      expect(cryptMarkerOf(const <int>[]), isNull);
    });

    test('the fragment and the object answer a resolved dictionary', () {
      final head = '''
1 0 obj
<< /Type /Catalog >>
endobj
'''.codeUnits;
      final object = '''
11 0 obj
<< /Filter /Standard /V 6 /R 7 /Length 256 /CF << /StdCF << /AuthEvent /DocOpen /Length 32 /CFM /AESV4 >> >> /StmF /StdCF /StrF /StdCF /P -1028 /U <00112233> /O <44556677> >>
endobj
'''.codeUnits;
      final filler = List<int>.filled(20000, 32);
      final xref = '''
99 0 obj
<< /Type /XRef /Size 100 /W [ 1 2 1 ] /Encrypt 11 0 R >>
stream
'''.codeUnits;
      final end = '''
endstream
endobj
startxref
${head.length + object.length + filler.length}
%%EOF
'''.codeUnits;
      final b = [
        ...head,
        ...object,
        ...filler,
        ...xref,
        ...end,
        ...List<int>.filled(2000, 32),
      ];
      final at = cryptMarkerOf(b);
      expect(at, isNotNull);
      /* the fragment of the marker never reaches the object at the head */
      final piece = fragmentAround(b, at!);
      expect(piece.length, lessThan(object.length + filler.length));
      final skel = pdfSkeleton(String.fromCharCodes(piece), piece);
      expect(skel.contains('/Encrypt 11 0 R'), isTrue);
      final found = encryptObjectSkeleton(b, skel);
      expect(found, isNotNull);
      expect(found!.contains('/CFM /AESV4'), isTrue);
      final nl = String.fromCharCode(10);
      final e = parseEncrypt('$skel$nl$found');
      expect(e, isNotNull);
      expect(e!.dictResolved, isTrue);
      expect(e.scheme.name, 'aesGcm');
    });
  });
}
