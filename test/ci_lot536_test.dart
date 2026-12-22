/* Lot 536: the source contracts of the three bands. The pins
   keep the build honest: the probe of the runners job walks
   the three bands behind the heartbeats of the house ( the
   MacBook answers the branch runner-heartbeat, the PC answers
   the branch runner-heartbeat-win ), the PC answers the Linux
   band in eight shards and the Windows band, the MacBook
   answers the Linux band in one whole-suite job when the PC
   sleeps ( one agent never answers a sequential band of
   setups, the Dart runner walks its own concurrency on the
   cores of the machine ), the GitHub runners answer the last
   resort, the matrix of the Linux band reads the shards of
   the probe, and the numbered jobs of the lot 534 answer one
   matrix.
   The ping of the PC answered green for the first time the
   21 December 2026, the bands walk to the house.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('the probe walks the three bands', () {
    expect(ci, contains(r'native_linux: ${{ steps.probe.outputs.native_linux }}'));
    expect(ci, contains(r'windows: ${{ steps.probe.outputs.windows }}'));
    expect(ci, contains(r'linux_shards: ${{ steps.probe.outputs.linux_shards }}'));
    expect(ci, contains(r'linux_total: ${{ steps.probe.outputs.linux_total }}'));
    /* the branches without an answer walk the fallback */
    expect(ci, contains('mac=999'));
    expect(ci, contains('win=999'));
    expect(ci, contains('commits/runner-heartbeat-win'));
  });

  test('the matrix of the Linux band reads the shards of the probe', () {
    expect(ci, contains('  analyze-and-test:'));
    expect(ci, isNot(contains('  analyze-and-test-0:')));
    expect(ci, contains(r'shard: ${{ fromJson(needs.runners.outputs.linux_shards) }}'));
    expect(ci, contains(r'name: analyze-and-test-${{ matrix.shard }}'));
    expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
    expect(ci, contains('fail-fast: false'));
    /* the analyzer walks the shard 0 only */
    expect(ci, contains('if: matrix.shard == 0'));
    /* the whole-suite job of the MacBook answers its twenty and
       its fifteen */
    expect(ci, contains('    timeout-minutes: 20'));
    expect(ci, contains('        timeout-minutes: 15'));
  });

  test('the native halves walk behind the probe', () {
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.native_linux) }}'));
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.windows) }}'));
    expect(ci, contains('needs: [changes, runners]'));
  });

  test('the heartbeat of the PC answers its own branch', () {
    expect(hb, contains('ping-windows'));
    expect(hb, contains('runs-on: [self-hosted, Windows]'));
    expect(hb, contains('runner-heartbeat-win'));
    /* lot 536: the runner of Windows speaks PowerShell by
       default and the PATH of its service never carries the
       bash of Git ( the installer walks only Git\cmd and the
       full road of a drive answers the refusal of the host
       itself ), the ping of the PC answers the PowerShell of
       Windows */
    expect(hb, contains('shell: powershell'));
    expect(hb, contains(r'Join-Path $env:RUNNER_TEMP "heartbeat"'));
    expect(hb, contains(r"heartbeat $([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'))"));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-536-three-bands'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-544'));
  });

  test('the fallback never walks in silence, the ping waits for the agents', () {
    /* the stale machine answers a warning annotation, the
       summary of the run tells where every band walked */
    expect(ci, contains('::warning::the MacBook walks stale'));
    expect(ci, contains('::warning::the PC walks stale'));
    expect(ci, contains('::notice::the MacBook answers'));
    expect(ci, contains('## The bands of the house'));
    expect(ci, contains('GITHUB_STEP_SUMMARY'));
    /* the Linux and Windows bands walk to the PC only when the
       agents of WSL answer Idle, the ping of the PC waits for
       the same variable */
    expect(ci, contains('vars.WSL_READY'));
    expect(hb, contains("vars.WSL_READY == 'true'"));
  });
}
