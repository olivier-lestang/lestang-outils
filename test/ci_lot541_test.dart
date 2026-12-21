/* Lot 541: the source contracts of the parallel shards of
   the MacBook fallback. The pins keep the walk honest: the PC
   sleeps, the MacBook answers the Linux band, and its two
   agents carry two halves of the suite in parallel ( the lone
   shard of the old fallback paid one agent for the whole wall
   of the clock, the house never asks a single worker what two
   can carry ), the GitHub fallback keeps its eight shards,
   the mac never asks more than its agents.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the MacBook answers the Linux band with two shards', () {
    /* the route of the mac walks the dart band on the two
       agents of the MacBook, the halves ride the matrix in
       parallel */
    expect(ci, contains(r'linux_shards=[0,1]'));
    expect(ci, contains(r'linux_total=2'));
    /* the lone shard of the old fallback never comes back */
    expect(ci, isNot(contains('linux_total=1')));
    /* the GitHub fallback keeps its eight shards: once in the
       route of the pc, once in the walk of the fallback, and once
       in the sandbox-native route of lot 542 */
    expect('linux_shards=[0,1,2,3,4,5,6,7]'.allMatches(ci).length, 3);
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-541-mac-shards'));
    /* the ceiling of the living comment, the pin walks with it */
    expect(ci, contains('311-542'));
  });
}
