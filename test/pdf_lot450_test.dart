/* Lot 450: the hand tool rides the stage. The button of the hand
   arms the hand tool ( the old wire walked the select tool ), the
   drag of the mouse pans both axes under the hand or the middle
   button, the wheel glides through the shared smooth scroll
   instead of the native line jumps, Shift trades the axes, Ctrl +
   wheel zooms on the point under the pointer, and the touch keeps
   its native drag with its fling physics.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/l10n.dart';
import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';

PdfViewer _stage(Translator tr,
    {int layout = 2,
    double zoom = 100,
    String tool = 'select',
    void Function(double)? onPinch}) =>
    PdfViewer(
      translator: tr,
      dark: false,
      layout: layout,
      zoomPercent: zoom,
      pageCount: 3,
      currentPage: 1,
      onPage: (_) {},
      pageOf: (page) => Container(color: Colors.grey),
      onOpen: () {},
      tool: tool,
      onPinchSettle: onPinch,
    );

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

/* the offset of the scrollable of one axis of the stage */
double _offset(WidgetTester tester, Axis axis) {
  for (final e in find.byType(Scrollable).evaluate()) {
    if (e is StatefulElement) {
      final st = e.state;
      if (st is ScrollableState && st.position.axis == axis) {
        return st.position.pixels;
      }
    }
  }
  throw StateError('the stage owns no scrollable on the $axis axis');
}

/* lot 465: the cran of the wheel reads the window ( the
   percent-based scrolling of the browsers ), the tests walk the
   same ratio the viewer reads */
double _viewport(WidgetTester tester, Axis axis) {
  for (final e in find.byType(Scrollable).evaluate()) {
    if (e is StatefulElement) {
      final st = e.state;
      if (st is ScrollableState && st.position.axis == axis) {
        return st.position.viewportDimension;
      }
    }
  }
  throw StateError('the stage owns no scrollable on the $axis axis');
}

double _cran(WidgetTester tester, Axis axis, double delta) =>
    delta * _viewport(tester, axis) * kWheelNotchFrac / kWheelCranRefPx;

void main() {
  test('the ctrl + wheel target walks one notch inside the bounds', () {
    expect(wheelZoomTarget(100, kWheelZoomStep), closeTo(110, 0.01));
    expect(wheelZoomTarget(400, kWheelZoomStep), 400);
    expect(wheelZoomTarget(25, 1.0 / kWheelZoomStep), 25);
    expect(wheelZoomTarget(100, 1.0 / kWheelZoomStep),
        closeTo(90.9, 0.01));
  });

  /* the continuous list seats the first page under the top padding:
     the reveal of the open walks the offset to 16 before every
     gesture, the tests read their travels from that seat */
  testWidgets('the hand drags the stage with the mouse', (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr, tool: 'hand'));
    final base = _offset(tester, Axis.vertical);
    final g = await tester.startGesture(
        tester.getCenter(find.byType(PdfViewer)),
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryButton);
    await tester.pump();
    await g.moveBy(const Offset(0, -150));
    await tester.pump();
    expect(_offset(tester, Axis.vertical), closeTo(base + 150, 0.5));
    await g.moveBy(const Offset(0, -90));
    await tester.pump();
    expect(_offset(tester, Axis.vertical), closeTo(base + 240, 0.5));
    await g.up();
    await tester.pump();
    /* the pan never animates, the stage stays where the hand left it */
    expect(_offset(tester, Axis.vertical), closeTo(base + 240, 0.5));
  });

  testWidgets('the middle button pans under every tool', (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr)); /* the select tool */
    final base = _offset(tester, Axis.vertical);
    final g = await tester.startGesture(
        tester.getCenter(find.byType(PdfViewer)),
        kind: PointerDeviceKind.mouse,
        buttons: kMiddleMouseButton);
    await tester.pump();
    await g.moveBy(const Offset(0, -100));
    await tester.pump();
    expect(_offset(tester, Axis.vertical), closeTo(base + 100, 0.5));
    await g.up();
    await tester.pump();
  });

  testWidgets('the plain tools never pan with the mouse', (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr)); /* the select tool */
    final base = _offset(tester, Axis.vertical);
    final g = await tester.startGesture(
        tester.getCenter(find.byType(PdfViewer)),
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryButton);
    await tester.pump();
    await g.moveBy(const Offset(0, -200));
    await tester.pump();
    expect(_offset(tester, Axis.vertical), base);
    await g.up();
    await tester.pump();
  });

  testWidgets('the touch keeps its native drag under the hand',
      (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr, tool: 'hand'));
    final base = _offset(tester, Axis.vertical);
    /* the drag of the test walks the slop of the touch first, the
       way a finger does: the native drag alone answers, the hand
       never doubles the travel */
    await tester.drag(find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    final offset = _offset(tester, Axis.vertical);
    expect(offset, greaterThan(base + 150));
    expect(offset, lessThan(base + 260));
  });

  testWidgets('the wheel glides instead of jumping', (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr));
    final base = _offset(tester, Axis.vertical);
    /* lot 465: the cran reads the window, the 120 of the OS walks
       the ratio of the visible height of the stage */
    final cran = _cran(tester, Axis.vertical, 120);
    await tester.sendEventToBinding(PointerScrollEvent(
      position: tester.getCenter(find.byType(PdfViewer)),
      scrollDelta: const Offset(0, 120),
    ));
    await tester.pump();
    /* the glide runs, the offset has not landed yet */
    expect(_offset(tester, Axis.vertical), lessThan(base + cran));
    await tester.pumpAndSettle();
    expect(_offset(tester, Axis.vertical), closeTo(base + cran, 0.5));
  });

  testWidgets('shift trades the wheel to the horizontal axis',
      (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr, layout: 0, zoom: 400));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    /* lot 465: the shift trades the axes before the window walks
       its own cran, the horizontal travel reads the ratio of the
       visible width */
    final cran = _cran(tester, Axis.horizontal, 100);
    await tester.sendEventToBinding(PointerScrollEvent(
      position: tester.getCenter(find.byType(PdfViewer)),
      scrollDelta: const Offset(0, 100),
    ));
    await tester.pumpAndSettle();
    expect(_offset(tester, Axis.horizontal), closeTo(cran, 0.5));
    expect(_offset(tester, Axis.vertical), 0);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  });

  testWidgets('ctrl + wheel zooms on the point under the pointer',
      (tester) async {
    final tr = Translator('fr');
    var zoom = 100.0;
    await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => _stage(tr,
              zoom: zoom, onPinch: (p) => setState(() => zoom = p)),
        ));
    final base = _offset(tester, Axis.vertical);
    final topLeft = tester.getTopLeft(find.byType(PdfViewer));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendEventToBinding(PointerScrollEvent(
      position: topLeft + const Offset(200, 150),
      scrollDelta: const Offset(0, -120),
    ));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(zoom, closeTo(110, 0.01));
    /* ( base + 150 ) * 1.1 - 150: the point under the pointer
       stayed put on screen */
    expect(_offset(tester, Axis.vertical),
        closeTo((base + 150) * 1.1 - 150, 0.5));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  });

  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');
    /* the hand button arms the hand tool, the old wire walked the
       select tool */
    final screen = src('lib/pdf_editor/screen.dart');
    final at = screen.indexOf("case 'b_hand':");
    expect(at, greaterThanOrEqualTo(0));
    expect(
        screen.substring(at, at + 200), contains("_setTool('hand');"));
    expect(
        screen.contains(
            "case 'b_hand':\n      case 'b_select':\n        _setTool('select');"),
        isFalse);
    expect(screen.contains('tool: s.tool.value,'), isTrue);
    /* the viewer: the pan of the hand and the middle button, the
       deep wheel listener of both layouts, the glide, the shift
       and the ctrl + wheel zoom */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('kMiddleMouseButton'), isTrue);
    expect(viewer.contains('SystemMouseCursors.grabbing'), isTrue);
    expect(viewer.contains('pointerSignalResolver.register'), isTrue);
    /* lot 451: the per-notch animateTo walked out; lot 456: the
       wheel glide is a flywheel on a Ticker now */
    expect(viewer.contains('kWheelAnim'), isFalse);
    expect(viewer.contains('kWheelGlideTau'), isTrue);
    expect(viewer.contains('Ticker('), isTrue);
    expect(viewer.contains('isShiftPressed'), isTrue);
    expect(viewer.contains('isControlPressed'), isTrue);
    expect(viewer.contains('wheelZoomTarget'), isTrue);
    expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
    /* the marks layer defers its cursor to the hand of the viewer */
    final overlay = src('lib/pdf_editor/ui/viewer/marks_overlay.dart');
    expect(
        overlay.contains("widget.tool == 'hand' ? MouseCursor.defer"),
        isTrue);
    /* the hand reads its own label, the freehand is the pencil */
    final chip = src('lib/pdf_editor/ui/statusbar/tool_chip.dart');
    expect(chip.contains("'pdf-pages-tool-hand'"), isTrue);
    final home = src('lib/pdf_editor/ui/ribbon/home/home_buttons.dart');
    expect(home.contains("'pdf-pages-tool-hand'"), isTrue);
  });
}
