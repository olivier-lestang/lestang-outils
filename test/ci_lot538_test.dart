/* Lot 538: the source contracts of the Windows build and the
   hands of the operator. The pins keep the build honest: the
   Windows app answers the CI at last ( the suite walks under
   Linux and macOS, the native halves compile the kernels,
   nobody ever built the whole app of windows/ ), the debug
   build proves the Dart tree, the plugins and the CMake of
   the lot 529 on a real Windows kernel, the three bands
   answer the variables of the repository ( CI_MACOS, CI_LINUX
   or CI_WINDOWS answers false to silence a band, the absent
   variable keeps the walk ), the route of the bands answers
   the hand of the operator ( the variable CI_ROUTE walks pc,
   mac or github above the probe of the heartbeats, the absent
   variable answers the heartbeats alone ), and the branch
   answers on every push.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the Windows app answers the CI in debug', () {
    expect(ci, contains('  windows-build:'));
    expect(ci, contains(r"if: vars.CI_WINDOWS != 'false' && needs.changes.outputs.windows == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.windows) }}'));
    expect(ci, contains('flutter build windows --debug'));
    /* the SDK of the build walks the same pin as the other
       bands, the cache answers the pub store of the second
       run */
    expect(ci, contains('flutter-version-file: .fvmrc'));
    expect(ci, contains('    timeout-minutes: 45'));
    /* the tail of a red build rides the ci-log branch, the
       same honesty as the native halves */
    expect(ci, contains('ci-log-windows-build'));
  });

  test('the bands answer the variables of the repository', () {
    /* the absent variable keeps the walk, false silences the
       band: two jobs of the macOS half, four of the Linux
       half, two of the Windows half */
    expect("vars.CI_MACOS != 'false'".allMatches(ci).length, 2);
    expect("vars.CI_LINUX != 'false'".allMatches(ci).length, 4);
    expect("vars.CI_WINDOWS != 'false'".allMatches(ci).length, 2);
    /* the path filter of the Windows build, the shape of the
       macOS build without the suite */
    expect(ci, contains(r"windows: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.windows == 'true' }}"));
    expect(ci, contains("- 'windows/**'"));
  });

  test('the hand of the operator walks above the probe', () {
    expect(ci, contains(r'route="${{ vars.CI_ROUTE }}"'));
    expect(ci, contains(r'[ "$route" = pc ]'));
    expect(ci, contains(r'[ "$route" = mac ]'));
    expect(ci, contains(r'[ "$route" = github ]'));
    /* the forced walk never stays silent, the summary answers
       the hand too */
    expect(ci, contains(r'The hand of the operator walks the bands to ${route}.'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-538-ci-windows-build'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-555'));
  });
}

