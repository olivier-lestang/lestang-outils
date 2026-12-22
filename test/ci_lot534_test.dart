/* Lot 534: the source contracts of the shards and the
   three-minute steps. The pins keep the build honest: the
   Linux band answers its matrix behind the probe ( the lot 536:
   eight shards on the GitHub runners and on the PC, one
   whole-suite job on the MacBook ), the macOS band answers one
   job
   ( the lot 535: five jobs on one agent answered five setups
   and a sequential band, the Dart runner walks its own
   concurrency on the cores of the machine ), the plumbing
   steps of a test
   job die at three minutes instead of hanging the runner, and
   the heavy work keeps its guards: the tests of a shard
   answer their guard ( the runs said it: the slow shard of
   Linux walked over five, the SDK keeps its five,
   the whole job cancels at twenty on the Linux band and at
   eighteen on the macOS band. The compiles and the
   tests answer separate steps, the paths of the libraries ride
   GITHUB_ENV, and the dylibs of macOS compile behind the
   compiler cache like the Linux band.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the Linux band answers its matrix behind the probe', () {
    expect(ci, contains('  analyze-and-test:'));
    expect(ci, isNot(contains('  analyze-and-test-0:')));
    expect(ci, contains(r'shard: ${{ fromJson(needs.runners.outputs.linux_shards) }}'));
    expect(ci, contains(r'name: analyze-and-test-${{ matrix.shard }}'));
    /* the probe reads the shards of the destination: eight on
       GitHub and on the PC, the whole suite alone on the
       MacBook */
    expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
    expect(ci, isNot(contains('--total-shards 4 --shard-index')));
    /* the analyzer walks the shard 0 only */
    expect(ci, contains('if: matrix.shard == 0'));
    expect(ci, contains('flutter analyze --no-pub --no-fatal-infos'));
  });

  /* lot 535: five jobs on one agent answered five setups and
     a sequential band, one job answers the whole suite, the
     Dart runner walks its own concurrency on the cores of the
     machine */
  test('the macOS band answers one job', () {
    expect(ci, contains('  macos-test:'));
    expect(ci, isNot(contains('  macos-test-0:')));
    expect(ci, isNot(contains('--total-shards 5 --shard-index')));
    expect(ci, contains('ci-log-macos-test'));
    expect(ci, contains('flutter test --no-pub -r expanded > test.txt'));
  });

  test('the plumbing steps die at three minutes', () {
    expect(ci, contains('        timeout-minutes: 3'));
    /* the job cancels itself at twelve: a sick runner never
       eats the queue, the builds keep their own guards */
    expect(ci, contains('    timeout-minutes: 20'));
    expect(ci, isNot(contains('timeout-minutes: 25')));
  });

  test('the tests answer their guard, the SDK keeps its ten', () {
    /* the measure of the runs said it: the shard 3 of Linux and
       the cold fifths of macOS walked over five minutes of tests,
       the former cap of five killed them, the Linux band answers its
       fifteenth minute today, the whole suite answers in one
       job behind the probe */
    /* the lot 535: the GitHub fallback walks the whole suite
       in one job, the tests answer their fifteen and the job
       its eighteen */
    expect(ci, contains('        timeout-minutes: 15'));
    expect(ci, contains('    timeout-minutes: 18'));
    /* the SDK keeps its ten on its cold day, a version bump
       never reddens the band */
    expect(ci, contains('        timeout-minutes: 10'));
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
    expect(ci, contains('Compile the dylibs of the suite'));
    expect(ci, contains('Run the shard of the suite'));
    expect(ci, isNot(contains('export PDFC_LIB=')));
  });

  test('the dylibs of macOS ride the compiler cache', () {
    /* the cold compiles answered two minutes and a half per
       job, the ccache home of the runner walks the actions
       cache like the Linux band */
    expect(ci, contains('brew install ccache'));
    expect(ci, contains(r"key: macos-ccache-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('native/**') }}"));
    expect(ci, contains(r'ccache clang++ -std=c++17 -O1 -fPIC -dynamiclib'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-534-ci-eight-shards'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-555'));
  });
}

