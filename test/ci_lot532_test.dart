/* Lot 532: the source contracts of the even faster CI. The pins
   keep the build honest: the sanitizer suite of the native cores
   answers its own runner beside the g++ and mingw halves of the
   lot 531, every compile of gcc, g++ and mingw rides ccache
   keyed on the whole native tree ( the raw tree caches of the
   lot 531 answer their retirement, a stale tree could skip a
   rebuild the flags changed under ), and the Dart suite walks
   its shards on parallel runners ( the lot 533 moved the two of
   this lot to four, the lot 534 moves them to eight ) so the
   suite stops growing into the wall of the CI.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the sanitizer suite answers its own runner', () {
    expect(ci, contains('  native-asan:'));
    expect(ci, contains('    runs-on: ubuntu-latest'));
    expect(ci, contains('timeout-minutes: 30'));
    expect(ci, contains('Compile and run the sanitizer suite'));
    // the tails of a red suite answer their own branch, the
    // halves of the lot 531 keep theirs
    expect(ci, contains('ci-log-native-asan'));
  });

  test('the sanitizer executions walk the asan runner', () {
    // the five executions moved from the linux half, the
    // watchdogs of the lot 528 walk with them
    expect(ci, contains('timeout 180 ./pdfc_san'));
    expect(ci, contains('timeout 180 ./pdfc_fuzz'));
    expect(ci, contains('timeout 180 ./pdfo_san'));
    expect(ci, contains('timeout 180 ./pdfo_deskew_san'));
    expect(ci, contains('timeout 180 ./imgc_san'));
  });

  test('the compiles ride ccache, never a restored tree', () {
    expect(ci, contains('Install the compiler cache'));
    expect(ci, contains('Restore the compiler cache'));
    expect(ci, contains('~/.cache/ccache'));
    expect(
        ci,
        contains(
            r"key: native-ccache-linux-${{ hashFiles('native/**') }}"));
    expect(
        ci,
        contains(
            r"key: native-ccache-asan-${{ hashFiles('native/**') }}"));
    expect(
        ci,
        contains(
            r"key: native-ccache-mingw-${{ hashFiles('native/**') }}"));
    expect(ci, contains('restore-keys: native-ccache-linux-'));
    expect(ci, contains('restore-keys: native-ccache-asan-'));
    expect(ci, contains('restore-keys: native-ccache-mingw-'));
    // the cmake of the vendors answers the launcher, the direct
    // compiles answer the symlink farm ahead of the PATH
    expect(ci, contains('CMAKE_C_COMPILER_LAUNCHER=ccache'));
    expect(ci, contains('CMAKE_CXX_COMPILER_LAUNCHER=ccache'));
    expect(ci, contains(r'ln -sf "$(command -v ccache)"'));
    // the raw tree caches of the lot 531 answer their retirement
    expect(ci, isNot(contains('native-vendors-linux-')));
    expect(ci, isNot(contains('native-vendors-mingw-')));
  });

  test('the Dart suite walks eight shards on eight runners', () {
    expect(ci, contains('  analyze-and-test-0:'));
    expect(ci, contains('  analyze-and-test-1:'));
    // the lot 533 moved the two shards of this lot to four, the
    // lot 534 moves them to eight, an eighth answers in about a
    // minute
    expect(ci, contains('  analyze-and-test-2:'));
    expect(ci, contains('  analyze-and-test-3:'));
    expect(ci, contains('  analyze-and-test-7:'));
    expect(ci, contains('--total-shards 8 --shard-index 0'));
    expect(ci, contains('--total-shards 8 --shard-index 4'));
    expect(ci, contains('--total-shards 8 --shard-index 7'));
    // the analyzer walks the shard 0 only, a red analyzer never
    // hides the tests of the other shards
    expect(ci, contains('flutter analyze --no-fatal-infos'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-532-ci-ccache-shards'));
    // the ceiling of the living comment, the pin walks with it,
    // the lot 533 moved it the same way, the lot 534 moves it
    // again
    expect(ci, contains('311-534'));
  });
}
