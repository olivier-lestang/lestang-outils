/* The tests of the trust panel ( lot 187 ): the pure domain of
   pdf_docinfo, the scan of the raw text of a PDF and the verdicts.
   No engine, no worker, everything runs on the VM.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart';

void main() {
  group('scanDocInfo Info dictionary', () {
    test('literal fields with escapes and balanced parens', () {
      const raw = '/Title (Rapport \\(final\\) 2026) /Author (Olivier) '
          '/Subject (Re\\351sum\\351) /Keywords (a, b) /Creator (App) '
          '/Producer (PdfLib 1.0) /CreationDate (D:20260101) '
          '/ModDate (D:20260202)';
      final i = scanDocInfo(raw, pageCount: 12);
      expect(i.title, 'Rapport (final) 2026');
      expect(i.author, 'Olivier');
      expect(i.subject, 'Re\u00e9sum\u00e9');
      expect(i.keywords, 'a, b');
      expect(i.creator, 'App');
      expect(i.producer, 'PdfLib 1.0');
      expect(i.creationDate, 'D:20260101');
      expect(i.modDate, 'D:20260202');
      expect(i.pageCount, 12);
    });

    test('octal escapes and line continuation', () {
      const raw = '/Title (caf\\351 \\\nfin)';
      final i = scanDocInfo(raw);
      expect(i.title, 'caf\u00e9 fin');
    });

    test('hexadecimal field, UTF-16BE with BOM', () {
      /* "OK" in UTF-16BE is FEFF 004F 004B */
      const raw = '/Title <FEFF004F004B>';
      expect(scanDocInfo(raw).title, 'OK');
    });

    test('hexadecimal field without BOM reads as latin1', () {
      /* "Olivier" in latin1: 4F 6C 69 76 69 65 72 */
      const raw = '/Author <4F6C6976696572>';
      expect(scanDocInfo(raw).author, 'Olivier');
    });

    test('missing fields read empty', () {
      final i = scanDocInfo('1 0 obj endobj');
      expect(i.title, '');
      expect(i.author, '');
    });
  });

  group('scanDocInfo markers', () {
    test('the encryption dictionary is detected', () {
      final i = scanDocInfo('/Type /Catalog /Encrypt 5 0 R');
      expect(i.encrypted, isTrue);
      expect(riskOf(i), DocRisk.high);
    });

    test('embedded JavaScript is reported, never run', () {
      final i = scanDocInfo('/Names << /JavaScript << /JS (app.launchURL) >> >>');
      expect(i.javascript, isTrue);
      expect(docWarningKeys(i), contains('pdf-doc-avert-js'));
    });

    test('/JS alone marks JavaScript too', () {
      expect(scanDocInfo('/OpenAction << /S /JavaScript /JS (x) >>').openAction,
          isTrue);
      expect(scanDocInfo('/AA << /E << /JS (y) >> >>').javascript, isTrue);
    });

    // lot 206vingtseptier: a bare open action reads low, the panel
    // keeps its note but the status bar stays silent.
    test('a bare open action reads as a navigation ( lot 221 )', () {
      final i = scanDocInfo('/OpenAction [0 /FitH 842]');
      expect(i.openAction, isFalse);
      expect(i.openActionNavigation, isTrue);
      expect(i.javascript, isFalse);
      expect(riskOf(i), DocRisk.none);
      expect(docWarningKeys(i), isEmpty);
      expect(docNoteKeys(i), contains('pdf-doc-ouverture-page'));
    });

    test('a GoTo dictionary reads as a navigation', () {
      final i = scanDocInfo(
          '/OpenAction << /S /GoTo /D [5 0 R /XYZ null null null] >>');
      expect(i.openAction, isFalse);
      expect(i.openActionNavigation, isTrue);
      expect(docWarningKeys(i), isEmpty);
      expect(docNoteKeys(i), contains('pdf-doc-ouverture-page'));
    });

    test('an indirect GoTo resolves through its object header', () {
      /* the 112 answers first in the text, the digit guard walks
         past it and the true 12 0 obj reads its /GoTo */
      const raw = '112 0 obj << /S /Launch /F (x) >> endobj\r'
          '12 0 obj << /S /GoTo /D [3 0 R /Fit] >> endobj\r'
          '/OpenAction 12 0 R';
      final i = scanDocInfo(raw);
      expect(i.openAction, isFalse);
      expect(i.openActionNavigation, isTrue);
    });

    test('a Launch action keeps its warning', () {
      final i = scanDocInfo('/OpenAction << /S /Launch /F (x) >>');
      expect(i.openAction, isTrue);
      expect(i.openActionNavigation, isFalse);
      expect(riskOf(i), DocRisk.low);
      expect(docWarningKeys(i), contains('pdf-doc-avert-action'));
      expect(docNoteKeys(i), isEmpty);
    });

    test('an indirect open action without a header stays honest', () {
      /* the reference points at an object the skeleton never
         kept: the conservative side keeps the warning */
      final i = scanDocInfo('/OpenAction 99 0 R');
      expect(i.openAction, isTrue);
      expect(i.openActionNavigation, isFalse);
      expect(docWarningKeys(i), contains('pdf-doc-avert-action'));
    });

    test('a null open action value stays honest', () {
      final i = scanDocInfo('/OpenAction null');
      expect(i.openAction, isTrue);
      expect(i.openActionNavigation, isFalse);
    });

    test('a signature needs its byte range', () {
      final withSig = scanDocInfo('/Type /Sig /ByteRange [0 10 20 30]');
      expect(withSig.signature, isTrue);
      expect(riskOf(withSig), DocRisk.low);
      expect(scanDocInfo('/ByteRange [0 1 2 3]').signature, isFalse);
      expect(scanDocInfo('/Type /Sig').signature, isFalse);
    });

    test('a plain file is clean', () {
      final i = scanDocInfo('1 0 obj << /Type /Page >> endobj');
      expect(riskOf(i), DocRisk.none);
      expect(docWarningKeys(i), isEmpty);
    });
  });

  group('DocInfo maps', () {
    test('toMap and fromMap roundtrip', () {
      const i = DocInfo(
          title: 'T',
          author: 'A',
          encrypted: true,
          signature: true,
          pageCount: 7);
      final back = DocInfo.fromMap(i.toMap());
      expect(back, isNotNull);
      expect(back!.title, 'T');
      expect(back.author, 'A');
      expect(back.encrypted, isTrue);
      expect(back.signature, isTrue);
      expect(back.javascript, isFalse);
      expect(back.openActionNavigation, isFalse);
      expect(back.pageCount, 7);
    });
  });

  group('FetchDocInfoUseCase', () {
    test('the use case walks its port', () async {
      const want = DocInfo(title: 'X');
      final uc = FetchDocInfoUseCase((p) async => p == '/a.pdf' ? want : null);
      expect((await uc('/a.pdf'))!.title, 'X');
      expect(await uc('/b.pdf'), isNull);
    });
  });

  /* lot 219: the encodings of the text strings mix and the naive
     producers answer tofu boxes and mojibake, the shared decoder
     walks them all */
  group('decodePdfTextBytes', () {
    test('the unmarked UTF-16BE reads its latin units', () {
      /* "Déclaration" without its byte order mark: every latin
         unit begins with a zero byte, the latin1 read shows one
         tofu box per letter */
      final bytes = <int>[
        0x00, 0x44, 0x00, 0xE9, 0x00, 0x63, //
        0x00, 0x6C, 0x00, 0x61, 0x00, 0x72,
      ];
      expect(decodePdfTextBytes(bytes), 'D\u00e9clar');
    });

    test('the unmarked UTF-16LE reads its latin units', () {
      final bytes = <int>[
        0x44, 0x00, 0xE9, 0x00, 0x63, 0x00, //
      ];
      expect(decodePdfTextBytes(bytes), 'D\u00e9c');
    });

    test('the marked UTF-16 of both walks reads the same', () {
      expect(decodePdfTextBytes([0xFE, 0xFF, 0x00, 0x41]), 'A');
      expect(decodePdfTextBytes([0xFF, 0xFE, 0x41, 0x00]), 'A');
    });

    test('a surrogate pair survives, a lone one dies', () {
      /* U+1F600 in the marked UTF-16BE: the pair walks whole */
      expect(
          decodePdfTextBytes([
            0xFE, 0xFF, 0x00, 0x41, //
            0xD8, 0x3D, 0xDE, 0x00, 0x00, 0x42,
          ]),
          'A\u{1F600}B');
      /* a lone high surrogate never reaches the panel */
      expect(
          decodePdfTextBytes([0xFE, 0xFF, 0x00, 0x41, 0xD8, 0x3D]),
          'A');
    });

    test('naive UTF-8 bytes read as UTF-8, not as mojibake', () {
      /* "Déclaration" as UTF-8, the producers escape it octal by
         octal in the literal strings */
      final bytes = [0x44, 0xC3, 0xA9, 0x63, 0x6C];
      expect(decodePdfTextBytes(bytes), 'D\u00e9cl');
    });

    test('a true latin1 string keeps its floor', () {
      /* the isolated 0xE9 refuses the strict UTF-8 pass and walks
         to the latin1 floor */
      expect(decodePdfTextBytes([0x44, 0xE9, 0x63]), 'D\u00e9c');
    });

    test('the C1 slot maps its WinAnsi glyphs, the controls die',
        () {
      /* the em dash ( 0x97 ) and the bullet ( 0x95 ) of the
         Windows producers, the raw 0x81 stays a control */
      expect(decodePdfTextBytes([0x61, 0x97, 0x62]),
          'a\u2014b');
      expect(decodePdfTextBytes([0x61, 0x95, 0x62]),
          'a\u2022b');
      expect(decodePdfTextBytes([0x61, 0x81, 0x62]), 'ab');
    });

    test('the NUL and the C0 controls never reach the panel', () {
      expect(decodePdfTextBytes([0x00, 0x61, 0x01, 0x62]), 'ab');
      expect(decodePdfTextBytes([]), '');
    });

    test('an odd binary chunk never reads as UTF-16', () {
      expect(decodePdfTextBytes([0x00, 0x41, 0x00]), 'A');
    });
  });

  group('scanDocInfo encodings ( lot 219 )', () {
    test('a hexadecimal title without BOM reads its latin units',
        () {
      /* "Dé" as UTF-16BE without its mark: the panel of the
         informations showed tofu boxes */
      const raw = '/Title <004400E9>';
      expect(scanDocInfo(raw).title, 'D\u00e9');
    });

    test('a literal title of naive UTF-8 octals reads clean', () {
      /* "Dé" as octal escaped UTF-8 */
      const raw = '/Title (D\\303\\251)';
      expect(scanDocInfo(raw).title, 'D\u00e9');
    });

    test('a latin1 field with the em dash of WinAnsi reads it',
        () {
      /* 0x97 rides as the octal code \\227 ( a nine is no octal
         digit, \\97 reads as the bare character nine, the octal
         grammar of the PDF spec walks the digits zero to seven
         alone ) */
      const raw = '/Title (a\\227b)';
      expect(scanDocInfo(raw).title, 'a\u2014b');
    });
  });
}
