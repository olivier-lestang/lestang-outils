/* Lot 574: one dispatch per tick and provenance of the heartbeats.
   The house script dispatches a single run with the house target
   ( ping-windows and ping-linux-x64 together ) instead of one
   dispatch per target, and every heartbeat names its origin: the
   commit messages carry the UTC time and the source, the optional
   source input of the dispatch answers manual by default, and the
   local journal writes one line per tick. The routing, the probe,
   the timeouts and the labels stay untouched. Lot 575 aligns the
   pins below: the house target walks the macOS band too and the
   house script stamps its push from house.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
  final house = File('tools/ci/heartbeat_house.sh').readAsStringSync();
  final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();

  test('the tick dispatches a single run with the house target', () {
    expect('gh workflow run'.allMatches(house).length, 1);
    expect(house, contains('-f target=house'));
    expect(house, contains('-f source=house'));
    expect(house, isNot(contains('-f target=windows')));
    expect(house, isNot(contains('-f target=linux-x64')));
  });

  test('the house target walks the three living bands', () {
    expect(
        hb,
        contains("inputs.target == 'windows' || " +
            "inputs.target == 'house'"));
    expect(
        hb,
        contains("inputs.target == 'linux-x64' || " +
            "inputs.target == 'house'"));
    expect(hb, contains("inputs.target == 'macos' || inputs.target == 'house'"));
    expect(hb, isNot(contains("inputs.target == 'linux-arm64' || inputs.target == 'house'")));
    expect(hb, contains('          - house'));
  });

  test('the source input stays optional with a manual default', () {
    expect(hb, contains('      source:'));
    expect(hb, contains('        default: manual'));
    expect(hb, contains('        required: false'));
    expect(hb, contains('          - manual'));
  });

  test('every heartbeat names its origin next to its time', () {
    expect(r'from ${{ inputs.source }}'.allMatches(hb).length, 4);
    expect(house, contains(r'-m "heartbeat $(date -u +%Y-%m-%dT%H:%M:%SZ) from house"'));
    expect(house, contains('heartbeat house tick'));
  });

  test('the docs walk the provenance of the ticks', () {
    expect(docs, contains('target=house'));
    expect(docs, contains('source=house'));
    expect(docs, contains('Provenance'));
    expect(docs, contains('/tmp/lestang-heartbeat.log'));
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
    expect(ci, isNot(contains('311-573')));
  });
}
