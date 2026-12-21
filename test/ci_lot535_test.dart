/* Lot 535: the source contracts of the heartbeat migration.
   The pins keep the build honest: the MacBook of the house
   answers the macOS band ( the build and the five shards )
   behind the heartbeat probe, the probe walks the band to the
   house when the last answer of the branch runner-heartbeat
   stays under six minutes and to the GitHub runners when it
   stales, the heartbeat workflow answers an empty commit every
   minute ( the GitHub cron walks one minute at most, the
   thirty seconds answer the poll of the runner by itself ), the
   pull requests of the forks never wake the machines of the
   house ( the repo is public, a stranger never runs a job on
   them ), and the fallback keeps the caps of the measured
   runs: the shard 2 of macOS walked over the seven on the cold
   GitHub runners, the tests answer their nine and the job its
   fourteen until the MacBook proves faster.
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
    expect(ci, contains('age=999'));
    expect(ci, contains('-lt 6'));
  });

  test('the macOS band walks behind the probe', () {
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
    expect(ci, isNot(contains('runs-on: macos-latest')));
    expect(ci, contains('needs: [changes, runners]'));
  });

  test('the forks never wake the machines of the house', () {
    /* the repo is public, the guard walks the six jobs of the
       macOS band */
    expect(ci, contains("needs.changes.outputs.macos == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    expect(ci, contains("needs.changes.outputs.macostest == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
  });

  test('the heartbeat answers one minute at most', () {
    expect(hb, contains("cron: '* * * * *'"));
    expect(hb, contains('runs-on: [self-hosted, macOS]'));
    expect(hb, contains('ping-macos'));
    expect(hb, contains('runner-heartbeat'));
    expect(hb, contains('concurrency:'));
    expect(hb, contains('cancel-in-progress: true'));
    expect(hb, contains('allow-empty'));
  });

  test('the fallback keeps the caps of the measured runs', () {
    /* the shard 2 walked over the seven on the cold GitHub
       runners, the ninth minute holds the fallback band and
       the fourteenth minute holds its job */
    expect(ci, contains('        timeout-minutes: 9'));
    expect(ci, contains('    timeout-minutes: 14'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-534-ci-eight-shards'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-534'));
  });
}
