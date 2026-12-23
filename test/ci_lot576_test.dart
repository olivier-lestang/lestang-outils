/* Lot 576: the runners prune their own disks. Every ping of the
   heartbeat drops the diagnostic logs of its own agent that are
   older than fourteen days, so the _diag folder of a runner never
   grows without end. The flutter action keeps exactly one
   self-hosted SDK per agent: after a valid setup, the stale
   stable-* siblings left by a version bump leave the disk. The
   probe, the routing, the graph, the timeouts and the labels
   stay untouched.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
  final flutterAction =
      File('.github/actions/flutter/action.yaml').readAsStringSync();
  final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();

  test('the action prunes the stale SDKs after a valid setup', () {
    expect(flutterAction, contains('Prune stale self-hosted Flutter SDKs'));
    expect(flutterAction, contains("runner.environment == 'self-hosted'"));
    expect(flutterAction, contains(r"-name 'stable-*' ! -name"));
    expect(
        flutterAction,
        contains(
            r"Get-ChildItem -LiteralPath $parent -Directory -Filter 'stable-*'"));
    expect(
        flutterAction.indexOf('Prune stale self-hosted Flutter SDKs'),
        greaterThan(flutterAction.indexOf('Run setup script')));
    expect(
        flutterAction.indexOf('Save Flutter SDK cache'),
        greaterThan(
            flutterAction.indexOf('Prune stale self-hosted Flutter SDKs')));
  });

  test('every ping prunes the diagnostic logs of its own agent', () {
    expect('Prune the runner diagnostic logs'.allMatches(hb).length, 4);
    expect(hb, contains(r'find "$RUNNER_DIAGPATH" -maxdepth 1 -type f'));
    expect(hb, contains("-name '*.log' -mtime +14 -delete"));
    expect(hb, contains('AddDays(-14)'));
    expect(hb, contains(r'[ -n "$RUNNER_DIAGPATH" ] || exit 0'));
    expect(hb, isNot(contains('-mtime +0')));
  });

  test('the prune steps stay cheap and guarded', () {
    expect(hb, contains('timeout-minutes: 1'));
    expect(flutterAction, contains(r'[ -d "$p" ] || exit 0'));
  });

  test('the docs walk the housekeeping duty of the heartbeat', () {
    expect(docs, contains('RUNNER_DIAGPATH'));
    expect(docs, contains('fourteen days'));
    expect(docs, contains('stable-*'));
  });

  test('the probe and the ceiling of the lot answer on every push', () {
    expect(ci, contains('commits/runner-heartbeat-macos'));
    expect(ci, contains('commits/runner-heartbeat-windows'));
    expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
    expect(ci, contains('commits/runner-heartbeat-linux-x64'));
    expect(ci, contains('-lt 15'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
    expect(ci, contains("'lot-*'"));
    expect(ci, contains('311-576'));
    expect(ci, isNot(contains('311-575')));
  });
}
