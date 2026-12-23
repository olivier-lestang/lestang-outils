/* Lot 582: the pdf_doc family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (3 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';
import 'package:flutter/material.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/shared/fit_text.dart';
import 'package:lestang_outils/shared/palette_editor.dart';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart';

// original file: pdf_doc_mdp_test.dart ( declarations hoisted, lot 582 )
/// A tiny PDF whose catalog names a certification signature: the
/// offsets and the table of the cross reference are written here, the
/// way a producer writes them.
Uint8List certificationPdf(int p,
    {bool viaPerms = true, String version = '1.2', bool signed = true}) {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R${viaPerms ? ' /Perms 5 0 R' : ''} >>',
    '<< /Type /Pages /Kids [] /Count 0 >>',
    signed
        ? '<< /Type /Sig /ByteRange [0 10 20 30] /Contents <00>'
            ' /Reference [ << /Type /SigRef /TransformMethod /DocMDP'
            ' /TransformParams << /P $p /V /$version >> >> ] >>'
        : '<< /Type /X >>',
    '<< /Type /X >>',
    '<< /DocMDP 3 0 R >>',
  ];
  final b = StringBuffer('%PDF-1.7\n');
  final offs = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offs.add(b.length);
    b.write('${i + 1} 0 obj\n${objs[i]}\nendobj\n');
  }
  final xref = b.length;
  b.write('xref\n0 ${objs.length + 1}\n0000000000 65535 f \n');
  for (final o in offs) {
    b.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  b.write('trailer\n<< /Size ${objs.length + 1} /Root 1 0 R >>\n');
  b.write('startxref\n$xref\n%%EOF\n');
  return Uint8List.fromList(b.toString().codeUnits);
}

// original file: pdf_doc_tabs_test.dart ( declarations hoisted, lot 582 )
const double kWindow = 500;

String _pathOf(int i) => r'C:\docs\contrat-de-location-' '$i.pdf';

/* lot 425: the seat of a tab, whatever its name became on the screen */
Finder _tabOf(int i) => find.byTooltip(_pathOf(i));

/* the frame of a tab, the CustomPaint the strip draws it with */
Finder _frameOf(int i) => find
    .descendant(of: _tabOf(i), matching: find.byType(CustomPaint))
    .first;

/* the label of a tab, the shared module that fits the long names */
Finder _labelOf(int i) =>
    find.descendant(of: _tabOf(i), matching: find.byType(FitText));

Future<void> _pumpStrip(WidgetTester tester, int count,
    {int active = 0}) async {
  final tr = Translator('fr');
  final docs = [
    for (var i = 1; i <= count; i++)
      DocTabData(_pathOf(i), 'contrat-de-location-$i.pdf'),
  ];
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: kWindow,
        child: DocTabs(
          translator: tr,
          dark: true,
          docs: docs,
          active: active,
          onSelect: (_) {},
          onClose: (_) {},
          onAdd: () {},
        ),
      ),
    ),
  ));
}

void main() {
  group('pdf doc mdp', () {
    // original file: pdf_doc_mdp_test.dart
    /* Lot 472: the certification signature read on the raw bytes
       ( /Perms /DocMDP, ISO 32000-2 12.8.2.2 ).
       SPDX-License-Identifier: MIT. */

    test('the catalog names the certification and its level ( lot 472 )', () {
      for (final p in [1, 2, 3]) {
        final m = readDocMdp(certificationPdf(p));
        expect(m, isNotNull);
        expect(m!.p, p);
        expect(m.fromPerms, isTrue);
        expect(m.sigNum, 3);
      }
    });

    test('a transform without the catalog entry is still read', () {
      final m = readDocMdp(certificationPdf(2, viaPerms: false));
      expect(m, isNotNull);
      expect(m!.p, 2);
      expect(m.fromPerms, isFalse);
      expect(m.sigNum, 3);
    });

    test('a file without a certification answers null', () {
      expect(readDocMdp(certificationPdf(3, signed: false)), isNull);
    });

    test('a level the ISO never defines is not guessed', () {
      expect(readDocMdp(certificationPdf(4)), isNull);
      expect(readDocMdp(certificationPdf(0)), isNull);
    });

    test('a transform of a version this reader does not know is left', () {
      expect(readDocMdp(certificationPdf(1, version: '1.3')), isNull);
      expect(readDocMdp(certificationPdf(1, version: '1.2')), isNotNull);
    });

    test('bytes that do not parse answer null, never a throw', () {
      expect(readDocMdp(Uint8List.fromList('not a pdf'.codeUnits)), isNull);
    });
  });

  group('pdf doc tabs', () {
    // original file: pdf_doc_tabs_test.dart
    /* Lot 415: the strip of document tabs scrolls, it never overflows.
       Lot 416: the + that opens a document follows the last tab, and it
       stays inside the window when the tabs pass the right edge.
       Lot 417: the strip brings the ACTIVE tab into the field.
       Lot 424: the frame of a tab follows the WHOLE tab, its four edges
       and its four sides, it never sits inside the padding.
       Lot 426: the strip measures 28 px, the row of the browsers, and
       its tabs 27 ( the last pixel of the strip is its own bottom
       line ).
       Lot 427: Olivier asked the pixel back, the strip reads 29 and
       its tabs 28, the last row still the border of the strip.
       Lot 425: every tab wears the kGray500
       frame alone ( the active one too ), none wears a line along its
       bottom and they all stand on the bottom border of the strip.
       The name of a tab walks the shared module of the long labels now
       ( lib/shared/fit_text.dart ), so a narrow tab keeps its name a hair
       smaller or loses its last letters: the tests never read those
       letters, they walk the tab itself ( its tooltip answers the whole
       path ) and the frame it paints.
       SPDX-License-Identifier: MIT. */

    testWidgets('a strip of ten tabs scrolls and never overflows',
        (tester) async {
      await _pumpStrip(tester, 10);
      /* the tape of an overflowing Row is an exception of the layout, not
         a pixel: the pump alone says whether the strip held */
      expect(tester.takeException(), isNull);
      final scrollable = find.descendant(
          of: find.byType(DocTabs), matching: find.byType(Scrollable));
      expect(scrollable, findsOneWidget);
      final pos = tester.state<ScrollableState>(scrollable).position;
      expect(pos.maxScrollExtent, greaterThan(0));
      /* lot 416: the + never leaves the window */
      expect(tester.getRect(find.byIcon(Icons.add)).right,
          lessThanOrEqualTo(kWindow));
      await tester.drag(find.byType(DocTabs), const Offset(-2000, 0));
      await tester.pumpAndSettle();
      expect(pos.pixels, greaterThan(0));
      /* lot 425: the last tab answers its seat, its name lost its last
         letters on the way */
      expect(_tabOf(10), findsOneWidget);
    });

    testWidgets('the strip brings the active tab into the field',
        (tester) async {
      /* ten documents, the last one active: it opens past the right edge */
      await _pumpStrip(tester, 10, active: 9);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final scrollable = find.descendant(
          of: find.byType(DocTabs), matching: find.byType(Scrollable));
      final pos = tester.state<ScrollableState>(scrollable).position;
      expect(pos.pixels, greaterThan(0));
      final strip = tester.getRect(scrollable);
      final tab = tester.getRect(_tabOf(10));
      expect(tab.left, greaterThanOrEqualTo(strip.left - 1));
      expect(tab.right, lessThanOrEqualTo(strip.right + 1));
    });

    testWidgets('the + sits right after the last tab while the strip fits',
        (tester) async {
      await _pumpStrip(tester, 2);
      expect(tester.takeException(), isNull);
      final scrollable = find.descendant(
          of: find.byType(DocTabs), matching: find.byType(Scrollable));
      final pos = tester.state<ScrollableState>(scrollable).position;
      expect(pos.maxScrollExtent, 0);
      final strip = tester.getRect(scrollable);
      final add = tester.getRect(find.byIcon(Icons.add));
      /* the + follows the strip instead of sitting against the right edge:
         the five pixels between the two are the padding of the InkWell of
         the button, the run of the CI read 455 for a strip ending at 450 */
      expect(add.left, closeTo(strip.right, 8));
      /* and it wears its padding: 450 + 5 + 15 = 470 out of 500, where
         a button pinned to the right edge would read 494 */
      expect(add.right, lessThan(kWindow - 20));
    });

    testWidgets('the frame of a tab follows the whole tab', (tester) async {
      await _pumpStrip(tester, 2);
      expect(tester.takeException(), isNull);

      final frame = tester.getRect(_frameOf(1));
      final strip = tester.getRect(find.byType(DocTabs));
      final label = tester.getRect(_labelOf(1));

      /* lot 424: the tab fills the strip from its top edge, the frame
         reads the height of the tab and no inset eats its sides */
      expect(frame.height, kDocTabHeight);
      expect(frame.top, strip.top);
      expect(frame.left, closeTo(strip.left + 6, 0.5));
      expect(frame.width - label.width, greaterThan(14));
    });

    testWidgets('the strip measures 29 and its tabs stand on its floor',
        (tester) async {
      await _pumpStrip(tester, 2);
      expect(tester.takeException(), isNull);
      final strip = tester.getRect(find.byType(DocTabs));
      expect(strip.height, kDocTabsHeight);
      expect(kDocTabsHeight, 29);
      expect(kDocTabHeight, 28);

      final frame = tester.getRect(_frameOf(1));
      /* lot 425: the tab reaches the bottom border of the strip, its
         own bottom edge is the top of that one pixel line */
      expect(frame.top, strip.top);
      expect(frame.bottom, closeTo(strip.bottom - 1, 0.5));
    });

    testWidgets('every tab wears the kGray500 frame, none a bottom line',
        (tester) async {
      await _pumpStrip(tester, 2, active: 0);
      expect(tester.takeException(), isNull);

      Color frameOf(int i) {
        final paint = tester.widget<CustomPaint>(_frameOf(i)).painter;
        return (paint as dynamic).color as Color;
      }

      /* lot 425: the active tab wears the very same frame as the
         others, its seat and its weight alone tell it */
      expect(frameOf(1), kGray500);
      expect(frameOf(2), kGray500);

      /* the bar of the bottom, the red line of the active tab, left the
         tab: the strip keeps the only line of the two */
      expect(
          find.descendant(
              of: find.byType(DocTabs),
              matching: find.byWidgetPredicate((w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).color ==
                      editorPalette(true).accent)),
          findsNothing);
    });
  });

  group('pdf docinfo', () {
    // original file: pdf_docinfo_test.dart
    /* The tests of the trust panel ( lot 187 ): the pure domain of
       pdf_docinfo, the scan of the raw text of a PDF and the verdicts.
       No engine, no worker, everything runs on the VM.
       SPDX-License-Identifier: MIT. */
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
        expect(docWarningKeys(i), contains('pdf-doc-warn-js'));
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
        expect(docNoteKeys(i), contains('pdf-doc-open-page'));
      });

      test('a GoTo dictionary reads as a navigation', () {
        final i = scanDocInfo(
            '/OpenAction << /S /GoTo /D [5 0 R /XYZ null null null] >>');
        expect(i.openAction, isFalse);
        expect(i.openActionNavigation, isTrue);
        expect(docWarningKeys(i), isEmpty);
        expect(docNoteKeys(i), contains('pdf-doc-open-page'));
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
        expect(docWarningKeys(i), contains('pdf-doc-warn-action'));
        expect(docNoteKeys(i), isEmpty);
      });

      test('an indirect open action without a header stays honest', () {
        /* the reference points at an object the skeleton never
           kept: the conservative side keeps the warning */
        final i = scanDocInfo('/OpenAction 99 0 R');
        expect(i.openAction, isTrue);
        expect(i.openActionNavigation, isFalse);
        expect(docWarningKeys(i), contains('pdf-doc-warn-action'));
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
  });
}
