/* Lot 412: the open of a file the core owns, and the tooltip of the
   document tab.
   The AES-GCM file of Foxit opened on its SECOND try with no password
   and read " Non protégé ": the file pass of the core had written the
   clear copy, but the worker answered the refusal of pdfium and never
   reopened it. The copy carried no /Encrypt any more, so the next open
   asked nothing and the tab lost its lock. This file pins the decision
   the worker reads ( [pdfiumHopeless] ) and the tooltip of the tab.
   SPDX-License-Identifier: MIT. */
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/doctabs/doc_tabs.dart';
import 'package:lestang_outils/render_worker/pdf_worker_main.dart'
    show pdfiumHopeless;

/// The report as cryptReport shapes it, the keys the worker reads.
Map<String, dynamic> report({
  Object? scheme = 'rc4_128',
  bool dictResolved = true,
  bool certificateLocked = false,
  bool userEmpty = false,
  bool userValid = false,
  bool ownerValid = false,
}) =>
    <String, dynamic>{
      'scheme': scheme,
      'dictResolved': dictResolved,
      'certificateLocked': certificateLocked,
      'userEmpty': userEmpty,
      'userValid': userValid,
      'ownerValid': ownerValid,
    };

void main() {
  group('lot 412: the opens that ask nothing of pdfium', () {
    test('a protected file with no password: the refusal rides at once', () {
      /* the probe of the parent carries no password, and pdfium would
         stall seven seconds before saying the same thing */
      expect(pdfiumHopeless(report(), null), isTrue);
      expect(pdfiumHopeless(report(), ''), isTrue);
      expect(pdfiumHopeless(report(scheme: 'aes256R6'), null), isTrue);
    });

    test('the empty user password keeps its pdfium attempt', () {
      expect(pdfiumHopeless(report(userEmpty: true, userValid: true), null),
          isFalse);
    });

    test('a wrong password keeps its pdfium attempt', () {
      expect(pdfiumHopeless(report(), 'mauvais'), isFalse);
      expect(pdfiumHopeless(report(userEmpty: true), 'mauvais'), isFalse);
    });

    test('an AES-GCM file whose password validates: the core opens it', () {
      expect(pdfiumHopeless(report(scheme: 'aesGcm', userValid: true),
          'User123"'), isTrue);
      /* the owner password validates the file as well */
      expect(pdfiumHopeless(report(scheme: 'aesGcm', ownerValid: true),
          'proprietaire'), isTrue);
    });

    test('a validated AES-GCM file is the only scheme skipped', () {
      expect(pdfiumHopeless(report(userValid: true), 'bon'), isFalse);
      expect(pdfiumHopeless(report(scheme: 'aes256R6', userValid: true), 'x'),
          isFalse);
    });

    test('a certificate lock keeps its pdfium attempt', () {
      expect(pdfiumHopeless(report(scheme: 'pubSec', certificateLocked: true),
          null), isFalse);
    });

    test('an unresolved /Encrypt or an unknown scheme: pdfium speaks', () {
      expect(pdfiumHopeless(report(dictResolved: false), null), isFalse);
      expect(pdfiumHopeless(report(scheme: 'unknown'), null), isFalse);
      expect(pdfiumHopeless(report(scheme: null), null), isFalse);
      expect(pdfiumHopeless(null, null), isFalse);
    });
  });

  testWidgets('lot 412: the tab answers its whole path on hover',
      (tester) async {
    final tr = Translator('fr');
    const path = r'C:\Users\olivl\Downloads\PDF Tests\PDF Secured'
        r'\Siemens - Secured - Foxit - ReadOnly - AES-GCM.pdf';
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DocTabs(
          translator: tr,
          dark: false,
          docs: const [
            DocTabData(path, 'Siemens - Secured - Foxit - ReadOnly.pdf'),
          ],
          active: 0,
          onSelect: (_) {},
          onClose: (_) {},
          onAdd: () {},
        ),
      ),
    ));
    await tester.pump();
    /* the tooltip of the tab is not in the tree before the mouse */
    expect(find.text(path), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    /* lot 425: the tab walks the shared module of the long labels, so
       its name loses a few letters when the tab is narrow: the hover
       reads the seat of the whole tab ( its tooltip ), never the
       letters that are left of the name */
    await mouse.moveTo(tester.getCenter(find.byTooltip(path)));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text(path), findsOneWidget);
  });
}