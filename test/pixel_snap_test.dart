/* Lot 607: the unit tests of the shared pixel module. The invariant
   pinned by the contract: fontSize x factor = a whole physical pixel,
   at every ratio the windows of the three platforms walk ( 1.0, 1.25,
   1.5, 2.0 ). */
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderBox;
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart' show kInkCenteredHeight;

Offset _expectWholePhysicalOrigin(
    WidgetTester tester, Key key, double dpr) {
  final box = tester.renderObject<RenderBox>(find.byKey(key));
  final origin = box.localToGlobal(Offset.zero);
  expect((origin.dx * dpr - (origin.dx * dpr).roundToDouble()).abs(),
      lessThan(1e-6),
      reason: 'the left edge owns a whole physical pixel at DPR $dpr');
  expect((origin.dy * dpr - (origin.dy * dpr).roundToDouble()).abs(),
      lessThan(1e-6),
      reason: 'the top edge owns a whole physical pixel at DPR $dpr');
  return origin;
}

void main() {
  group('snapPx rounds to the nearest physical pixel', () {
    test('the integer ratios keep the whole logical pixel', () {
      expect(snapPx(12, 1.0), 12);
      expect(snapPx(12.375, 1.0), 12);
      expect(snapPx(12.5, 1.0), 13);
      /* at DPR 2 the step is the half logical pixel */
      expect(snapPx(12.25, 2.0), 12.5);
      expect(snapPx(12.26, 2.0), 12.5);
      expect(snapPx(12.0, 2.0), 12);
    });

    test('the fractional ratio walks the two thirds step', () {
      /* 12.375 x 1.5 = 18.5625 -> 19 -> 19 / 1.5 */
      expect(snapPx(12.375, 1.5), 19 / 1.5);
      /* the product walks a whole physical row: the division and the
         walk back leave the noise of a double, the row reads after
         the round, never on the bare product */
      expect((snapPx(12.375, 1.5) * 1.5).roundToDouble(), 19.0);
      expect((snapPx(11.0, 1.5) * 1.5).roundToDouble(), 17.0);
    });

    test('the 1.25 ratio walks the four fifths step', () {
      /* 9.6 x 1.25 = 12: the value already on the grid stays */
      expect(snapPx(9.6, 1.25), 9.6);
      /* 10.0 x 1.25 = 12.5: the half row walks up, 13 rows read 10.4 */
      expect(snapPx(10.0, 1.25), 10.4);
      expect(snapPx(10.1, 1.25) * 1.25, 13.0);
    });

    test('the snapped value never moves more than half a step', () {
      for (final dpr in [1.0, 1.25, 1.5, 1.75, 2.0, 3.0]) {
        for (var v = 0.0; v < 40; v += 0.17) {
          final s = snapPx(v, dpr);
          final row = s * dpr;
          expect((row - row.roundToDouble()).abs(), lessThan(1e-9));
          expect((s - v).abs(), lessThan(1.0 / dpr));
        }
      }
    });
  });

  group('snappedInkHeight lands the line box on the grid', () {
    test('the invariant: fontSize x factor = a whole physical pixel', () {
      for (final dpr in [1.0, 1.25, 1.5, 1.75, 2.0, 3.0]) {
        for (final size in [10.0, 11.0, 12.0, 13.0, 15.0, 16.0]) {
          final factor = snappedInkHeight(size, dpr);
          final row = size * factor * dpr;
          expect((row - row.roundToDouble()).abs(), lessThan(1e-9));
        }
      }
    });

    test('the line box never walks more than half a physical row', () {
      /* 11 px: the bare line reads 12.375, the snapped one reads 12 */
      expect(snappedInkHeight(11.0, 1.0), 12.0 / 11.0);
      expect(11.0 * snappedInkHeight(11.0, 1.0), 12.0);
      /* the factor walks away from kInkCenteredHeight by at most
         half a physical row of the running screen ( the round to
         the nearest pixel moves the line by 0.5 / dpr at most ) */
      for (final dpr in [1.0, 1.25, 1.5, 2.0]) {
        for (final size in [10.0, 11.0, 12.0, 13.0]) {
          final factor = snappedInkHeight(size, dpr);
          expect((factor - kInkCenteredHeight).abs(),
              lessThan(0.5 / (dpr * size) + 1e-9));
        }
      }
    });
  });

  group('hairlineOf names the one-row filet', () {
    test('the hairline paints exactly one physical row', () {
      expect(hairlineOf(1.0), 1.0);
      expect(hairlineOf(1.5), 1.0 / 1.5);
      expect(hairlineOf(2.0), 0.5);
      for (final dpr in [1.0, 1.25, 1.5, 2.0, 3.0]) {
        expect(hairlineOf(dpr) * dpr, 1.0);
      }
    });
  });

  for (final dpr in [1.0, 1.25, 1.5, 2.0, 3.0]) {
    testWidgets('a centred odd page snaps its origin and its hit test '
        'at DPR $dpr', (tester) async {
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = Size(2200 * dpr, 1200 * dpr);
      addTearDown(() {
        tester.view.resetDevicePixelRatio();
        tester.view.resetPhysicalSize();
      });
      const pageKey = Key('page');
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        home: Stack(children: [
          Positioned(
            left: 249.5,
            top: 10.25,
            child: PhysicalPixelSnap(
              child: GestureDetector(
                // A bare SizedBox is not hit-testable with deferToChild.
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox(
                    key: pageKey, width: 1501, height: 900),
              ),
            ),
          ),
        ]),
      ));
      final origin = _expectWholePhysicalOrigin(tester, pageKey, dpr);
      expect(origin.dx, closeTo((249.5 * dpr).round() / dpr, 1e-6));
      expect(origin.dy, closeTo((10.25 * dpr).round() / dpr, 1e-6));
      final snap = tester.renderObject<RenderPhysicalPixelSnap>(
        find.byType(PhysicalPixelSnap),
      );
      final correction = snap.paintCorrection;
      expect(correction.dx != 0 || correction.dy != 0, isTrue);
      double edge(double value, double extent) {
        if (value == 0) return extent / 2;
        final inset = value.abs() / 2 < 0.05
            ? value.abs() / 2
            : 0.05;
        return value > 0 ? extent - inset : inset;
      }
      // This edge would miss the uncorrected frame, so the tap proves
      // that the pointer follows the painted correction.
      final local = Offset(
        edge(correction.dx, 1501),
        edge(correction.dy, 900),
      );
      await tester.tapAt(origin + local);
      await tester.pump();
      expect(taps, 1,
          reason: 'the pointer follows the same correction as the paint');
    });
  }

  testWidgets('the origin follows layout changes and a new density',
      (tester) async {
    tester.view.devicePixelRatio = 1.25;
    tester.view.physicalSize = const Size(2750, 1500);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });
    const pageKey = Key('page');
    Widget stage(double left, double top) => MaterialApp(
          home: Stack(children: [
            Positioned(
              left: left,
              top: top,
              child: const PhysicalPixelSnap(
                child: SizedBox(key: pageKey, width: 1501, height: 900),
              ),
            ),
          ]),
        );
    await tester.pumpWidget(stage(249.5, 10.25));
    _expectWholePhysicalOrigin(tester, pageKey, 1.25);
    await tester.pumpWidget(stage(249.75, 11.1));
    _expectWholePhysicalOrigin(tester, pageKey, 1.25);
    tester.view.devicePixelRatio = 2.0;
    tester.view.physicalSize = const Size(4400, 2400);
    await tester.pumpWidget(stage(100.1, 20.2));
    _expectWholePhysicalOrigin(tester, pageKey, 2.0);
  });

  testWidgets('a one-physical-pixel border keeps the first tile seated',
      (tester) async {
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const contentKey = Key('content');
    for (final dpr in [1.0, 1.25, 1.5, 2.0, 3.0]) {
      tester.view.devicePixelRatio = dpr;
      tester.view.physicalSize = Size(2200 * dpr, 1200 * dpr);
      final border = hairlineOf(dpr);
      await tester.pumpWidget(MaterialApp(
        home: Stack(children: [
          Positioned(
            left: 249.5,
            top: 10.25,
            child: PhysicalPixelSnap(
              child: Container(
                width: 1501,
                height: 900,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey, width: border),
                ),
                child: const ClipRect(
                  key: contentKey,
                  child: SizedBox(width: 1501, height: 900),
                ),
              ),
            ),
          ),
        ]),
      ));
      final content = _expectWholePhysicalOrigin(tester, contentKey, dpr);
      final outer = content - Offset(border, border);
      expect((outer.dx * dpr - (outer.dx * dpr).roundToDouble()).abs(),
          lessThan(1e-6));
      expect((outer.dy * dpr - (outer.dy * dpr).roundToDouble()).abs(),
          lessThan(1e-6));
    }
  });

  testWidgets('nested scroll boundaries cannot hide a fractional travel',
      (tester) async {
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    final outer = ScrollController();
    final inner = ScrollController();
    addTearDown(outer.dispose);
    addTearDown(inner.dispose);
    const pageKey = Key('page');
    await tester.pumpWidget(MaterialApp(
      home: SingleChildScrollView(
        controller: outer,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: 2000,
          height: 600,
          child: SingleChildScrollView(
            controller: inner,
            child: SizedBox(
              width: 2000,
              height: 1600,
              child: Padding(
                padding: const EdgeInsets.only(left: 249.5, top: 10.25),
                child: PhysicalPixelSnap(
                  repaint: [outer, inner],
                  child: const SizedBox(
                      key: pageKey, width: 1501, height: 900),
                ),
              ),
            ),
          ),
        ),
      ),
    ));
    _expectWholePhysicalOrigin(tester, pageKey, 1.5);
    outer.jumpTo(37.25);
    await tester.pump();
    _expectWholePhysicalOrigin(tester, pageKey, 1.5);
    inner.jumpTo(11.2);
    await tester.pump();
    _expectWholePhysicalOrigin(tester, pageKey, 1.5);
    outer.jumpTo(38.1);
    inner.jumpTo(12.35);
    await tester.pump();
    _expectWholePhysicalOrigin(tester, pageKey, 1.5);
  });

  group('the guards of the module', () {
    test('a broken ratio answers the value untouched', () {
      /* a window between two monitors, a mock of a test: the snap
         never crashes a screen on a ratio it cannot read */
      expect(snapPx(12, 0), 12);
      expect(snapPx(12, -1.0), 12);
      expect(snapPx(12, double.nan), 12);
      expect(snapPx(12, double.infinity), 12);
    });
  });
}
