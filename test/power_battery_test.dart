/* The battery probes of the lot 246: the pure parsers of the
   native map, the sysfs, pmset and the WMI outputs, and the auto
   energy saver floor. No process, everything runs on the VM.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/power.dart';

void main() {
  group('parseBatteryMap', () {
    test('a well formed map walks', () {
      final b = parseBatteryMap({'level': 45, 'charging': false});
      expect(b, isNotNull);
      expect(b!.level, 45);
      expect(b.charging, isFalse);
    });
    test('a broken map answers null', () {
      expect(parseBatteryMap(null), isNull);
      expect(parseBatteryMap({}), isNull);
      expect(parseBatteryMap({'level': 140, 'charging': true}), isNull);
      expect(parseBatteryMap({'level': '45', 'charging': true}), isNull);
    });
  });

  group('the sysfs capacity', () {
    test('a bare percent walks', () {
      expect(parseSysCapacity('87\n'), 87);
      expect(parseSysCapacity('101'), isNull);
      expect(parseSysCapacity('abc'), isNull);
    });
  });

  group('the pmset percent', () {
    test('the battery line carries its percent', () {
      const out = "Now drawing from 'Battery Power'\n"
          '49% remaining';
      expect(parsePmsetPercent(out), 49);
      expect(parsePmsetPercent('no percent'), isNull);
    });
  });

  group('the WMI charge remaining', () {
    test('the first line walks', () {
      expect(parseWinChargeRemaining('92\nOffline\n'), 92);
      expect(parseWinChargeRemaining('Offline\n'), isNull);
      expect(parseWinChargeRemaining('300'), isNull);
    });
  });

  group('the auto energy saver floor', () {
    test('on battery under twenty percent the eco walks', () {
      expect(lowBattery(const BatteryInfo(19, false)), isTrue);
      expect(lowBattery(const BatteryInfo(20, false)), isFalse);
      expect(lowBattery(const BatteryInfo(10, true)), isFalse);
      expect(lowBattery(null), isFalse);
    });
  });
}
