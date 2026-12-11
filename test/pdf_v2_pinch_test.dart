/* Lot 356: the trackpad pinch zoom of the stage. The focal
   correction is a pure walk, the viewer carries the hook
   without a gesture, one real trackpad event rides it and
   the refresh lands DURING the gesture, never at the release
   only.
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
      onPinch: onPinch,
    );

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

  testWidgets('the viewer builds with and without the hook',
      (tester) async {
    final tr = Translator('fr');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: _stage(tr, null))));
    expect(find.byType(PdfViewer), findsOneWidget);
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: _stage(tr, (f) {
              calls++;
            }))));
    expect(calls, 0);
  });

  testWidgets('one trackpad pinch step rides the hook at once',
      (tester) async {
    final tr = Translator('fr');
    final factors = <double>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: _stage(tr, factors.add))));
    final center = tester.getCenter(find.byType(PdfViewer));
    await tester.sendEventToBinding(PointerPanZoomStartEvent(
        pointer: 10, position: center));
    await tester.sendEventToBinding(PointerPanZoomUpdateEvent(
        pointer: 10,
        position: center,
        scale: 1.5,
        pan: Offset.zero));
    await tester.pump();
    expect(factors.length, 1);
    expect(factors.single, 1.5);
    await tester.sendEventToBinding(PointerPanZoomUpdateEvent(
        pointer: 10,
        position: center,
        scale: 1.8,
        pan: Offset.zero));
    await tester.pump();
    /* the scale of the events counts from the start of the
       gesture: the second factor answers the travel since the
       previous one ( 1.8 / 1.5 ) */
    expect(factors.length, 2);
    expect(factors[1], closeTo(1.2, 0.01));
    await tester.sendEventToBinding(PointerPanZoomEndEvent(
        pointer: 10, position: center));
  });
}
