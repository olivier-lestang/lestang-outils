/* Lot 573: the heartbeat walks on the MacBook, never in the GitHub
   queue. A single launchd clock runs tools/ci/heartbeat_house.sh
   every five minutes: the script proves the local agents and pushes
   the macOS branch itself, then dispatches the Windows and x64
   pings so their proof still runs end to end on the agents of the
   fixed PC. The workflow keeps no schedule, the retired scheduler
   answers no double dispatch, and the probe of the CI keeps
   reading the same branches. The routing, the graph of the eight
   jobs and the timeouts stay untouched.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
  final house = File('tools/ci/heartbeat_house.sh').readAsStringSync();
  final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();

  test('the heartbeat workflow keeps no schedule', () {
    expect(hb, isNot(contains('cron:')));
    expect(hb, isNot(contains('schedule:')));
    expect(hb, contains('workflow_dispatch'));
  });

  test('every ping answers an explicit dispatch only', () {
    expect(
        hb,
        contains("github.event_name == 'workflow_dispatch' && " +
            "(inputs.target == 'all' || inputs.target == 'macos' || inputs.target == 'house')"));
    expect(
        hb,
        contains("github.event_name == 'workflow_dispatch' && " +
            "(inputs.target == 'all' || inputs.target == 'windows' || inputs.target == 'house')"));
    expect(
        hb,
        contains("github.event_name == 'workflow_dispatch' && " +
            "(inputs.target == 'all' || inputs.target == 'linux-arm64')"));
    expect(
        hb,
        contains("github.event_name == 'workflow_dispatch' && " +
            "(inputs.target == 'all' || inputs.target == 'linux-x64' || inputs.target == 'house')"));
  });

  test('the house script owns the single clock of the heartbeat', () {
    expect(house, contains('runner-heartbeat-macos'));
    expect(house, contains('gh auth token'));
    expect(house, contains('Runner.Listener'));
    expect(house, contains('-f target=house'));
    expect(house, contains('-f source=house'));
    expect('gh workflow run'.allMatches(house).length, 1);
    expect(house, isNot(contains('target=all')));
    expect(house, isNot(contains('linux-arm64')));
  });

  test('the retired scheduler answers no double dispatch', () {
    expect(File('tools/ci/heartbeat_scheduler.dart').existsSync(), isFalse);
    expect(File('tools/ci/ping_schedule.dart').existsSync(), isFalse);
    expect(File('tools/ci/ping_interval.dart').existsSync(), isFalse);
    expect(File('test/ci_ping_schedule_test.dart').existsSync(), isFalse);
    expect(hb, isNot(contains('heartbeat_scheduler')));
  });

  test('the docs walk the single launchd clock', () {
    expect(docs, contains('LaunchAgent'));
    expect(docs, contains('StartInterval'));
    expect(docs, contains('heartbeat_house.sh'));
    expect(docs, contains('300'));
  });

  test('the probe keeps its four branches and the graph stays intact', () {
    expect(ci, contains('commits/runner-heartbeat-macos'));
    expect(ci, contains('commits/runner-heartbeat-windows'));
    expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
    expect(ci, contains('commits/runner-heartbeat-linux-x64'));
    expect(ci, contains('-lt 15'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains("'lot-*'"));
    expect(ci, contains('311-577'));
    expect(ci, isNot(contains('311-572')));
  });
}
