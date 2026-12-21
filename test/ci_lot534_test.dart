/* Lot 534: the source contracts of the shards and the
   three-minute steps. The pins keep the build honest: the
   Linux band walks eight shards, the macOS band walks five
   ( the fleet of GitHub hands five macOS runners at most and
   the queue of the band answers one wave ), the plumbing
   steps of a test
   job die at three minutes instead of hanging the runner, and
   the heavy work keeps its guard of five: the tests of a shard
   answer their five like the SDK ( a cold download on a version
   bump never reddens the band ), the whole job cancels at ten,
   the wall of the tests stays under five. The compiles and the
   tests answer separate steps, the paths of the libraries ride
   GITHUB_ENV, and the dylibs of macOS compile behind the
   compiler cache like the Linux band.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the Linux band walks eight shards on eight runners', () {
    expect(ci, contains('  analyze-and-test-0:'));
    expect(ci, contains('  analyze-and-test-3:'));
    expect(ci, contains('  analyze-and-test-7:'));
    /* the four shards of the lot 533 answer eight, an eighth of
       the suite answers in about two minutes */
    expect(ci, contains('--total-shards 8 --shard-index 0'));
    expect(ci, contains('--total-shards 8 --shard-index 4'));
    expect(ci, contains('--total-shards 8 --shard-index 7'));
    expect(ci, isNot(contains('--total-shards 4 --shard-index')));
    /* the analyzer walks the shard 0 only */
    expect(ci, contains('flutter analyze --no-fatal-infos'));
  });

  /* lot 534: the fleet of GitHub hands five macOS runners at
     most, eight shards walked two waves behind the queue, the
     five shards answer one wave under the same caps */
  test('the macOS band walks five shards', () {
    expect(ci, contains('  macos-test-0:'));
    expect(ci, contains('  macos-test-4:'));
    expect(ci, isNot(contains('  macos-test-5:')));
    expect(ci, contains('--total-shards 5 --shard-index 4'));
    expect(ci, contains('ci-log-macos-test'));
  });

  test('the plumbing steps die at three minutes', () {
    expect(ci, contains('        timeout-minutes: 3'));
    /* the job cancels itself at ten: a sick runner never eats
       the queue, the builds keep their own guards */
    expect(ci, contains('    timeout-minutes: 10'));
    expect(ci, isNot(contains('timeout-minutes: 20')));
  });

  test('the tests and the SDK keep their guard of five', () {
    /* the measure of the run 50779292882 said it: an eighth of
       the suite with its startup walks over three minutes, the
       cap of three killed the whole band. The tests answer
       their five like the cold download of the SDK */
    expect(ci, contains('        timeout-minutes: 5'));
    /* the natives and the macOS build keep their half hour, the
       cold sanitizer build needs it */
    expect(ci, contains('    timeout-minutes: 30'));
  });

  test('the compiles and the tests answer separate steps', () {
    /* the first run of the band redened under the cap: the step
       that compiled the cores and ran the tests walked over
       three minutes cold. The lot splits it: the compiles
       answer their own step, the tests walk under their guard,
       and the paths of the libraries ride GITHUB_ENV */
    expect(ci, contains('Compile the shared libraries of the shards'));
    expect(ci, contains('Compile the dylibs of the shards'));
    expect(ci, contains('Run the shard of the suite'));
    expect(ci, isNot(contains('export PDFC_LIB=')));
  });

  test('the dylibs of macOS ride the compiler cache', () {
    /* the cold compiles answered two minutes and a half per
       job, the ccache home of the runner walks the actions
       cache like the Linux band */
    expect(ci, contains('brew install ccache'));
    expect(ci, contains(r"key: macos-ccache-${{ hashFiles('native/**') }}"));
    expect(ci, contains(r'ccache clang++ -std=c++17 -O1 -fPIC -dynamiclib'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-534-ci-eight-shards'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-534'));
  });
}
