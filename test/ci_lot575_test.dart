/* Lot 575: the house run walks every living band and the LaunchAgent
   lives in the repository. The ping-macos job answers the house
   target, so the Actions page of a tick never shows a disabled
   macOS ping, while the ARM64 band stays out of the house run. The
   tick line of the local journal carries the boot time of the
   machine, every heartbeat commit stamps its origin, and the
   versioned plist with its idempotent installer migrates the clock
   to another Mac with a clone and one command. The routing, the
   probe, the timeouts and the labels stay untouched.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
  final house = File('tools/ci/heartbeat_house.sh').readAsStringSync();
  final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();
  final plist = File('tools/ci/com.lestang.heartbeat.plist').readAsStringSync();
  final installer =
      File('tools/ci/install_heartbeat_launchagent.sh').readAsStringSync();

  test('the house run walks the macOS band too', () {
    expect(
        hb,
        contains("github.event_name == 'workflow_dispatch' && " +
            "(inputs.target == 'all' || inputs.target == 'macos' || inputs.target == 'house')"));
    expect(
        hb, contains("inputs.target == 'macos' || inputs.target == 'house'"));
    expect(
        hb,
        isNot(contains(
            "inputs.target == 'linux-arm64' || inputs.target == 'house'")));
  });

  test('the tick line of the journal carries the boot time', () {
    expect(house, contains('heartbeat house tick'));
    expect(house, contains(r'boot $boot_utc'));
    expect(house, contains('kern.boottime'));
    expect(house, contains('boot unknown'));
  });

  test('the house script stamps its push with the house source', () {
    expect(
        house,
        contains(
            r'-m "heartbeat $(date -u +%Y-%m-%dT%H:%M:%SZ) from house"'));
  });

  test('the LaunchAgent lives in the repository', () {
    expect(plist, contains('<string>com.lestang.heartbeat</string>'));
    expect(plist, contains('<key>StartInterval</key>'));
    expect(plist, contains('<integer>300</integer>'));
    expect(plist, contains('<key>RunAtLoad</key>'));
    expect(
        plist,
        contains(
            r'exec bash "$HOME/lestang-outils/tools/ci/heartbeat_house.sh"'));
    expect(plist, contains('/tmp/lestang-heartbeat.log'));
  });

  test('the installer is idempotent and fails loudly on a wrong path', () {
    expect(installer, contains('plutil -lint'));
    expect(installer, contains('launchctl bootout'));
    expect(installer, contains('launchctl bootstrap'));
    expect(installer, contains('expects the clone at ~/lestang-outils'));
  });

  test('the docs walk the tick line and the installer', () {
    expect(docs, contains('install_heartbeat_launchagent.sh'));
    expect(docs, contains('boot 2026-12-23T08:42:10Z'));
    expect(docs, contains('RunAtLoad'));
  });

  test('the probe and the ceiling of the lot answer on every push', () {
    expect(ci, contains('commits/runner-heartbeat-macos'));
    expect(ci, contains('commits/runner-heartbeat-windows'));
    expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
    expect(ci, contains('commits/runner-heartbeat-linux-x64'));
    expect(ci, contains('-lt 15'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
    expect(ci, contains("'lot-*'"));
    expect(ci, contains('311-579'));
    expect(ci, isNot(contains('311-574')));
  });
}
