/* Lot 557: the house agents are provisioned with the pinned Flutter SDK
   and a warm Pub cache, without changing the CI routing graph. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final provision =
      File('.github/workflows/provision.yml').readAsStringSync();

  test('the provisioner uses the pinned SDK and local caches', () {
    expect(provision, contains('flutter-version-file: .fvmrc'));
    expect(provision, contains('cache: false'));
    expect(provision, contains('pub-cache: false'));
    expect(provision, contains('tools/ci/pub_get.sh'));
    expect(provision, contains('flutter pub get --offline'));
    expect(provision, contains('runner.name'));
  });

  test('the slots cover the house bands and exclude the ARM64 fallback', () {
    expect('labels: [self-hosted, Windows]'.allMatches(provision).length, 3);
    expect('labels: [self-hosted, Linux, X64]'.allMatches(provision).length, 8);
    expect('labels: [self-hosted, macOS]'.allMatches(provision).length, 2);
    expect(provision.contains('runs-on: [self-hosted, LinuxVM]'), isFalse);
    expect(provision.contains('ubuntu-latest'), isFalse);
  });

  test('version bumps trigger provisioning on main', () {
    expect(provision, contains('workflow_dispatch:'));
    expect(provision, contains("- '.fvmrc'"));
    expect(provision, contains("- 'pubspec.lock'"));
    expect(provision, contains('branches: [main]'));
  });

  test('the CI graph and the lot ceiling stay intact', () {
    expect(ci, contains('311-568'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
    expect(ci.contains('timeout-minutes: 5'), isFalse);
  });

  test('the provisioning parallelism uses the strategy key', () {
    expect(
      provision,
      contains('    strategy:\n      fail-fast: false\n      max-parallel: 2\n      matrix:\n'),
    );
    expect(provision.contains('\n    max-parallel: 2\n'), isFalse);
  });
}

