/* Lot 451: the wheel glide is a critically damped spring ( the docs
   of the framework answer a wheel notch with an instant jump and
   every animateTo restarts its curve from the current position, so
   the old per-notch easeOut jerked on chained notches ): the
   notches accumulate into a moving target and the velocity carries
   across them. The continuous layout scrolls on both axes, a page
   wider than the window walks to the right instead of being clamped
   ( the clamp stretched the white box and left the bitmap at the
   top of it ). The rendered page fills its box and leaves the image
   cache when the zoom moves ( at 370 % one page decodes to ~40 MB ).
   The search field takes its natural line height, the Align centres
   it in the frame whatever the text scaler of the system.
   SPDX-License-Identifier: MIT. */

import 'dart:io';

import 'package:flutter/gestures.dart';

import 'package:flutter/material.dart';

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
  test('the wheel flywheel travels its whole impulse, no overshoot',
      () {
    var pos = 0.0;
    var vel = 1200.0; /* one notch of 120 px pours 120/tau */
    const target = 120.0;
    for (var i = 0; i < 600; i++) {
      final s = wheelGlideStep(pos, vel, 1 / 60);
      pos = s.pos;
      vel = s.vel;
      /* lot 456: the exact decay never passes the target */
      expect(pos, lessThanOrEqualTo(target + 1e-9));
    }
    expect(pos, closeTo(target, 0.5));
  });

  test('the chained notches accumulate into the flywheel', () {
    /* two notches of 60 px, the second one 50 ms after the first:
       each pours 60/tau of speed in the wheel, the speed never
       restarts from zero ( the old per-notch animateTo reset its
       curve on every notch ), the travel is monotonic and lands
       on the sum */
    var pos = 0.0;
    var vel = 60.0 / kWheelGlideTau; /* the first notch */
    var last = 0.0;
    for (var i = 0; i < 3; i++) {
      final s = wheelGlideStep(pos, vel, 1 / 60);
      pos = s.pos;
      vel = s.vel;
      expect(pos, greaterThanOrEqualTo(last - 1e-9));
      last = pos;
    }
    expect(vel, greaterThan(0)); /* the stage is moving */
    vel += 60.0 / kWheelGlideTau; /* the second notch mid-flight */
    for (var i = 0; i < 600; i++) {
      final s = wheelGlideStep(pos, vel, 1 / 60);
      pos = s.pos;
      vel = s.vel;
      expect(pos, lessThanOrEqualTo(120.0 + 1e-9));
      expect(pos, greaterThanOrEqualTo(last - 1e-9));
      last = pos;
    }
    expect(pos, closeTo(120, 0.5));
  });

  testWidgets('chained wheel notches glide to the accumulated target',
      (tester) async {
    final tr = Translator('fr');
    await _pump(tester, _stage(tr));
    final base = _offset(tester, Axis.vertical);
    final center = tester.getCenter(find.byType(PdfViewer));
    /* lot 465: the cran reads the window, the two notches of 60
       pour their rescaled crans into the same moving target */
    final total = 2 * _cran(tester, Axis.vertical, 60);
    await tester.sendEventToBinding(PointerScrollEvent(
      position: center,
      scrollDelta: const Offset(0, 60),
    ));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.sendEventToBinding(PointerScrollEvent(
      position: center,
      scrollDelta: const Offset(0, 60),
    ));
    await tester.pump();
    /* the glide runs, the offset has not landed yet */
    expect(_offset(tester, Axis.vertical), lessThan(base + total));
    await tester.pumpAndSettle();
    expect(_offset(tester, Axis.vertical), closeTo(base + total, 0.5));
  });

  testWidgets('the continuous list scrolls horizontally at high zoom',
      (tester) async {
    final tr = Translator('fr');
    /* layout 2 at 400 %: the page is 2856 px wide, the window 800,
       the list owns a horizontal scroll zone now ( the old road
       clamped every tile to the width of the window ) */
    await _pump(tester, _stage(tr, layout: 2, zoom: 400));
    final base = _offset(tester, Axis.vertical);
    /* lot 465: the cran reads the window, the 150 of the OS walks
       the ratio of the visible width of the list */
    final cran = _cran(tester, Axis.horizontal, 150);
    await tester.sendEventToBinding(PointerScrollEvent(
      position: tester.getCenter(find.byType(PdfViewer)),
      scrollDelta: const Offset(150, 0),
    ));
    await tester.pumpAndSettle();
    expect(_offset(tester, Axis.horizontal), closeTo(cran, 0.5));
    expect(_offset(tester, Axis.vertical), base);
  });

  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    /* the viewer: the flywheel of the wheel ( lot 456 ), the deep
       wheel listener of both layouts, the horizontal scroll of the
       continuous layout */
    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    expect(viewer.contains('kWheelGlideTau'), isTrue);
    expect(viewer.contains('wheelGlideStep'), isTrue);
    expect(viewer.contains('kWheelSpringK'), isFalse);
    expect(viewer.contains('Ticker('), isTrue);
    expect(viewer.contains('pointerSignalResolver.register'), isTrue);
    expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
    /* both the two page layout and the continuous one scroll
       horizontally now */
    expect(viewer.split('scrollDirection: Axis.horizontal').length, 3);
    expect(viewer.contains('kWheelAnim'), isFalse);

    /* the screen: the rendered page fills its box, keyed on the
       scale of the zoom */
    final screen = src('lib/pdf_editor/screen.dart');
    expect(screen.contains('Positioned.fill(child: rendered)'), isTrue);
    expect(screen.contains("ValueKey('\${d.path}|\$page|\$scale')"),
        isTrue);

    /* the rendered page leaves the image cache when the zoom moves */
    final page = src('lib/pdf_editor/ui/viewer/rendered_page.dart');
    expect(page.contains('imageCache.evict'), isTrue);

    /* lot 456: the search bar of the conjugations carries the field
       now ( search_field.dart walked out ): no fixed unscaled line
       box any more */
    final field = src('lib/pdf_editor/ui/shared/search_bar.dart');
    expect(field.contains('height: lineBox'), isFalse);

    /* the app caps its image cache under the framework default */
    final main = src('lib/main.dart');
    expect(main.contains('imageCache.maximumSizeBytes'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-451-fluid-wheel-zoom-fields'), isTrue);
  });
}
