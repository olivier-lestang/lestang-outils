/* Lot 551: the self-hosted macOS runner reuses its installed
   Flutter SDK instead of restoring the 2.12 GB SDK archive at
   each run. The GitHub-hosted fallback keeps its actions cache,
   and the separate pub-cache step owns the dependencies.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final macosBuild = ci.split('  macos-build:')[1].split('  macos-test:')[0];
  final macosTest = ci.split('  macos-test:')[1].split('  windows-build:')[0];

  test('the self-hosted macOS jobs reuse the installed SDK', () {
    for (final job in [macosBuild, macosTest]) {
      expect(job, contains('flutter-version: 3.50.1'));
      expect(job, contains(r"cache: ${{ runner.environment != 'self-hosted' }}"));
      expect(job, contains('pub-cache: false'));
    }
  });

  test('the separate pub cache and the lot branch stay pinned', () {
    expect(ci, contains('lot-551-macos-preinstalled-flutter'));
    expect(ci, contains('311-553'));
    expect(ci, contains(r'path: ${{ runner.temp }}/pub-cache'));
  });
}

