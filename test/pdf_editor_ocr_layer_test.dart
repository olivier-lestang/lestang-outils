/* Lot 401: the drag of the mouse walks the words of the OCR
   layer through the real chain of the viewer: the wrapper of
   the page keeps its tap, the translucent gestures of the
   marks overlay ride above the words, the selection still
   answers. The drag starts on a word and in the blank of the
   page: the geometry of the region reads the words between
   the edges wherever the drag begins. The bare test walks
   the layer alone: it tells which link of the chain fails.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/ocr/ocr_text.dart'
    show PageOcrWord;
import 'package:lestang_outils/pdf_editor/ui/viewer/ocr_text_layer.dart';

/* The stand-in of the marks overlay: the translucent detector
   of the real overlay, its tap and its double tap, no pan
   when the select tool walks without a selected mark */
Widget _marksStandIn() => MouseRegion(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: (_) {},
        onDoubleTap: () {},
        child: const SizedBox.expand(),
      ),
    );

/* The page of the viewer: the wrapper keeps its tap, the
   bitmap, the OCR layer and the marks overlay ride the stack
   the screen builds */
Widget _page(OcrTextLayer layer) => GestureDetector(
      onTap: () {},
      child: Container(
        width: 595 * 1.2,
        height: 842 * 1.2,
        decoration: const BoxDecoration(color: Colors.white),
        child: ClipRect(
          child: RepaintBoundary(
            child: Stack(children: [
              const Positioned.fill(child: ColoredBox(color: Colors.white)),
              Positioned.fill(child: layer),
              Positioned.fill(child: _marksStandIn()),
            ]),
          ),
        ),
      ),
    );

Widget _host(Widget page) => MaterialApp(
      home: Scaffold(
        body: ListView.builder(
          itemCount: 1,
          itemBuilder: (context, i) => Center(child: page),
        ),
      ),
    );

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
    final gesture = await tester.startGesture(
        tester.getCenter(find.text('Facture')),
        kind: PointerDeviceKind.mouse);
    await gesture.moveBy(const Offset(0, 60));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
        picked.whereType<String>().any((t) => t.contains('Facture')),
        isTrue,
        reason: 'bare: the drag on the word answers its text, '
            'picked: $picked');
  });

  testWidgets('the mouse drag on a word selects it through the chain',
      (tester) async {
    final picked = <String?>[];
    await tester.pumpWidget(_host(_page(OcrTextLayer(
      words: _words,
      pdfW: 595,
      pdfH: 842,
      onSelectionChanged: (c) => picked.add(c?.plainText),
    ))));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
        tester.getCenter(find.text('Facture')),
        kind: PointerDeviceKind.mouse);
    await gesture.moveBy(const Offset(0, 60));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
        picked.whereType<String>().any((t) => t.contains('Facture')),
        isTrue,
        reason: 'chain: the drag on the word answers its text, '
            'picked: $picked');
  });

  testWidgets('the drag from the blank of the page still selects',
      (tester) async {
    final picked = <String?>[];
    await tester.pumpWidget(_host(_page(OcrTextLayer(
      words: _words,
      pdfW: 595,
      pdfH: 842,
      onSelectionChanged: (c) => picked.add(c?.plainText),
    ))));
    await tester.pumpAndSettle();
    /* the drag starts in the blank above the words, the
       geometry of the region walks the words it meets */
    final gesture = await tester.startGesture(const Offset(60, 60),
        kind: PointerDeviceKind.mouse);
    await gesture.moveBy(const Offset(200, 140));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(
        picked.whereType<String>().any((t) => t.contains('001870')),
        isTrue,
        reason: 'blank: the drag from the blank answers the words '
            'it crosses, picked: $picked');
  });
}
