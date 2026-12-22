successfully downloaded text file (SHA: 025b588f1f9ca4ea12a183d5a5a75a2d68b81872)/* Lot 556: self-hosted Flutter SDKs stay local, GitHub-hosted SDK
   caches are saved only after a valid setup, and the CI contracts stay
   maintainable. SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final flutterAction =
      File('.github/actions/flutter/action.yaml').readAsStringSync();
  final setup = File('.github/actions/flutter/setup.sh').readAsStringSync();

  test('self hosted SDKs stay local and GitHub hosted keeps the cache', () {
    const githubCache = r"cache: ${{ runner.environment == 'github-hosted' }}";
    expect(githubCache.allMatches(ci).length, 4);
    expect(ci.contains('cache: true'), isFalse);
    expect('cache-path:'.allMatches(ci).length, 4);
  });

  test('the SDK cache is saved only after a valid setup', () {
    expect(flutterAction, contains('uses: actions/cache/restore@v5'));
    expect(flutterAction, contains('uses: actions/cache/save@v5'));
    expect(
      flutterAction,
      contains("steps.cache-flutter.outputs.cache-hit != 'true'"),
    );
    expect(
      flutterAction.indexOf('Run setup script') <
          flutterAction.indexOf('Save Flutter SDK cache'),
      isTrue,
    );
    expect(setup, contains('flutter-v2-:os:'));
    expect(setup, contains('Flutter SDK is incomplete'));
    expect(setup, contains('bin/internal/shared.sh'));
  });

  test('the action pub cache is opt in', () {
    expect(
      flutterAction,
      contains(
        '  pub-cache:\n    description: Cache the Dart pub dependencies\n    required: false\n    default: "false"',
      ),
    );
    expect(
      flutterAction,
      contains(r"if: ${{ inputs.pub-cache == 'true'"),
    );
    expect(
      flutterAction.contains("inputs.pub-cache == '' && inputs.cache == 'true'"),
      isFalse,
    );
  });

  test('path filters cover the action and CI tools', () {
    expect('.github/actions/**'.allMatches(ci).length, 3);
    expect('tools/ci/**'.allMatches(ci).length, 3);
  });

  test('concurrency separates forks and keeps push and PR twins together', () {
    expect(ci, contains('github.event.pull_request.head.repo.full_name'));
    expect(ci, contains('github.repository, github.ref_name'));
  });

  test('the heartbeat probe ignores an empty run id', () {
    expect(ci, contains(r'[ -n "$last_run" ]'));
    expect(ci, contains('.workflow_runs[0].id // empty'));
  });

  test('branch patterns and the lot ceiling answer on every push', () {
    expect(ci, contains("'lot-*'"));
    expect(ci, contains("'lots-*'"));
    expect(ci, contains('311-556'));
    expect('    needs: [changes, runners]\n'.allMatches(ci).length, 8);
    expect(ci.contains('timeout-minutes: 5'), isFalse);
  });
}
