/* Lot 465: the wheel rides the recipe of the browsers, Chromium
   above all ( Olivier asked for its contract ). The first flywheel
   stacked a free speed and its tail read tau * ln( queue / settle ):
   a cran of 100 px landed in ~0.5 s and a long burst kept gliding
   ~0.7 s after its last cran, the pages decoded under a wheel that
   never knew when to stop. The browsers never let a scroll outlive
   its event: Chromium walks an impulse animation of ~200 ms per
   cran and retargets it at every new cran ( the current speed stays,
   nothing stacks ), Firefox frames its flights ( the prefs
   durationMinMS / durationMaxMS read 50-200 ms since 2020, the long
   ones overlapped ). The lot translates the contract: the cran lands
   its queue inside kWheelFlight ( 250 ms here ), the tau of the
   flight adapts to the queue ( the exponential approach reaches the
   settle bound exactly at the window, the speed per event is capped
   by construction ), kWheelGlideTau stays the cap of the flight (
   the gentle logarithmic tail of the 456 answers the small queues ),
   and the cran reads the window itself: the percent-based scrolling
   of the browsers, the reference cran walks a fraction of the
   visible height of the stage whatever the zoom reads. The sealed
   wheel of the 457 never moves: the listeners stay opaque, the
   rebase keeps abandoning its target. No new worker walks in: the
   pages already decode inside the confined render worker of the
   lots 206, the bounded flight lowers what the wheel asks of it.
   SPDX-License-Identifier: MIT. */
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_editor/ui/viewer/pdf_viewer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the tau of the flight: capped, tighter for a long queue', () {
    expect(flightTauOf(0), kWheelGlideTau);
    expect(flightTauOf(kWheelSettlePx), kWheelGlideTau);
    expect(flightTauOf(100), lessThan(kWheelGlideTau));
    expect(flightTauOf(4000), lessThan(flightTauOf(100)));
    /* the window lands the queue whatever its length: the remaining
       of the approach reads the settle bound at kWheelFlight */
    for (final q in [10.0, 100.0, 1000.0, 10000.0]) {
      final tau = flightTauOf(q);
      expect(q * math.exp(-kWheelFlight / tau),
          lessThanOrEqualTo(kWheelSettlePx * 1.01));
    }
  });

  test('the flight of one cran lands inside the impulse window', () {
    const cran = 100.0;
    final tau = flightTauOf(cran);
    var pos = 0.0;
    var vel = cran / tau;
    var t = 0.0;
    while (cran - pos > kWheelSettlePx && t < 2.0) {
      final s = wheelGlideStep(pos, vel, 0.005, tau);
      pos = s.pos;
      vel = s.vel;
      t += 0.005;
    }
    /* the approach never overshoots its target */
    expect(pos, lessThan(cran));
    expect(cran - pos, lessThanOrEqualTo(kWheelSettlePx));
    /* the landing reads the clock of the window, never the
       logarithmic tail of the first flywheel ( ~0.5 s for the very
       same cran ) */
    expect(t, lessThanOrEqualTo(kWheelFlight + 0.05));
  });

  test('a long burst lands within the window of its LAST cran', () {
    /* 40 crans of 100 px every 25 ms ( the cadence of the machine of
       Olivier ): the queue of the burst never rides much above the
       speed of the hand, the landing reads the clock of the last
       cran alone */
    const cran = 100.0, h = 0.025, bursts = 40;
    var pos = 0.0, vel = 0.0, tau = kWheelGlideTau, t = 0.0;
    var target = 0.0, peak = 0.0;
    for (var i = 0; i < bursts; i++) {
      target += cran;
      tau = flightTauOf((target - pos).abs());
      vel = (target - pos) / tau;
      if (vel.abs() > peak) peak = vel.abs();
      final s = wheelGlideStep(pos, vel, h, tau);
      pos = s.pos;
      vel = s.vel;
      t += h;
    }
    /* the hand asked cran/h = 4000 px/s, the wheel stays close */
    expect(peak, lessThan(1.6 * cran / h));
    var guard = 0;
    while ((target - pos).abs() > kWheelSettlePx && guard++ < 600) {
      final s = wheelGlideStep(pos, vel, 0.005, tau);
      pos = s.pos;
      vel = s.vel;
      t += 0.005;
    }
    expect((target - pos).abs(), lessThanOrEqualTo(kWheelSettlePx));
    expect(t - bursts * h, lessThanOrEqualTo(kWheelFlight + 0.05));
  });

  test('the sources carry the wiring of the lot', () {
    String src(String p) =>
        File(p).readAsStringSync().replaceAll('\r\n', '\n');

    final viewer = src('lib/pdf_editor/ui/viewer/pdf_viewer.dart');
    /* the impulse window, the window-read cran, the adaptive tau */
    expect(viewer.contains('kWheelFlight = 0.25'), isTrue);
    expect(viewer.contains('kWheelNotchFrac = 0.10'), isTrue);
    expect(viewer.contains('kWheelCranRefPx = 100.0'), isTrue);
    expect(viewer.contains('flightTauOf'), isTrue);
    expect(viewer.contains('viewportDimension'), isTrue);
    /* the stacking of the first flywheel walked out */
    expect(viewer.contains('+= dy / kWheelGlideTau'), isFalse,
        reason: 'the crans still stack a free speed');
    expect(viewer.contains('+= dx / kWheelGlideTau'), isFalse,
        reason: 'the crans still stack a free speed');
    /* the sealed wheel of the 457 never moves */
    expect(viewer.split('onPointerSignal: _onWheelSignal').length, 3);
    expect(viewer.contains('behavior: HitTestBehavior.opaque'), isTrue);
    expect(viewer.contains('kWheelGlideTau = 0.10'), isTrue);
    expect(viewer.contains('kWheelSpringK'), isFalse);
    expect(viewer.contains('kReportStep = 8.0'), isTrue);

    /* the CI answers the branch of the lot */
    final ci = src('.github/workflows/ci.yml');
    expect(ci.contains('lot-465-chromium-flight'), isTrue);
  });
}
