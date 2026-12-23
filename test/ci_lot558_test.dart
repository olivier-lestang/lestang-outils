/* Lot 558: lockfile drift and the retired heartbeat scheduler.
   * SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final pubGet = File('tools/ci/pub_get.sh').readAsStringSync();
  final heartbeat = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('pub get refuses any lockfile drift', () {
    expect(pubGet, contains('assert_lockfile_unchanged'));
    expect(pubGet, contains('git diff --quiet -- pubspec.lock'));
    expect(pubGet, contains('flutter pub get --offline'));
  });

  test('the retired scheduler answers no double dispatch', () {
    /* lot 573: the launchd clock of the MacBook replaces the local
       scheduler, two instances can never dispatch the ping twice */
    expect(File('tools/ci/heartbeat_scheduler.dart').existsSync(), isFalse);
    expect(File('tools/ci/ping_schedule.dart').existsSync(), isFalse);
    expect(File('tools/ci/ping_interval.dart').existsSync(), isFalse);
    expect(File('test/ci_ping_schedule_test.dart').existsSync(), isFalse);
    expect(heartbeat, isNot(contains('heartbeat_scheduler')));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-577'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
  });
}
