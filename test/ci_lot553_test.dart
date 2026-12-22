/* Lot 553: the separate pub-cache step owns the Dart dependencies
   in every Flutter job. In particular, the analyze band keeps its
   SDK cache on the GitHub fallback without letting flutter-action
   create a second pub cache there.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final analyze = ci
      .split('  analyze-and-test:')[1]
      .split('\n  native-linux:')[0];

  test('the analyze Flutter action leaves the pub cache to the separate step', () {
    expect(analyze, contains('pub-cache: false'));
    expect(analyze, contains(r'cache: ${{ fromJson(needs.runners.outputs.linux_flutter_cache) }}'));
    expect(
        analyze.indexOf('Cache the pub cache') <
            analyze.indexOf('subosito/flutter-action@v2'),
        isTrue);
  });

  test('all four Flutter jobs disable the duplicate action pub cache', () {
    expect('pub-cache: false'.allMatches(ci).length, 4);
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains('lot-553-ci-unify-pub-cache'));
    expect(ci, contains('311-553'));
  });
}
