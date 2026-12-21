/* Lot 533: the source contracts of the macOS suite. The pins keep
   the build honest: the Dart suite answers its five shards on the
   MacBook of the house ( the lot 534 moved them from two, the
   lot 535 walks them behind the heartbeat probe ) beside the
   build of the lot 531 ( the tests read
   the three dylibs the FFI boundary meets on the third platform ),
   the build keeps its path filter without the tests ( a lot of
   tests never wakes the dearest runner for its build ), the clang
   dialect reads the C++ cores on the Apple machine, and the Linux
   band walks eight shards ( the lot 534 moved them from four )
   with the compiler cache of the shared libraries.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the Dart suite answers its five macOS shards', () {
    expect(ci, contains('  macos-test-0:'));
    expect(ci, contains('  macos-test-1:'));
    /* the lot 535: the MacBook of the house answers the band
       behind the heartbeat probe, the pin walks with it */
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
    // the lot 534 moved the two shards of this lot to five, a
    // fifth answers under the cap of nine minutes
    expect(ci, contains('--total-shards 5 --shard-index 0'));
    expect(ci, contains('--total-shards 5 --shard-index 1'));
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
    expect(ci, contains(r'macostest: ${{ steps.filter.outputs.macostest }}'));
    expect(ci, contains("if: needs.changes.outputs.macostest == 'true'"));
    /* the build of the lot 531 loses test/: a lot of tests never
       wakes the dearest runner for its build */
    expect(ci,
        contains("macos:\n              - 'macos/**'\n              - 'lib/**'\n              - 'assets/**'"));
    expect(ci,
        contains("macostest:\n              - 'lib/**'\n              - 'test/**'"));
  });

  test('the clang dialect reads the C++ cores on the Apple machine', () {
    expect(ci, contains('Check the C++ cores with clang'));
    expect(ci, contains('clang++ -std=c++17 -Wall -Wextra -fsyntax-only'));
  });

  test('the Linux band walks eight shards', () {
    // the lot 534 moved the four shards of this lot to eight
    expect(ci, contains('  analyze-and-test-2:'));
    expect(ci, contains('  analyze-and-test-3:'));
    expect(ci, contains('--total-shards 8 --shard-index 3'));
  });

  test('the shared libs of the band ride the compiler cache', () {
    expect(ci,
        contains(r"key: analyze-ccache-${{ hashFiles('native/**') }}"));
    expect(ci, contains('restore-keys: analyze-ccache-'));
    expect(ci, contains('ccache g++ -std=c++17 -O1 -fPIC -shared'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-533-ci-macos-tests'));
    /* the ceiling of the living comment, the pin walks with it,
       the lot 534 moves it the same way */
    expect(ci, contains('311-534'));
  });
}
