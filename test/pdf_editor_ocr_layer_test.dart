/* Lot 401: the drag of the mouse walks the words of the OCR
   layer. One test, four probes: the words registered as
   selectables ( the MouseRegion of the registration ), the
   drag, the double tap, the select all of the keyboard. The
   reason says which probe fails.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show PageOcrWord;
import 'package:lestang_outils/pdf_editor/ui/viewer/ocr_text_layer.dart';

const List<PageOcrWord> _words = [
  PageOcrWord('Facture', 100, 100, 120, 12),
  PageOcrWord('001870', 100, 130, 80, 12),
];

void main() {
  setUpAll(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  });
  tearDownAll(() {
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('the probes of the selection of the layer',
      (tester) async {
    final picked = <String?>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: OcrTextLayer(
          words: _words,
          pdfW: 595,
          pdfH: 842,
          onSelectionChanged: (c) => picked.add(c?.plainText),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    /* a registered Text wraps itself in a MouseRegion with the
       beam of the text: its presence tells the words ride the
       registrar of the region */
    final registered = find
        .descendant(
            of: find.text('Facture'),
            matching: find.byType(MouseRegion))
        .evaluate()
        .isNotEmpty;
    final word = tester.getCenter(find.text('Facture'));
    /* the drag */
    var gesture = await tester.startGesture(word,
        kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final dragged = [...picked];
    /* the double tap selects the word at its position */
    picked.clear();
    await tester.tapAt(word, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tapAt(word, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    final tapped = [...picked];
    /* the keyboard selects everything once the region holds the
       focus */
    picked.clear();
    await tester.tapAt(word, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    final keyed = [...picked];
    expect(false, isTrue,
        reason: 'registered: $registered, drag: $dragged, '
            'double tap: $tapped, ctrl a: $keyed');
  });
}
