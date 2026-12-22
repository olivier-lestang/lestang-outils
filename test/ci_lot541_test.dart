/* Lot 541: the MacBook no longer answers a Linux fallback.
   The fixed PC and the GitHub fallback keep eight shards;
   the MacBook is reserved for the macOS band.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the MacBook never answers the Linux band', () {
    expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
    expect(ci, isNot(contains(r'linux_shards=[0,1]')));
    expect(ci, isNot(contains('linux_total=2')));
    expect(ci, isNot(contains('linux_total=1')));
  });

  test('the PC and GitHub keep eight Linux shards', () {
    expect('linux_shards=[0,1,2,3,4,5,6,7]'.allMatches(ci).length, 2);
    expect('linux_total=8'.allMatches(ci).length, 2);
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-541-mac-shards'));
    expect(ci, contains('311-555'));
  });
}

