/* Lot 533: the source contracts of the macOS suite. The pins keep
   the build honest: the Dart suite answers one macOS job on the MacBook of
   the house ( the lot 535 walks it behind the heartbeat probe,
   the runner of Dart walks its own concurrency on the cores )
   beside the
   build of the lot 531 ( the tests read
   the three dylibs the FFI boundary meets on the third platform ),
   the build keeps its path filter without the tests ( a lot of
   tests never wakes the dearest runner for its build ), the clang
   dialect reads the C++ cores on the Apple machine, and the Linux
   band answers its matrix behind the probe ( the lot 536 reads
   the shards of the destination )
   with the compiler cache of the shared libraries.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the Dart suite answers one macOS job', () {
    expect(ci, contains('  macos-test:'));
    /* the lot 535: the MacBook of the house answers the band
       behind the heartbeat probe, the pin walks with it */
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
    // five jobs on one agent answered five setups and a
    // sequential band, one job answers the whole suite on the
    // cores of the machine
    expect(ci, contains('flutter test --no-pub -r expanded > test.txt'));
    /* the three dylibs compile with clang++, the FFI tests read
       the paths of the same variables as the Linux shards */
    expect(ci, contains('clang++ -std=c++17 -O1 -fPIC -dynamiclib'));
    /* the lot 534 moved the paths to GITHUB_ENV, the compiles
       and the tests answer separate steps */
    expect(ci, contains(r'"PDFC_LIB=$RUNNER_TEMP/libpdfc.dylib" >> "$GITHUB_ENV"'));
    expect(ci, contains(r'"PDFP_LIB=$RUNNER_TEMP/libpdfp.dylib" >> "$GITHUB_ENV"'));
    expect(ci, contains(r'"PDFX_LIB=$RUNNER_TEMP/libpdfx.dylib" >> "$GITHUB_ENV"'));
    /* a red shard answers its own branch */
    expect(ci, contains('ci-log-macos-test'));
  });

  test('the test shards answer the macostest filter, the build does not', () {
    expect(ci, contains(r"macostest: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.macostest == 'true' }}"));
    /* lot 538: the variable CI_MACOS answers false to silence
       the band, the pin walks with the prefix */
    expect(ci, contains("if: vars.CI_MACOS != 'false' && needs.changes.outputs.macostest == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    /* the build of the lot 531 loses test/: a lot of tests never
       wakes the dearest runner for its build */
    expect(ci,
        contains("macos:\n              - 'macos/**'\n              - 'native/**'\n              - 'lib/**'\n              - 'assets/**'"));
    expect(ci,
        contains("macostest:\n              - 'lib/**'\n              - 'test/**'\n              - 'macos/**'\n              - 'native/**'"));
  });

  test('the clang dialect reads the C++ cores on the Apple machine', () {
    expect(ci, contains('Check the C++ cores with clang'));
    expect(ci, contains('clang++ -std=c++17 -Wall -Wextra -fsyntax-only'));
  });

  test('the Linux band answers its matrix behind the probe', () {
    // the lot 536 walks the band behind the heartbeat probe
    expect(ci, contains('  analyze-and-test:'));
    expect(ci, contains(r'shard: ${{ fromJson(needs.runners.outputs.linux_shards) }}'));
    expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
  });

  test('the shared libs of the band ride the compiler cache', () {
    expect(ci,
        contains(r"key: analyze-ccache-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('native/**') }}"));
    expect(ci, contains('restore-keys: analyze-ccache-'));
    expect(ci, contains('ccache g++ -std=c++17 -O1 -fPIC -shared'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-533-ci-macos-tests'));
    /* the ceiling of the living comment, the pin walks with it,
       the lot 534 moves it the same way */
    expect(ci, contains('311-555'));
  });
}

