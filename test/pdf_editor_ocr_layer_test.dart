/* Lot 401: the drag of the mouse walks the words of the OCR
   layer through the chain of the viewer: the gate of the layer
   claims the boxes of the words alone, the translucent gestures
   of the marks overlay ride under the words and keep the taps
   and the double taps of the blank, the selection answers on a
   word, a word under a mark answers the mark, the double tap
   picks its word and the keyboard selects everything. The drag
   walks in steps: the continuous updates of the end edge ride
   the frames between the moves. The drag starts at the center
   of the box of the word: the edge reads the glyphs it finds,
   the assert walks the words the drag crossed, never the
   letters the start edge kept. The platform override rides
   inside the body of every test: the postTest of the binding
   registers its teardown before the body runs and the teardowns
   answer in the reverse order, an override dropped by the
   setUp lands after the invariant. The double tap of the
   stand-in holds the single taps of the blank: every tap pumps
   past its window before its assert.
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

/* The stand-in of the marks overlay: the translucent detector
   of the real overlay, its taps recorded, no pan when the
   select tool walks without a selected mark */
Widget _marksStandIn(List<Offset> taps) => MouseRegion(
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTapUp: (d) => taps.add(d.localPosition),
        onDoubleTap: () {},
        child: const SizedBox.expand(),
      ),
    );

/* The page of the viewer: the wrapper keeps its tap, the
   bitmap, the marks overlay and the OCR layer ride the stack
   the screen builds: lot 401 walks the words ABOVE the marks,
   the gate of the layer claims their boxes alone */
Widget _page(OcrTextLayer layer, List<Offset> markTaps) => GestureDetector(
      onTap: () {},
      child: Container(
        width: 595 * 1.2,
        height: 842 * 1.2,
        decoration: const BoxDecoration(color: Colors.white),
        child: ClipRect(
          child: RepaintBoundary(
            child: Stack(children: [
              const Positioned.fill(
                  child: ColoredBox(color: Colors.white)),
              Positioned.fill(child: _marksStandIn(markTaps)),
              Positioned.fill(
                  child: IgnorePointer(
                      ignoring: false, child: layer)),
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

/* The drag walks in steps with a frame between every move:
   the updates of the end edge ride the frames, one jump of
   the pointer never selects */
Future<void> _drag(WidgetTester tester, Offset from,
    Offset step, int count) async {
  final gesture = await tester.startGesture(from,
      kind: PointerDeviceKind.mouse);
  for (var i = 0; i < count; i++) {
    await gesture.moveBy(step);
    await tester.pump();
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

/* The double tap of the stand-in holds the single taps: the
   arena answers after its window, every tap pumps past it */
Future<void> _tap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at, kind: PointerDeviceKind.mouse);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

/* The invariant of the binding wants every debug variable
   unset when the test ends: the override rides inside the
   body, its teardown registers after the postTest of the
   binding and answers before it */
void _platformWindows() {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  addTearDown(() => debugDefaultTargetPlatformOverride = null);
}

void main() {
  testWidgets('the bare layer answers the mouse drag',
      (tester) async {
    _platformWindows();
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
    await _drag(tester, tester.getCenter(find.textContaining('Facture')),
        const Offset(0, 12), 5);
    expect(picked.whereType<String>().join(' '),
        contains('001870'),
        reason: 'the drag answers the words it crossed, '
            'picked: $picked');
  });

  testWidgets('the drag on a word selects it through the chain',
      (tester) async {
    _platformWindows();
    final picked = <String?>[];
    final markTaps = <Offset>[];
    await tester.pumpWidget(_host(_page(OcrTextLayer(
      words: _words,
      pdfW: 595,
      pdfH: 842,
      onSelectionChanged: (c) => picked.add(c?.plainText),
    ), markTaps)));
    await tester.pumpAndSettle();
    await _drag(tester, tester.getCenter(find.textContaining('Facture')),
        const Offset(0, 12), 5);
    expect(picked.whereType<String>().join(' '),
        contains('001870'),
        reason: 'the drag answers above the marks, '
            'picked: $picked');
  });

  testWidgets('the blank of the page answers the marks',
      (tester) async {
    _platformWindows();
    final picked = <String?>[];
    final markTaps = <Offset>[];
    await tester.pumpWidget(_host(_page(OcrTextLayer(
      words: _words,
      pdfW: 595,
      pdfH: 842,
      onSelectionChanged: (c) => picked.add(c?.plainText),
    ), markTaps)));
    await tester.pumpAndSettle();
    /* the tap on the blank falls through the gate of the words:
       the marks overlay keeps its tap */
    await _tap(tester, const Offset(60, 60));
    expect(markTaps, hasLength(1),
        reason: 'the blank of the page answers the marks, '
            'taps: $markTaps');
    /* the tap on a word claims the layer: the marks never see
       it, the drag from the word sweeps the text */
    final word = tester.getCenter(find.textContaining('Facture'));
    await _tap(tester, word);
    expect(markTaps, hasLength(1),
        reason: 'the words claim their boxes, the marks keep '
            'the blank, taps: $markTaps');
    await _drag(tester, word, const Offset(0, 12), 5);
    expect(picked.whereType<String>().join(' '),
        contains('001870'),
        reason: 'the drag from the word answers the words it '
            'crossed, picked: $picked');
  });

  testWidgets('a word under a mark answers the mark',
      (tester) async {
    _platformWindows();
    final picked = <String?>[];
    final markTaps = <Offset>[];
    await tester.pumpWidget(_host(_page(OcrTextLayer(
      words: _words,
      marks: const [Rect.fromLTWH(90, 95, 140, 20)],
      pdfW: 595,
      pdfH: 842,
      onSelectionChanged: (c) => picked.add(c?.plainText),
    ), markTaps)));
    await tester.pumpAndSettle();
    /* the mark of the reader covers the word: its tap answers
       the mark, the drag never sweeps the text under it */
    final word = tester.getCenter(find.textContaining('Facture'));
    await _tap(tester, word);
    expect(markTaps, hasLength(1),
        reason: 'the mark answers before the word it covers, '
            'taps: $markTaps');
    await _drag(tester, word, const Offset(0, 12), 5);
    expect(picked.whereType<String>().join(' '), isEmpty,
        reason: 'the word under the mark never selects, '
            'picked: $picked');
  });

  testWidgets('the double tap picks its word', (tester) async {
    _platformWindows();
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
    final word = tester.getCenter(find.textContaining('Facture'));
    await tester.tapAt(word, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tapAt(word, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(picked.whereType<String>().join(' '),
        contains('Facture'),
        reason: 'the double tap answers the word under it, '
            'picked: $picked');
  });

  testWidgets('the keyboard selects everything', (tester) async {
    _platformWindows();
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
    final word = tester.getCenter(find.textContaining('Facture'));
    await _tap(tester, word);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(picked.whereType<String>().join(' '),
        contains('Facture'),
        reason: 'the select all answers every word of the page, '
            'picked: $picked');
  });
}
