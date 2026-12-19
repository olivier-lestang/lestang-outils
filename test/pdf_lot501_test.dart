/* Lot 501: option A of the wheel test branch. One short Flutter
   animation per axis, an accumulated impulse target and temporary
   native/direct/animated comparison modes. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';

PdfViewer _stage(Translator tr, {WheelScrollMode mode = WheelScrollMode.impulse}) =>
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
      wheelMode: mode,
    );

double _verticalOffset(WidgetTester tester) {
  for (final e in find.byType(Scrollable).evaluate()) {
    if (e is StatefulElement) {
      final st = e.state;
      if (st is ScrollableState && st.position.axis == Axis.vertical) {
        return st.position.pixels;
      }
    }
  }
  throw StateError('no vertical scrollable');
}

double _viewport(WidgetTester tester) {
  for (final e in find.byType(Scrollable).evaluate()) {
    if (e is StatefulElement) {
      final st = e.state;
      if (st is ScrollableState && st.position.axis == Axis.vertical) {
        return st.position.viewportDimension;
      }
    }
  }
  throw StateError('no vertical scrollable');
}

void main() {
  test('the impulse target accumulates and stays inside the extents', () {
    expect(wheelTarget(100, null, 50, 0, 1000, accumulate: true), 150);
    expect(wheelTarget(120, 150, 50, 0, 1000, accumulate: true), 200);
    expect(wheelTarget(120, 150, 50, 0, 1000, accumulate: false), 170);
    expect(wheelTarget(990, null, 50, 0, 1000, accumulate: true), 1000);
    expect(wheelTarget(10, null, -50, 0, 1000, accumulate: true), 0);
  });

  test('the impulse step follows a moving target without a curve restart', () {
    final first = wheelScrollStep(0, 100, 1 / 60);
    final second = wheelScrollStep(first, 160, 1 / 60);
    expect(first, greaterThan(0));
    expect(first, lessThan(100));
    expect(second, greaterThan(first));
    expect(second, lessThan(160));
    expect(wheelScrollStep(second, second, 1 / 60), second);
    expect(wheelScrollStep(0, 100, 0), 0);
    expect(wheelScrollStep(99.8, 100, 1 / 60), 100);
  });

  test('the mouse notch reads the viewport and shift trades the axis', () {
    final plain = wheelScrollDelta(
      const Offset(0, 100),
      viewportWidth: 800,
      viewportHeight: 600,
    );
    expect(plain.dx, 0);
    expect(plain.dy, closeTo(60, 0.001));

    final shifted = wheelScrollDelta(
      const Offset(0, 100),
      viewportWidth: 800,
      viewportHeight: 600,
      shiftPressed: true,
    );
    expect(shifted.dx, closeTo(80, 0.001));
    expect(shifted.dy, 0);

    final trackpad = wheelScrollDelta(
      const Offset(0, 100),
      viewportWidth: 800,
      viewportHeight: 600,
      kind: PointerDeviceKind.trackpad,
    );
    expect(trackpad, const Offset(0, 100));
  });

  testWidgets('the direct mode jumps to the scaled notch', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: _stage(Translator('fr'), mode: WheelScrollMode.direct))));
    await tester.pumpAndSettle();
    final base = _verticalOffset(tester);
    final cran = 120 * _viewport(tester) * kWheelNotchFrac / kWheelCranRefPx;
    await tester.sendEventToBinding(PointerScrollEvent(
      position: tester.getCenter(find.byType(PdfViewer)),
      scrollDelta: const Offset(0, 120),
    ));
    await tester.pump();
    expect(_verticalOffset(tester), closeTo(base + cran, 0.5));
  });

  testWidgets('the impulse mode lands on the accumulated target',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: _stage(Translator('fr')))));
    await tester.pumpAndSettle();
    final base = _verticalOffset(tester);
    final center = tester.getCenter(find.byType(PdfViewer));
    final cran = 60 * _viewport(tester) * kWheelNotchFrac / kWheelCranRefPx;
    await tester.sendEventToBinding(PointerScrollEvent(
      position: center,
      scrollDelta: const Offset(0, 60),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.sendEventToBinding(PointerScrollEvent(
      position: center,
      scrollDelta: const Offset(0, 60),
    ));
    await tester.pumpAndSettle();
    expect(_verticalOffset(tester), closeTo(base + 2 * cran, 0.5));
  });

  test('the impulse lands inside its advertised duration', () {
    const target = 113.8;
    const frame = 1 / 60;
    var position = 0.0;
    var elapsed = 0.0;
    while (position != target && elapsed < 0.2) {
      position = wheelScrollStep(position, target, frame);
      elapsed += frame;
    }
    expect(position, target);
    expect(elapsed * 1000,
        lessThanOrEqualTo(kWheelAnimationDuration.inMilliseconds));
  });

  test('the temporary selector and the CI branch are wired', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');
    final status = src('lib/pdf_editor/ui/statusbar/pdf_statusbar.dart');
    final screen = src('lib/pdf_editor/screen.dart');
    final ci = src('.github/workflows/ci.yml');
    expect(status.contains('PopupMenuButton<WheelScrollMode>'), isTrue);
    expect(status.contains("Molette: \${mode.label}"), isTrue);
    expect(screen.contains('wheelMode: _wheelMode'), isTrue);
    expect(screen.contains('WheelScrollMode _wheelMode = WheelScrollMode.impulse'),
        isTrue);
    final wheel = src('lib/pdf_editor/ui/viewer/wheel_scroll.dart');
    expect(wheel.contains('position.beginActivity(created)'), isTrue);
    expect(wheel.contains('activity.retarget(target)'), isTrue);
    expect(wheel.contains('shouldIgnorePointer => false'), isTrue);
    expect(wheel.contains('.animateTo('), isFalse);
    expect(ci.contains('lot-501-option-a-scroll'), isTrue);
  });
}
