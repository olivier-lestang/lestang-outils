/* Lot 531: the source contracts of the fast CI. The pins keep the
   build honest: the native job answers its g++ and sanitizer half
   and its mingw half on two parallel runners instead of one
   sequential job, the vendored compiles ride the compiler cache
   of the lot 532 keyed on the whole native tree, the duplicate
   runs of a push and its pull request die
   on the concurrency rail, the SDK of the analyzer rides the
   cache and the macOS build walks behind its path filter and
   behind the heartbeat probe of the lot 535 ( the MacBook of
   the house answers, the GitHub runners walk the fallback ).
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();

  test('the native job answers its two halves in parallel', () {
    expect(ci, contains('  native-linux:'));
    expect(ci, contains('  native-mingw:'));
    // the two halves never share a runner, the wall of the CI
    // answers the longer half instead of the sum
    expect(ci, contains('    runs-on: ubuntu-latest'));
    expect(ci, contains('timeout-minutes: 30'));
    // the mingw tails land on their own branch, the profile
    // stays on the linux half
    expect(ci, contains('ci-log-native-mingw'));
  });

  test('the moved install steps answer their new homes', () {
    // the inflate fuzz links zlib on the sanitizer half since
    // the lot 532 moved it, the cross compiler of the lot 406
    // keeps its own runner
    expect(ci, contains('Install the zlib of the inflate fuzz'));
    expect(ci, contains('Install the Windows cross compiler'));
    expect(ci, contains('Cross-compile the native cores with mingw'));
  });

  test('the vendored compiles ride the compiler cache', () {
    // the lot 532 moves the raw tree caches to ccache: a hit
    // replays the exact preprocessed bytes, a miss compiles and
    // stores, the key walks the whole native tree and the three
    // native jobs never share a store
    expect(ci, contains('actions/cache@v5'));
    expect(
        ci,
        contains(
            r"key: native-ccache-linux-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('native/**') }}"));
    expect(
        ci,
        contains(
            r"key: native-ccache-asan-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('native/**') }}"));
    expect(
        ci,
        contains(
            r"key: native-ccache-mingw-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('native/**') }}"));
    expect(ci, contains('restore-keys: native-ccache-linux-'));
    expect(ci, contains('restore-keys: native-ccache-asan-'));
    expect(ci, contains('restore-keys: native-ccache-mingw-'));
  });

  test('the duplicate runs die on the concurrency rail', () {
    expect(ci, contains('concurrency:'));
    expect(
        ci,
        contains(
            r"group: ci-${{ github.event_name == 'pull_request' && format('{0}:{1}', github.event.pull_request.head.repo.full_name, github.event.pull_request.head.ref) || format('{0}:{1}', github.repository, github.ref_name) }}"));
    expect(ci, contains('cancel-in-progress: true'));
  });

  test('SDK caches stay on GitHub-hosted with isolated local paths', () {
    expect(r"cache: ${{ runner.environment == 'github-hosted' }}".allMatches(ci).length, 4);
    expect(ci.contains("runner.environment != 'self-hosted'"), isFalse);
    expect(ci.contains('linux_flutter_cache'), isFalse);
    expect(r'cache-path:'.allMatches(ci).length, 4);
  });

  test('the macOS build answers the arm runner behind its path filter', () {
    expect(ci, contains('  macos-build:'));
    /* the lot 535: the MacBook of the house answers the band
       behind the heartbeat probe, the pin walks with it */
    expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
    expect(ci, contains('dorny/paths-filter@v3'));
    expect(ci, contains('needs: [changes, runners]'));
    /* lot 538: the variable CI_MACOS answers false to silence
       the band, the pin walks with the prefix */
    expect(ci, contains("if: vars.CI_MACOS != 'false' && needs.changes.outputs.macos == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
    expect(ci, contains('cocoapods-macos-'));
    expect(ci, contains('flutter build macos --debug'));
    expect(ci, contains('ci-log-macos'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains("'lot-*'"));
    // the ceiling of the living comment, the pin walks with it,
    // the lot 533 moved it again, the lot 534 moves it once
    // more
    expect(ci, contains('311-568'));
  });
}


