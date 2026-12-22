/* Lot 552: the self-hosted machines keep their caches locally while
   the GitHub-hosted fallback keeps actions/cache v5 (Node 24) with
   keys separated by OS and architecture. The pub cache of each agent
   is persistent, ccache is isolated per agent and job, and the Windows
   job reuses its installed Flutter SDK.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final windowsBuild = ci.split('  windows-build:')[1];

  test('every actions cache stays on the GitHub hosted fallback', () {
    expect(
        '        uses: actions/cache@v5\n'
        '        continue-on-error: true\n'
        "        if: runner.environment == 'github-hosted'\n"
            .allMatches(ci)
            .length,
        11);
  });

  test('every cache key separates the OS and the architecture', () {
    expect(
        r'${{ runner.os }}-${{ runner.arch }}-'.allMatches(ci).length,
        22);
    expect(
        r"key: pub-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('pubspec.lock') }}"
            .allMatches(ci)
            .length,
        4);
    expect(
        r'restore-keys: pub-${{ runner.os }}-${{ runner.arch }}-'
            .allMatches(ci)
            .length,
        4);
  });

  test('the self hosted pub caches persist per runner', () {
    expect(
        r'pub_root="$HOME/.cache/lestang-outils/pub-cache"'
            .allMatches(ci)
            .length,
        3);
    expect(
        r'pub_root="$HOME/Library/Caches/lestang-outils/pub-cache"'
            .allMatches(ci)
            .length,
        3);
    expect(
        r'echo "PUB_CACHE=$pub_root/$RUNNER_NAME" >> "$GITHUB_ENV"'
            .allMatches(ci)
            .length,
        3);
    expect(
        r"[System.IO.Path]::Combine($env:LOCALAPPDATA, 'lestang-outils', 'pub-cache', $env:RUNNER_NAME)"
            .allMatches(ci)
            .length,
        1);
  });

  test('self hosted ccache directories are isolated per agent and job', () {
    expect('- name: Isolate the compiler cache'.allMatches(ci).length, 5);
    expect(
        r'CCACHE_DIR=$HOME/.cache/lestang-outils/ccache/$RUNNER_NAME/analyze-${{ matrix.shard }}'
            .allMatches(ci)
            .length,
        1);
    for (final job in ['native-linux', 'native-asan', 'native-mingw']) {
      expect(
          r'CCACHE_DIR=$HOME/.cache/lestang-outils/ccache/$RUNNER_NAME/$job'
              .replaceAll(r'$job', job)
              .allMatches(ci)
              .length,
          1);
    }
    expect(
        r'CCACHE_DIR=$HOME/Library/Caches/lestang-outils/ccache/$RUNNER_NAME/macos-test'
            .allMatches(ci)
            .length,
        1);
  });

  test('the Windows job reuses the installed Flutter SDK', () {
    expect(
        windowsBuild,
        contains(r"cache: ${{ runner.environment != 'self-hosted' }}"));
    expect(windowsBuild, contains('pub-cache: false'));
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains('lot-552-ci-local-caches'));
    expect(ci, contains('311-553'));
  });
}
