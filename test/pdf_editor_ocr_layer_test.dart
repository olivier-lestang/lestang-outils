/* Lot 401: the drag of the mouse walks the words of the OCR
   layer. The bare test walks the layer alone, the chain test
   walks the real stack of the viewer with the counters of the
   taps: the reasons tell which link fails.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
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

  testWidgets('the bare layer answers the mouse drag',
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
    final word = tester.getCenter(find.text('Facture'));
    final gesture = await tester.startGesture(word,
        kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final dragged = [...picked];
    /* the double tap selects the word at its position: it tells
       whether the words registered as selectables at all */
    picked.clear();
    await tester.tapAt(word, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tapAt(word, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(false, isTrue,
        reason: 'drag picked: $dragged, '
            'double tap picked: $picked');
  });

  testWidgets('the chain of the viewer answers the mouse drag',
      (tester) async {
    final picked = <String?>[];
    var wrapperTap = 0;
    var marksTap = 0;
    var marksDouble = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView.builder(
          itemCount: 1,
          itemBuilder: (context, i) => Center(
            child: GestureDetector(
              onTap: () => wrapperTap++,
              child: Container(
                width: 595 * 1.2,
                height: 842 * 1.2,
                decoration:
                    const BoxDecoration(color: Colors.white),
                child: ClipRect(
                  child: RepaintBoundary(
                    child: Stack(children: [
                      const Positioned.fill(
                          child: ColoredBox(color: Colors.white)),
                      Positioned.fill(
                          child: OcrTextLayer(
                        words: _words,
                        pdfW: 595,
                        pdfH: 842,
                        onSelectionChanged:
                            (c) => picked.add(c?.plainText),
                      )),
                      Positioned.fill(
                          child: MouseRegion(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTapUp: (_) => marksTap++,
                          onDoubleTap: () => marksDouble++,
                          child: const SizedBox.expand(),
                        ),
                      )),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final word = tester.getCenter(find.text('Facture'));
    final gesture = await tester.startGesture(word,
        kind: PointerDeviceKind.mouse);
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(false, isTrue,
        reason: 'picked: $picked, wrapperTap: $wrapperTap, '
            'marksTap: $marksTap, marksDouble: $marksDouble');
  });
}
