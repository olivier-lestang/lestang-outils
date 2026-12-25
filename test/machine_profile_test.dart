/* The tests of the machine profile and the power probes ( lot
   242 ): the tiers, the budgets and the pure parsers. No process,
   no preference, everything runs on the VM.
    */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/machine_profile.dart';
import 'package:lestang_outils/core/power.dart';

void main() {
  group('machineTierOf', () {
    test('a small ram or two cores walk low', () {
      expect(machineTierOf(2048, 8), MachineTier.low);
      expect(machineTierOf(8192, 2), MachineTier.low);
      expect(machineTierOf(1024, 1), MachineTier.low);
    });
    test('a big ram or eight cores walk high', () {
      expect(machineTierOf(32768, 4), MachineTier.high);
      expect(machineTierOf(8192, 16), MachineTier.high);
    });
    test('the middle walks standard, a null ram never decides low', () {
      expect(machineTierOf(8192, 4), MachineTier.standard);
      expect(machineTierOf(null, 4), MachineTier.standard);
      expect(machineTierOf(null, 2), MachineTier.low);
    });
  });

  group('tileBudgetFor keeps the lot 231 road', () {
    test('the thresholds walk the ram', () {
      expect(tileBudgetFor(null), 96 * 1024 * 1024);
      expect(tileBudgetFor(16 * 1024), 256 * 1024 * 1024);
      expect(tileBudgetFor(8 * 1024), 128 * 1024 * 1024);
      expect(tileBudgetFor(4 * 1024), 64 * 1024 * 1024);
    });
  });

  group('budgetsFor', () {
    test('lot 610: the tier alone decides, no branch walks lighter', () {
      expect(budgetsFor(MachineTier.high, 32 * 1024, 3).poolSize, 3);
      expect(budgetsFor(MachineTier.high, 32 * 1024, 3).prefetch, isTrue);
      expect(budgetsFor(MachineTier.high, 32 * 1024, 3).tileBudgetBytes,
          256 * 1024 * 1024);
      expect(budgetsFor(MachineTier.low, 2 * 1024, 3).poolSize, 2);
    });
    test('the low tier keeps two shards and skips the prefetch', () {
      final b = budgetsFor(MachineTier.low, 2 * 1024, 3);
      expect(b.poolSize, 2);
      expect(b.prefetch, isFalse);
      expect(b.tileBudgetBytes, 64 * 1024 * 1024);
    });
    test('the standard and high tiers walk the lot 230 road', () {
      expect(budgetsFor(MachineTier.standard, 8 * 1024, 3).poolSize, 3);
      expect(budgetsFor(MachineTier.high, 32 * 1024, 4).prefetch, isTrue);
      expect(budgetsFor(MachineTier.standard, null, 2).poolSize, 2);
    });
    test('copyWith changes one field alone', () {
      final b = budgetsFor(MachineTier.high, null, 3);
      final c = b.copyWith(prefetch: false);
      expect(c.prefetch, isFalse);
      expect(c.poolSize, b.poolSize);
      expect(c.tileBudgetBytes, b.tileBudgetBytes);
    });
  });

  group('the power parsers', () {
    test('the sysfs status', () {
      expect(parseSysStatus('Discharging\n'), PowerSource.battery);
      expect(parseSysStatus('Charging\n'), PowerSource.mains);
      expect(parseSysStatus('Full\n'), PowerSource.mains);
    });
    test('the pmset line', () {
      expect(parsePmsetBatt('Now drawing from AC Power'),
          PowerSource.mains);
      expect(parsePmsetBatt('Now drawing from Battery Power'),
          PowerSource.battery);
      expect(parsePmsetBatt(''), PowerSource.unknown);
    });
    test('the windows power line', () {
      expect(parseWinPowerLine('Online\n'), PowerSource.mains);
      expect(parseWinPowerLine('Offline\r\n'), PowerSource.battery);
      expect(parseWinPowerLine('255'), PowerSource.unknown);
    });
  });

  group('tileBudgetUnderPressure ( lot 244 )', () {
    test('under one free gigabyte the cache keeps 32 mo at most', () {
      const gib = 1024 * 1024 * 1024;
      expect(tileBudgetUnderPressure(256 * 1024 * 1024, gib ~/ 2, 8 * gib),
          32 * 1024 * 1024);
      expect(tileBudgetUnderPressure(16 * 1024 * 1024, gib ~/ 2, 8 * gib),
          16 * 1024 * 1024);
    });
    test('above ninety percent of use the budget halves', () {
      const gib = 1024 * 1024 * 1024;
      expect(tileBudgetUnderPressure(200 * 1024 * 1024, gib, 16 * gib),
          100 * 1024 * 1024);
    });
    test('a calm machine or a silent one keeps its budget', () {
      const gib = 1024 * 1024 * 1024;
      expect(tileBudgetUnderPressure(200 * 1024 * 1024, 8 * gib, 16 * gib),
          200 * 1024 * 1024);
      expect(tileBudgetUnderPressure(200 * 1024 * 1024, null, null),
          200 * 1024 * 1024);
    });
  });

  // lot 609: the fit scale of a whole-page overview ask ( ADR 0017 ):
  // the lot 232 math walks as the CALLER'S OWN choice now, the same
  // expectations the protocol tests pinned before the ceiling left
  // the protocol.
  group('overviewScaleOf ( lot 609 )', () {
    test('a giant page fits its pixel budget', () {
      const budget = 16 * 1024 * 1024;
      final s = overviewScaleOf(20000, 20000, 1.0, budget);
      expect(s < 1.0, isTrue);
      expect(s, closeTo(0.2048, 0.0005));
      expect(20000 * 20000 * s * s <= budget + 1, isTrue);
    });
    test('a small page keeps its scale untouched', () {
      expect(overviewScaleOf(595, 842, 2.0, kOverviewTilePixels), 2.0);
      expect(overviewScaleOf(0, 842, 2.0, kOverviewTilePixels), 2.0);
      expect(overviewScaleOf(595, 842, 0.0, kOverviewTilePixels), 0.0);
    });
    test('the overview budget of the overview road answers four megapixels',
        () {
      expect(kOverviewTilePixels, 4 * 1024 * 1024);
    });
  });
}
