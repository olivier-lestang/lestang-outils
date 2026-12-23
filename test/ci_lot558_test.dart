
/* Lot 558: lockfile drift and heartbeat scheduler contracts.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final pubGet = File('tools/ci/pub_get.sh').readAsStringSync();
  final scheduler = File('tools/ci/heartbeat_scheduler.dart').readAsStringSync();
  final schedule = File('tools/ci/ping_schedule.dart').readAsStringSync();
  final heartbeat = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('pub get refuses any lockfile drift', () {
    expect(pubGet, contains('assert_lockfile_unchanged'));
    expect(pubGet, contains('git diff --quiet -- pubspec.lock'));
    expect(pubGet, contains('flutter pub get --offline'));
  });

  test('the local scheduler uses the pure adaptive delays', () {
    expect(scheduler, contains('pingInitialDelaySeconds'));
    expect(scheduler, contains('pingIntervalSeconds(jobs)'));
    expect(scheduler, contains('heartbeat.yml'));
    expect(schedule, contains('return 30;'));
    expect(schedule, contains('return 60;'));
    expect(schedule, contains('return 120;'));
    expect(heartbeat, contains('tools/ci/heartbeat_scheduler.dart'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-570'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
  });
}
