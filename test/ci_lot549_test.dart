/* Lot 549: adaptive ping spacing, per-target dispatch and the
   pub-cache isolation in the Flutter jobs.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('the dispatch can select one heartbeat target', () {
    expect(hb, contains('      target:'));
    expect(hb, contains('        default: all'));
    expect(hb, contains('          - linux-arm64'));
    expect(hb, contains('          - linux-x64'));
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
        contains("inputs.target == 'all' || " +
            "inputs.target == 'linux-arm64'"));
    expect(
        hb,
        contains("inputs.target == 'all' || " +
            "inputs.target == 'linux-x64'"));
  });

  test('the heartbeat keeps no schedule, the MacBook owns the clock', () {
    /* lot 573: the launchd timer of the MacBook walks the routine,
       the GitHub schedule is gone, a busy band never queues the
       ping again */
    expect(hb, isNot(contains('cron:')));
    expect(hb, isNot(contains('schedule:')));
    expect(
        hb,
        contains("github.event_name == 'workflow_dispatch' && " +
            "(inputs.target == 'all' || inputs.target == 'linux-x64' || inputs.target == 'house')"));
  });

  test('the Flutter jobs isolate and cache the pub cache', () {
    expect('- name: Isolate the pub cache'.allMatches(ci).length, 4);
    expect('- name: Cache the pub cache'.allMatches(ci).length, 4);
    expect(r'path: ${{ runner.temp }}/pub-cache'.allMatches(ci).length, 4);
    expect(
        r"key: pub-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('pubspec.lock') }}"
            .allMatches(ci)
            .length,
        4);
    expect(r'restore-keys: pub-${{ runner.os }}-${{ runner.arch }}-'.allMatches(ci).length, 4);
    expect(r'PUB_CACHE=$RUNNER_TEMP/pub-cache'.allMatches(ci).length, 3);
    expect(r'PUB_CACHE=$env:RUNNER_TEMP/pub-cache'.allMatches(ci).length, 1);
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains("'lot-*'"));
    expect(ci, contains('311-578'));
    expect(ci, isNot(contains('311-548')));
  });
}

