/* Lot 540: the source contracts of the VM band and the fast
   Windows fallback. The pins keep the walk honest: the VM of
   the MacBook answers the native halves of the Linux band when
   the PC sleeps ( the ping of heartbeat.yml runs ON the agents
   of the VM, the fresh branch runner-heartbeat-vm proves the
   agents, the stale VM keeps the GitHub runners ), the probe
   names the agents that answered the last ping beside the
   route ( the queue of a band never stays a surprise again,
   the leftover of the lot 539, the list of the runners of the
   API asks the administration the token of the run never
   carries ), and the ephemeral runners of GitHub silence their
   Defender for the walk ( the machines of the house never
   touch the step, the watch of the PC keeps its eyes open ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

  test('the VM answers the heartbeat on its own agents', () {
    expect(hb, contains('  ping-vm:'));
    expect(hb, contains(r'runs-on: [self-hosted, LinuxVM]'));
    expect(hb, contains('runner-heartbeat-vm'));
    /* the ping clones and pushes an empty commit, the same walk
       as the ping of the MacBook, the branch never wakes the CI */
    expect(hb, contains(r'git push -q -f origin runner-heartbeat-vm'));
  });

  test('the probe reads the heartbeat of the VM', () {
    expect(ci, contains('runner-heartbeat-vm'));
    expect(ci, contains(r'vm=$(( ($(date -u +%s) - $(date -u -d "$date" +%s)) / 60 ))'));
    /* the VM walks a fallback, a stale answer never warns */
    expect(ci, contains(r'the VM walks stale ( ${vm} minutes ), the native halves keep the route of the bands'));
  });

  test('the native halves walk to the VM when the PC sleeps', () {
    expect(ci, contains(r'if [ "$vm" -lt 15 ]; then'));
    expect(ci, contains(r'native_linux=["self-hosted","LinuxVM"]'));
    /* the three native halves of the Linux band ride the same
       output, the VM answers them all */
    expect("fromJson(needs.runners.outputs.native_linux)".allMatches(ci).length, 3);
  });

  test('the preflight names the agents of the last ping', () {
    expect(ci, contains('actions/workflows/heartbeat.yml/runs'));
    expect(ci, contains(r'"\(.name): \(.runner_name)"'));
    /* the read of the actions walks under an explicit
       permission, the token of the run never carries the
       administration the list of the runners would ask */
    expect(ci, contains(r'actions: read'));
    /* the summary answers the names beside the route */
    expect(ci, contains(r'the last pings answered: ${agents_line:-no ping run answered}'));
  });

  test('the ephemeral Windows runners silence their Defender', () {
    /* two steps, the native half and the build, the gate rides
       each silencing alone ( the total of the gates walks with
       the lot 537 ), the machines of the house never run
       them */
    expect('Set-MpPreference -DisableRealtimeMonitoring \$true'.allMatches(ci).length, 2);
    expect(
        'if: runner.environment == \'github-hosted\'\n        shell: powershell\n        run: Set-MpPreference -DisableRealtimeMonitoring \$true'
            .allMatches(ci).length,
        2);
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-540-ci-vm-bands'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-540'));
  });
}
