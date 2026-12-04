/* The tests of the trust panel ( lot 187 ): the pure domain of
   pdf_docinfo, the scan of the raw text of a PDF and the verdicts.
   No engine, no worker, everything runs on the VM.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart';

void main() {
  group('scanDocInfo Info dictionary', () {
    test('literal fields with escapes and balanced parens', () {
      final raw = '/Title (Rapport \\(final\\) 2026) /Author (Olivier) '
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
      final raw = '/Title (caf\\351 \\\nfin)';
      final i = scanDocInfo(raw);
      expect(i.title, 'caf\u00e9 fin');
    });

    test('hexadecimal field, UTF-16BE with BOM', () {
      /* "OK" in UTF-16BE is FEFF 004F 004B */
      final raw = '/Title <FEFF004F004B>';
      expect(scanDocInfo(raw).title, 'OK');
    });

    test('hexadecimal field without BOM reads as latin1', () {
      /* "Olivier" in latin1: 4F 6C 69 76 69 65 72 */
      final raw = '/Author <4F6C6976696572>';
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
    test('a bare open action reads low, the panel keeps its note', () {
      final i = scanDocInfo('/OpenAction [0 /FitH 842]');
      expect(i.openAction, isTrue);
      expect(i.javascript, isFalse);
      expect(riskOf(i), DocRisk.low);
      expect(docWarningKeys(i), contains('pdf-doc-avert-action'));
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
}
