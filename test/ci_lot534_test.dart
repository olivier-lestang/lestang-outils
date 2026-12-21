/* Lot 534: the source contracts of the eight shards and the
   three-minute steps. The pins keep the build honest: the two
   bands walk eight shards each ( an eighth of the suite answers
   under the cap of three minutes, the wall of the tests stays
   under five ), every step of a test job dies at three minutes
   instead of hanging the runner, the job itself cancels at ten,
   and the SDK keeps its guard of five: a cold download on a
   version bump never reddens the band, the cache lives to
   answer the next runs.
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
       the suite answers in about a minute */
    expect(ci, contains('--total-shards 8 --shard-index 0'));
    expect(ci, contains('--total-shards 8 --shard-index 4'));
    expect(ci, contains('--total-shards 8 --shard-index 7'));
    expect(ci, isNot(contains('--total-shards 4 --shard-index')));
    /* the analyzer walks the shard 0 only */
    expect(ci, contains('flutter analyze --no-fatal-infos'));
  });

  test('the macOS band walks eight shards too', () {
    expect(ci, contains('  macos-test-0:'));
    expect(ci, contains('  macos-test-7:'));
    expect(ci, contains('ci-log-macos-test'));
  });

  test('every step of a test job dies at three minutes', () {
    expect(ci, contains('        timeout-minutes: 3'));
    /* the job cancels itself at ten: a sick runner never eats
       the queue, the builds keep their own guards */
    expect(ci, contains('    timeout-minutes: 10'));
    expect(ci, isNot(contains('timeout-minutes: 20')));
  });

  test('the SDK keeps its guard of five on a cold download', () {
    expect(ci, contains('        timeout-minutes: 5'));
    /* the natives and the macOS build keep their half hour, the
       cold sanitizer build needs it */
    expect(ci, contains('    timeout-minutes: 30'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-534-ci-eight-shards'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-534'));
  });

  test('the compiles and the tests answer separate steps', () {
    /* the first run of the band redened under the cap: the step
       that compiled the cores and ran the tests walked over three
       minutes cold. The lot splits it: the compiles answer their
       own step, the tests walk under their cap alone, and the
       paths of the libraries ride GITHUB_ENV between the two */
    expect(ci, contains('Compile the shared libraries of the shards'));
    expect(ci, contains('Compile the dylibs of the shards'));
    expect(ci, contains('Run the shard of the suite'));
    expect(ci, isNot(contains('export PDFC_LIB=')));
  });
}
