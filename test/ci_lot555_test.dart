
/* Lot 555: Pub uses its persistent cache first and refreshes it online
   only when that cache cannot satisfy the lockfile. The Flutter SDK has
   one version file. Lot 556 limits its actions cache to GitHub-hosted
   runners; self-hosted agents reuse local SDK paths while the local action
   serializes cold WSL installation. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final flutterAction =
      File('.github/actions/flutter/action.yaml').readAsStringSync();
  final pubGet = File('tools/ci/pub_get.sh').readAsStringSync();
  final fvm = File('.fvmrc').readAsStringSync();

  test('the Flutter SDK has one version file', () {
    expect(fvm, contains('"flutter": "3.50.1"'));
    expect(ci.contains('flutter-version: 3.50.1'), isFalse);
    expect('flutter-version-file: .fvmrc'.allMatches(ci).length, 4);
  });

  test('Pub tries the local cache before refreshing it online', () {
    expect(pubGet, contains('flutter pub get --offline'));
    expect(pubGet, contains('flutter pub get'));
    expect(
        pubGet.indexOf('flutter pub get --offline') <
            pubGet.lastIndexOf('flutter pub get'),
        isTrue);
    expect(ci, contains('bash tools/ci/pub_get.sh'));
    expect(ci, contains('flutter pub get --offline'));
    expect(ci.contains('flutter analyze --no-fatal-infos'), isFalse);
    expect(ci, contains('flutter analyze --no-pub --no-fatal-infos'));
    expect(ci, contains('flutter test --no-pub'));
    expect(ci, contains('flutter build windows --debug --no-pub'));
  });

  test('SDK caches stay on GitHub-hosted with isolated local paths', () {
    expect(r"cache: ${{ runner.environment == 'github-hosted' }}".allMatches(ci).length, 4);
    expect(ci.contains("runner.environment != 'self-hosted'"), isFalse);
    expect('cache-path:'.allMatches(ci).length, 4);
    expect(ci.contains('runner.tool_cache'), isTrue);
    expect(flutterAction, contains('lestang-outils-flutter-sdk.lock'));
    expect(flutterAction, contains('flock'));
    expect(flutterAction, contains('continue-on-error: true'));
    expect(flutterAction, contains('Remove an incomplete Flutter SDK'));
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains("'lot-*'"));
    expect(ci, contains('311-570'));
  });
}
