/* Lot 607: the unit tests of the shared pixel module. The invariant
   pinned by the contract: fontSize x factor = a whole physical pixel,
   at every ratio the windows of the three platforms walk ( 1.0, 1.25,
   1.5, 2.0 ). */
import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/core/pixel_snap.dart';
import 'package:lestang_outils/core/style.dart' show kInkCenteredHeight;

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
