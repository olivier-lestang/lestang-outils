/* Lot 535: the source contracts of the heartbeat migration.
   The pins keep the build honest: the MacBook of the house
   answers the macOS band ( the build and the whole suite )
   behind the heartbeat probe, the probe walks the band to the
   house when the last answer of the branch runner-heartbeat
   stays under fifteen minutes and to the GitHub runners when it
   stales, the heartbeat branches answer an empty commit by
   the local house script of the lot 573 ( the MacBook owns the
   only clock every five minutes, the GitHub queue never touches
   the routine ping, the workflow keeps the manual dispatch as
   a diagnostic ), the
   pull requests of the forks never wake the machines of the
   house ( the repo is public, a stranger never runs a job on
   them ), one job answers the whole macOS suite ( five jobs
   on one agent walked five setups and a sequential band, the
   Dart runner walks its own concurrency on the cores of the
   machine ), and the fallback keeps the caps of the measured
   runs: the GitHub fallback walks the whole suite behind its
   fifteen and its eighteen, the MacBook answers faster.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('the probe answers the MacBook or the GitHub runners', () {
    expect(ci, contains('  runners:'));
    expect(ci, contains('commits/runner-heartbeat'));
    expect(ci, contains('["self-hosted","macOS"]'));
    expect(ci, contains('["macos-latest"]'));
    /* the branch without an answer walks the fallback */
    expect(ci, contains('mac=999'));
    expect(ci, contains('win=999'));
    expect(ci, contains('-lt 15'));
  });

  test('the macOS band walks behind the probe', () {
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
    expect(ci, isNot(contains('runs-on: macos-latest')));
    expect(ci, contains('needs: [changes, runners]'));
  });

  test('one job answers the whole macOS suite', () {
    /* five jobs on one agent walked five setups and a sequential
       band, the Dart runner walks its own concurrency on the
       cores of the machine */
    expect(ci, contains('  macos-test:'));
    expect(ci, isNot(contains('  macos-test-0:')));
    expect(ci, isNot(contains('--total-shards 5 --shard-index')));
    expect(ci, contains('flutter test --no-pub -r expanded > test.txt'));
  });

  test('the forks never wake the machines of the house', () {
    /* the repo is public, the guard walks the macOS jobs */
    expect(ci, contains("needs.changes.outputs.macos == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    expect(ci, contains("needs.changes.outputs.macostest == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
  });

  test('the heartbeat answers an explicit dispatch only', () {
    /* lot 573: the routine freshness moved to the local house
       script of the MacBook, the GitHub queue never touches the
       ping again */
    expect(hb, isNot(contains('cron:')));
    expect(hb, contains('runs-on: [self-hosted, macOS]'));
    expect(hb, contains('ping-macos'));
    expect(hb, contains('runner-heartbeat'));
    expect(hb, contains('concurrency:'));
    expect(hb, contains('cancel-in-progress: true'));
    expect(hb, contains('allow-empty'));
  });

  test('the fallback keeps the caps of the measured runs', () {
    /* the GitHub fallback walks the whole suite in one job, the
       fifteenth minute holds its tests and the eighteenth
       minute holds the job */
    expect(ci, contains('        timeout-minutes: 15'));
    expect(ci, contains('    timeout-minutes: 18'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains("'lot-*'"));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-573'));
  });
}

