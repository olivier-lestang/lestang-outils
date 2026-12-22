/* Lot 549: contract of the adaptive heartbeat spacing.
   SPDX-License-Identifier: MIT. */
import 'package:flutter_test/flutter_test.dart';

import '../tools/ci/ping_schedule.dart';

void main() {
  test('the initial delay is sixty seconds', () {
    expect(pingInitialDelaySeconds, 60);
  });

  test('one job uses thirty seconds', () {
    expect(pingIntervalSeconds(1), 30);
  });

  test('two to five jobs use sixty seconds', () {
    for (final jobs in [2, 3, 4, 5]) {
      expect(pingIntervalSeconds(jobs), 60);
    }
  });

  test('more than five jobs use two minutes', () {
    for (final jobs in [6, 10, 100]) {
      expect(pingIntervalSeconds(jobs), 120);
    }
  });

  test('invalid job counts are refused', () {
    for (final jobs in [0, -1]) {
      expect(() => pingIntervalSeconds(jobs), throwsArgumentError);
    }
  });
}
