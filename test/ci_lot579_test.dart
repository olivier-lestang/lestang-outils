/* Lot 579: the WSL band of the PC walks one canonical, versioned and
   idempotent installer. The scattered inventories ( the floor said
   four, the first setup said five, the setup of the eighth said
   eight ) converge on AGENT_COUNT=6 inside an arbitrated VM
   ( .wslconfig memory=20GB swap=8GB ), the units carry the
   anti-OOM doctrine of the 23rd and a fast Restart never saves the
   running job.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final setup = File('tools/ci/setup-wsl-agents.sh').readAsStringSync();
  final floor = File('tools/ci/provision-linux-house.sh').readAsStringSync();
  final heartbeatDoc = File('docs/HEARTBEAT-CI.md').readAsStringSync();
  final adr = File('docs/adr/0008-wsl-band-memory.md').readAsStringSync();

  test('the installer owns the only inventory of the band', () {
    expect(setup, contains('AGENT_COUNT=6'));
    expect(setup, isNot(contains('AGENT_COUNT=8')));
    expect(setup,
        contains('actions.runner.olivier-lestang-lestang-outils.9800X3D-WSL-'));
    expect(setup, contains('9800X3D-WSL-'));
    expect(setup, contains('memory=20GB'));
    expect(setup, contains('swap=8GB'));
    expect(setup, contains('svc.sh install'));
    expect(setup, contains('self-hosted,Linux,X64'));
  });

  test('the units carry the anti-OOM doctrine of the 23rd', () {
    expect(setup, contains('OOMPolicy=continue'));
    expect(setup, contains('OOMScoreAdjust=-500'));
    expect(setup, contains('Restart=on-failure'));
    expect(setup, contains('RestartSec=10'));
    expect(setup, contains('StartLimitBurst=5'));
    expect(setup, contains('StartLimitIntervalSec=60'));
    expect(setup, contains('After=network-online.target'));
    expect(setup, contains('Wants=network-online.target'));
    expect(setup, contains('flock -n'));
  });

  test('the installer is idempotent and never cancels a running job', () {
    expect(setup, contains('doctrine already in place, nothing to do'));
    expect(setup, contains('NOT restarted here'));
    expect(setup, contains('a restart cancels the running job'));
    expect(setup, contains('daemon-reload'));
  });

  test('the floor, the doc and the ADR walk behind the installer', () {
    expect(floor, contains('9800X3D-WSL-1..6'));
    expect(floor, isNot(contains('9800X3D-WSL-1..4')));
    expect(floor, contains('setup-wsl-agents.sh'));
    expect(heartbeatDoc, contains('AGENT_COUNT=6'));
    expect(heartbeatDoc, contains('never saves the running job'));
    expect(heartbeatDoc, contains('memory=20GB'));
    expect(adr, contains('# ADR 0008'));
    expect(adr, contains('Accepted'));
    expect(adr, contains('OOMPolicy=continue'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-579'));
    expect(ci, isNot(contains('311-578')));
    expect(ci.split('    needs: [changes, runners]').length - 1, 8);
  });
}
