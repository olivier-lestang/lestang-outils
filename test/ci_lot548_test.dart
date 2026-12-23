/* Lot 548: four explicit heartbeat targets and architecture-aware
   routing. The fixed PC keeps priority for x64 and Windows; the
   ARM64 VM answers only compatible native halves when the PC x64
   is unavailable. The Flutter shards remain on x64.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('the heartbeat answers four explicit targets', () {
    expect(hb, contains('  ping-macos:'));
    expect(hb, contains('  ping-windows:'));
    expect(hb, contains('  ping-linux-arm64:'));
    expect(hb, contains('  ping-linux-x64:'));
    expect(hb, contains('runs-on: [self-hosted, macOS]'));
    expect(hb, contains('runs-on: [self-hosted, Windows]'));
    expect(hb, contains('runs-on: [self-hosted, LinuxVM]'));
    expect(hb, contains('runs-on: [self-hosted, Linux, X64]'));
  });

  test('each target pushes its canonical branch', () {
    expect(hb, contains('git checkout -q -B runner-heartbeat-macos'));
    expect(hb, contains('git checkout -q -B runner-heartbeat-windows'));
    expect(hb, contains('git checkout -q -B runner-heartbeat-linux-arm64'));
    expect(hb, contains('git checkout -q -B runner-heartbeat-linux-x64'));
    expect(hb, contains('git push -q -f origin runner-heartbeat-macos'));
    expect(hb, contains('git push -q -f origin runner-heartbeat-windows'));
    expect(hb, contains('git push -q -f origin runner-heartbeat-linux-arm64'));
    expect(hb, contains('git push -q -f origin runner-heartbeat-linux-x64'));
  });

  test('the Linux targets prove their architecture', () {
    expect(hb, contains(r'test "$(uname -s)" = "Linux"'));
    expect(hb, contains(r'test "$(uname -m)" = "aarch64"'));
    expect(hb, contains(r'test "$(uname -m)" = "x86_64"'));
    expect(r'test "$(uname -s)" = "Linux"'.allMatches(hb).length, 2);
  });

  test('the concurrency rail is per target', () {
    expect(hb, isNot(contains('group: heartbeat\n')));
    expect(hb, contains('group: heartbeat-macos'));
    expect(hb, contains('group: heartbeat-windows'));
    expect(hb, contains('group: heartbeat-linux-arm64'));
    expect(hb, contains('group: heartbeat-linux-x64'));
    expect('cancel-in-progress: true'.allMatches(hb).length, 4);
  });

  test('every heartbeat waits for an explicit dispatch', () {
    expect(hb, isNot(contains('cron:')));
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
        contains(
            "github.event_name == 'workflow_dispatch' && " +
                "(inputs.target == 'all' || inputs.target == 'linux-arm64')"));
    expect(
        hb,
        contains(
            "github.event_name == 'workflow_dispatch' && " +
                "(inputs.target == 'all' || inputs.target == 'linux-x64' || inputs.target == 'house')"));
    expect(
        hb,
        contains(
            "github.repository == 'olivier-lestang/lestang-outils' && github.event_name == 'workflow_dispatch'"));
  });

  test('the probe reads the four canonical branches', () {
    expect(ci, contains('commits/runner-heartbeat-macos'));
    expect(ci, contains('commits/runner-heartbeat-windows'));
    expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
    expect(ci, contains('commits/runner-heartbeat-linux-x64'));
    expect(ci, contains('x64=999'));
    expect(ci, contains('arm64=999'));
  });

  test('the probe separates the native architectures', () {
    expect(
        ci,
        contains(
            r'native_linux_x64: ${{ steps.probe.outputs.native_linux_x64 }}'));
    expect(
        ci,
        contains(
            r'native_linux_arm64: ${{ steps.probe.outputs.native_linux_arm64 }}'));
    expect(
        ci,
        contains(
            r'native_linux: ${{ steps.probe.outputs.native_linux }}'));
    expect(
        ci,
        contains(
            "echo 'native_linux_x64=[\"self-hosted\",\"Linux\",\"X64\"]'"));
    expect(
        ci,
        contains(
            "echo 'native_linux_arm64=[\"self-hosted\",\"LinuxVM\"]'"));
  });

  test('the PC x64 keeps priority over the ARM64 fallback', () {
    expect(ci, contains('pc_x64=0'));
    expect(ci, contains('arm64_fallback=0'));
    expect(
        ci,
        contains(
            r'[ "$pc_x64" -eq 0 ] && [ -z "$route" ] && [ "$arm64" -lt 15 ]'));
    expect(ci, contains(r'if [ "$pc_x64" -eq 1 ]; then'));
    expect(ci, contains(r'elif [ "$arm64_fallback" -eq 1 ]; then'));
    expect(
        ci,
        contains(
            "echo 'native_linux=[\"self-hosted\",\"Linux\",\"X64\"]'"));
    expect(
        ci,
        contains("echo 'native_linux=[\"self-hosted\",\"LinuxVM\"]'"));
    expect(ci, contains("echo 'native_linux=[\"ubuntu-latest\"]'"));
  });

  test('the Flutter shards never walk to ARM64', () {
    expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"LinuxVM\"]'")));
    expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
    expect('linux_shards=[0,1,2,3,4,5,6,7]'.allMatches(ci).length, 2);
    expect('linux_total=8'.allMatches(ci).length, 2);
  });

  test('the routing contracts cover the four scenarios', () {
    /* PC x64 fresh: pc_x64 answers 1 and the selected native output
       stays on the X64 pin of the fixed PC. */
    expect(
        ci,
        contains(
            r'[ "$route" = pc ] || { [ -z "$route" ] && [ "$x64" -lt 15 ]'));
    /* PC x64 stale with ARM64 fresh: arm64_fallback answers 1 only
       when no manual route forces another destination. */
    expect(
        ci,
        contains(
            r'if [ "$pc_x64" -eq 0 ] && [ -z "$route" ] && [ "$arm64" -lt 15 ]; then'));
    /* All targets stale: both native outputs and the selected output
       answer the GitHub runners. */
    expect(
        ci, contains("echo 'native_linux_x64=[\"ubuntu-latest\"]'"));
    expect(
        ci, contains("echo 'native_linux_arm64=[\"ubuntu-latest\"]'"));
    expect(ci, contains("echo 'native_linux=[\"ubuntu-latest\"]'"));
    /* CI_ROUTE keeps its three explicit values. */
    expect(ci, contains(r'route="${{ vars.CI_ROUTE }}"'));
    expect(ci, contains(r'[ "$route" = pc ]'));
    expect(ci, contains(r'[ "$route" = mac ]'));
    expect(ci, contains(r'[ "$route" = github ]'));
  });

  test('the heartbeat timeouts and empty commits remain', () {
    expect('timeout-minutes: 3'.allMatches(hb).length, 12);
    expect('git commit -q --allow-empty'.allMatches(hb).length, 4);
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains("'lot-*'"));
    expect(ci, contains('311-575'));
    expect(ci, isNot(contains('311-547')));
  });
}

