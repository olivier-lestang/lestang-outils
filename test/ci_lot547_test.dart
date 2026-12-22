/* Lot 547: manual CI relaunches force every filtered band.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the workflow can be dispatched manually', () {
    expect(ci, contains('  workflow_dispatch:'));
    expect(ci, contains("if: github.event_name != 'workflow_dispatch'"));
  });

  test('a manual dispatch forces macOS and Windows bands', () {
    expect(ci, contains(r"macos: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.macos == 'true' }}"));
    expect(ci, contains(r"macostest: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.macostest == 'true' }}"));
    expect(ci, contains(r"windows: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.windows == 'true' }}"));
  });

  test('the existing band gates and runner routing remain', () {
    expect(ci, contains(r"if: vars.CI_MACOS != 'false' && needs.changes.outputs.macos == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    expect(ci, contains(r"if: vars.CI_MACOS != 'false' && needs.changes.outputs.macostest == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    expect(ci, contains(r"if: vars.CI_WINDOWS != 'false' && needs.changes.outputs.windows == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.windows) }}'));
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains('lot-547-ci-manual-dispatch'));
    expect(ci, contains('311-552'));
    expect(ci, isNot(contains('311-546')));
  });

  test('the ten-minute CI guards remain', () {
    expect(ci.contains('timeout-minutes: 5'), isFalse);
    expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
        greaterThanOrEqualTo(4));
  });
}

