/* Lot 360: the trackpad pinch arms. The noise of the pad
   ( the micro scales around 1.0005 ) travels as pan alone, an
   armed gesture announces its target in a badge beside the
   pointer ( a ValueNotifier walks the badge, the page tree
   never rebuilds during the travel ), the settle applies the
   target ONCE at the release, a release outside the viewer
   cancels instead of applying the last focal.
   SPDX-License-Identifier: MIT. */

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor_v2/ui/viewer/pdf_viewer.dart';

PdfViewer _stage(Translator tr, void Function(double)? onPinch) =>
    PdfViewer(
      translator: tr,
      dark: false,
      layout: 2,
      zoomPercent: 100,
      pageCount: 3,
      currentPage: 1,
      onPage: (_) {},
      pageOf: (page) => Container(color: Colors.grey),
      onOpen: () {},
      onPinchSettle: onPinch,
    );

Future<void> _pinch(WidgetTester tester, double scale,
    {Offset? endAt}) async {
  final center = tester.getCenter(find.byType(PdfViewer));
  await tester.sendEventToBinding(PointerPanZoomStartEvent(
      pointer: 10, position: center));
  await tester.sendEventToBinding(PointerPanZoomUpdateEvent(
      pointer: 10, position: center, scale: scale, pan: Offset.zero));
  await tester.pump();
  await tester.sendEventToBinding(PointerPanZoomEndEvent(
      pointer: 10, position: endAt ?? center));
  await tester.pump();
}

void main() {
  test('the focal correction keeps the point under the fingers', () {
    /* ( 100 + 50 ) * 1.5 - 50 = 175: the focal stays put */
    expect(pinchOffset(100, 50, 1.5, 0, 10000), 175);
    expect(pinchOffset(100, 50, 2.0, 0, 160), 160);
    expect(pinchOffset(10, 50, 1.0, 0, 100), 10);
    /* ( -5 + 50 ) * 1.2 - 50 = 4: the walk keeps the focal put,
       the clamp only answers the travel out of the range */
    expect(pinchOffset(-5, 50, 1.2, 0, 100), 4.0);
    expect(pinchOffset(-50, 10, 1.5, 0, 100), 0);
  });

  test('the arm threshold reads the noise of the pad', () {
    /* the micro variations of the Precision pads never arm */
    expect(pinchArmed(1.0005), isFalse);
    expect(pinchArmed(1.0199), isFalse);
    expect(pinchArmed(1.02), isTrue);
    /* the down side: 1.5 % under stays noise, the 3 % arms */
    expect(pinchArmed(0.985), isFalse);
    expect(pinchArmed(0.97), isTrue);
    expect(pinchArmed(1.0), isFalse);
  });

  test('the target accumulates and never leaves the bounds', () {
    expect(pinchTarget(100, 1.45, 25, 400), 145);
    /* the badge never announces 400 % when the ceiling sits
       lower */
    expect(pinchTarget(100, 6.0, 25, 200), 200);
    expect(pinchTarget(100, 0.9, 25, 400), 90);
    expect(pinchTarget(100, 0.1, 25, 400), 25);
  });

  testWidgets('the noise band never settles a zoom',
      (tester) async {
    final tr = Translator('fr');
    var settled = 0.0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: _stage(tr, (p) => settled = p))));
    await _pinch(tester, 1.005);
    expect(settled, 0.0); /* a plain pan, the zoom never moved */
    expect(find.text('100 %'), findsNothing);
  });

  testWidgets('an armed pinch shows its badge then settles',
      (tester) async {
    final tr = Translator('fr');
    var settled = 0.0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: _stage(tr, (p) => settled = p))));
    final center = tester.getCenter(find.byType(PdfViewer));
    await tester.sendEventToBinding(PointerPanZoomStartEvent(
        pointer: 10, position: center));
    await tester.sendEventToBinding(PointerPanZoomUpdateEvent(
        pointer: 10,
        position: center,
        scale: 1.45,
        pan: Offset.zero));
    await tester.pump();
    /* the badge answers DURING the travel, before the release */
    expect(find.text('145 %'), findsOneWidget);
    expect(settled, 0.0); /* the stage never moved yet */
    await tester.sendEventToBinding(PointerPanZoomEndEvent(
        pointer: 10, position: center));
    await tester.pump();
    expect(settled, 145.0); /* ONCE, at the release */
    expect(find.text('145 %'), findsNothing); /* the badge fell */
  });

  testWidgets('a release outside the viewer cancels',
      (tester) async {
    final tr = Translator('fr');
    var settled = 0.0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: _stage(tr, (p) => settled = p))));
    /* the fingers lift OUTSIDE the page area: the cancel keeps
       the zoom, nothing applies to the last known focal */
    await _pinch(tester, 1.45, endAt: const Offset(-40, -40));
    expect(settled, 0.0);
    expect(find.text('145 %'), findsNothing);
  });
}
