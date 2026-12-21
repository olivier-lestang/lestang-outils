/* Lot 531: the source contracts of the fast CI. The pins keep the
   build honest: the native job answers its g++ and sanitizer half
   and its mingw half on two parallel runners instead of one
   sequential job, the cmake trees of the vendored libaom and
   libjxl ride the actions cache keyed on the hash of the vendor
   sources, the duplicate runs of a push and its pull request die
   on the concurrency rail, the SDK of the analyzer rides the
   cache and the macOS build walks the arm64 runner behind its
   path filter.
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
    // the inflate fuzz links zlib on the linux half, the cross
    // compiler of the lot 406 keeps its own runner
    expect(ci, contains('Install the zlib of the inflate fuzz'));
    expect(ci, contains('Install the Windows cross compiler'));
    expect(ci, contains('Cross-compile the native cores with mingw'));
  });

  test('the vendored cmake trees ride the actions cache', () {
    expect(ci, contains('actions/cache@v4'));
    expect(
        ci,
        contains(
            r"key: native-vendors-linux-${{ hashFiles('native/image_convert/vendor/**') }}"));
    expect(
        ci,
        contains(
            r"key: native-vendors-mingw-${{ hashFiles('native/image_convert/vendor/**') }}"));
    expect(ci, contains('restore-keys: native-vendors-linux-'));
    expect(ci, contains('restore-keys: native-vendors-mingw-'));
    // the linux half caches its sanitizer trees too, the mingw
    // half never restores a tree of the native toolchain
    expect(ci, contains('aom_san_build\n            jxl_san_build'));
    expect(ci, contains('aom_win_build\n            jxl_win_build'));
  });

  test('the duplicate runs die on the concurrency rail', () {
    expect(ci, contains('concurrency:'));
    expect(
        ci,
        contains(
            r"group: ci-${{ github.event_name == 'pull_request' && format('refs/heads/{0}', github.event.pull_request.head.ref) || github.ref }}"));
    expect(ci, contains('cancel-in-progress: true'));
  });

  test('the SDK of the analyzer rides the actions cache', () {
    expect(ci, contains('cache: true'));
  });

  test('the macOS build answers the arm runner behind its path filter', () {
    expect(ci, contains('  macos-build:'));
    expect(ci, contains('runs-on: macos-latest'));
    expect(ci, contains('dorny/paths-filter@v3'));
    expect(ci, contains('needs: changes'));
    expect(ci, contains("if: needs.changes.outputs.macos == 'true'"));
    expect(ci, contains('cocoapods-macos-'));
    expect(ci, contains('flutter build macos --debug'));
    expect(ci, contains('ci-log-macos'));
  });

  test('the branch of the lot answers on every push', () {
    expect(ci, contains('lot-531-ci-parallel-native'));
    // the ceiling of the living comment, the pin walks with it
    expect(ci, contains('311-531'));
  });
}
