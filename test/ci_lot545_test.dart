/* Lot 545: macOS sandbox runtime fixes.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final debug = File('macos/Runner/DebugProfile.entitlements').readAsStringSync();
  final release = File('macos/Runner/Release.entitlements').readAsStringSync();
  final backup = File('lib/core/backup.dart').readAsStringSync();
  final passwords = File('lib/core/password_history.dart').readAsStringSync();

  test('the macOS runner accepts user-selected read-write targets', () {
    for (final entitlements in [debug, release]) {
      expect(entitlements,
          contains('com.apple.security.files.user-selected.read-write'));
      expect(entitlements, isNot(contains('keychain-access-groups')));
    }
  });

  test('the macOS backup stages in the container temporary directory', () {
    expect(backup,
        contains('Future<void> writeFileAtomic(String path, List<int> bytes) async {'));
    expect(backup, contains('await _writeFileAtomicMacOS(path, bytes);'));
    expect(backup, contains('Future<void> _writeFileAtomicSibling'));
    expect(backup, contains('Platform.isMacOS'));
    expect(backup, contains('temporaryDirectory: temporaryDirectory ?? getTemporaryDirectory'));
    expect(backup, contains('getTemporaryDirectory()'));
    expect(backup, contains('writeFileAtomic: rename landed on macOS'));
    expect(backup, contains('writeFileAtomic: rename refused on macOS'));
    expect(backup, contains('direct write fallback'));
  });

  test('the macOS password history uses the legacy keychain', () {
    expect(passwords, contains('Platform.isMacOS'));
    expect(passwords, contains('mOptions: MacOsOptions'));
    expect(passwords, contains('usesDataProtectionKeychain: false'));
    expect(passwords, isNot(contains('keychain-access-groups')));
  });

  test('the branch and ceiling of the lot answer on every push', () {
    expect(ci, contains('lot-545-macos-runtime-fixes'));
    expect(ci, contains('311-545'));
    expect(ci, isNot(contains('311-544')));
  });

  test('the ten-minute CI guards remain', () {
    expect(ci.contains('timeout-minutes: 5'), isFalse);
    expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
        greaterThanOrEqualTo(4));
  });
}
