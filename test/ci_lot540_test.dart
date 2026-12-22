/* Lot 540: the source contracts of the PC bands and the
   fast GitHub fallback. The fixed PC keeps priority for
   Linux x64 and Windows; the ARM64 VM is a native fallback
   only when the PC x64 heartbeat is unavailable.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('the ARM64 VM is a native fallback, never a Flutter band', () {
    expect(hb, isNot(contains('  ping-vm:')));
    expect(hb, isNot(contains('runner-heartbeat-vm')));
    expect(ci, isNot(contains('runner-heartbeat-vm')));
    expect(ci, contains(r'native_linux_arm64=["self-hosted","LinuxVM"]'));
    expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"LinuxVM\"]'")));
  });

  test('the PC answers Linux and Windows behind the heartbeat', () {
    expect(ci, contains(r'linux=["self-hosted","Linux","X64"]'));
    expect(ci, contains(r'native_linux=["self-hosted","Linux","X64"]'));
    expect(ci, contains(r'windows=["self-hosted","Windows"]'));
    expect(ci, contains(r'if [ "$win" -lt 15 ]; then'));
    expect("fromJson(needs.runners.outputs.native_linux)".allMatches(ci).length, 3);
  });

  test('the MacBook keeps only the macOS band', () {
    expect(ci, contains(r'macos=["self-hosted","macOS"]'));
    expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
  });

  test('the preflight names the agents of the last ping', () {
    expect(ci, contains('actions/workflows/heartbeat.yml/runs'));
    expect(ci, contains('.name + ": " + .runner_name'));
    expect(ci, contains(r'actions: read'));
    expect(ci, contains('the last pings answered:'));
  });

  test('the ephemeral Windows runners silence their Defender', () {
    expect('Set-MpPreference -DisableRealtimeMonitoring \$true'.allMatches(ci).length, 2);
    expect(
        'if: runner.environment == \'github-hosted\'\n        shell: powershell\n        run: Set-MpPreference -DisableRealtimeMonitoring \$true'
            .allMatches(ci).length,
        2);
  });

  test('the pin of X64 keeps the bands of the PC on WSL', () {
    expect(ci, contains(r'linux=["self-hosted","Linux","X64"]'));
    expect(ci, contains(r'native_linux=["self-hosted","Linux","X64"]'));
    expect(ci, contains(r'native_linux=["ubuntu-latest"]'));
    expect(ci, contains(r'windows=["windows-latest"]'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-540-ci-vm-bands'));
    expect(ci, contains('311-553'));
  });
}

