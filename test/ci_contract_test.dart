/* Lot 580: the CI contracts of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (85 pins of 311-646).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

String _renderClientSource() => [
      'pdf_render_client.dart',
      'pdf_render_shard.dart',
      'pdf_render_facade.dart',
      'pdf_render_reads.dart',
      'pdf_render_tile_queue.dart',
    ]
        .map((name) => File('lib/render_worker/$name').readAsStringSync())
        .join();

String _pdfWorkerMainSource() {
  final source =
      File('lib/render_worker/pdf_worker_main.dart').readAsStringSync();
  return source.replaceFirstMapped(
    "part 'pdf_worker_handle.dart';\n",
    (_) => File('lib/render_worker/pdf_worker_handle.dart').readAsStringSync(),
  );
}

String _workerMainSource() {
  String expandIncludes(String path, Set<String> stack) {
    if (!stack.add(path)) {
      throw StateError('cyclic native worker include: $path');
    }
    final source = File(path).readAsStringSync();
    final expanded = source.replaceAllMapped(
      RegExp(r'^#include "([^"]+\.inc)"[ \t]*$', multiLine: true),
      (match) {
        final base = path.substring(0, path.lastIndexOf('/'));
        return expandIncludes('$base/${match.group(1)}', stack);
      },
    );
    stack.remove(path);
    return expanded;
  }

  return expandIncludes('native/worker/main.cpp', <String>{});
}

String _pdfCryptNativeSource() {
  var source = File('native/pdf_crypt/pdf_crypt_native.cpp').readAsStringSync();
  const fragments = [
    'primitives',
    'aes_gcm',
    'pdf_tokens',
    'inflate',
    'pdf_rewrite',
    'password_helpers',
    'core_exports',
    'session_helpers',
    'session_exports',
    'rsa_helpers',
    'rsa_exports',
  ];
  for (final fragment in fragments) {
    source = source.replaceFirstMapped(
      '#include "pdf_crypt_native/$fragment.inc"\n',
      (_) => File('native/pdf_crypt/pdf_crypt_native/$fragment.inc')
          .readAsStringSync(),
    );
  }
  return source;
}

/// Reads the editor state across its textual `part` modules so the
/// original source contracts keep seeing every moved declaration.
String _screenSource() => [
      'screen.dart',
      'screen_actions.dart',
      'screen_view.dart',
      'screen_impl.dart',
    ]
        .map((name) => File('lib/pdf_editor/$name').readAsStringSync())
        .join();

String _ocrWorkerMainSource() {
  final source =
      File('lib/pdf_editor/ocr/ocr_worker_main.dart').readAsStringSync();
  return source.replaceFirstMapped(
    "part 'ocr_worker_operations.dart';\n",
    (_) => File('lib/pdf_editor/ocr/ocr_worker_operations.dart')
        .readAsStringSync(),
  );
}

void main() {
  group('Lot 531', () {
    // original file: ci_lot531_test.dart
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
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 532', () {
    // original file: ci_lot532_test.dart
    /* Lot 532: the source contracts of the even faster CI. The pins
       keep the build honest: the sanitizer suite of the native cores
       answers its own runner beside the g++ and mingw halves of the
       lot 531, every compile of gcc, g++ and mingw rides ccache
       keyed on the whole native tree ( the raw tree caches of the
       lot 531 answer their retirement, a stale tree could skip a
       rebuild the flags changed under ), and the Dart suite walks
       its shards on parallel runners ( the lot 533 moved the two of
       this lot to four, the lot 534 moves them to eight ) so the
       suite stops growing into the wall of the CI.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the sanitizer suite answers its own runner', () {
        expect(ci, contains('  native-asan:'));
        expect(ci, contains('    runs-on: ubuntu-latest'));
        expect(ci, contains('timeout-minutes: 30'));
        expect(ci, contains('Compile and run the sanitizer suite'));
        // the tails of a red suite answer their own branch, the
        // halves of the lot 531 keep theirs
        expect(ci, contains('ci-log-native-asan'));
      });

      test('the sanitizer executions walk the asan runner', () {
        // the five executions moved from the linux half, the
        // watchdogs of the lot 528 walk with them
        expect(ci, contains('timeout 180 ./pdfc_san'));
        expect(ci, contains('timeout 180 ./pdfc_fuzz'));
        expect(ci, contains('timeout 180 ./pdfo_san'));
        expect(ci, contains('timeout 180 ./pdfo_deskew_san'));
        expect(ci, contains('timeout 180 ./imgc_san'));
      });

      test('the compiles ride ccache, never a restored tree', () {
        expect(ci, contains('Install the compiler cache'));
        expect(ci, contains('Restore the compiler cache'));
        expect(ci, contains('~/.cache/ccache'));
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
        // the cmake of the vendors answers the launcher, the direct
        // compiles answer the symlink farm ahead of the PATH
        expect(ci, contains('CMAKE_C_COMPILER_LAUNCHER=ccache'));
        expect(ci, contains('CMAKE_CXX_COMPILER_LAUNCHER=ccache'));
        expect(ci, contains(r'ln -sf "$(command -v ccache)"'));
        // the raw tree caches of the lot 531 answer their retirement
        expect(ci, isNot(contains('native-vendors-linux-')));
        expect(ci, isNot(contains('native-vendors-mingw-')));
      });

      test('the Dart suite answers its matrix behind the probe', () {
        /* the lot 536 reads the shards of the destination: six
           on the GitHub runners and on the PC of the house, the
           whole suite alone on the MacBook, one agent never
           answers a sequential band of setups */
        expect(ci, contains('  analyze-and-test:'));
        expect(ci, contains(r'shard: ${{ fromJson(needs.runners.outputs.linux_shards) }}'));
        expect(ci, contains(r'name: analyze-and-test-${{ matrix.shard }}'));
        expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
        // the analyzer walks the shard 0 only, a red analyzer never
        // hides the tests of the other shards
        expect(ci, contains('if: matrix.shard == 0'));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        // the ceiling of the living comment, the pin walks with it,
        // the lot 533 moved it the same way, the lot 534 moves it
        // again
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 533', () {
    // original file: ci_lot533_test.dart
    /* Lot 533: the source contracts of the macOS suite. The pins keep
       the build honest: the Dart suite answers one macOS job on the MacBook of
       the house ( the lot 535 walks it behind the heartbeat probe,
       the runner of Dart walks its own concurrency on the cores )
       beside the
       build of the lot 531 ( the tests read
       the three dylibs the FFI boundary meets on the third platform ),
       the build keeps its path filter without the tests ( a lot of
       tests never wakes the dearest runner for its build ), the clang
       dialect reads the C++ cores on the Apple machine, and the Linux
       band answers its matrix behind the probe ( the lot 536 reads
       the shards of the destination )
       with the compiler cache of the shared libraries.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the Dart suite answers one macOS job', () {
        expect(ci, contains('  macos-test:'));
        /* the lot 535: the MacBook of the house answers the band
           behind the heartbeat probe, the pin walks with it */
        expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
        // five jobs on one agent answered five setups and a
        // sequential band, one job answers the whole suite on the
        // cores of the machine
        expect(ci, contains('flutter test --no-pub -r expanded > test.txt'));
        /* the three dylibs compile with clang++, the FFI tests read
           the paths of the same variables as the Linux shards */
        expect(ci, contains('clang++ -std=c++17 -O1 -fPIC -dynamiclib'));
        /* the lot 534 moved the paths to GITHUB_ENV, the compiles
           and the tests answer separate steps */
        expect(ci, contains(r'"PDFC_LIB=$RUNNER_TEMP/libpdfc.dylib" >> "$GITHUB_ENV"'));
        expect(ci, contains(r'"PDFP_LIB=$RUNNER_TEMP/libpdfp.dylib" >> "$GITHUB_ENV"'));
        expect(ci, contains(r'"PDFX_LIB=$RUNNER_TEMP/libpdfx.dylib" >> "$GITHUB_ENV"'));
        /* a red shard answers its own branch */
        expect(ci, contains('ci-log-macos-test'));
      });

      test('the test shards answer the macostest filter, the build does not', () {
        expect(ci, contains(r"macostest: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.macostest == 'true' }}"));
        /* lot 538: the variable CI_MACOS answers false to silence
           the band, the pin walks with the prefix */
        expect(ci, contains("if: vars.CI_MACOS != 'false' && needs.changes.outputs.macostest == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
        /* the build of the lot 531 loses test/: a lot of tests never
           wakes the dearest runner for its build */
        expect(ci,
            contains("macos:\n              - 'macos/**'\n              - 'native/**'\n              - 'lib/**'\n              - 'assets/**'"));
        expect(ci,
            contains("macostest:\n              - 'lib/**'\n              - 'test/**'\n              - 'macos/**'\n              - 'native/**'"));
      });

      test('the clang dialect reads the C++ cores on the Apple machine', () {
        expect(ci, contains('Check the C++ cores with clang'));
        expect(ci, contains('clang++ -std=c++17 -Wall -Wextra -fsyntax-only'));
      });

      test('the Linux band answers its matrix behind the probe', () {
        // the lot 536 walks the band behind the heartbeat probe
        expect(ci, contains('  analyze-and-test:'));
        expect(ci, contains(r'shard: ${{ fromJson(needs.runners.outputs.linux_shards) }}'));
        expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
      });

      test('the shared libs of the band ride the compiler cache', () {
        expect(ci,
            contains(r"key: analyze-ccache-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('native/**') }}"));
        expect(ci, contains('restore-keys: analyze-ccache-'));
        expect(ci, contains('ccache g++ -std=c++17 -O1 -fPIC -shared'));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        /* the ceiling of the living comment, the pin walks with it,
           the lot 534 moves it the same way */
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 534', () {
    // original file: ci_lot534_test.dart
    /* Lot 534: the source contracts of the shards and the
       three-minute steps. The pins keep the build honest: the
       Linux band answers its matrix behind the probe ( the lot 536:
       six shards on the GitHub runners and on the PC, one
       whole-suite job on the MacBook ), the macOS band answers one
       job
       ( the lot 535: five jobs on one agent answered five setups
       and a sequential band, the Dart runner walks its own
       concurrency on the cores of the machine ), the plumbing
       steps of a test
       job die at three minutes instead of hanging the runner, and
       the heavy work keeps its guards: the tests of a shard
       answer their guard ( the runs said it: the slow shard of
       Linux walked over five, the SDK keeps its five,
       the whole job cancels at twenty on the Linux band and at
       eighteen on the macOS band. The compiles and the
       tests answer separate steps, the paths of the libraries ride
       GITHUB_ENV, and the dylibs of macOS compile behind the
       compiler cache like the Linux band.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the Linux band answers its matrix behind the probe', () {
        expect(ci, contains('  analyze-and-test:'));
        expect(ci, isNot(contains('  analyze-and-test-0:')));
        expect(ci, contains(r'shard: ${{ fromJson(needs.runners.outputs.linux_shards) }}'));
        expect(ci, contains(r'name: analyze-and-test-${{ matrix.shard }}'));
        /* the probe reads the shards of the destination: six on
           GitHub and on the PC, the whole suite alone on the
           MacBook */
        expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
        expect(ci, isNot(contains('--total-shards 4 --shard-index')));
        /* the analyzer walks the shard 0 only */
        expect(ci, contains('if: matrix.shard == 0'));
        expect(ci, contains('flutter analyze --no-pub --no-fatal-infos'));
      });

      /* lot 535: five jobs on one agent answered five setups and
         a sequential band, one job answers the whole suite, the
         Dart runner walks its own concurrency on the cores of the
         machine */
      test('the macOS band answers one job', () {
        expect(ci, contains('  macos-test:'));
        expect(ci, isNot(contains('  macos-test-0:')));
        expect(ci, isNot(contains('--total-shards 5 --shard-index')));
        expect(ci, contains('ci-log-macos-test'));
        expect(ci, contains('flutter test --no-pub -r expanded > test.txt'));
      });

      test('the plumbing steps die at three minutes', () {
        expect(ci, contains('        timeout-minutes: 3'));
        /* the job cancels itself at twelve: a sick runner never
           eats the queue, the builds keep their own guards */
        expect(ci, contains('    timeout-minutes: 20'));
        expect(ci, isNot(contains('timeout-minutes: 25')));
      });

      test('the tests answer their guard, the SDK keeps its ten', () {
        /* the measure of the runs said it: the shard 3 of Linux and
           the cold fifths of macOS walked over five minutes of tests,
           the former cap of five killed them, the Linux band answers its
           fifteenth minute today, the whole suite answers in one
           job behind the probe */
        /* the lot 535: the GitHub fallback walks the whole suite
           in one job, the tests answer their fifteen and the job
           its eighteen */
        expect(ci, contains('        timeout-minutes: 15'));
        expect(ci, contains('    timeout-minutes: 18'));
        /* the SDK keeps its ten on its cold day, a version bump
           never reddens the band */
        expect(ci, contains('        timeout-minutes: 10'));
        /* the natives and the macOS build keep their half hour, the
           cold sanitizer build needs it */
        expect(ci, contains('    timeout-minutes: 30'));
      });

      test('the compiles and the tests answer separate steps', () {
        /* the first run of the band redened under the cap: the step
           that compiled the cores and ran the tests walked over
           three minutes cold. The lot splits it: the compiles
           answer their own step, the tests walk under their guard,
           and the paths of the libraries ride GITHUB_ENV */
        expect(ci, contains('Compile the shared libraries of the shards'));
        expect(ci, contains('Compile the dylibs of the suite'));
        expect(ci, contains('Run the shard of the suite'));
        expect(ci, isNot(contains('export PDFC_LIB=')));
      });

      test('the dylibs of macOS ride the compiler cache', () {
        /* the cold compiles answered two minutes and a half per
           job, the ccache home of the runner walks the actions
           cache like the Linux band */
        expect(ci, contains('brew install ccache'));
        expect(ci, contains(r"key: macos-ccache-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('native/**') }}"));
        expect(ci, contains(r'ccache clang++ -std=c++17 -O1 -fPIC -dynamiclib'));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        /* the ceiling of the living comment, the pin walks with it */
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 535', () {
    // original file: ci_lot535_test.dart
    /* Lot 535: the source contracts of the heartbeat migration.
       The pins keep the build honest: the MacBook of the house
       answers the macOS band ( the build and the whole suite )
       behind the heartbeat probe, the probe walks the band to the
       house when the last answer of the branch runner-heartbeat
       stays under seven minutes and to the GitHub runners when it
       stales, the heartbeat branches answer an empty commit by
       the local house script of the lot 573 ( the MacBook owns the
       only clock every five minutes, the GitHub queue never touches
       the routine ping, the workflow keeps the manual dispatch as
       a diagnostic ), the
       pull requests of the forks never wake the machines of the
       house ( the repo is public, a stranger never runs a job on
       them ), one job answers the whole macOS suite ( five jobs
       on one agent walked five setups and a sequential band, the
       Dart runner walks its own concurrency on the cores of the
       machine ), and the fallback keeps the caps of the measured
       runs: the GitHub fallback walks the whole suite behind its
       fifteen and its eighteen, the MacBook answers faster.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

      test('the probe answers the MacBook or the GitHub runners', () {
        expect(ci, contains('  runners:'));
        expect(ci, contains('commits/runner-heartbeat'));
        expect(ci, contains('["self-hosted","macOS"]'));
        expect(ci, contains('["macos-latest"]'));
        /* the branch without an answer walks the fallback */
        expect(ci, contains('mac=999'));
        expect(ci, contains('win=999'));
        expect(ci, contains('-lt 7'));
      });

      test('the macOS band walks behind the probe', () {
        expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
        expect(ci, isNot(contains('runs-on: macos-latest')));
        expect(ci, contains('needs: [changes, runners]'));
      });

      test('one job answers the whole macOS suite', () {
        /* five jobs on one agent walked five setups and a sequential
           band, the Dart runner walks its own concurrency on the
           cores of the machine */
        expect(ci, contains('  macos-test:'));
        expect(ci, isNot(contains('  macos-test-0:')));
        expect(ci, isNot(contains('--total-shards 5 --shard-index')));
        expect(ci, contains('flutter test --no-pub -r expanded > test.txt'));
      });

      test('the forks never wake the machines of the house', () {
        /* the repo is public, the guard walks the macOS jobs */
        expect(ci, contains("needs.changes.outputs.macos == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
        expect(ci, contains("needs.changes.outputs.macostest == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
      });

      test('the heartbeat answers an explicit dispatch only', () {
        /* lot 573: the routine freshness moved to the local house
           script of the MacBook, the GitHub queue never touches the
           ping again */
        expect(hb, isNot(contains('cron:')));
        expect(hb, contains('runs-on: [self-hosted, macOS]'));
        expect(hb, contains('ping-macos'));
        expect(hb, contains('runner-heartbeat'));
        expect(hb, contains('concurrency:'));
        expect(hb, contains('cancel-in-progress: true'));
        expect(hb, contains('allow-empty'));
      });

      test('the fallback keeps the caps of the measured runs', () {
        /* the GitHub fallback walks the whole suite in one job, the
           fifteenth minute holds its tests and the eighteenth
           minute holds the job */
        expect(ci, contains('        timeout-minutes: 15'));
        expect(ci, contains('    timeout-minutes: 18'));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        /* the ceiling of the living comment, the pin walks with it */
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 536', () {
    // original file: ci_lot536_test.dart
    /* Lot 536: the source contracts of the three bands. The pins
       keep the build honest: the probe of the runners job walks
       the three bands behind the heartbeats of the house ( the
       MacBook answers the branch runner-heartbeat, the PC answers
       the branch runner-heartbeat-win ), the PC answers the Linux
       band in six shards and the Windows band, the MacBook
       answers the Linux band in one whole-suite job when the PC
       sleeps ( one agent never answers a sequential band of
       setups, the Dart runner walks its own concurrency on the
       cores of the machine ), the GitHub runners answer the last
       resort, the matrix of the Linux band reads the shards of
       the probe, and the numbered jobs of the lot 534 answer one
       matrix.
       The ping of the PC answered green for the first time the
       21 December 2026, the bands walk to the house.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

      test('the probe walks the three bands', () {
        expect(ci, contains(r'native_linux: ${{ steps.probe.outputs.native_linux }}'));
        expect(ci, contains(r'windows: ${{ steps.probe.outputs.windows }}'));
        expect(ci, contains(r'linux_shards: ${{ steps.probe.outputs.linux_shards }}'));
        expect(ci, contains(r'linux_total: ${{ steps.probe.outputs.linux_total }}'));
        /* the branches without an answer walk the fallback */
        expect(ci, contains('mac=999'));
        expect(ci, contains('win=999'));
        expect(ci, contains('commits/runner-heartbeat-win'));
      });

      test('the matrix of the Linux band reads the shards of the probe', () {
        expect(ci, contains('  analyze-and-test:'));
        expect(ci, isNot(contains('  analyze-and-test-0:')));
        expect(ci, contains(r'shard: ${{ fromJson(needs.runners.outputs.linux_shards) }}'));
        expect(ci, contains(r'name: analyze-and-test-${{ matrix.shard }}'));
        expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
        expect(ci, contains('fail-fast: false'));
        /* the analyzer walks the shard 0 only */
        expect(ci, contains('if: matrix.shard == 0'));
        /* the whole-suite job of the MacBook answers its twenty and
           its fifteen */
        expect(ci, contains('    timeout-minutes: 20'));
        expect(ci, contains('        timeout-minutes: 15'));
      });

      test('the native halves walk behind the probe', () {
        expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.native_linux) }}'));
        expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.windows) }}'));
        expect(ci, contains('needs: [changes, runners]'));
      });

      test('the heartbeat of the PC answers its own branch', () {
        expect(hb, contains('ping-windows'));
        expect(hb, contains('runs-on: [self-hosted, Windows]'));
        expect(hb, contains('runner-heartbeat-win'));
        /* lot 536: the runner of Windows speaks PowerShell by
           default and the PATH of its service never carries the
           bash of Git ( the installer walks only Git\cmd and the
           full road of a drive answers the refusal of the host
           itself ), the ping of the PC answers the PowerShell of
           Windows */
        expect(hb, contains('shell: powershell'));
        expect(hb, contains(r'Join-Path $env:RUNNER_TEMP "heartbeat"'));
        expect(hb, contains(r"heartbeat $([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'))"));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        /* the ceiling of the living comment, the pin walks with it */
        expect(ci, contains('311-646'));
      });

      test('the fallback never walks in silence, WSL_READY is only a secondary guard', () {
        /* the stale machine answers a warning annotation, the
           summary of the run tells where every band walked */
        expect(ci, contains('::warning::the MacBook walks stale'));
        expect(ci, contains('::warning::the PC walks stale'));
        expect(ci, contains('::notice::the MacBook answers'));
        expect(ci, contains('## The bands of the house'));
        expect(ci, contains('GITHUB_STEP_SUMMARY'));
        /* the x64 probe keeps WSL_READY as a secondary guard, but
           each heartbeat proves its own target without the variable */
        expect(ci, contains('vars.WSL_READY'));
        expect(hb, isNot(contains('vars.WSL_READY')));
      });
  });

  group('Lot 537', () {
    // original file: ci_lot537_test.dart
    /* Lot 537: the source contracts of the floor of the house. The
       pins keep the build honest: the apt provisioning of the band
       walks to the GitHub runners only ( the machines of the house
       answer their own floor once, four agents of one shared
       system never fight for the dpkg lock ), the combined step of
       the suite answers the brew of the MacBook and the apt of the
       GitHub runners, the floor of the house answers the same
       packages the jobs ask, and the branch answers on every push.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final floor = File('tools/ci/provision-linux-house.sh').readAsStringSync();

      test('the provisioning walks to the GitHub runners only', () {
        /* seventeen step gates now: eleven cache fallbacks of the
           lot 552, four walk the apt of the band, two silence the
           Defender of the ephemeral Windows ( the lot 540 walks
           them ), the house never runs them */
        expect('if: runner.environment == \'github-hosted\''.allMatches(ci).length, 18);
        /* the combined step of the suite: the MacBook answers its
           brew, the GitHub runners answer apt, the house walks its
           own floor */
        expect(ci, contains('brew install ccache'));
        expect(ci, contains(r'elif [ "${{ runner.environment }}" = "github-hosted" ]; then'));
      });

      test('the floor of the house answers the packages of the band', () {
        expect(floor, contains('build-essential g++ cmake pkg-config perl xz-utils unzip jq'));
        expect(floor, contains('libgtk-3-dev libx11-dev libxi-dev ccache zlib1g-dev'));
        expect(floor, contains('g++-mingw-w64-x86-64 g++-mingw-w64-i686'));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        /* the ceiling of the living comment, the pin walks with it */
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 538', () {
    // original file: ci_lot538_test.dart
    /* Lot 538: the source contracts of the Windows build and the
       hands of the operator. The pins keep the build honest: the
       Windows app answers the CI at last ( the suite walks under
       Linux and macOS, the native halves compile the kernels,
       nobody ever built the whole app of windows/ ), the debug
       build proves the Dart tree, the plugins and the CMake of
       the lot 529 on a real Windows kernel, the three bands
       answer the variables of the repository ( CI_MACOS, CI_LINUX
       or CI_WINDOWS answers false to silence a band, the absent
       variable keeps the walk ), the route of the bands answers
       the hand of the operator ( the variable CI_ROUTE walks pc,
       mac or github above the probe of the heartbeats, the absent
       variable answers the heartbeats alone ), and the branch
       answers on every push.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the Windows app answers the CI in debug', () {
        expect(ci, contains('  windows-build:'));
        expect(ci, contains(r"if: vars.CI_WINDOWS != 'false' && needs.changes.outputs.windows == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
        expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.windows) }}'));
        expect(ci, contains('call flutter build windows --debug'));
        expect(ci, contains('call flutter pub get --offline'));
        /* the SDK of the build walks the same pin as the other
           bands, the cache answers the pub store of the second
           run */
        expect(ci, contains('flutter-version-file: .fvmrc'));
        expect(ci, contains('    timeout-minutes: 45'));
        /* the tail of a red build rides the ci-log branch, the
           same honesty as the native halves */
        expect(ci, contains('ci-log-windows-build'));
      });

      test('the bands answer the variables of the repository', () {
        /* the absent variable keeps the walk, false silences the
           band: two jobs of the macOS half, four of the Linux
           half, two of the Windows half */
        expect("vars.CI_MACOS != 'false'".allMatches(ci).length, 2);
        expect("vars.CI_LINUX != 'false'".allMatches(ci).length, 4);
        expect("vars.CI_WINDOWS != 'false'".allMatches(ci).length, 3);
        /* the path filter of the Windows build, the shape of the
           macOS build without the suite */
        expect(ci, contains(r"windows: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.windows == 'true' }}"));
        expect(ci, contains("- 'windows/**'"));
      });

      test('the hand of the operator walks above the probe', () {
        expect(ci, contains(r'route="${{ vars.CI_ROUTE }}"'));
        expect(ci, contains(r'[ "$route" = pc ]'));
        expect(ci, contains(r'[ "$route" = mac ]'));
        expect(ci, contains(r'[ "$route" = github ]'));
        /* the forced walk never stays silent, the summary answers
           the hand too */
        expect(ci, contains(r'The hand of the operator walks the bands to ${route}.'));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        /* the ceiling of the living comment, the pin walks with it */
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 540', () {
    // original file: ci_lot540_test.dart
    /* Lot 540: the source contracts of the PC bands and the
       fast GitHub fallback. The fixed PC keeps priority for
       Linux x64 and Windows; the ARM64 VM is a native fallback
       only when the PC x64 heartbeat is unavailable.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

      test('the ARM64 VM is a native fallback, never a Flutter band', () {
        expect(hb, isNot(contains('  ping-vm:')));
        expect(hb, isNot(contains('runner-heartbeat-vm')));
        expect(ci, isNot(contains('runner-heartbeat-vm')));
        expect(ci, contains(r'native_linux_arm64=["self-hosted","LinuxVM"]'));
        expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"LinuxVM\"]'")));
      });

      test('the PC answers Linux and Windows behind the heartbeat', () {
        expect(ci, contains(r'linux=["self-hosted","Linux","X64"]'));
        expect(ci, contains(r'native_linux=["self-hosted","Linux","X64"]'));
        expect(ci, contains(r'windows=["self-hosted","Windows"]'));
        expect(ci, contains(r'if [ "$win" -lt 7 ]; then'));
        expect("fromJson(needs.runners.outputs.native_linux)".allMatches(ci).length, 3);
      });

      test('the MacBook keeps only the macOS band', () {
        expect(ci, contains(r'macos=["self-hosted","macOS"]'));
        expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
      });

      test('the preflight names the agents of the last ping', () {
        expect(ci, contains('actions/workflows/heartbeat.yml/runs'));
        expect(ci, contains('.name + ": " + .runner_name'));
        expect(ci, contains(r'actions: read'));
        expect(ci, contains('the last pings answered:'));
      });

      test('the ephemeral Windows runners silence their Defender', () {
        expect('Set-MpPreference -DisableRealtimeMonitoring \$true'.allMatches(ci).length, 3);
        expect(
            'if: runner.environment == \'github-hosted\'\n        shell: powershell\n        run: Set-MpPreference -DisableRealtimeMonitoring \$true'
                .allMatches(ci).length,
            3);
      });

      test('the pin of X64 keeps the bands of the PC on WSL', () {
        expect(ci, contains(r'linux=["self-hosted","Linux","X64"]'));
        expect(ci, contains(r'native_linux=["self-hosted","Linux","X64"]'));
        expect(ci, contains(r'native_linux=["ubuntu-latest"]'));
        expect(ci, contains(r'windows=["windows-latest"]'));
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 541', () {
    // original file: ci_lot541_test.dart
    /* Lot 541: the MacBook no longer answers a Linux fallback.
       The fixed PC and the GitHub fallback keep six shards;
       the MacBook is reserved for the macOS band.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the MacBook never answers the Linux band', () {
        expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
        expect(ci, isNot(contains(r'linux_shards=[0,1]')));
        expect(ci, isNot(contains('linux_total=2')));
        expect(ci, isNot(contains('linux_total=1')));
      });

      test('the PC and GitHub keep six Linux shards', () {
        expect('linux_shards=[0,1,2,3,4,5]'.allMatches(ci).length, 2);
        expect('linux_total=6'.allMatches(ci).length, 2);
      });

      test('the branch of the lot answers on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 542', () {
    // original file: ci_lot542_test.dart
    /* Lot 542: source contracts for the native sandbox foundation.
       SPDX-License-Identifier: MIT. */

      test('the common native policy and its smoke test are present', () {
        final policy = File('native/common/resource_limits.h').readAsStringSync();
        final smoke =
            File('native/common/resource_limits_smoke.cpp').readAsStringSync();

        expect(policy, contains('WindowsReferenceMemoryMiB'));
        expect(policy, contains('IsMemoryCompatibilityOk'));
        expect(policy, contains('kWindowsReleaseFallbackMiB = 512'));
        expect(policy, contains('kWindowsDebugFallbackMiB = 1024'));
        expect(smoke, contains('OCR debug can exceed the ordinary ceiling'));
        expect(smoke, contains('platform below Windows is refused'));
      });

      test('the ADR and architecture boundaries are documented', () {
        final adr = File('docs/adr/0001-native-sandbox.md').readAsStringSync();
        final architecture =
            File('docs/ARCHITECTURE-SANDBOX.md').readAsStringSync();

        expect(adr, contains('Status: Proposed'));
        expect(adr, contains('sandbox-exec'));
        expect(adr, contains('fails closed'));
        expect(architecture, contains('native/common'));
        expect(architecture, contains('UTC ISO 8601'));
      });

      test('the measurement writer keeps build, origin, and UTC fields', () {
        final measurement =
            File('native/common/worker_measurement.h').readAsStringSync();
        final smoke =
            File('native/common/resource_limits_smoke.cpp').readAsStringSync();

        expect(measurement, contains('FormatUtcTimestamp'));
        expect(measurement, contains('timestamp_utc'));
        expect(measurement, contains('physical_host'));
        expect(measurement, contains('BuildModeName'));
        expect(measurement, contains('ValidateJobMeasurement'));
        expect(smoke, contains('epoch timestamp is UTC'));
        expect(smoke, contains('hostile identifiers are refused'));
      });

      test('the sandbox fleet keeps PC priority with an ARM64 native fallback', () {
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        expect(ci, contains('CI_ROUTE'));
        expect(ci, contains(r'linux=["self-hosted","Linux","X64"]'));
        expect(ci, contains(r'native_linux=["self-hosted","Linux","X64"]'));
        expect(ci, contains(r'native_linux_arm64=["self-hosted","LinuxVM"]'));
        expect(ci, contains(r'windows=["self-hosted","Windows"]'));
        expect(ci, contains(r'macos=["self-hosted","macOS"]'));
        expect(ci, isNot(contains('sandbox_route')));
        expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"LinuxVM\"]'")));
        expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
      });

      test('the shared WSL caches are serialized and diagnosed', () {
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        final flutterAction =
            File('.github/actions/flutter/action.yaml').readAsStringSync();
        expect(ci, contains('flock'));
        expect(ci, contains('lestang-outils-pub-get.lock'));
        expect(ci, contains('pub.txt'));
        expect(ci, contains('cache-path:'));
        expect(ci, contains('RUNNER_TOOL_CACHE'));
        expect(ci, contains('bin/internal/shared.sh'));
        expect(flutterAction, contains('lestang-outils-flutter-sdk.lock'));
        expect(flutterAction, contains('flock'));
      });

      test('the corpus manifest starts without unreviewed hostile fixtures', () {
        final manifest = File('test/corpus/manifest.json').readAsStringSync();
        expect(manifest, contains('"version": 1'));
        expect(manifest, contains('"jobs": []'));
      });

      test('the Linux backend and its escape smoke are wired into CI', () {
        final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
        final smoke =
            File('linux/runner/sandbox/sandbox_smoke.cpp').readAsStringSync();
        final ci = File('.github/workflows/ci.yml').readAsStringSync();

        expect(sandbox, contains('LANDLOCK_CREATE_RULESET_VERSION'));
        expect(sandbox, contains('SECCOMP_MODE_FILTER'));
        expect(sandbox, contains('PR_SET_NO_NEW_PRIVS'));
        expect(sandbox, contains('RLIMIT_CPU'));
        expect(sandbox, contains('process_limit_unavailable'));
        expect(smoke, contains('landlock_seccomp'));
        expect(smoke, contains('outside_write_blocked'));
        expect(smoke, contains('inside_write_allowed'));
        expect(ci, contains('native_sandbox_smoke'));
        expect(ci, contains('linux/runner/sandbox/sandbox.cpp'));
      });

      test('the Linux job smoke proves a real callback and exit propagation', () {
        final jobSmoke =
            File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        final callback =
            File('native/worker/job_callback.cpp').readAsStringSync();
        final io = File('native/worker/job_io.cpp').readAsStringSync();
        final job = File('native/worker/job.cpp').readAsStringSync();

        expect(jobSmoke, contains('RunSandboxed'));
        expect(jobSmoke, contains('CopyFileJob'));
        expect(jobSmoke, contains('RunJobCallback'));
        expect(jobSmoke, contains('RunSandboxedWithLimits'));
        expect(jobSmoke, contains('input_limit_enforced'));
        expect(jobSmoke, contains('cpu_limit_enforced'));
        expect(jobSmoke, contains('process_limit_refused'));
        expect(callback, contains('ValidateJobRequest'));
        expect(callback, contains('role_handler_unavailable'));
        expect(io, contains('kExitInputTooLarge'));
        expect(job, contains('sandbox_backend_unavailable'));
        expect(job, isNot(contains('RunJobCallback')));
        expect(jobSmoke, contains('output_verified'));
        expect(jobSmoke, contains('exit_code_propagated'));
        expect(ci, contains('native_sandbox_job_smoke'));
        expect(ci, contains('linux/runner/sandbox/sandbox_job_smoke.cpp'));
        expect(ci, contains('native/worker/job_callback.cpp'));
      });


      test('the worker authorizes explicit backends without opening input', () {
        final header = File('native/worker/job.h').readAsStringSync();
        final job = File('native/worker/job.cpp').readAsStringSync();
        final smoke = File('native/worker/job_smoke.cpp').readAsStringSync();

        expect(header, contains('AuthorizeJobBackend'));
        expect(job, contains('memory_limit_unavailable'));
        expect(job, contains('process_limit_unavailable'));
        expect(smoke, contains('explicit backend authorization'));
      });

      test('the CI timeout floor is ten minutes', () {
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        final lot534 = File('test/ci_contract_test.dart').readAsStringSync();
        expect(ci.contains('timeout-minutes: 5'), isFalse);
        expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
            greaterThanOrEqualTo(4));
        expect(lot534,
            contains("expect(ci, contains('        timeout-minutes: 10'));"));
      });
  });

  group('Lot 543', () {
    // original file: ci_lot543_test.dart
    /* Lot 543: native path filters and independent CI roots.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('native C++ sources wake every platform filter', () {
        expect(ci, contains(
            "macos:\n              - 'macos/**'\n              - 'native/**'"));
        expect(ci, contains(
            "macostest:\n              - 'lib/**'\n              - 'test/**'\n              - 'macos/**'\n              - 'native/**'"));
        expect(ci, contains(
            "windows:\n              - 'windows/**'\n              - 'native/**'"));
      });

      test('the path filter and the probe are independent roots', () {
        expect(ci, isNot(contains('    needs: changes\n')));
        expect(ci, isNot(contains('    needs: runners\n')));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-542')));
      });

      test('the ten-minute CI guards remain', () {
        expect(ci.contains('timeout-minutes: 5'), isFalse);
        expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
            greaterThanOrEqualTo(4));
      });
  });

  group('Lot 544', () {
    // original file: ci_lot544_test.dart
    /* Lot 544: best-effort caches and native Linux diagnostics.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('cache restores never gate the build', () {
        expect(
            '        uses: actions/cache@v5\n        continue-on-error: true\n'
                .allMatches(ci)
                .length,
            11);
      });

      test('the native Linux failure tail captures the runner', () {
        expect(ci, contains('df -h || true'));
        expect(ci, contains('df -i || true'));
        expect(ci, contains('free -h || true'));
        expect(ci, contains('native-sandbox-job.txt'));
        expect(ci, contains('resource-limits.txt'));
        expect(ci, contains("grep -ni -B2 -A6 -E 'error|killed|no space|failed|cannot'"));
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-543')));
      });

      test('the ten-minute CI guards remain', () {
        expect(ci.contains('timeout-minutes: 5'), isFalse);
        expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
            greaterThanOrEqualTo(4));
      });
  });

  group('Lot 545', () {
    // original file: ci_lot545_test.dart
    /* Lot 545: macOS sandbox runtime fixes.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final debug = File('macos/Runner/DebugProfile.entitlements').readAsStringSync();
      final release = File('macos/Runner/Release.entitlements').readAsStringSync();
      final backup = File('lib/core/backup.dart').readAsStringSync();

      test('the macOS runner accepts user-selected read-write targets', () {
        for (final entitlements in [debug, release]) {
          expect(entitlements,
              contains('com.apple.security.files.user-selected.read-write'));
          expect(entitlements, isNot(contains('keychain-access-groups')));
        }
      });

      test('the macOS backup stages in the container temporary directory', () {
        expect(backup, contains('Future<void> writeFileAtomic('));
        expect(backup, contains('await _writeFileAtomicMacOS('));
        expect(backup, contains('Future<void> _writeFileAtomicSibling'));
        expect(backup, contains('Platform.isMacOS'));
        expect(backup,
            contains('temporaryDirectory: temporaryDirectory ?? getTemporaryDirectory'));
        expect(backup, contains('final dir = await temporaryDirectory();'));
        expect(backup, contains('writeFileAtomic: rename landed on macOS'));
        expect(backup, contains('writeFileAtomic: rename refused on macOS'));
        expect(backup, contains('direct write fallback'));
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-544')));
      });

      test('the ten-minute CI guards remain', () {
        expect(ci.contains('timeout-minutes: 5'), isFalse);
        expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
            greaterThanOrEqualTo(4));
      });
  });

  group('Lot 546', () {
    // original file: ci_lot546_test.dart
    /* Lot 546: Linux production sandbox, resource limits and hostile callback.
       SPDX-License-Identifier: MIT. */

      test('the Linux address-space policy keeps the Windows reference', () {
        final policy =
            File('native/common/resource_limits.h').readAsStringSync();
        final smoke =
            File('native/common/resource_limits_smoke.cpp').readAsStringSync();

        expect(policy, contains('ResolveLinuxAddressSpaceMiB'));
        expect(policy, contains('WindowsReferenceMemoryMiB'));
        expect(policy, contains('2 * base + 1024'));
        expect(smoke, contains('Linux below Windows is refused'));
        expect(smoke, contains('Linux explicit headroom is accepted'));
      });

      test('the Linux launcher enforces memory and one process without NPROC', () {
        final sandbox =
            File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();

        expect(sandbox, contains('RLIMIT_AS'));
        expect(sandbox, contains('ApplyProcessSeccomp'));
        expect(sandbox, contains('CLONE_THREAD'));
        expect(sandbox, contains('__NR_clone3'));
        expect(sandbox, contains('ENOSYS'));
        expect(sandbox, contains('process_limit_unavailable'));
        expect(sandbox, isNot(contains('RLIMIT_NPROC')));
      });

      test('the production adapter and role handlers fail closed', () {
        final adapter = File('linux/runner/sandbox/sandbox_job_backend.cpp')
            .readAsStringSync();
        final callback =
            File('native/worker/job_callback.cpp').readAsStringSync();
        final network =
            File('native/worker/job_network_callback.cpp').readAsStringSync();
        final job = File('native/worker/job.cpp').readAsStringSync();

        expect(adapter, contains('RegisterJobBackend'));
        expect(adapter, contains('ResolveLinuxAddressSpaceMiB'));
        expect(adapter, contains('RunSandboxedWithLimits'));
        expect(callback, contains('role_handler_unavailable'));
        expect(callback, isNot(contains('CopyJobInputToOutput(request)')));
        expect(network, contains('pdfc_sha256'));
        expect(network, contains('RegisterJobCallbackHandler'));
        expect(job, contains('RegisterJobBackend'));
        expect(job, contains('sandbox_backend_unavailable'));
      });

      test('the Linux job smoke proves hostile limits and SHA-256', () {
        final smoke =
            File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
        final ci = File('.github/workflows/ci.yml').readAsStringSync();

        expect(smoke, contains('fork_refused'));
        expect(smoke, contains('thread_allowed'));
        expect(smoke, contains('memory_enforced'));
        expect(smoke, contains('production_sha256_verified'));
        expect(smoke, contains('13fb8f70230cdd5ce310182b44fc27aac2fc5e4b05656cfcbdc55aa79a00381d'));
        expect(ci, contains('sandbox_job_backend.cpp'));
        expect(ci, contains('job_network_callback.cpp'));
        expect(ci, contains('job_io.cpp'));
        expect(ci, contains('native/pdf_crypt/pdf_crypt_native.cpp'));
        expect(ci, contains('-pthread'));
      });

      test('temporary capability probes are removed', () {
        expect(File('.github/workflows/sandbox-probe.yml').existsSync(), isFalse);
        expect(File('.github/workflows/sandbox-probe-wsl.yml').existsSync(), isFalse);
      });

      test('the branch and ceiling of the lot answer on every push', () {
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-545')));
      });

      test('the ten-minute CI guards remain', () {
        final ci = File('.github/workflows/ci.yml').readAsStringSync();
        expect(ci.contains('timeout-minutes: 5'), isFalse);
        expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
            greaterThanOrEqualTo(4));
      });
  });

  group('Lot 547', () {
    // original file: ci_lot547_test.dart
    /* Lot 547: manual CI relaunches force every filtered band.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the workflow can be dispatched manually', () {
        expect(ci, contains('  workflow_dispatch:'));
        expect(ci, contains("if: github.event_name != 'workflow_dispatch'"));
      });

      test('a manual dispatch forces macOS and Windows bands', () {
        expect(ci, contains(r"macos: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.macos == 'true' }}"));
        expect(ci, contains(r"macostest: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.macostest == 'true' }}"));
        expect(ci, contains(r"windows: ${{ github.event_name == 'workflow_dispatch' || steps.filter.outputs.windows == 'true' }}"));
      });

      test('the existing band gates and runner routing remain', () {
        expect(ci, contains(r"if: vars.CI_MACOS != 'false' && needs.changes.outputs.macos == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
        expect(ci, contains(r"if: vars.CI_MACOS != 'false' && needs.changes.outputs.macostest == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
        expect(ci, contains(r"if: vars.CI_WINDOWS != 'false' && needs.changes.outputs.windows == 'true' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)"));
        expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.macos) }}'));
        expect(ci, contains(r'runs-on: ${{ fromJson(needs.runners.outputs.windows) }}'));
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-546')));
      });

      test('the ten-minute CI guards remain', () {
        expect(ci.contains('timeout-minutes: 5'), isFalse);
        expect(RegExp('timeout-minutes: 10').allMatches(ci).length,
            greaterThanOrEqualTo(4));
      });
  });

  group('Lot 548', () {
    // original file: ci_lot548_test.dart
    /* Lot 548: four explicit heartbeat targets and architecture-aware
       routing. The fixed PC keeps priority for x64 and Windows; the
       ARM64 VM answers only compatible native halves when the PC x64
       is unavailable. The Flutter shards remain on x64.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

      test('the heartbeat answers four explicit targets', () {
        expect(hb, contains('  ping-macos:'));
        expect(hb, contains('  ping-windows:'));
        expect(hb, contains('  ping-linux-arm64:'));
        expect(hb, contains('  ping-linux-x64:'));
        expect(hb, contains('runs-on: [self-hosted, macOS]'));
        expect(hb, contains('runs-on: [self-hosted, Windows]'));
        expect(hb, contains('runs-on: [self-hosted, LinuxVM]'));
        expect(hb, contains('runs-on: [self-hosted, Linux, X64]'));
      });

      test('each target pushes its canonical branch', () {
        expect(hb, contains('git checkout -q -B runner-heartbeat-macos'));
        expect(hb, contains('git checkout -q -B runner-heartbeat-windows'));
        expect(hb, contains('git checkout -q -B runner-heartbeat-linux-arm64'));
        expect(hb, contains('git checkout -q -B runner-heartbeat-linux-x64'));
        expect(hb, contains('git push -q -f origin runner-heartbeat-macos'));
        expect(hb, contains('git push -q -f origin runner-heartbeat-windows'));
        expect(hb, contains('git push -q -f origin runner-heartbeat-linux-arm64'));
        expect(hb, contains('git push -q -f origin runner-heartbeat-linux-x64'));
      });

      test('the Linux targets prove their architecture', () {
        expect(hb, contains(r'test "$(uname -s)" = "Linux"'));
        expect(hb, contains(r'test "$(uname -m)" = "aarch64"'));
        expect(hb, contains(r'test "$(uname -m)" = "x86_64"'));
        expect(r'test "$(uname -s)" = "Linux"'.allMatches(hb).length, 2);
      });

      test('the concurrency rail is per target', () {
        expect(hb, isNot(contains('group: heartbeat\n')));
        expect(hb, contains('group: heartbeat-macos'));
        expect(hb, contains('group: heartbeat-windows'));
        expect(hb, contains('group: heartbeat-linux-arm64'));
        expect(hb, contains('group: heartbeat-linux-x64'));
        expect('cancel-in-progress: true'.allMatches(hb).length, 4);
      });

      test('every heartbeat waits for an explicit dispatch', () {
        expect(hb, isNot(contains('cron:')));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'macos' || inputs.target == 'house')"));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'windows' || inputs.target == 'house')"));
        expect(
            hb,
            contains(
                "github.event_name == 'workflow_dispatch' && "
                    "(inputs.target == 'all' || inputs.target == 'linux-arm64')"));
        expect(
            hb,
            contains(
                "github.event_name == 'workflow_dispatch' && "
                    "(inputs.target == 'all' || inputs.target == 'linux-x64' || inputs.target == 'house')"));
        expect(
            hb,
            contains(
                "github.repository == 'olivier-lestang/lestang-outils' && github.event_name == 'workflow_dispatch'"));
      });

      test('the probe reads the four canonical branches', () {
        expect(ci, contains('commits/runner-heartbeat-macos'));
        expect(ci, contains('commits/runner-heartbeat-windows'));
        expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
        expect(ci, contains('commits/runner-heartbeat-linux-x64'));
        expect(ci, contains('x64=999'));
        expect(ci, contains('arm64=999'));
      });

      test('the probe separates the native architectures', () {
        expect(
            ci,
            contains(
                r'native_linux_x64: ${{ steps.probe.outputs.native_linux_x64 }}'));
        expect(
            ci,
            contains(
                r'native_linux_arm64: ${{ steps.probe.outputs.native_linux_arm64 }}'));
        expect(
            ci,
            contains(
                r'native_linux: ${{ steps.probe.outputs.native_linux }}'));
        expect(
            ci,
            contains(
                "echo 'native_linux_x64=[\"self-hosted\",\"Linux\",\"X64\"]'"));
        expect(
            ci,
            contains(
                "echo 'native_linux_arm64=[\"self-hosted\",\"LinuxVM\"]'"));
      });

      test('the PC x64 keeps priority over the ARM64 fallback', () {
        expect(ci, contains('pc_x64=0'));
        expect(ci, contains('arm64_fallback=0'));
        expect(
            ci,
            contains(
                r'[ "$pc_x64" -eq 0 ] && [ -z "$route" ] && [ "$arm64" -lt 7 ]'));
        expect(ci, contains(r'if [ "$pc_x64" -eq 1 ]; then'));
        expect(ci, contains(r'elif [ "$arm64_fallback" -eq 1 ]; then'));
        expect(
            ci,
            contains(
                "echo 'native_linux=[\"self-hosted\",\"Linux\",\"X64\"]'"));
        expect(
            ci,
            contains("echo 'native_linux=[\"self-hosted\",\"LinuxVM\"]'"));
        expect(ci, contains("echo 'native_linux=[\"ubuntu-latest\"]'"));
      });

      test('the Flutter shards never walk to ARM64', () {
        expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"LinuxVM\"]'")));
        expect(ci, isNot(contains("echo 'linux=[\"self-hosted\",\"macOS\"]'")));
        expect('linux_shards=[0,1,2,3,4,5]'.allMatches(ci).length, 2);
        expect('linux_total=6'.allMatches(ci).length, 2);
      });

      test('the routing contracts cover the four scenarios', () {
        /* PC x64 fresh: pc_x64 answers 1 and the selected native output
           stays on the X64 pin of the fixed PC. */
        expect(
            ci,
            contains(
                r'[ "$route" = pc ] || { [ -z "$route" ] && [ "$x64" -lt 7 ]'));
        /* PC x64 stale with ARM64 fresh: arm64_fallback answers 1 only
           when no manual route forces another destination. */
        expect(
            ci,
            contains(
                r'if [ "$pc_x64" -eq 0 ] && [ -z "$route" ] && [ "$arm64" -lt 7 ]; then'));
        /* All targets stale: both native outputs and the selected output
           answer the GitHub runners. */
        expect(
            ci, contains("echo 'native_linux_x64=[\"ubuntu-latest\"]'"));
        expect(
            ci, contains("echo 'native_linux_arm64=[\"ubuntu-latest\"]'"));
        expect(ci, contains("echo 'native_linux=[\"ubuntu-latest\"]'"));
        /* CI_ROUTE keeps its three explicit values. */
        expect(ci, contains(r'route="${{ vars.CI_ROUTE }}"'));
        expect(ci, contains(r'[ "$route" = pc ]'));
        expect(ci, contains(r'[ "$route" = mac ]'));
        expect(ci, contains(r'[ "$route" = github ]'));
      });

      test('the heartbeat timeouts and empty commits remain', () {
        expect('timeout-minutes: 3'.allMatches(hb).length, 12);
        expect('git commit -q --allow-empty'.allMatches(hb).length, 4);
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-547')));
      });
  });

  group('Lot 549', () {
    // original file: ci_lot549_test.dart
    /* Lot 549: adaptive ping spacing, per-target dispatch and the
       pub-cache isolation in the Flutter jobs.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();

      test('the dispatch can select one heartbeat target', () {
        expect(hb, contains('      target:'));
        expect(hb, contains('        default: all'));
        expect(hb, contains('          - linux-arm64'));
        expect(hb, contains('          - linux-x64'));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'macos' || inputs.target == 'house')"));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'windows' || inputs.target == 'house')"));
        expect(
            hb,
            contains("inputs.target == 'all' || "
                "inputs.target == 'linux-arm64'"));
        expect(
            hb,
            contains("inputs.target == 'all' || "
                "inputs.target == 'linux-x64'"));
      });

      test('the heartbeat keeps no schedule, the MacBook owns the clock', () {
        /* lot 573: the launchd timer of the MacBook walks the routine,
           the GitHub schedule is gone, a busy band never queues the
           ping again */
        expect(hb, isNot(contains('cron:')));
        expect(hb, isNot(contains('schedule:')));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'linux-x64' || inputs.target == 'house')"));
      });

      test('the Flutter jobs isolate and cache the pub cache', () {
        expect('- name: Isolate the pub cache'.allMatches(ci).length, 4);
        expect('- name: Cache the pub cache'.allMatches(ci).length, 4);
        expect(r'path: ${{ runner.temp }}/pub-cache'.allMatches(ci).length, 4);
        expect(
            r"key: pub-${{ runner.os }}-${{ runner.arch }}-${{ hashFiles('pubspec.lock') }}"
                .allMatches(ci)
                .length,
            4);
        expect(r'restore-keys: pub-${{ runner.os }}-${{ runner.arch }}-'.allMatches(ci).length, 4);
        expect(r'PUB_CACHE=$RUNNER_TEMP/pub-cache'.allMatches(ci).length, 3);
        expect(r'PUB_CACHE=$env:RUNNER_TEMP/pub-cache'.allMatches(ci).length, 1);
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-548')));
      });
  });

  group('Lot 551', () {
    // original file: ci_lot551_test.dart
    /* Lot 551: the self-hosted macOS runner reuses its installed
       Flutter SDK instead of restoring the 2.12 GB SDK archive at
       each run. The GitHub-hosted fallback keeps its actions cache,
       and the separate pub-cache step owns the dependencies.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final macosBuild = ci.split('  macos-build:')[1].split('  macos-test:')[0];
      final macosTest = ci.split('  macos-test:')[1].split('  windows-build:')[0];

      test('the self-hosted macOS jobs reuse the installed SDK', () {
        for (final job in [macosBuild, macosTest]) {
          expect(job, contains('flutter-version-file: .fvmrc'));
          expect(job, contains(r"cache: ${{ runner.environment == 'github-hosted' }}"));
          expect(job, contains('pub-cache: false'));
        }
      });

      test('the separate pub cache and the lot branch stay pinned', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, contains(r'path: ${{ runner.temp }}/pub-cache'));
      });
  });

  group('Lot 552', () {
    // original file: ci_lot552_test.dart
    /* Lot 552: the self-hosted machines keep their caches locally while
       the GitHub-hosted fallback keeps actions/cache v5 (Node 24) with
       keys separated by OS and architecture. The pub cache of each agent
       is persistent, ccache is isolated per agent and job, and the Windows
       job reuses its installed Flutter SDK.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final windowsBuild = ci.split('  windows-build:')[1];

      test('workflow cache fallbacks stay on the GitHub hosted fallback', () {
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
            contains(r"cache: ${{ runner.environment == 'github-hosted' }}"));
        expect(windowsBuild, contains('pub-cache: false'));
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 553', () {
    // original file: ci_lot553_test.dart
    /* Lot 553: the separate pub-cache step owns the Dart dependencies
       in every Flutter job. In particular, the analyze band keeps its
       SDK cache on the GitHub fallback without letting flutter-action
       create a second pub cache there.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final analyze = ci
          .split('  analyze-and-test:')[1]
          .split('\n  native-linux:')[0];

      test('the analyze Flutter action leaves the pub cache to the separate step', () {
        expect(analyze, contains('pub-cache: false'));
        expect(analyze, contains(r"cache: ${{ runner.environment == 'github-hosted' }}"));
        expect(
            analyze.indexOf('Cache the pub cache') <
                analyze.indexOf('./.github/actions/flutter'),
            isTrue);
      });

      test('all four Flutter jobs disable the duplicate action pub cache', () {
        expect('pub-cache: false'.allMatches(ci).length, 4);
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 555', () {
    // original file: ci_lot555_test.dart
    /* Lot 555: Pub uses its persistent cache first and refreshes it online
       only when that cache cannot satisfy the lockfile. The Flutter SDK has
       one version file. Lot 556 limits its actions cache to GitHub-hosted
       runners; self-hosted agents reuse local SDK paths while the local action
       serializes cold WSL installation. SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final flutterAction =
          File('.github/actions/flutter/action.yaml').readAsStringSync();
      final pubGet = File('tools/ci/pub_get.sh').readAsStringSync();
      final fvm = File('.fvmrc').readAsStringSync();

      test('the Flutter SDK has one version file', () {
        expect(fvm, contains('"flutter": "3.50.4"'));
        expect(ci.contains('flutter-version: 3.50.4'), isFalse);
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
        expect(ci, contains('311-646'));
      });
  });

  group('Lot 556', () {
    // original file: ci_lot556_test.dart
    /* Lot 556: self-hosted Flutter SDKs stay local, GitHub-hosted SDK
       caches are saved only after a valid setup, and the CI contracts stay
       maintainable. SPDX-License-Identifier: MIT. */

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
        expect(ci, contains('311-646'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect(ci.contains('timeout-minutes: 5'), isFalse);
      });
  });

  group('Lot 557', () {
    // original file: ci_lot557_test.dart
    /* Lot 557: the house agents are provisioned with the pinned Flutter SDK
       and a warm Pub cache, without changing the CI routing graph. SPDX-License-Identifier: MIT. */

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
        expect(ci, contains('311-646'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect(ci.contains('timeout-minutes: 5'), isFalse);
      });

      test('the provisioning parallelism uses the strategy key', () {
        expect(
          provision,
          contains('    strategy:\n      fail-fast: false\n      max-parallel: 2\n      matrix:\n'),
        );
        expect(provision.contains('\n    max-parallel: 2\n'), isFalse);
      });
  });

  group('Lot 558', () {
    // original file: ci_lot558_test.dart
    /* Lot 558: lockfile drift and the retired heartbeat scheduler.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final pubGet = File('tools/ci/pub_get.sh').readAsStringSync();
      final heartbeat = File('.github/workflows/heartbeat.yml').readAsStringSync();

      test('pub get refuses any lockfile drift', () {
        expect(pubGet, contains('assert_lockfile_unchanged'));
        expect(pubGet, contains('git diff --quiet -- pubspec.lock'));
        expect(pubGet, contains('flutter pub get --offline'));
      });

      test('the retired scheduler answers no double dispatch', () {
        /* lot 573: the launchd clock of the MacBook replaces the local
           scheduler, two instances can never dispatch the ping twice */
        expect(File('tools/ci/heartbeat_scheduler.dart').existsSync(), isFalse);
        expect(File('tools/ci/ping_schedule.dart').existsSync(), isFalse);
        expect(File('tools/ci/ping_interval.dart').existsSync(), isFalse);
        expect(File('test/ci_ping_schedule_test.dart').existsSync(), isFalse);
        expect(heartbeat, isNot(contains('heartbeat_scheduler')));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
      });
  });

  group('Lot 560', () {
    // original file: ci_lot560_test.dart
    /* Lot 560: Linux wall-clock deadline contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final limits = File('native/common/resource_limits.h').readAsStringSync();
      final launcher = _workerMainSource();
      final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
      final backend =
          File('linux/runner/sandbox/sandbox_job_backend.cpp').readAsStringSync();
      final smoke =
          File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
      final adr =
          File('docs/adr/0002-linux-wall-clock-deadline.md').readAsStringSync();

      test('the Linux wall-clock deadline fails closed', () {
        expect(limits, contains('std::int64_t wall_clock_seconds = 0;'));
        expect(launcher, contains('--wall-clock-seconds'));
        expect(sandbox, contains('waitpid(pid, status, WNOHANG)'));
        expect(sandbox, contains('kill(pid, SIGKILL)'));
        expect(sandbox, contains('WTERMSIG(*status) == SIGKILL'));
        expect(backend, contains(
            'execution_limits.wall_clock_seconds = request.limits.wall_clock_seconds;'));
        expect(backend, contains('if (timed_out)'));
        expect(backend, contains('"job_timeout"'));
        expect(smoke, contains('Pin("wall_clock_timeout_enforced"'));
        expect(smoke, contains('Pin("quick_wall_clock_not_timeout"'));
        expect(adr, contains('wall_clock_seconds'));
        expect(adr, contains('job_timeout'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
      });
  });

  group('Lot 561', () {
    // original file: ci_lot561_test.dart
    /* Lot 561: Linux output file-size limit contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final limits = File('native/common/resource_limits.h').readAsStringSync();
      final launcher = _workerMainSource();
      final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
      final backend =
          File('linux/runner/sandbox/sandbox_job_backend.cpp').readAsStringSync();
      final smoke =
          File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
      final jobIo = File('native/worker/job_io.cpp').readAsStringSync();
      final adr =
          File('docs/adr/0003-linux-output-size-limit.md').readAsStringSync();

      test('the Linux output size limit fails closed', () {
        expect(limits, contains('std::int64_t max_output_bytes = 0;'));
        expect(limits, contains('limits.max_output_bytes < 0'));
        expect(launcher, contains('--max-output-bytes'));
        expect(jobIo, contains('kDefaultMaxOutputBytes'));
        expect(sandbox, contains('RLIMIT_FSIZE'));
        expect(sandbox, contains('max_output_bytes is too large for RLIMIT_FSIZE'));
        expect(backend, contains('kExitOutputTooLarge'));
        expect(backend, contains('"output_too_large"'));
        expect(backend, contains('JobOutputLimitBytes(request)'));
        expect(smoke, contains('Pin("output_limit_enforced"'));
        expect(adr, contains('max_output_bytes'));
        expect(adr, contains('output_too_large'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 562', () {
    // original file: ci_lot562_test.dart
    /* Lot 562: Linux CPU deadline contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final job = File('native/worker/job.h').readAsStringSync();
      final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
      final backend =
          File('linux/runner/sandbox/sandbox_job_backend.cpp').readAsStringSync();
      final smoke =
          File('linux/runner/sandbox/sandbox_job_smoke.cpp').readAsStringSync();
      final adr =
          File('docs/adr/0004-linux-cpu-deadline.md').readAsStringSync();

      test('the Linux CPU deadline fails closed', () {
        expect(job, contains('kExitCpuTimeout = 8'));
        expect(sandbox, contains('RLIMIT_CPU'));
        expect(sandbox, contains('cpu_limit.rlim_max = cpu_limit.rlim_cur + 1;'));
        expect(sandbox, contains('cpu_seconds is too large for RLIMIT_CPU'));
        expect(backend, contains('exit_code == 128 + SIGXCPU'));
        expect(backend, contains('kExitCpuTimeout'));
        expect(backend, contains('"cpu_timeout"'));
        expect(smoke, contains('Pin("cpu_timeout_enforced"'));
        expect(smoke, contains('Pin("quick_cpu_not_timeout"'));
        expect(smoke, contains('linux-cpu-timeout-smoke'));
        expect(adr, contains('cpu_seconds'));
        expect(adr, contains('cpu_timeout'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 563', () {
    // original file: ci_lot563_test.dart
    /* Lot 563: Linux sandbox escape probe contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final header = File('linux/runner/sandbox/sandbox.h').readAsStringSync();
      final sandbox = File('linux/runner/sandbox/sandbox.cpp').readAsStringSync();
      final smoke =
          File('linux/runner/sandbox/sandbox_smoke.cpp').readAsStringSync();
      final readme = File('linux/runner/sandbox/README.md').readAsStringSync();

      test('the Linux escape probes fail closed', () {
        expect(header, contains('bool ptrace_blocked = false;'));
        expect(header, contains('bool process_vm_writev_blocked = false;'));
        expect(header, contains('bool symlink_outside_write_blocked = false;'));
        expect(sandbox, contains('kSymlinkOutsideWrite'));
        expect(sandbox, contains('ptrace(PTRACE_TRACEME'));
        expect(sandbox, contains('process_vm_writev(getpid()'));
        expect(sandbox, contains('symlink(context->outside_path.c_str()'));
        expect(sandbox, contains('access(context->outside_path.c_str(), F_OK) != 0'));
        expect(smoke, contains('result.ptrace_blocked'));
        expect(smoke, contains('result.process_vm_writev_blocked'));
        expect(smoke, contains('result.symlink_outside_write_blocked'));
        expect(readme, contains('symlink beneath the workdir'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 564', () {
    // original file: ci_lot564_test.dart
    /* Lot 564: native worker self-test limit contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final launcher = _workerMainSource();

      test('the worker self-test exercises CLI and request limits', () {
        expect(launcher, contains('ParseNonNegative("0", &parsed)'));
        expect(launcher, contains('ParseNonNegative("1048576", &parsed)'));
        expect(launcher, contains('ParseNonNegative("-1", &parsed)'));
        expect(launcher, contains('ParseNonNegative("12x", &parsed)'));
        expect(launcher, contains('ParseNonNegative("", &parsed)'));
        expect(launcher, contains('self_test_request.limits.cpu_seconds = -1;'));
        expect(
            launcher, contains('self_test_request.limits.wall_clock_seconds = -1;'));
        expect(
            launcher, contains('self_test_request.limits.max_output_bytes = -1;'));
        expect(launcher, contains('ValidateJobRequest('));
        expect(launcher, contains('"cli_limits":%s'));
        expect(launcher, contains('"resource_limits":%s'));
        expect(ci, contains('./native_worker_self_test --self-test'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 565', () {
    // original file: ci_lot565_test.dart
    /* Lot 565: macOS native worker callback linkage.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final project =
          File('macos/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      final job = File('native/worker/job.cpp').readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();

      test('the macOS helper links the existing native callback sources', () {
        expect(project, contains('path = ../native/worker/job_callback.cpp;'));
        expect(project, contains('path = ../native/worker/job_io.cpp;'));
        expect(
            project, contains('path = ../native/worker/job_network_callback.cpp;'));
        expect(project, contains('job_callback.cpp in Sources'));
        expect(project, contains('job_io.cpp in Sources'));
        expect(project, contains('job_network_callback.cpp in Sources'));
        expect(project, isNot(contains('sandbox-exec')));
        expect(job, contains('{SandboxBackend::kMacOSAppSandbox, nullptr}'));
        // Lot 596 corrects the stale README sentence: since lot 595 the
        // macOS backend is registered, and the render handler is activated.
        expect(readme,
            contains('production backend is registered during static'));
        expect(readme, contains('render, OCR and image handlers'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 566', () {
    // original file: ci_lot566_test.dart
    /* Lot 566: Mingw portable worker compile contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();

      test('the Mingw job cross-compiles the portable worker contract', () {
        expect(ci, contains('for source in native/worker/main.cpp native/worker/job.cpp'));
        expect(ci, contains('native/worker/job_callback.cpp native/worker/job_io.cpp'));
        expect(ci, contains('native/worker/job_network_callback.cpp; do'));
        expect(ci, contains('x86_64-w64-mingw32-g++ -std=c++17 -Wall -Wextra -DNOMINMAX'));
        expect(ci, contains(r'-c "$source" -o "$object"'));
        expect(readme, contains('compile-only alignment check'));
        expect(readme, contains('register a Windows production backend'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 567', () {
    // original file: ci_lot567_test.dart
    /* Lot 567: Windows portable worker self-test contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final cmake = File('windows/worker/CMakeLists.txt').readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();

      test('the Windows job builds and runs the portable worker self-test', () {
        expect(ci, contains(r'cmake -S windows\worker -B worker-build'));
        expect(ci, contains('--target LestangPdfEditorWorker'));
        expect(ci, contains(r'worker-build\worker\LestangPdfEditorWorker.exe --self-test'));
        expect(cmake, contains('add_executable(LestangPdfEditorWorker'));
        expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/main.cpp'));
        expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job.cpp'));
        expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job_callback.cpp'));
        expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/worker/job_io.cpp'));
        expect(cmake, contains(r'${CMAKE_CURRENT_SOURCE_DIR}/../../native/pdf_crypt/pdf_crypt_native.cpp'));
        // Lot 572 links the existing network handler into this target.
        expect(cmake, contains('native/worker/job_network_callback.cpp'));
        expect(readme, contains('Windows self-test target'));
        expect(readme, contains('No Windows production backend or role handler is registered'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 568', () {
    // original file: ci_lot568_test.dart
    /* Lot 568: fail-closed hostile role handler self-test contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final workerMain = _workerMainSource();
      final readme = File('native/worker/README.md').readAsStringSync();
      final adr = File('docs/adr/0005-windows-worker-self-test.md').readAsStringSync();

      test('the standalone self-test pins hostile role handler refusal', () {
        expect(workerMain, contains('hostile_handlers_absent'));
        expect(workerMain, contains('role_handler_unavailable'));
        expect(workerMain, contains('callbacks_ok'));
        expect(
          ci,
          contains('native/worker/job_callback.cpp native/worker/job_io.cpp'));
        expect(
          readme,
          contains('The standalone self-test also pins that render, OCR and image'));
        expect(ci, contains('ilammy/msvc-dev-cmd@v1'));
        expect(ci, contains('WORKER_DIRECT_MSVC'));
        expect(ci, contains('Build and run the Windows native worker self-test with MSVC directly'));
        expect(ci, contains('cl /nologo /std:c++17 /EHsc /W4 /WX /wd4100'));
        expect(readme, contains('If CMake is unavailable'));
        expect(adr, contains('No production backend or role handler is registered'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 569', () {
    // original file: ci_lot569_test.dart
    /* Lot 569: Linux portable worker self-test contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();

      test('the Linux job compiles and runs the portable worker self-test', () {
        expect(ci, contains('Compile and run the portable native worker self-test'));
        expect(ci, contains('native/worker/main.cpp native/worker/job.cpp'));
        expect(
          ci,
          contains('native/worker/job_callback.cpp native/worker/job_io.cpp'));
        expect(ci, contains('./native_worker_self_test --self-test'));
        expect(
          readme,
          contains('The Linux native CI job also compiles and runs'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 570', () {
    // original file: ci_lot570_test.dart
    /* Lot 570: worker self-test resource limit validation contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final workerMain = _workerMainSource();
      final readme = File('native/worker/README.md').readAsStringSync();

      test('the standalone self-test covers the remaining limit validation', () {
        expect(workerMain, contains('cli_overflow_refused'));
        expect(workerMain, contains('negative_input_refused'));
        expect(workerMain, contains('negative_process_refused'));
        expect(workerMain, contains('low_memory_refused'));
        expect(workerMain, contains('high_memory_refused'));
        expect(workerMain, contains('negative_ram_refused'));
        expect(workerMain, contains('negative_output_refused'));
        expect(readme, contains('CLI overflow'));
        expect(
          readme,
          contains('input size, process count, memory range and total RAM'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 571', () {
    // original file: ci_lot571_test.dart
    /* Lot 571: Windows common resource and measurement smoke contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();

      test('the Windows native job compiles and runs the common resource smoke', () {
        expect(ci, contains('Compile and run the common resource smoke with MSVC'));
        expect(ci, contains('resource_limits_smoke.cpp'));
        expect(ci, contains('resource_limits_smoke.exe'));
        expect(ci, contains('resource-limits-msvc.txt'));
        expect(
          readme,
          contains('The Windows native-msvc job also compiles and runs'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 572', () {
    // original file: ci_lot572_test.dart
    /* Lot 572: native network handler self-test contracts.
       * SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final launcher = _workerMainSource();
      final windows =
          File('windows/worker/CMakeLists.txt').readAsStringSync();
      final network =
          File('native/worker/job_network_callback.cpp').readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();

      test('the portable self-test exercises the network handler', () {
        expect(launcher,
            contains('network_request.role = lestang::sandbox::WorkerRole::kNetwork;'));
        expect(launcher, contains('network_request.limits.max_input_bytes = 3;'));
        expect(launcher, contains('network_request.limits.max_output_bytes = 64;'));
        expect(launcher,
            contains('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'));
        expect(launcher,
            contains('std::remove(network_request.input_path.c_str())'));
        expect(launcher, contains('std::remove(network_request.output_path.c_str())'));
        expect(launcher, contains('"network_handler":%s'));
        expect(network, contains('NetworkHashCallback'));
        expect(network, contains('pdfc_sha256'));
        expect(ci, contains('native/worker/job_network_callback.cpp'));
        expect(ci, contains('native\\worker\\job_network_callback.cpp'));
        expect(windows, contains('native/worker/job_network_callback.cpp'));
        expect(readme, contains('synthetic bounded input and output files'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 573', () {
    // original file: ci_lot573_test.dart
    /* Lot 573: the heartbeat walks on the MacBook, never in the GitHub
       queue. A single launchd clock runs tools/ci/heartbeat_house.sh
       every five minutes: the script proves the local agents and pushes
       the macOS branch itself, then dispatches the Windows and x64
       pings so their proof still runs end to end on the agents of the
       fixed PC. The workflow keeps no schedule, the retired scheduler
       answers no double dispatch, and the probe of the CI keeps
       reading the same branches. The routing, the graph of the eight
       jobs and the timeouts stay untouched.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
      final house = File('tools/ci/heartbeat_house.sh').readAsStringSync();
      final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();

      test('the heartbeat workflow keeps no schedule', () {
        expect(hb, isNot(contains('cron:')));
        expect(hb, isNot(contains('schedule:')));
        expect(hb, contains('workflow_dispatch'));
      });

      test('every ping answers an explicit dispatch only', () {
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'macos' || inputs.target == 'house')"));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'windows' || inputs.target == 'house')"));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'linux-arm64')"));
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'linux-x64' || inputs.target == 'house')"));
      });

      test('the house script owns the single clock of the heartbeat', () {
        expect(house, contains('runner-heartbeat-macos'));
        expect(house, contains('gh auth token'));
        expect(house, contains('Runner.Listener'));
        expect(house, contains('-f target=house'));
        expect(house, contains('-f source=house'));
        expect('gh workflow run'.allMatches(house).length, 1);
        expect(house, isNot(contains('target=all')));
        expect(house, isNot(contains('linux-arm64')));
      });

      test('the retired scheduler answers no double dispatch', () {
        expect(File('tools/ci/heartbeat_scheduler.dart').existsSync(), isFalse);
        expect(File('tools/ci/ping_schedule.dart').existsSync(), isFalse);
        expect(File('tools/ci/ping_interval.dart').existsSync(), isFalse);
        expect(File('test/ci_ping_schedule_test.dart').existsSync(), isFalse);
        expect(hb, isNot(contains('heartbeat_scheduler')));
      });

      test('the docs walk the single launchd clock', () {
        expect(docs, contains('LaunchAgent'));
        expect(docs, contains('StartInterval'));
        expect(docs, contains('heartbeat_house.sh'));
        expect(docs, contains('300'));
      });

      test('the probe keeps its four branches and the graph stays intact', () {
        expect(ci, contains('commits/runner-heartbeat-macos'));
        expect(ci, contains('commits/runner-heartbeat-windows'));
        expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
        expect(ci, contains('commits/runner-heartbeat-linux-x64'));
        expect(ci, contains('-lt 7'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
      });

      test('the branch and ceiling of the lot answer on every push', () {
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-572')));
      });
  });

  group('Lot 574', () {
    // original file: ci_lot574_test.dart
    /* Lot 574: one dispatch per tick and provenance of the heartbeats.
       The house script dispatches a single run with the house target
       ( ping-windows and ping-linux-x64 together ) instead of one
       dispatch per target, and every heartbeat names its origin: the
       commit messages carry the UTC time and the source, the optional
       source input of the dispatch answers manual by default, and the
       local journal writes one line per tick. The routing, the probe,
       the timeouts and the labels stay untouched. Lot 575 aligns the
       pins below: the house target walks the macOS band too and the
       house script stamps its push from house.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
      final house = File('tools/ci/heartbeat_house.sh').readAsStringSync();
      final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();

      test('the tick dispatches a single run with the house target', () {
        expect('gh workflow run'.allMatches(house).length, 1);
        expect(house, contains('-f target=house'));
        expect(house, contains('-f source=house'));
        expect(house, isNot(contains('-f target=windows')));
        expect(house, isNot(contains('-f target=linux-x64')));
      });

      test('the house target walks the three living bands', () {
        expect(
            hb,
            contains("inputs.target == 'windows' || "
                "inputs.target == 'house'"));
        expect(
            hb,
            contains("inputs.target == 'linux-x64' || "
                "inputs.target == 'house'"));
        expect(hb, contains("inputs.target == 'macos' || inputs.target == 'house'"));
        expect(hb, isNot(contains("inputs.target == 'linux-arm64' || inputs.target == 'house'")));
        expect(hb, contains('          - house'));
      });

      test('the source input stays optional with a manual default', () {
        expect(hb, contains('      source:'));
        expect(hb, contains('        default: manual'));
        expect(hb, contains('        required: false'));
        expect(hb, contains('          - manual'));
      });

      test('every heartbeat names its origin next to its time', () {
        expect(r'from ${{ inputs.source }}'.allMatches(hb).length, 4);
        expect(house, contains(r'-m "heartbeat $(date -u +%Y-%m-%dT%H:%M:%SZ) from house"'));
        expect(house, contains('heartbeat house tick'));
      });

      test('the docs walk the provenance of the ticks', () {
        expect(docs, contains('target=house'));
        expect(docs, contains('source=house'));
        expect(docs, contains('Provenance'));
        expect(docs, contains('/tmp/lestang-heartbeat.log'));
      });

      test('the probe and the ceiling of the lot answer on every push', () {
        expect(ci, contains('commits/runner-heartbeat-macos'));
        expect(ci, contains('commits/runner-heartbeat-windows'));
        expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
        expect(ci, contains('commits/runner-heartbeat-linux-x64'));
        expect(ci, contains('-lt 7'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-573')));
      });
  });

  group('Lot 575', () {
    // original file: ci_lot575_test.dart
    /* Lot 575: the house run walks every living band and the LaunchAgent
       lives in the repository. The ping-macos job answers the house
       target, so the Actions page of a tick never shows a disabled
       macOS ping, while the ARM64 band stays out of the house run. The
       tick line of the local journal carries the boot time of the
       machine, every heartbeat commit stamps its origin, and the
       versioned plist with its idempotent installer migrates the clock
       to another Mac with a clone and one command. The routing, the
       probe, the timeouts and the labels stay untouched.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
      final house = File('tools/ci/heartbeat_house.sh').readAsStringSync();
      final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();
      final plist = File('tools/ci/com.lestang.heartbeat.plist').readAsStringSync();
      final installer =
          File('tools/ci/install_heartbeat_launchagent.sh').readAsStringSync();

      test('the house run walks the macOS band too', () {
        expect(
            hb,
            contains("github.event_name == 'workflow_dispatch' && "
                "(inputs.target == 'all' || inputs.target == 'macos' || inputs.target == 'house')"));
        expect(
            hb, contains("inputs.target == 'macos' || inputs.target == 'house'"));
        expect(
            hb,
            isNot(contains(
                "inputs.target == 'linux-arm64' || inputs.target == 'house'")));
      });

      test('the tick line of the journal carries the boot time', () {
        expect(house, contains('heartbeat house tick'));
        expect(house, contains(r'boot $boot_utc'));
        expect(house, contains('kern.boottime'));
        expect(house, contains('boot unknown'));
      });

      test('the house script stamps its push with the house source', () {
        expect(
            house,
            contains(
                r'-m "heartbeat $(date -u +%Y-%m-%dT%H:%M:%SZ) from house"'));
      });

      test('the LaunchAgent lives in the repository', () {
        expect(plist, contains('<string>com.lestang.heartbeat</string>'));
        expect(plist, contains('<key>StartInterval</key>'));
        expect(plist, contains('<integer>300</integer>'));
        expect(plist, contains('<key>RunAtLoad</key>'));
        expect(
            plist,
            contains(
                r'exec bash "$HOME/lestang-outils/tools/ci/heartbeat_house.sh"'));
        expect(plist, contains('/tmp/lestang-heartbeat.log'));
      });

      test('the installer is idempotent and fails loudly on a wrong path', () {
        expect(installer, contains('plutil -lint'));
        expect(installer, contains('launchctl bootout'));
        expect(installer, contains('launchctl bootstrap'));
        expect(installer, contains('expects the clone at ~/lestang-outils'));
      });

      test('the docs walk the tick line and the installer', () {
        expect(docs, contains('install_heartbeat_launchagent.sh'));
        expect(docs, contains('boot 2026-12-23T08:42:10Z'));
        expect(docs, contains('RunAtLoad'));
      });

      test('the probe and the ceiling of the lot answer on every push', () {
        expect(ci, contains('commits/runner-heartbeat-macos'));
        expect(ci, contains('commits/runner-heartbeat-windows'));
        expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
        expect(ci, contains('commits/runner-heartbeat-linux-x64'));
        expect(ci, contains('-lt 7'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-574')));
      });
  });

  group('Lot 576', () {
    // original file: ci_lot576_test.dart
    /* Lot 576: the runners prune their own disks. Every ping of the
       heartbeat drops the diagnostic logs of its own agent that are
       older than fourteen days, so the _diag folder of a runner never
       grows without end. The flutter action keeps exactly one
       self-hosted SDK per agent: after a valid setup, the stale
       stable-* siblings left by a version bump leave the disk. The
       probe, the routing, the graph, the timeouts and the labels
       stay untouched.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final hb = File('.github/workflows/heartbeat.yml').readAsStringSync();
      final flutterAction =
          File('.github/actions/flutter/action.yaml').readAsStringSync();
      final docs = File('docs/HEARTBEAT-CI.md').readAsStringSync();

      test('the action prunes the stale SDKs after a valid setup', () {
        expect(flutterAction, contains('Prune stale self-hosted Flutter SDKs'));
        expect(flutterAction, contains("runner.environment == 'self-hosted'"));
        expect(flutterAction, contains(r"-name 'stable-*' ! -name"));
        expect(
            flutterAction,
            contains(
                r"Get-ChildItem -LiteralPath $parent -Directory -Filter 'stable-*'"));
        expect(
            flutterAction.indexOf('Prune stale self-hosted Flutter SDKs'),
            greaterThan(flutterAction.indexOf('Run setup script')));
        expect(
            flutterAction.indexOf('Save Flutter SDK cache'),
            greaterThan(
                flutterAction.indexOf('Prune stale self-hosted Flutter SDKs')));
      });

      test('every ping prunes the diagnostic logs of its own agent', () {
        expect('Prune the runner diagnostic logs'.allMatches(hb).length, 4);
        expect(hb, contains(r'find "$RUNNER_DIAGPATH" -maxdepth 1 -type f'));
        expect(hb, contains("-name '*.log' -mtime +14 -delete"));
        expect(hb, contains('AddDays(-14)'));
        expect(hb, contains(r'[ -n "$RUNNER_DIAGPATH" ] || exit 0'));
        expect(hb, isNot(contains('-mtime +0')));
      });

      test('the prune steps stay cheap and guarded', () {
        expect(hb, contains('timeout-minutes: 1'));
        expect(flutterAction, contains(r'[ -d "$p" ] || exit 0'));
      });

      test('the docs walk the housekeeping duty of the heartbeat', () {
        expect(docs, contains('RUNNER_DIAGPATH'));
        expect(docs, contains('fourteen days'));
        expect(docs, contains('stable-*'));
      });

      test('the probe and the ceiling of the lot answer on every push', () {
        expect(ci, contains('commits/runner-heartbeat-macos'));
        expect(ci, contains('commits/runner-heartbeat-windows'));
        expect(ci, contains('commits/runner-heartbeat-linux-arm64'));
        expect(ci, contains('commits/runner-heartbeat-linux-x64'));
        expect(ci, contains('-lt 7'));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect(ci, contains("'lot-*'"));
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-575')));
      });
  });

  group('Lot 577', () {
    // original file: ci_lot577_test.dart
    /* Lot 577: the real Linux runner project builds and packages the production
       worker with the Landlock/seccomp adapter. CI executes the network role through
       RunJob and pins fail-closed refusal of a hostile render role.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final cmake = File('linux/runner/CMakeLists.txt').readAsStringSync();
      final adapter =
          File('linux/runner/sandbox/sandbox_job_backend.cpp').readAsStringSync();
      final callbacks = File('native/worker/job_callback.cpp').readAsStringSync();
      final workerReadme = File('native/worker/README.md').readAsStringSync();
      final linuxReadme =
          File('linux/runner/sandbox/README.md').readAsStringSync();
      final adr = File('docs/adr/0006-linux-production-worker.md').readAsStringSync();

      test('the real Linux runner builds and packages the production worker', () {
        expect(cmake, contains('add_executable(LestangPdfEditorWorker'));
        expect(cmake, contains('sandbox/sandbox.cpp'));
        expect(cmake, contains('sandbox/sandbox_job_backend.cpp'));
        expect(cmake, contains('native/worker/job_network_callback.cpp'));
        expect(
            cmake,
            contains(
                r'add_dependencies(${BINARY_NAME} LestangPdfEditorWorker)'));
        expect(
            cmake,
            contains(
                'install(TARGETS LestangPdfEditorWorker RUNTIME DESTINATION "lib")'));
        expect(ci, contains('bundle/lib/LestangPdfEditorWorker'));
        expect(adapter, contains('RegisterJobBackend('));
        expect(adapter, contains('RunLinuxJobBackend'));
      });

      test('CI executes the confined network role and refuses render', () {
        expect(ci, contains('Build and run the Linux production worker CLI'));
        expect(ci, contains('native_worker_production'));
        expect(ci, contains('--role network'));
        expect(ci,
            contains('ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'));
        expect(ci, contains('--role render'));
        expect(ci, contains(r'[ "$render_rc" -ne 3 ]'));
        expect(ci, contains('role_handler_unavailable'));
        expect(ci, contains('linux/runner/sandbox/sandbox_job_backend.cpp'));
      });

      test('hostile role handlers remain absent', () {
        expect(callbacks,
            contains('{lestang::sandbox::WorkerRole::kRender, nullptr}'));
        expect(callbacks, contains('{lestang::sandbox::WorkerRole::kOcr, nullptr}'));
        expect(callbacks,
            contains('{lestang::sandbox::WorkerRole::kImage, nullptr}'));
        expect(workerReadme, contains('Render, OCR and image handlers remain'));
        expect(linuxReadme, contains('no hostile handler is enabled'));
      });

      test('the documentation and ADR record the production boundary', () {
        expect(workerReadme, contains('Linux production worker target (lot 577)'));
        expect(workerReadme, contains('bundle/lib/LestangPdfEditorWorker'));
        expect(linuxReadme, contains('Runner target and packaging (lot 577)'));
        expect(adr, contains('# ADR 0006'));
        expect(adr, contains('Accepted'));
        expect(adr, contains('role_handler_unavailable'));
        expect(adr, contains('RLIMIT_NPROC'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-576')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 578', () {
    // original file: ci_lot578_test.dart
    /* Lot 578: the packaged Linux worker has a native launcher, a Flutter channel,
       a bounded structured result protocol and a real Linux build check. Hostile
       role handlers and every Dart fallback stay disabled.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final cmake = File('linux/runner/CMakeLists.txt').readAsStringSync();
      final app = File('linux/runner/my_application.cc').readAsStringSync();
      final launcher =
          File('linux/runner/worker_launcher.cpp').readAsStringSync();
      final workerMain = _workerMainSource();
      final callbacks = File('native/worker/job_callback.cpp').readAsStringSync();
      final client =
          File('lib/core/os_sandbox/src/linux_worker_client.dart').readAsStringSync();
      final workerReadme = File('native/worker/README.md').readAsStringSync();
      final linuxReadme =
          File('linux/runner/sandbox/README.md').readAsStringSync();
      final architecture = File('docs/ARCHITECTURE-SANDBOX.md').readAsStringSync();
      final adr = File('docs/adr/0007-linux-worker-launcher.md').readAsStringSync();

      test('the runner launches only the packaged worker through a native channel',
          () {
        expect(cmake, contains('"worker_launcher.cpp"'));
        expect(cmake, contains('native/worker/job.cpp'));
        expect(cmake, contains('install(TARGETS LestangPdfEditorWorker'));
        expect(app, contains('fl_method_channel_new'));
        expect(app, contains('"linux_worker"'));
        expect(app, contains('PackagedLinuxWorkerPath'));
        expect(app, contains('RunLinuxWorker'));
        expect(app, contains('extern "C" gpointer LinuxWorkerRunThread'));
        expect(app, contains('reinterpret_cast<GThreadFunc>'));
        expect(app, contains('g_thread_try_new'));
        expect(launcher, contains('execve('));
        expect(launcher, contains('setpgid'));
        expect(launcher, contains('KillProcessGroup'));
        expect(launcher, contains('getenv("TMPDIR")'));
      });

      test('the result protocol and watchdog fail closed', () {
        expect(launcher, contains('worker_unavailable'));
        expect(launcher, contains('worker_result_missing'));
        expect(launcher, contains('worker_result_invalid'));
        expect(launcher, contains('job_timeout'));
        expect(launcher, contains('failure.timed_out = true'));
        expect(launcher, contains('kMaxLinuxWorkerResultBytes'));
        expect(launcher, contains('O_NOFOLLOW'));
        expect(workerMain, contains('--result-json'));
        expect(workerMain, contains('worker_result'));
        expect(workerMain, contains('result_write_failed'));
      });

      test('the Dart client is thin and has no process or in-process fallback', () {
        expect(client, contains("MethodChannel('linux_worker')"));
        expect(client, contains('runLinuxWorker'));
        expect(client, isNot(contains('Process.start')));
        expect(client, isNot(contains('workerPath')));
        expect(client, contains('linux_worker_unavailable'));
      });

      test('CI runs native launcher smokes and the real Flutter Linux build', () {
        expect(ci, contains('Build and run the Linux worker launcher smoke'));
        expect(ci, contains('linux_worker_launcher_smoke'));
        expect(ci, contains('flutter build linux --debug --no-pub'));
        expect(ci, isNot(contains('flutter build linux --debug --no-pub --verbose')));
        expect(ci, contains('ninja-build g++'));
        expect(ci, contains('Install Linux runner build dependencies'));
        expect(ci, contains('packages+=(libgtk-3-dev)'));
        expect(ci, contains('packages+=(pkg-config)'));
        expect(ci, contains('packages+=(libsecret-1-dev)'));
        expect(ci, contains('packages+=(libnotify-dev)'));
        expect(ci, contains('LestangPdfEditorWorker'));
        expect(ci, contains('if: matrix.shard == 0'));
        expect(ci, contains('rm -rf build/linux'));
        expect(ci, contains('df -h .'));
        expect(ci, contains('Use runner temporary storage on Linux'));
        expect(ci, contains(r'TMPDIR=$RUNNER_TEMP/tmp'));
      });

      test('hostile handlers remain absent and the ADR records the boundary', () {
        expect(callbacks,
            contains('{lestang::sandbox::WorkerRole::kRender, nullptr}'));
        expect(callbacks, contains('{lestang::sandbox::WorkerRole::kOcr, nullptr}'));
        expect(callbacks,
            contains('{lestang::sandbox::WorkerRole::kImage, nullptr}'));
        expect(workerReadme, contains('Linux worker launcher (lot 578)'));
        expect(linuxReadme, contains('Runner launcher and Flutter channel (lot 578)'));
        expect(architecture, contains('linux_worker'));
        expect(adr, contains('# ADR 0007'));
        expect(adr, contains('Accepted'));
        expect(adr, contains('RLIMIT_NPROC'));
        expect(adr, contains('role_handler_unavailable'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-578')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 579', () {
    // original file: ci_lot579_test.dart
    /* Lot 579: the WSL band of the PC walks one canonical, versioned and
       idempotent installer. The scattered inventories ( the floor said
       four, the first setup said five, the setup of the eighth said
       eight ) converge on AGENT_COUNT=6 inside an arbitrated VM
       ( .wslconfig memory=20GB swap=8GB ), the units carry the
       anti-OOM doctrine of the 23rd and a fast Restart never saves the
       running job.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final setup = File('tools/ci/setup-wsl-agents.sh').readAsStringSync();
      final floor = File('tools/ci/provision-linux-house.sh').readAsStringSync();
      final heartbeatDoc = File('docs/HEARTBEAT-CI.md').readAsStringSync();
      final adr = File('docs/adr/0008-wsl-band-memory.md').readAsStringSync();

      test('the installer owns the only inventory of the band', () {
        expect(setup, contains('AGENT_COUNT=6'));
        expect(setup, isNot(contains('AGENT_COUNT=8')));
        expect(setup,
            contains('actions.runner.olivier-lestang-lestang-outils.9800X3D-WSL-'));
        expect(setup, contains('9800X3D-WSL-'));
        expect(setup, contains('memory=20GB'));
        expect(setup, contains('swap=8GB'));
        expect(setup, contains('svc.sh install'));
        expect(setup, contains('self-hosted,Linux,X64'));
      });

      test('the units carry the anti-OOM doctrine of the 23rd', () {
        expect(setup, isNot(contains('OOMPolicy'))); // lot 590: the nonexistent directive leaves
        expect(setup, contains('OOMScoreAdjust=-500'));
        expect(setup, contains('Restart=on-failure'));
        expect(setup, contains('RestartSec=10'));
        expect(setup, contains('StartLimitBurst=5'));
        expect(setup, contains('StartLimitIntervalSec=60'));
        expect(setup, contains('After=network-online.target'));
        expect(setup, contains('Wants=network-online.target'));
        expect(setup, isNot(contains('flock -n'))); // lot 590: no second ExecStart=
      });

      test('the installer is idempotent and never cancels a running job', () {
        expect(setup, contains('doctrine already in place, nothing to do'));
        expect(setup, contains('NOT restarted here'));
        expect(setup, contains('a restart cancels the running job'));
        expect(setup, contains('daemon-reload'));
      });

      test('the floor, the doc and the ADR walk behind the installer', () {
        expect(floor, contains('9800X3D-WSL-1..6'));
        expect(floor, isNot(contains('9800X3D-WSL-1..4')));
        expect(floor, contains('setup-wsl-agents.sh'));
        expect(heartbeatDoc, contains('AGENT_COUNT=6'));
        expect(heartbeatDoc, contains('never saves the running job'));
        expect(heartbeatDoc, contains('memory=20GB'));
        expect(adr, contains('# ADR 0008'));
        expect(adr, contains('Accepted'));
        expect(adr, isNot(contains('OOMPolicy'))); // lot 590
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-578')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 583', () {
    // original file: none, the lot walks the CI and the tools folder
    /* Lot 583: the suite answers its own clock. The json file
       reporter rides beside the expanded console of every shard,
       the extractor walks the events into one artifact per shard,
       the static score of tools/ci/test_complexity.py pairs with
       the real durations, and the LPT walk of the next lots reads
       the pair ( none of it gates the run: a red suite keeps its
       durations, a runner without python3 stays silent ).
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final complexity =
          File('tools/ci/test_complexity.py').readAsStringSync();
      final durations =
          File('tools/ci/extract_durations.py').readAsStringSync();

      test('the shard walks the json file reporter beside the expanded console', () {
        expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
        expect(ci, contains(r'--file-reporter json:$RUNNER_TEMP/test-events.json'));
        expect(ci, contains('Run the shard of the suite'));
        expect(ci, contains('tail -40 test.txt'));
      });

      test('the static score prints on the shard 0 and never gates the run', () {
        expect(ci, contains('Print the static complexity of the suite'));
        expect(ci, contains('if: matrix.shard == 0'));
        expect(ci, contains('tools/ci/test_complexity.py'));
        expect(ci, contains('the static score stays silent'));
        expect(ci, contains('continue-on-error: true'));
      });

      test('the durations ride an artifact and never gate the run', () {
        expect(ci, contains('Record the durations of the shard'));
        expect(ci, contains('tools/ci/extract_durations.py'));
        expect(ci, contains(r'"$RUNNER_TEMP/test-events.json" "$RUNNER_TEMP/durations.json"'));
        expect(ci, contains('Upload the durations of the shard'));
        expect(ci, contains(r'name: test-durations-${{ matrix.shard }}'));
        expect(ci, contains('if-no-files-found: ignore'));
        expect(ci, contains('the durations stay silent'));
        expect(ci, contains('the durations extractor refused'));
      });

      test('the static score keeps its weights honest', () {
        expect(complexity, contains('TEST_WEIGHT = 1.0'));
        expect(complexity, contains('WIDGET_WEIGHT = 2.0'));
        expect(complexity, contains('IO_WEIGHT = 1.0'));
        expect(complexity, contains('FFI_WEIGHT = 3.0'));
        expect(complexity, contains('LINE_WEIGHT = 0.01'));
        expect(complexity, contains('dart:io'));
        expect(complexity, contains('DynamicLibrary'));
      });

      test('the extractor walks the events into one clock per file', () {
        expect(durations, contains('testStart'));
        expect(durations, contains('testDone'));
        expect(durations, contains('sum_ms'));
        expect(durations, contains('span_ms'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-582')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 584', () {
    // original file: none, the lot walks the CI, the tools folder
    // and the ADR of the six shards
    /* Lot 584: the six shards walk the committed LPT plan. The
       weights of the plan come from the static score of the lot
       583 ( the durations of a runner depend on the machine that
       answers, the GitHub runner, the WSL band of the PC: the
       plan stays machine independent, the real clocks ride the
       artifacts as the ingredient of the future medians ), the
       artifact of every shard carries the name of its runner in
       environment.json, and a runner without the plan falls back
       on the equal split of the flags of the tool.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final plan = File('tools/ci/shard_plan.json').readAsStringSync();
      final shardPlan =
          File('tools/ci/shard_plan.py').readAsStringSync();

      test('the committed plan covers every test file exactly once', () {
        final json = jsonDecode(plan) as Map<String, dynamic>;
        final keys = json.keys.toList()..sort();
        expect(keys, <String>['0', '1', '2', '3', '4', '5']);
        final walked = <String>[];
        for (final k in keys) {
          walked.addAll((json[k] as List).cast<String>());
        }
        final onDisk = Directory('test')
            .listSync()
            .whereType<File>()
            .map((f) => f.uri.pathSegments.last)
            .where((n) => n.endsWith('.dart'))
            .toList();
        expect(walked..sort(), onDisk..sort());
      });

      test('the runners job walks six shards behind the plan', () {
        expect('linux_shards=[0,1,2,3,4,5]'.allMatches(ci).length, 2);
        expect('linux_total=6'.allMatches(ci).length, 2);
        expect(ci, contains('tools/ci/shard_plan.json'));
        expect(ci, contains('tools/ci/shard_plan.py'));
        expect(ci, contains(r'--total-shards ${{ needs.runners.outputs.linux_total }} --shard-index ${{ matrix.shard }}'));
        expect(ci, contains(r'--file-reporter json:$RUNNER_TEMP/test-events.json'));
      });

      test('the plan walks the LPT of the static score', () {
        expect(shardPlan, contains('DEFAULT_SHARDS = 6'));
        expect(shardPlan, contains('from test_complexity import'));
        expect(shardPlan, contains('--durations'));
        expect(shardPlan, contains('--files-of'));
      });

      test('the environment of the runner rides the artifact', () {
        expect(ci, contains(r'"$RUNNER_TEMP/environment.json"'));
        expect(ci, contains('Record the durations of the shard'));
        expect(ci, contains('Upload the durations of the shard'));
        expect(ci, contains(r'name: test-durations-${{ matrix.shard }}'));
        expect(ci, contains('if-no-files-found: ignore'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-583')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 585', () {
    // original file: none, the lot walks the CI and the ADR of the split
    /* Lot 585: the image core walks its own job. The vendored codecs
       of the lot 528 ate the wall of the native-msvc job ( the serial
       NMake of libjxl, one cl per file of webp, avif and yuv,
       nothing cached ), the light cores keep native-msvc and the
       codecs walk native-msvc-image: the vendored tree rides
       actions/cache keyed on the codec sources and the class of the
       runner ( no restore-keys, the exact key alone answers, a
       partial restore never lies to the guards ), libjxl and libaom
       read Ninja when the machine answers it with the serial NMake
       as the fallback, and webp, avif and yuv read one cl /MP batch
       instead of the file per file loop.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the image core walks its own job beside the light cores', () {
        expect(ci, contains('  native-msvc:'));
        expect(ci, contains('  native-msvc-image:'));
        expect(ci, contains('native-msvc-image.txt'));
        expect(ci, contains('ci-log-msvc-image'));
        expect(ci, contains('msvc image tail of run'));
        expect(ci, contains('Prove the export table of the image core with dumpbin'));
        expect(ci, contains('Compile and run the save policy with MSVC'));
      });

      test('the vendored tree rides the cache behind the guards', () {
        expect(ci, contains(r"key: msvc-image-${{ runner.environment }}-${{ hashFiles('native/image_convert/vendor/**') }}"));
        expect(ci, isNot(contains('restore-keys: msvc-image-')));
        expect(ci, contains('if not exist webp.rsp'));
        expect(ci, contains('if not exist libaom.lib'));
        expect(ci, contains('if not exist avif.rsp'));
        expect(ci, contains('if not exist yuv.rsp'));
        expect(ci, contains(r'if not exist jxl_build\lib\jxl.lib'));
      });

      test('the codecs read the parallel walk', () {
        expect(ci, contains('-G "%VND_GEN%"'));
        expect(ci, contains('--parallel 2 --target jxl'));
        expect(ci, contains('cmake --build aom_build --parallel 2'));
        expect(ci, contains('/MP'));
        expect(ci, contains('@webp-compile.rsp'));
        expect(ci, contains('@avif-compile.rsp'));
        expect(ci, contains('@yuv-compile.rsp'));
        expect(ci, contains('no ninja on the PATH, libaom and libjxl walk the serial NMake'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-584')));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect("vars.CI_WINDOWS != 'false'".allMatches(ci).length, 3);
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 586', () {
    // original file: none, the lot walks the archive report and the
    // clean answers of the analyzer
    /* Lot 586: the ninety-day archive report walks its own workflow.
       The consolidated suite never shrinks on its own: the report
       lists the lot groups older than the threshold, a human
       decides, the tool never deletes anything. The lot answers the
       recommendations of the analyzer too: the pins of the contract
       join their string literals as neighbours, the '+' between two
       literals walks away.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final arc = File('.github/workflows/archive-report.yml').readAsStringSync();
      final tool = File('tools/ci/archive_report.py').readAsStringSync();
      final self = File('test/ci_contract_test.dart').readAsStringSync();

      test('the archive report walks its own weekly workflow', () {
        expect(arc, contains('name: archive-report'));
        expect(arc, contains("'0 6 * * 1'"));
        expect(arc, contains('workflow_dispatch'));
        expect(arc, contains('fetch-depth: 0'));
        expect(arc, contains('archive_report.py --days 90'));
        expect(arc, contains('HEAD:refs/heads/ci-archive-report'));
      });

      test('the report reads the lots, it never deletes anything', () {
        expect(tool, contains('--days'));
        expect(tool, contains(r"group\('Lot "));
        expect(tool, contains('--pretty=format:%as|%s'));
        expect(tool, contains('first arrival'));
        expect(tool, isNot(contains('git rm')));
        expect(tool, isNot(contains('rm -rf')));
        expect(arc, isNot(contains('git rm')));
      });

      test('the analyzer recommendations walk away from the contract', () {
        expect(self, isNot(contains("workflow_dispatch' && \" +")));
        expect(self, isNot(contains("'all' || \" +")));
        expect(self, isNot(contains("'windows' || \" +")));
        expect(self, isNot(contains("'linux-x64' || \" +")));
        expect(self, contains('github.event_name == \'workflow_dispatch\' && "'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-585')));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect("vars.CI_WINDOWS != 'false'".allMatches(ci).length, 3);
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 587', () {
    // original file: none, the lot walks the medians of the real clocks
    /* Lot 587: the artifacts of the durations of the lot 584 walk many
       runs, the median of their real clocks tames the noise of one
       machine on one morning. The report pairs the static score of the
       lot 583 with what every environment actually answered, the plan
       of the shards stays on the static score until a human decides
       the day it walks on the real clocks.
       SPDX-License-Identifier: MIT. */

      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final dr = File('.github/workflows/durations-report.yml').readAsStringSync();
      final tool = File('tools/ci/durations_median.py').readAsStringSync();

      test('the medians walk their own weekly workflow', () {
        expect(dr, contains('name: durations-report'));
        expect(dr, contains("'0 7 * * 1'"));
        expect(dr, contains('workflow_dispatch'));
        expect(dr, contains('actions: read'));
        expect(dr, contains('durations_median.py --inputs runs'));
        expect(dr, contains('HEAD:refs/heads/ci-durations-report'));
      });

      test('the medians read many runs, they never delete anything', () {
        expect(tool, contains('--inputs'));
        expect(tool, contains('environment.json'));
        expect(tool, contains('statistics.median'));
        expect(tool, contains('test_complexity'));
        expect(tool, isNot(contains('git rm')));
        expect(tool, isNot(contains('rm -rf')));
        expect(dr, isNot(contains('git rm')));
      });

      test('the shard keeps recording the runner beside its clock', () {
        expect(ci, contains(r'"runner": "%s"'));
        expect(ci, contains(r'"arch": "%s"'));
        expect(ci, contains('extract_durations.py'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-586')));
        expect('    needs: [changes, runners]\n'.allMatches(ci).length, 9);
        expect("vars.CI_WINDOWS != 'false'".allMatches(ci).length, 3);
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
  });

  group('Lot 588', () {
    /* Lot 588: the pub-cache health walk answers the local caches. The
       guards refuse the repair ( disk, sleep, running pub ), the empty
       files at 0 bytes are detected, the repair is targeted per package
       and never a global cache repair, and the ceiling pin walks to
       311-609. */
    final health = File('tools/ci/pub_cache_health.sh').readAsStringSync();
    final healthDoc = File('docs/PUB-CACHE-HEALTH.md').readAsStringSync();
    final ciYml = File('.github/workflows/ci.yml').readAsStringSync();

    test('the script walks the guards and the detection', () {
      expect(health, contains('df -k'));
      expect(health, contains('pmset -g batt'));
      expect(health, contains('ps aux'));
      expect(health, contains('-size 0'));
      expect(health, contains('--check'));
      expect(health, contains('--repair'));
    });

    test('the repair is targeted and never a global cache repair', () {
      expect(health, contains('sort -u'));
      expect(health, contains('pub get'));
      expect(health, isNot(contains('pub cache repair')));
      expect(healthDoc, contains('targeted'));
      expect(healthDoc, contains('alone repairs NOTHING'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ciYml, contains('311-646'));
      expect(ciYml, isNot(contains('311-587')));
      expect(ciYml.split('    needs: [changes, runners]').length - 1, 9);
    });
  });
  group('Lot 590', () {
    /* Lot 590: the WSL drop-in of the lot 579 walked two directives
       systemd refuses ( the nonexistent OOM policy and a second
       ExecStart= beside the one of svc.sh ), which kept the six
       agents offline at the next boot as a bad-setting. The installer
       writes a drop-in without OOMPolicy and without its own
       ExecStart=, the probe of the CI freshness threshold walks to
       seven minutes, and the ceiling pin walks to 311-609. */
    final setup = File('tools/ci/setup-wsl-agents.sh').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final adr = File('docs/adr/0008-wsl-band-memory.md').readAsStringSync();
    final doc = File('docs/HEARTBEAT-CI.md').readAsStringSync();

    test('the drop-in carries no nonexistent directive and no second ExecStart', () {
      expect(setup, isNot(contains('OOMPolicy')));
      expect(setup, isNot(contains('flock -n')));
      expect(setup, contains('OOMScoreAdjust=-500'));
      expect(setup, contains('Restart=on-failure'));
      expect(setup, contains('StartLimitBurst=5'));
      expect(setup, contains('StartLimitIntervalSec=60'));
      expect(adr, isNot(contains('OOMPolicy')));
      expect(doc, isNot(contains('OOMPolicy')));
    });

    test('the probe freshness threshold walks to seven minutes', () {
      expect(ci, contains('-lt 7'));
      expect(ci, isNot(contains('-lt 15')));
      expect(ci.split('-lt 7').length - 1, 8);
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-588')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 591', () {
    /* Lot 591: the macOS XPC services separate document and network
       workers, supervise the process tree without RLIMIT_NPROC, and
       keep production jobs fail closed until physical validation.
       The ceiling pin walks to 311-609. */
    final project = File('macos/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('the XPC targets and their embedding stay in the project', () {
      expect(project, contains('com.apple.product-type.xpc-service'));
      expect(project, contains('DocumentsXPC.xpc'));
      expect(project, contains('NetworkXPC.xpc'));
      expect(project, contains('dstSubfolderSpec = 16'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-590')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 592', () {
    /* Lot 592: the persistent PowerBox bookmark proof and the external
       network diagnostic join the self-hosted CI path of the macos-build
       job, so the physical evidence lands with every run instead of a
       manual MacBook session. The ceiling pin walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();

    test('CI runs the persistent PowerBox and external network probes', () {
      expect(ci, contains('RUN_XPC_INTEGRATION=1 RUN_XPC_POWERBOX_PERSISTENT=1'
          ' RUN_XPC_EXTERNAL_NETWORK=1 RUN_XPC_PDF_RENDER=1'
          ' bash tools/ci/test_macos_xpc.sh'));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });

    test('the script keeps the probes gated and audited', () {
      expect(script, contains('RUN_XPC_POWERBOX_PERSISTENT'));
      expect(script, contains('RUN_XPC_EXTERNAL_NETWORK'));
      expect(script, contains('XPC_POWERBOX_PERSIST_OK'));
      expect(script, contains('XPC_POWERBOX_PERSISTENT_PROBE_OK'));
      expect(script, contains("assert_not_contains"
          " macos/Runner/DebugProfile.entitlements"
          " 'com.apple.security.network.client'"));
    });

    test('the lot ceiling walks to 311-609', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-591')));
    });
  });

  group('Lot 593', () {
    /* Lot 593: the XPC supervisor owns the per-job resource limits. The
       helper trampoline lowers CPU, address-space and file-size rlimits
       before exec, the resource probe measures each enforcement beneath
       App Sandbox, the supervisor proves the wall clock, and the ceiling
       pin walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final worker = _workerMainSource();
    final service = File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final supervisor = File('macos/XPCCommon/ProcessTreeSupervisor.swift').readAsStringSync();

    test('the worker trampoline and probe carry the resource limits', () {
      expect(worker, contains('--apply-limits'));
      expect(worker, contains('--xpc-resource-probe'));
      expect(worker, contains('RLIMIT_CPU'));
      expect(worker, contains('RLIMIT_AS'));
      expect(worker, contains('RLIMIT_FSIZE'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the service probes the enforced limits and the wall clock', () {
      expect(service, contains('"resource-limits"'));
      expect(service, contains('wall_clock_exceeded'));
      expect(service, contains('resource_probe_cpu'));
      expect(service, contains('--sleep-seconds'));
      expect(service, contains('memory_limit_exceeded'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
    });

    test('the supervisor enforces the per-job memory footprint', () {
      expect(supervisor, contains('memory_limit_exceeded'));
      expect(supervisor, contains('LestangProcessFootprint'));
      expect(supervisor, isNot(contains('RLIMIT_NPROC')));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-592')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 594', () {
    /* Lot 594: the documents role gains its real render handler. The
       pinned precompiled pdfium of the chromium/8244 release rides in
       Contents/Frameworks of the documents service, content-pinned by
       sha256, and the supervised helper renders page one of a committed
       real PDF beneath the per-job limits. This closes the last explicit
       validation gate of ADR 0013; the production backend registration
       stays a separate decision. The ceiling pin walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
    final worker = _workerMainSource();
    final service = File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final appDelegate =
        File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final helper = File('macos/Helper/Helper.entitlements').readAsStringSync();

    test('the worker renders through the pinned pdfium only', () {
      expect(worker, contains('--xpc-pdf-render'));
      expect(worker, contains('libpdfium.dylib'));
      expect(worker, contains('FPDF_RenderPageBitmap'));
      expect(worker, contains('pdfium_backend_unavailable'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the service supervises the render and checks the bitmap', () {
      expect(service, contains('"pdf-render"'));
      expect(service, contains('pdf_render_failed'));
      expect(service, contains('non_white_pixels'));
      expect(service, contains('memoryMiB: 1024'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
    });

    test('the app probe hands the document to the render path', () {
      expect(appDelegate, contains('--xpc-pdf-render'));
      expect(appDelegate, contains('XPC_PDF_RENDER_PROBE_OK'));
      expect(appDelegate, contains('runPdfRender'));
    });

    test('the debug helper carries the audited library exception', () {
      expect(helper, contains('com.apple.security.app-sandbox'));
      expect(helper, contains('com.apple.security.inherit'));
      expect(helper,
          contains('com.apple.security.cs.disable-library-validation'));
      expect(helper, isNot(contains('com.apple.security.network.client')));
      expect(helper, isNot(contains('temporary-exception')));
      expect(script,
          contains('app-sandbox, inherit and the debug library-validation'
              ' exception'));
    });

    test('the script pins the archive and proves the real PDF', () {
      expect(script, contains('pdfium-mac-arm64.tgz'));
      expect(script, contains('chromium%2F8244'));
      expect(
          script,
          contains(
              '507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7'));
      expect(script, contains('pdfium_archive_sha256'));
      expect(script, contains('RUN_XPC_PDF_RENDER'));
      expect(script, contains('XPC_PDF_RENDER_PROBE_OK'));
      expect(script, contains('.xpc-pdfium-install.log'));
      expect(script, contains('test/corpus/pdf-render-probe.pdf'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-593')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 595', () {
    /* Lot 595: the macOS production backend is registered. The worker
       refuses a job unless the supervised XPC context is physically
       present, the documents service implements the production runJob
       protocol with the per-job copy and the lot 593 supervision, and a
       valid production job answers role_handler_unavailable because no
       role handler is registered in this lot. The network route keeps
       its own gate. The ceiling pin walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
    final worker = _workerMainSource();
    final service =
        File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final appDelegate =
        File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final adr =
        File('docs/adr/0013-macos-app-sandbox-backend-gate.md').readAsStringSync();

    test('the worker registers the supervised macOS backend', () {
      expect(worker, contains('RunMacOSJobBackend'));
      expect(worker, contains('SandboxBackend::kMacOSAppSandbox'));
      expect(worker, contains('sandbox_supervision_unverified'));
      expect(worker, contains('XPC_SERVICE_NAME'));
      expect(worker, contains('role_handler_unavailable'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the service runs the production job route', () {
      expect(service, contains('runProductionJob'));
      expect(service, contains('xpc-job-'));
      expect(service, contains('--job-id'));
      expect(service, contains('--result-json'));
      expect(service, contains('macos_app_sandbox'));
      expect(service, contains('Production network jobs remain disabled'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
    });

    test('the probe measures the registered backend refusal', () {
      expect(appDelegate, contains('XPC_PRODUCTION_JOB_DETAIL'));
      expect(appDelegate, contains('role_handler_unavailable'));
      expect(appDelegate, contains('macos_app_sandbox'));
      expect(script, contains('sandbox_supervision_unverified'));
      expect(script, contains('.xpc-production-refusal.log'));
      expect(ci, contains('.xpc-production-refusal.log'));
    });

    test('the ADR records the registration decision', () {
      expect(adr, contains('## Lot 595'));
      expect(adr, contains('sandbox_supervision_unverified'));
      expect(adr, contains('role_handler_unavailable'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-594')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 596', () {
    /* Lot 596: the render role handler is activated behind the supervised
       macOS backend, citing the physical render evidence of lot 594. The
       pinned pdfium still runs only inside the sandboxed helper, the
       production response carries the measured output evidence, OCR and
       image keep the empty-registry refusal and the network production
       route keeps its own gate. The ceiling pin walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
    final worker = _workerMainSource();
    final service =
        File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final appDelegate =
        File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final adr =
        File('docs/adr/0013-macos-app-sandbox-backend-gate.md').readAsStringSync();
    final readme = File('native/worker/README.md').readAsStringSync();

    test('the worker registers the render role handler', () {
      expect(worker, contains('RunRenderJobCallback'));
      expect(worker, contains('RenderPdfPageToBitmap'));
      expect(worker, contains('RegisterJobCallbackHandler'));
      expect(worker, contains('pdfium_unavailable'));
      expect(worker, contains('render_failed'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the service returns the measured output evidence', () {
      expect(service, contains('outputBytes'));
      expect(service, contains('outputBitmapHeader'));
      expect(service, contains('outputWidthPx'));
      expect(service, contains('outputHeightPx'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
    });

    test('the probes prove the render job and the closed roles', () {
      expect(appDelegate, contains('XPC_PRODUCTION_RENDER_OK'));
      expect(appDelegate, contains('XPC_PRODUCTION_RENDER_DETAIL'));
      expect(appDelegate, contains('production-ocr-refusal'));
      expect(appDelegate, contains('role_handler_unavailable'));
      expect(script, contains('XPC_PRODUCTION_RENDER_OK'));
    });

    test('the ADR and the README record the activation', () {
      expect(adr, contains('## Lot 596'));
      expect(adr, contains('pdfium_unavailable'));
      expect(readme, contains('lot 596'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-595')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 597', () {
    /* Lot 597: the native macOS channel route. The macos_worker method
       channel lives in Objective-C++ inside the Runner target, the request
       carries the validated render params and the answer returns the
       bitmap bytes of the supervised job; Dart keeps only a thin
       fail-closed client and no in-process render fallback exists on the
       route. The ceiling pin walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
    final worker = _workerMainSource();
    final jobHeader = File('native/worker/job.h').readAsStringSync();
    final service =
        File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final appDelegate =
        File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final channelHeader =
        File('macos/Runner/XPCWorkerChannel.h').readAsStringSync();
    final channelImpl =
        File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
    final window =
        File('macos/Runner/MainFlutterWindow.swift').readAsStringSync();
    final bridging =
        File('macos/Runner/Runner-Bridging-Header.h').readAsStringSync();
    final project =
        File('macos/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    final adr =
        File('docs/adr/0013-macos-app-sandbox-backend-gate.md').readAsStringSync();
    final readme = File('native/worker/README.md').readAsStringSync();
    final dartClient =
        File('lib/core/os_sandbox/src/macos_worker_client.dart')
            .readAsStringSync();

    test('the worker parses the strict role params', () {
      expect(jobHeader, contains('role_params'));
      expect(worker, contains('ParseRenderJobParams'));
      expect(worker, contains('RenderJobParams'));
      expect(worker, contains('invalid_params'));
      expect(worker, contains('--role-params'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the service passes the params and returns the output bytes', () {
      expect(service, contains('includeOutput'));
      expect(service, contains('outputData'));
      expect(service, contains('--role-params'));
      /* lot 598 walks the message with the annotations key of the tile asks */
      expect(service,
          contains('params accept only page, dpi, scale, annotations and crop.'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
    });

    test('the native channel owns the route end to end', () {
      expect(channelImpl, contains('macos_worker'));
      expect(channelImpl, contains('bookmarkDataWithOptions'));
      expect(channelImpl, contains('NSXPCConnection'));
      expect(channelImpl, contains('channel-render'));
      expect(channelImpl, contains('startAccessingSecurityScopedResource'));
      expect(channelHeader, contains('XPCWorkerChannel'));
      expect(window, contains('XPCWorkerChannel.register(with:'));
      expect(bridging, contains('XPCWorkerChannel.h'));
      expect(project, contains('XPCWorkerChannel.mm in Sources'));
      expect(project, contains('Runner-Bridging-Header.h'));
      expect(project, contains('SWIFT_OBJC_BRIDGING_HEADER = Runner/Runner-Bridging-Header.h;'));
    });

    test('the probes prove the channel route of the Flutter door', () {
      expect(appDelegate, contains('XPC_CHANNEL_RENDER_OK'));
      expect(appDelegate, contains('XPC_CHANNEL_RENDER_DETAIL'));
      expect(appDelegate, contains('channel-render'));
      expect(script, contains('XPC_CHANNEL_RENDER_OK'));
      expect(dartClient, contains("MethodChannel('macos_worker')"));
      expect(dartClient, contains('macos_worker_unavailable'));
      expect(dartClient, contains('MissingPluginException'));
    });

    test('the ADR and the README record the channel route', () {
      expect(adr, contains('## Lot 597'));
      expect(adr, contains('XPC_CHANNEL_RENDER_OK'));
      expect(readme, contains('lot 597'));
      expect(readme, contains('--role-params'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-596')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 598', () {
    /* Lot 598: the tiles of the editor ride the native channel. The
       render asks of PdfRenderClient walk the macos_worker door on
       macOS with the validated page, dpi and annotations params, the
       answer is the bitmap of the supervised job and a refusal of the
       channel never walks the old pool behind it. The ceiling pin
       walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final worker = _workerMainSource();
    final readme = File('native/worker/README.md').readAsStringSync();
    final service =
        File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final channelHeader =
        File('macos/Runner/XPCWorkerChannel.h').readAsStringSync();
    final channelImpl =
        File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
    final appDelegate =
        File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final dartClient =
        File('lib/core/os_sandbox/src/macos_worker_client.dart')
            .readAsStringSync();
    final facade =
        _renderClientSource();
    final ocrWorker = _ocrWorkerMainSource();
    final adr =
        File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
            .readAsStringSync();

    test('the worker core carries the annotations flag', () {
      expect(worker, contains('bool annotations = false;'));
      expect(worker, contains('have_annotations'));
      expect(worker, contains(r'\"annotations\":true'));
      expect(worker, contains('render_params.annotations ? 1 : 0'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the service validates the annotations boolean', () {
      expect(service, contains('key != "annotations"'));
      expect(service, contains('CFBooleanGetTypeID()'));
      expect(service,
          contains('params accept only page, dpi, scale, annotations and crop.'));
      expect(service, contains('annotations accepts only true or false.'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
    });

    test('the native channel forwards the annotations flag', () {
      expect(channelImpl, contains('@"annotations" : @(annotations)'));
      expect(channelImpl, contains('annotations must be a boolean'));
      expect(channelImpl, contains('annotations:(BOOL)annotations'));
      expect(channelHeader, contains('annotations:(BOOL)annotations'));
      expect(appDelegate, contains('annotations: false,'));
    });

    test('the facade routes the tiles through the channel door', () {
      expect(dartClient, contains("'annotations': annotations"));
      expect(dartClient, contains('this.annotations = false,'));
      expect(facade, contains('macos_worker_client.dart'));
      expect(facade, contains('nativeTileRouteFits'));
      expect(facade, contains('nativeTileDpiOf'));
      expect(facade, contains('nativeTileBitmapOk'));
      expect(facade,
          contains('renderPdfPage(MacosWorkerRenderRequest('));
      expect(facade, contains('native tile refused'));
    });

    test('the OCR worker reads the rasters of both routes', () {
      expect(ocrWorker, contains('decodeImage'));
      expect(ocrWorker, isNot(contains('decodeJpg')));
    });

    test('the ADR and the README record the tile route', () {
      expect(adr, contains('## Lot 598'));
      expect(readme, contains('lot 598'));
      expect(readme, contains('`annotations`'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-597')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 599', () {
    /* Lot 599: the opening secret of a password-open document rides the
       native channel. The password never walks the command line, the
       role params JSON or any log: the service writes it into the
       per-job password file, the worker reads it back before the run and
       a wrong secret answers the honest password refusal of pdfium. The
       tiles of the locked documents leave the confined pool, the pool
       keeps the reads. The ceiling pin walks to 311-609. */
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final worker = _workerMainSource();
    final jobHeader = File('native/worker/job.h').readAsStringSync();
    final service =
        File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final channelHeader =
        File('macos/Runner/XPCWorkerChannel.h').readAsStringSync();
    final channelImpl =
        File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
    final appDelegate =
        File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final dartClient =
        File('lib/core/os_sandbox/src/macos_worker_client.dart')
            .readAsStringSync();
    final facade =
        _renderClientSource();
    final adr =
        File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
            .readAsStringSync();
    final readme = File('native/worker/README.md').readAsStringSync();

    test('the worker carries the secret outside the command line', () {
      expect(jobHeader, contains('std::string password;'));
      expect(worker, contains('--password-file'));
      expect(worker, contains('request.password = secret_text;'));
      expect(worker, contains('render_params.password = request.password;'));
      expect(worker, contains('password_refused'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the role params JSON never carries the secret', () {
      expect(worker, contains(r'\"password\":\"secret\"'));
      expect(worker, contains('render_params.password.empty()'));
      expect(service,
          contains('params accept only page, dpi, scale, annotations and crop.'));
      expect(service, isNot(contains('RLIMIT_NPROC')));
    });

    test('the service writes the per-job secret file', () {
      expect(service, contains('password.bin'));
      expect(service, contains('--password-file'));
      expect(service, contains('password must be a string.'));
      expect(service, contains('the password exceeds the accepted size.'));
      expect(service, contains('posixPermissions'));
    });

    test('the native channel forwards the secret of the ask', () {
      expect(channelImpl, contains('password must be a string'));
      expect(channelImpl, contains('mutableRequest[@"password"] = password;'));
      expect(channelImpl, contains('password:(NSString * _Nullable)password'));
      expect(channelHeader, contains('password:(nullable NSString *)password'));
      expect(appDelegate, contains('password: nil'));
    });

    test('the facade rides the secret with every native tile', () {
      expect(dartClient, contains('this.password,'));
      expect(dartClient, contains("if (password != null) map['password'] = password;"));
      expect(facade, contains('password: _passwords[path]'));
      expect(facade, contains('renderPdfPage(MacosWorkerRenderRequest('));
    });

    test('the ADR and the README record the secret route', () {
      expect(adr, contains('## Lot 599'));
      expect(readme, contains('lot 599'));
      expect(readme, contains('--password-file'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-598')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });

    group('Lot 600 CI pins the native structure reads', () {
      final worker = _workerMainSource();
      final jobCpp = File('native/worker/job.cpp').readAsStringSync();
      final jobCallbackCpp =
          File('native/worker/job_callback.cpp').readAsStringSync();
      final models =
          File('macos/XPCCommon/XPCModels.swift').readAsStringSync();
      final service =
          File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
      final channelImpl =
          File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
      final channelHeader =
          File('macos/Runner/XPCWorkerChannel.h').readAsStringSync();
      final appDelegate =
          File('macos/Runner/AppDelegate.swift').readAsStringSync();
      final dartClient =
          File('lib/core/os_sandbox/src/macos_worker_client.dart')
              .readAsStringSync();
      final facade =
          _renderClientSource();
      final adr =
          File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
              .readAsStringSync();
      final adr14 =
          File('docs/adr/0014-macos-pdfium-precompiled-render.md')
              .readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();
      final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
      final fixture =
          File('test/corpus/pdf-render-probe.pdf').readAsStringSync();

      test('the worker core owns the read role end to end', () {
        expect(worker, contains('struct ReadJobParams'));
        expect(worker, contains('ParseReadJobParams'));
        expect(worker, contains('RunReadJobCallback'));
        expect(worker, contains('ReadPdfStructure'));
        expect(worker, contains('FPDFBookmark_GetFirstChild'));
        expect(worker, contains('FPDFLink_Enumerate'));
        expect(worker, contains('read_failed'));
        expect(worker, contains('role must be render, read, ocr, image or network'));
        expect(worker, contains('role params must be a compact JSON object of kind'));
        expect(worker, isNot(contains('RLIMIT_NPROC')));
        expect(jobCpp, contains('role must be render, read, ocr, image or network'));
        expect(jobCpp, contains('*role = lestang::sandbox::WorkerRole::kRead;'));
        expect(jobCallbackCpp, contains('WorkerRole::kRead, nullptr'));
      });

      test('the macOS doors accept the read role', () {
        expect(models, contains('"render", "read", "ocr", "image"'));
        expect(service, contains('params are accepted for render, read and image jobs only.'));
        expect(service, contains('params accept only kind.'));
        expect(service, contains('kind must be outline, links, text, search, docinfo, signatures or pages.'));
        expect(channelImpl, contains('XPCChannelReadDocument'));
        expect(channelImpl, contains('readDocumentAtPath'));
        expect(channelImpl, contains('@"role" : @"read"'));
        expect(channelImpl, contains('kind must be outline, links, text, search, docinfo, signatures or pages'));
        expect(channelHeader, contains('readDocumentAtPath'));
        expect(appDelegate, contains('XPC_CHANNEL_READ_OK'));
        expect(appDelegate, contains('channel-read-outline'));
        expect(appDelegate, contains('channel-read-links'));
      });

      test('the Dart side stays thin over the channel', () {
        expect(dartClient, contains('MacosWorkerReadRequest'));
        expect(dartClient, contains('readPdfStructure'));
        expect(dartClient, contains("if (password != null) map['password'] = password;"));
        expect(facade, contains('nativeReadStructureOf'));
        expect(facade, contains('readPdfStructure(MacosWorkerReadRequest('));
        expect(facade, contains("_readNative(path, 'outline', outlineFromWorker)"));
        expect(facade, contains("_readNative(path, 'links', linksFromWorker)"));
      });

      test('the docs and the CI script record the read lot', () {
        expect(adr, contains('## Lot 600'));
        expect(adr14, contains('Lot 600 opens the structure reads'));
        expect(readme, contains('lot 600'));
        expect(readme, contains('adds the `read` role'));
        expect(script, contains('XPC_CHANNEL_READ_OK'));
      });

      test('the fixture carries a real outline and a real link', () {
        expect(fixture, contains('/Outlines'));
        expect(fixture, contains('/Subtype /Link'));
        expect(fixture, contains('First chapter'));
      });
    });

    group('Lot 601 CI pins the native page text', () {
      final worker = _workerMainSource();
      final service =
          File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
      final channelImpl =
          File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
      final channelHeader =
          File('macos/Runner/XPCWorkerChannel.h').readAsStringSync();
      final appDelegate =
          File('macos/Runner/AppDelegate.swift').readAsStringSync();
      final dartClient =
          File('lib/core/os_sandbox/src/macos_worker_client.dart')
              .readAsStringSync();
      final facade =
          _renderClientSource();
      final adr =
          File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
              .readAsStringSync();
      final adr14 =
          File('docs/adr/0014-macos-pdfium-precompiled-render.md')
              .readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();
      final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
      final fixture =
          File('test/corpus/pdf-render-probe.pdf').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the worker core owns the text read end to end', () {
        expect(worker, contains('FPDFText_LoadPage'));
        expect(worker, contains('FPDFText_GetCharBox'));
        expect(worker, contains('kMaxReadTextChars'));
        expect(worker, contains('JsonEscapeText'));
        expect(worker, contains('text_load_page'));
        expect(worker, contains('text_get_char_box'));
        expect(worker, contains('read_failed'));
        expect(worker, isNot(contains('RLIMIT_NPROC')));
      });

      test('the macOS doors accept the page of the text kind', () {
        expect(service, contains('kind must be outline, links, text, search, docinfo, signatures or pages.'));
        expect(service, contains('params accept only kind, page, query and trusted.'));
        expect(service, contains('page must be an integer between 1 and 10000.'));
        expect(channelImpl, contains('the read kind must be outline, links, text, search, docinfo, signatures or pages'));
        expect(channelImpl, contains('the text kind requires a page between 1 and 10000'));
        expect(channelImpl, contains('params[@"page"]'));
        expect(channelHeader, contains('page:(nullable NSNumber *)page'));
        expect(appDelegate, contains('XPC_CHANNEL_TEXT_OK'));
        expect(appDelegate, contains('channel-read-text'));
        expect(appDelegate, contains('kind: "text", page: 1'));
      });

      test('the Dart side stays thin over the text read', () {
        expect(dartClient, contains('MacosWorkerReadRequest'));
        expect(dartClient, contains("if (page != null) map['page'] = page;"));
        expect(facade, contains('nativeReadTextOf'));
        expect(facade, contains('_readTextNative'));
      });

      test('the docs and the CI script record the text lot', () {
        expect(adr, contains('## Lot 601'));
        expect(adr14, contains('Lot 601 opens the page text'));
        expect(readme, contains('lot 601'));
        expect(readme, contains('widens the `read` role'));
        expect(script, contains('XPC_CHANNEL_TEXT_OK'));
      });

      test('the fixture carries real text', () {
        expect(fixture, contains('/BaseFont /Helvetica'));
        expect(fixture, contains('(Lestang probe text)'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-600')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });
    group('Lot 602 CI pins the native search', () {
      final worker = _workerMainSource();
      final service =
          File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
      final channelImpl =
          File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
      final channelHeader =
          File('macos/Runner/XPCWorkerChannel.h').readAsStringSync();
      final appDelegate =
          File('macos/Runner/AppDelegate.swift').readAsStringSync();
      final dartClient =
          File('lib/core/os_sandbox/src/macos_worker_client.dart')
              .readAsStringSync();
      final facade =
          _renderClientSource();
      final adr =
          File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
              .readAsStringSync();
      final adr14 =
          File('docs/adr/0014-macos-pdfium-precompiled-render.md')
              .readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();
      final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
      final fixture =
          File('test/corpus/pdf-render-probe.pdf').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the worker core owns the search read end to end', () {
        expect(worker, contains('FoldForSearch'));
        expect(worker, contains('FindHits'));
        expect(worker, contains('MergeRects'));
        expect(worker, contains('kMaxSearchHits'));
        expect(worker, contains('ReadPageTextData'));
        expect(worker, contains('Utf8ToUnits'));
        expect(worker, contains('read_failed'));
        expect(worker, isNot(contains('RLIMIT_NPROC')));
      });

      test('the macOS doors accept the query of the search kind', () {
        expect(service, contains('kind must be outline, links, text, search, docinfo, signatures or pages.'));
        expect(service, contains('params accept only kind, page, query and trusted.'));
        expect(service, contains('the search kind requires a query between 1 and 1024.'));
        expect(channelImpl, contains('the read kind must be outline, links, text, search, docinfo, signatures or pages'));
        expect(channelImpl, contains('the search kind requires a query between 1 and 1024'));
        expect(channelImpl, contains('params[@"query"]'));
        expect(channelHeader, contains('query:(nullable NSString *)query'));
        expect(appDelegate, contains('XPC_CHANNEL_SEARCH_OK'));
        expect(appDelegate, contains('channel-read-search'));
        expect(appDelegate, contains('kind: "search", page: nil, query: "Lestang"'));
      });

      test('the Dart side stays thin over the search read', () {
        expect(dartClient, contains('MacosWorkerReadRequest'));
        expect(dartClient, contains("if (query != null) map['query'] = query;"));
        expect(facade, contains('nativeSearchOf'));
        expect(facade, contains('_searchNative'));
      });

      test('the docs and the CI script record the search lot', () {
        expect(adr, contains('## Lot 602'));
        expect(adr14, contains('Lot 602 opens the search'));
        expect(readme, contains('lot 602'));
        expect(readme, contains('widens the `read` role'));
        expect(script, contains('XPC_CHANNEL_SEARCH_OK'));
      });

      test('the fixture carries the probe word twice', () {
        expect(fixture, contains('(A second Lestang line)'));
        expect(fixture, contains('(Lestang probe text)'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-601')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });

    group('Lot 603 CI pins the native trust scan', () {
      final worker = _workerMainSource();
      final service =
          File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
      final channelImpl =
          File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
      final appDelegate =
          File('macos/Runner/AppDelegate.swift').readAsStringSync();
      final dartClient =
          File('lib/core/os_sandbox/src/macos_worker_client.dart')
              .readAsStringSync();
      final facade =
          _renderClientSource();
      final cryptCore =
          _pdfCryptNativeSource();
      final cryptHeader =
          File('native/pdf_crypt/pdf_crypt_native.h').readAsStringSync();
      final adr =
          File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
              .readAsStringSync();
      final adr14 =
          File('docs/adr/0014-macos-pdfium-precompiled-render.md')
              .readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();
      final cryptReadme = File('native/pdf_crypt/README.md').readAsStringSync();
      final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
      final fixture =
          File('test/corpus/pdf-render-probe.pdf').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the worker core owns the trust scan end to end', () {
        expect(worker, contains('InfoFieldText'));
        expect(worker, contains('PdfSkeletonOf'));
        expect(worker, contains('DocInfoJsonBody'));
        expect(worker, contains('ReadTrustScanWindow'));
        expect(worker, contains('docinfo_scan_ok'));
        expect(worker, isNot(contains('RLIMIT_NPROC')));
      });

      test('the crypt core answers the inflate export', () {
        expect(cryptCore, contains('pdfc_inflate'));
        expect(cryptHeader, contains('pdfc_inflate'));
      });

      test('the macOS doors accept the docinfo kind', () {
        expect(service, contains('kind must be outline, links, text, search, docinfo, signatures or pages.'));
        expect(service, contains('params accept only kind, page, query and trusted.'));
        expect(channelImpl, contains('the read kind must be outline, links, text, search, docinfo, signatures or pages'));
        expect(channelImpl, contains('answer[@"info"]'));
        expect(appDelegate, contains('XPC_CHANNEL_DOCINFO_OK'));
        expect(appDelegate, contains('channel-read-docinfo'));
        expect(appDelegate, contains('kind: "docinfo", page: nil, query: nil'));
      });

      test('the Dart side stays thin over the trust scan', () {
        expect(dartClient, contains('final Map<String, dynamic>? info;'));
        expect(facade, contains('nativeDocInfoOf'));
        expect(facade, contains('_docInfoNative'));
      });

      test('the docs and the CI script record the trust scan lot', () {
        expect(adr, contains('## Lot 603'));
        expect(adr14, contains('Lot 603 opens the trust scan'));
        expect(readme, contains('Lot 603'));
        expect(cryptReadme, contains('pdfc_inflate'));
        expect(script, contains('XPC_CHANNEL_DOCINFO_OK'));
      });

      test('the fixture carries the Info dictionary', () {
        expect(fixture, contains('/Title (Lestang probe)'));
        expect(fixture, contains('/Producer (Lestang worker)'));
        expect(fixture, contains('/Info 10 0 R'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-604')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });

    group('Lot 604 CI pins the native signature core', () {
      final worker = _workerMainSource();
      final cryptCore =
          _pdfCryptNativeSource();
      final cryptHeader =
          File('native/pdf_crypt/pdf_crypt_native.h').readAsStringSync();
      final smoke =
          File('native/pdf_crypt/pdf_crypt_smoke.cpp').readAsStringSync();
      final twin =
          File('test/pdf_signature_test.dart').readAsStringSync();
      final lotsTest =
          File('test/pdf_crypt_lots_test.dart').readAsStringSync();
      final generator =
          File('tools/ci/sig_vector_gen.py').readAsStringSync();
      final adr =
          File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
              .readAsStringSync();
      final adr14 =
          File('docs/adr/0014-macos-pdfium-precompiled-render.md')
              .readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();
      final cryptReadme = File('native/pdf_crypt/README.md').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the worker core owns the signature walk end to end', () {
        expect(worker, contains('DerReadAt'));
        expect(worker, contains('X509Parse'));
        expect(worker, contains('CmsParse'));
        expect(worker, contains('SignatureVerifyOf'));
        expect(worker, contains('signature_scan_ok'));
        expect(worker, isNot(contains('RLIMIT_NPROC')));
      });

      test('the crypt core answers the RSA door', () {
        expect(cryptCore, contains('RsaMontMul'));
        expect(cryptCore, contains('pdfc_rsa_verify'));
        expect(cryptHeader, contains('pdfc_rsa_verify'));
        expect(smoke, contains('testRsaVerify'));
        expect(smoke, contains('the 2048-bit vector verifies'));
      });

      test('the Dart twin walks the same parity vectors', () {
        expect(twin, contains('the lot 604 parity vectors answer the same verdicts'));
        expect(twin, contains('CN=Lestang Leaf'));
        expect(twin, contains('hex.decode'));
        expect(lotsTest, contains('the header still publishes the 36 exports of the core'));
      });

      test('the docs and the generator record the signature lot', () {
        expect(adr, contains('## Lot 604'));
        expect(adr14, contains('Lot 604 asks no new pdfium symbol'));
        expect(readme, contains('Lot 604'));
        expect(cryptReadme, contains('pdfc_rsa_verify'));
        expect(generator, contains('Lot 604'));
        expect(generator, contains('sig_vector_gen'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-604')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });

    group('Lot 605 CI pins the native signature route', () {
      final worker = _workerMainSource();
      final service =
          File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
      final channelImpl =
          File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
      final appDelegate =
          File('macos/Runner/AppDelegate.swift').readAsStringSync();
      final dartClient =
          File('lib/core/os_sandbox/src/macos_worker_client.dart')
              .readAsStringSync();
      final facade =
          _renderClientSource();
      final twin =
          File('test/pdf_signature_test.dart').readAsStringSync();
      final misc = File('test/misc_lots_test.dart').readAsStringSync();
      final adr =
          File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
              .readAsStringSync();
      final adr14 =
          File('docs/adr/0014-macos-pdfium-precompiled-render.md')
              .readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();
      final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
      final generator = File('tools/ci/sig_vector_gen.py').readAsStringSync();
      final fixture =
          File('test/corpus/pdf-render-probe.pdf').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the worker core owns the raw signature walk', () {
        expect(worker, contains('ReadRawSignatures'));
        expect(worker, contains('kMaxSigDicts'));
        expect(worker, contains('read_params_signatures_ok'));
        // Lot 605: the scan keeps the document open until the walk
        // answers, the tail of the read closes the library exactly
        // once, a double close killed the probe of the first run.
        expect(worker, contains('closes the library exactly once'));
        expect(worker, isNot(contains('RLIMIT_NPROC')));
      });

      test('the macOS doors accept the signatures kind', () {
        expect(service, contains('kind must be outline, links, text, search, docinfo, signatures or pages.'));
        expect(service, contains('params accept only kind, page, query and trusted.'));
        expect(channelImpl, contains('the read kind must be outline, links, text, search, docinfo, signatures or pages'));
        expect(channelImpl, contains('answer[@"signatures"]'));
        expect(appDelegate, contains('XPC_CHANNEL_SIGNATURES_OK'));
        expect(appDelegate, contains('channel-read-signatures'));
      });

      test('the Dart side stays thin over the signature route', () {
        expect(dartClient, contains('final List<String>? trusted;'));
        expect(facade, contains('nativeSignaturesOf'));
        expect(facade, contains('_signaturesNative'));
      });

      test('the twins and the docs record the signature route', () {
        expect(twin, contains('the lot 605 route reads the raw signatures'));
        expect(misc, contains("group('Lot 605'"));
        expect(adr, contains('## Lot 605'));
        expect(adr14, contains('Lot 605 asks no new pdfium symbol'));
        expect(readme, contains('Lot 605'));
        expect(script, contains('XPC_CHANNEL_SIGNATURES_OK'));
        expect(generator, contains('Lot 605'));
      });

      test('the fixture carries the signed Sig dictionary', () {
        expect(fixture, contains('/Type /Sig'));
        expect(fixture, contains('/ByteRange'));
        expect(fixture, contains('/Contents <'));
        expect(fixture, contains('/Info 10 0 R'));
      });

      test('the honest CLI refusals answer through the result file', () {
        // Lot 605: the first probe run answered a bare result_missing:
        // the doubled comma of the trusted params walked the worker
        // into a CLI refusal that wrote no result file. The template
        // owns the comma now and every CLI refusal writes the honest
        // structured result.
        expect(service, contains('trustedJson = "\\"trusted\\":[" +'));
        expect(service, isNot(contains('trustedJson = ",\\"trusted')));
        expect(worker, isNot(contains('return EmitRefusal(request, result);')));
        expect(worker,
            contains('return EmitRefusal(request, result, result_json_path);'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-604')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });

    group('Lot 606 CI pins the native image route', () {
      final worker = _workerMainSource();
      final codec =
          File('native/image_convert/internal/imgc_codec.cpp')
              .readAsStringSync();
      final service =
          File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
      final appDelegate =
          File('macos/Runner/AppDelegate.swift').readAsStringSync();
      final pbxproj =
          File('macos/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
      final adr =
          File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
              .readAsStringSync();
      final readme = File('native/worker/README.md').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the image core rides the build behind capability macros', () {
        expect(codec, contains('#ifndef IMGC_WITH_WEBP'));
        expect(codec, contains('#if IMGC_WITH_JXL'));
        expect(pbxproj, contains('IMGC_WITH_WEBP=0'));
        expect(pbxproj, contains('imgc_resample.cpp'));
        expect(pbxproj, contains('image_convert.cpp'));
      });

      test('the worker owns the image role parser and handler', () {
        expect(worker, contains('ParseImageJobParams'));
        expect(worker, contains('RunImageJobCallback'));
        expect(worker, contains('image_params_ok'));
        expect(worker, contains('image_scan_ok'));
        expect(worker,
            contains('role params must be a compact JSON object of format, '));
        expect(worker, contains('quality and maxSide'));
        expect(worker, isNot(contains('RLIMIT_NPROC')));
      });

      test('the service and the probe accept the image role', () {
        expect(service,
            contains('params are accepted for render, read and image jobs only.'));
        expect(service,
            contains('params accept only format, quality and maxSide.'));
        expect(service,
            contains('the image role accepts only the jpeg or png format.'));
        expect(service, contains('outputImageHeader'));
        expect(appDelegate, contains('XPC_IMAGE_CONVERT_OK'));
        expect(appDelegate, contains('production-image'));
      });

      test('the docs and the script record the image lot', () {
        expect(adr, contains('## Lot 606'));
        expect(readme, contains('Lot 606'));
        expect(script, contains('XPC_IMAGE_CONVERT_OK'));
        expect(script, contains('image-convert-fixture.png'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-605')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });

    group('Lot 607 pins the pixel grid of the chrome', () {
      final snap = File('lib/core/pixel_snap.dart').readAsStringSync();
      final numerals = File('lib/core/numerals.dart').readAsStringSync();
      final style = File('lib/core/style.dart').readAsStringSync();
      final badge =
          File('lib/pdf_editor/ui/shared/ink_badge.dart').readAsStringSync();
      final thumbs =
          File('lib/pdf_editor/ui/rail/thumbnails_panel.dart')
              .readAsStringSync();
      final viewer =
          File('lib/pdf_editor/ui/viewer/pdf_viewer.dart').readAsStringSync() +
              File('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart')
                  .readAsStringSync();
      final rendered =
          File('lib/pdf_editor/ui/viewer/rendered_page.dart')
              .readAsStringSync();
      final ribbonCat =
          File('lib/pdf_editor/ui/ribbon/ribbon_category_widget.dart')
              .readAsStringSync();
      final snapTest = File('test/pixel_snap_test.dart').readAsStringSync();
      final adr = File('docs/adr/0015-text-rendering.md').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the shared module, its tests and its ADR exist', () {
        expect(snap, contains('double snapPx'));
        expect(snap, contains('double hairlineOf'));
        expect(snapTest, contains('snappedInkHeight'));
        expect(snapTest, contains('a whole physical pixel'));
        expect(adr, contains('the chrome walks the physical pixel grid'));
      });

      test('the Latin family walks the platform, the dead module left', () {
        expect(numerals,
            contains("String? get kLatinFont => Platform.isWindows ? 'Segoe UI' : null;"));
        expect(numerals, isNot(contains('const String kLatinFont')));
        expect(File('lib/core/font_settings.dart').existsSync(), isFalse);
        expect(style, contains('snappedInkHeight'));
        expect(style, contains('snapPx(size * scale, dprOf(context))'));
      });

      test('no naked ink height walks outside the two modules', () {
        final offenders = <String>[];
        for (final f in Directory('lib').listSync(recursive: true)) {
          if (f is! File || !f.path.endsWith('.dart')) continue;
          final path = f.path.replaceAll('\\', '/');
          if (path.endsWith('core/style.dart') ||
              path.endsWith('core/pixel_snap.dart')) {
            continue;
          }
          if (f.readAsStringSync().contains('height: kInkCenteredHeight')) {
            offenders.add(path);
          }
        }
        expect(offenders, isEmpty,
            reason: 'the ink-centred line walks snappedInkHeight only');
      });

      test('the chrome sites read the module', () {
        expect(badge, contains('snappedInkHeight'));
        expect(badge, contains('snapPx(height, dprOf(context))'));
        expect(thumbs, contains('snapPx'));
        expect(viewer, contains('_hSeat'));
        expect(rendered, contains('dprOf(context)'));
        expect(ribbonCat, contains('snappedInkHeight'));
      });

      test('the page rasters keep a whole physical pixel origin', () {
        expect(snap, contains('class PhysicalPixelSnap'));
        expect(snap, contains('localToGlobal(Offset.zero)'));
        expect(snap, contains('void applyPaintTransform'));
        expect(snap, contains('bool hitTest('));
        expect(viewer, contains('_pagePixelSeat('));
        expect(viewer, contains('Border _pageBorder(BuildContext context)'));
        expect(viewer, contains('width: hairlineOf(dprOf(context))'));
        expect(viewer, contains('controller: _horizontal'));
        expect(viewer, contains('controller: _vertical'));
        expect(snapTest, contains('nested scroll boundaries'));
        expect(snapTest, contains('the origin follows layout changes'));
      });

      test('the icon ladder of the editor chrome survives alone', () {
        final offenders = <String>[];
        for (final f in Directory('lib/pdf_editor/ui').listSync(recursive: true)) {
          if (f is! File || !f.path.endsWith('.dart')) continue;
          final s = f.readAsStringSync();
          if (s.contains('size: 14,') || s.contains('size: 15,') ||
              s.contains('size: 17,') || s.contains('size: 18,') ||
              s.contains('size: 22,') || s.contains('size: 28,') ||
              s.contains('width: 1.5)')) {
            offenders.add(f.path.replaceAll('\\', '/'));
          }
        }
        expect(offenders, isEmpty,
            reason: 'the ladder walks 16 / 20 / 24 / 32, no orphan size');
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-606')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });

    group('Lot 608 pins the physical tile ask', () {
      final rendered =
          File('lib/pdf_editor/ui/viewer/rendered_page.dart')
              .readAsStringSync();
      final viewer =
          File('lib/pdf_editor/ui/viewer/pdf_viewer.dart').readAsStringSync() +
              File('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart')
                  .readAsStringSync();
      final grid =
          File('lib/pdf_editor/ui/viewer/pixel_grid_debug.dart')
              .readAsStringSync();
      final askTest = File('test/render_ask_test.dart').readAsStringSync();
      final adr =
          File('docs/adr/0016-tile-physical-resolution.md')
              .readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the ask walks the physical resolution, never the zoom alone', () {
        expect(rendered, contains('String tileCacheKey'));
        expect(rendered, contains('widget.scale * dpr'));
        expect(
            rendered,
            isNot(contains(
                'renderJpeg(widget.path, widget.page, widget.scale')));
        expect(askTest, contains('never serves the stale density'));
      });

      test('a change of monitor resets the ask', () {
        expect(rendered, contains('didChangeDependencies'));
        expect(rendered, contains('_askedDpr'));
      });

      test('the debug pixel grid rides behind its compile flag', () {
        expect(grid, contains('kPixelGridDebug'));
        expect(grid, contains('bool.fromEnvironment'));
        expect(viewer, contains('if (kPixelGridDebug)'));
        expect(askTest, contains('pixelGridBands'));
      });

      test('the ADR of the physical ask exists', () {
        expect(adr, contains('the tile ask walks the physical resolution'));
        expect(adr, contains('two windows, two dprs, two keys'));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-607')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });

    group('Lot 609 pins the visible raw road', () {
      final rendered =
          File('lib/pdf_editor/ui/viewer/rendered_page.dart')
              .readAsStringSync();
      final viewer =
          File('lib/pdf_editor/ui/viewer/pdf_viewer.dart').readAsStringSync() +
              File('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart')
                  .readAsStringSync();
      final screen = _screenSource();
      final profile = File('lib/core/machine_profile.dart')
          .readAsStringSync();
      final protocol = File('lib/render_worker/pdf_worker_protocol.dart')
          .readAsStringSync();
      final facade = _renderClientSource();
      final workerMain = _pdfWorkerMainSource();
      final macosClient =
          File('lib/core/os_sandbox/src/macos_worker_client.dart')
              .readAsStringSync();
      final imageMain = File('lib/core/os_sandbox/image_worker_main.dart')
          .readAsStringSync();
      final imageProtocol =
          File('lib/core/os_sandbox/image_worker_protocol.dart')
              .readAsStringSync();
      final probe = File('lib/pdf_editor/ocr/ocr_probe.dart')
          .readAsStringSync();
      final channel = File('macos/Runner/XPCWorkerChannel.mm')
          .readAsStringSync();
      final service = File('macos/XPCCommon/XPCWorkerService.swift')
          .readAsStringSync();
      final native = _workerMainSource();
      final appDelegate = File('macos/Runner/AppDelegate.swift')
          .readAsStringSync();
      final xpcScript = File('tools/ci/test_macos_xpc.sh')
          .readAsStringSync();
      final adr = File('docs/adr/0017-visible-area-raw-rendering.md')
          .readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();

      test('the stage renders the visible area in raw crops', () {
        expect(rendered, contains('const double kVisibleCellW = 1280.0;'));
        expect(rendered, contains('const double kVisibleCellH = 720.0;'));
        expect(rendered, contains('class PhysicalTileGrid'));
        expect(rendered, contains('Set<(int, int)> visibleCellsOf'));
        expect(rendered, contains('Rect cellRectOf'));
        expect(rendered, contains('fit: BoxFit.none'));
        expect(rendered, contains('filterQuality: FilterQuality.none'));
        expect(rendered, contains('scale: grid.dpr'));
        expect(facade, contains('v.toString()'));
        expect(facade, contains(r'|$invert|$scale|$c|$annotations'));
        expect(facade, isNot(contains('(scale * 1000).round()')));
        expect(rendered, contains('List<double>? cropPtsOf'));
        expect(rendered, contains('renderRaw(widget.path'));
        expect(rendered, contains('visible ask '));
        expect(rendered, contains('visible done '));
        expect(rendered, contains('void _failCell('));
        expect(screen, contains('VisiblePage('));
        expect(screen, contains('onStageVisible:'));
        expect(screen, contains('_stageVisible'));
        expect(viewer,
            contains('void Function(Map<int, Rect> visible)? onStageVisible'));
        expect(viewer, contains('_reportGeometry'));
        expect(adr, contains('the stage renders the visible area in raw crops'));
      });

      test('the zoom ceiling walks to 1000 percent', () {
        expect(viewer, contains('const double kZoomMaxPercent = 1000.0;'));
        expect(viewer,
            isNot(contains('const double kZoomMaxPercent = 400.0;')));
      });

      test('the callers own their fit, no ceiling rides the protocol', () {
        expect(profile, contains('double overviewScaleOf'));
        expect(profile, contains('kOverviewTilePixels = 4 * 1024 * 1024'));
        expect(protocol, isNot(contains('kGiantTilePixels')));
        expect(protocol, isNot(contains('kMaxAnswerPixels')));
        expect(facade, contains('bool nativeBgraTileOk'));
        expect(facade, isNot(contains('bgraFromBmp24')));
        expect(workerMain, contains('clamp(1, 16384)'));
        expect(probe, contains('kOcrRasterPixels'));
        expect(probe, contains('overviewScaleOf'));
        expect(adr, contains('the callers own their fit'));
        expect(adr, contains('the wall of 16384 pixels per side stays'));
      });

      test('no pixel ceiling walks the lib anymore', () {
        final offenders = <String>[];
        for (final f in Directory('lib').listSync(recursive: true)) {
          if (f is! File || !f.path.endsWith('.dart')) continue;
          final s = f.readAsStringSync();
          if (s.contains('kGiantTilePixels') ||
              s.contains('kMaxAnswerPixels')) {
            offenders.add(f.path.replaceAll('\\', '/'));
          }
        }
        expect(offenders, isEmpty,
            reason: 'the ceilings of the lot 232 left with the whole-page '
                'JPEG road they guarded ( ADR 0017 )');
      });

      test('the image worker reduces instead of refusing', () {
        expect(imageProtocol, contains('List<int> imageWorkerFitDims'));
        expect(imageProtocol, contains('final bool reduced;'));
        expect(imageMain, contains('imageWorkerFitDims('));
        expect(imageMain, contains("'reduced': reduced"));
        expect(imageMain, contains('mode: imgcResizeFitBox'));
        expect(adr, contains('budget stays the eviction trigger'));
      });

      test('the macOS channel carries the crop to the sandboxed worker', () {
        expect(macosClient, contains('final List<double>? crop;'));
        expect(channel, contains('XPCChannelCropIsValid'));
        expect(channel, contains('crop must be four numbers'));
        expect(channel, contains('renderParams[@"crop"] = crop;'));
        expect(service, contains('crop must be four numbers.'));
        expect(service, contains('cropParts'));
        expect(native, contains('bool has_crop = false;'));
        expect(native, contains('render_params.crop[0]'));
        expect(native, contains('render_params.scale'));
        expect(native, contains('crop_budget'));
        expect(macosClient, contains('final double? scale;'));
        expect(channel, contains('scale:(double)scale'));
        expect(native, contains('FPDF_RenderPageBitmapWithMatrix'));
        expect(service, contains('key != "scale"'));
        expect(service, contains('scale requires a crop.'));
        expect(channel, contains('scale requires a crop'));
        expect(native, contains('parsed.has_scale && !parsed.has_crop'));
        expect(appDelegate, contains('scale: 150.0 / 72.0'));
        expect(appDelegate, contains('XPC_CHANNEL_CROP_RENDER_OK'));
        expect(xpcScript, contains("'XPC_CHANNEL_CROP_RENDER_OK'"));
      });

      test('the CI graph and the lot ceiling stay intact', () {
        expect(ci, contains('311-646'));
        expect(ci, isNot(contains('311-608')));
        expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      });
    });
  });

  group('Lot 610', () {
    /* Lot 610: the energy saver modes walk out ( ADR 0018 ). The
       switch, the mode-eco preference and the low battery floor
       leave the code, the budgets decide by the tier alone and the
       dpiScale field leaves with them: every render walks the
       density the caller asks. The pins keep the removal honest:
       no probe, no key and no factor survives, and the ceiling pin
       walks to 311-646. */
    final power = File('lib/core/power.dart').readAsStringSync();
    final machineProfile =
        File('lib/core/machine_profile.dart').readAsStringSync();
    final pool =
        _renderClientSource();
    final settings =
        File('lib/features/tools/settings.dart').readAsStringSync();
    final machinePanel =
        File('lib/features/tools/machine_panel.dart').readAsStringSync();
    final screen = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
    final l10nEn = File('lib/core/l10n_gen/en.dart').readAsStringSync();
    final arbEn = File('lib/pdf_editor/l10n/en.arb').readAsStringSync();
    final adr18 = File(
            'docs/adr/0018-removal-of-energy-saver-modes.md')
        .readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('the energy saver leaves no probe and no preference', () {
      expect(power, isNot(contains('mode-eco')));
      expect(power, isNot(contains('energySaverOn')));
      expect(power, isNot(contains('lowBatteryEco')));
      expect(power, isNot(contains('kLowBatteryEcoPercent')));
      expect(settings, isNot(contains('kEnergySaverPref')));
      expect(machinePanel, isNot(contains('energySaverOn')));
    });

    test('the budgets decide by the tier alone', () {
      expect(machineProfile, contains('the tier alone decides'));
      expect(machineProfile, isNot(contains('dpiScale')));
      expect(machineProfile, contains('double overviewScaleOf('));
    });

    test('the pool renders the scale it is asked', () {
      expect(pool, isNot(contains('renderScaleFactor')));
      expect(pool, isNot(contains('dpiScale')));
      expect(pool, contains('int nativeTileDpiOf(double scale) {'));
      expect(screen, isNot(contains('lighten')));
      expect(screen, contains('renderScaleFactor: 1.0,'));
    });

    test('the four l10n keys leave both layers', () {
      expect(l10nEn, isNot(contains('perf-eco')));
      expect(l10nEn, isNot(contains('machine-eco-on')));
      expect(arbEn, isNot(contains('perf-eco')));
      expect(arbEn, isNot(contains('machine-eco-on')));
      expect(settings, isNot(contains('perf-eco')));
      expect(machinePanel, isNot(contains('perf-eco')));
    });

    test('the ADR records the decision', () {
      expect(adr18, contains('the energy saver modes walk out'));
      expect(adr18, contains('decides by the tier alone'));
      expect(adr18, contains('dpiScale field leaves the budgets'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-609')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 611 CI pins the native open and the pool retirement', () {
    final worker = _workerMainSource();
    final service =
        File('macos/XPCCommon/XPCWorkerService.swift').readAsStringSync();
    final channelImpl =
        File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
    final appDelegate =
        File('macos/Runner/AppDelegate.swift').readAsStringSync();
    final dartClient =
        File('lib/core/os_sandbox/src/macos_worker_client.dart')
            .readAsStringSync();
    final facade =
        _renderClientSource();
    final adr = File('docs/adr/0013-macos-app-sandbox-backend-gate.md')
        .readAsStringSync();
    final readme = File('native/worker/README.md').readAsStringSync();
    final sandboxReadme =
        File('lib/core/os_sandbox/README.md').readAsStringSync();
    final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the worker core owns the pages kind end to end', () {
      expect(worker, contains('kMaxOpenPages'));
      expect(worker, contains('CryptCheckPasswordOf'));
      expect(worker, contains('read_params_pages_ok'));
      expect(worker, contains('docinfo_password_report_ok'));
      expect(worker, contains('the page sizes stay inside the accepted'));
      expect(worker, isNot(contains('RLIMIT_NPROC')));
    });

    test('the macOS doors accept the open ask', () {
      expect(service, contains('kind must be outline, links, text, search, docinfo, signatures or pages.'));
      expect(channelImpl, contains('the read kind must be outline, links, text, search, docinfo, signatures or pages'));
      expect(channelImpl, contains('kind must be outline, links, text, search, docinfo, signatures or pages'));
      expect(channelImpl, contains('answer[@"pages"]'));
      expect(channelImpl, contains('answer[@"sizes"]'));
      expect(channelImpl, contains('answer[@"crypt"]'));
      expect(appDelegate, contains('XPC_CHANNEL_PAGES_OK'));
      expect(appDelegate, contains('channel-read-pages'));
    });

    test('the Dart facade opens through the native door', () {
      expect(dartClient, contains("'pages' ( the open ask of"));
      expect(facade, contains('nativeOpenDocOf'));
      expect(facade, contains('_openNative(path,'));
      expect(facade, contains("kind: 'pages'"));
      expect(facade, contains(
          "r.errorCode == 'password_refused' ? 'password' : 'broken'"));
      expect(facade, contains('macOS owns no shard any more'));
      expect(facade, contains('PdfRenderClient._(const [])'));
      expect(facade, contains('_nativeRaw?.workerCount ?? 2'));
      expect(facade, contains('client._nativeSweepBase!'));
      expect(facade, contains(
          "throw StateError('the macOS client owns no worker process')"));
    });

    test('the docs and the CI script record the open lot', () {
      expect(adr, contains('## Lot 611'));
      expect(readme, contains('Lot 611 lands the open ask'));
      expect(readme, contains('the confined pool leaves macOS entirely'));
      expect(sandboxReadme, contains(
          'les workers image, OCR et reseau le gardent'));
      expect(script, contains('XPC_CHANNEL_PAGES_OK'));
      expect(pubspec, contains('1.7.27+328'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 612 CI pins the Dart crypt retirement', () {
    final primitives = File('lib/features/pdf_crypt/infrastructure/crypt_primitives.dart').readAsStringSync();
    final native = File('lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart').readAsStringSync() +
        File('lib/features/pdf_crypt/infrastructure/crypt_native_session.dart').readAsStringSync();
    final domain = File('lib/features/pdf_crypt/domain/pdf_crypt.dart').readAsStringSync() +
        File('lib/features/pdf_crypt/domain/src/pdf_crypt_parser.dart').readAsStringSync();
    final stream = File('lib/features/pdf_crypt/domain/src/stream_crypt.dart').readAsStringSync();
    final barrel = File('lib/features/pdf_crypt/pdf_crypt.dart').readAsStringSync();
    final verify = File('lib/features/pdf_signature/verify_encrypted.dart').readAsStringSync();
    final worker = _pdfWorkerMainSource();
    final smoke = File('native/pdf_crypt/pdf_crypt_smoke.cpp').readAsStringSync();
    final adr = File('docs/adr/0019-removal-of-the-dart-crypt-twins.md').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the twins left the lib and the checkout', () {
      expect(File('lib/features/pdf_crypt/infrastructure/crypt_primitives_dart.dart').existsSync(), isFalse);
      expect(File('lib/features/pdf_crypt/domain/src/aes.dart').existsSync(), isFalse);
      expect(File('lib/features/pdf_crypt/domain/src/rc4.dart').existsSync(), isFalse);
      expect(File('lib/features/pdf_crypt/domain/src/gcm.dart').existsSync(), isFalse);
      expect(domain, isNot(contains('checkPasswordOfDart')));
      expect(domain, isNot(contains('validateUserPasswordDart')));
      expect(domain, isNot(contains('permsOfDart')));
      expect(domain, isNot(contains('hash2B')));
      expect(stream, isNot(contains('decryptPdfBytesDart')));
      expect(stream, isNot(contains('objectKeyOf')));
      expect(stream, isNot(contains('decryptStreamWithKey')));
      expect(stream, isNot(contains('decryptStreamAuto')));
      expect(stream, isNot(contains('cryptDebugCompare')));
      expect(stream, isNot(contains('NativePdfPass')));
      expect(barrel, isNot(contains('gcm.dart')));
      expect(barrel, isNot(contains('src/aes.dart')));
      expect(barrel, isNot(contains('src/rc4.dart')));
    });

    test('one interface, the core alone, honest refusals', () {
      expect(primitives, contains('the native crypt core is not available: the crypt primitives are refused'));
      expect(stream, contains('the native crypt core is not available: the decrypted copy is refused'));
      expect(domain, contains('the native crypt core is not available: the password check is refused'));
      expect(domain, contains('the native crypt core is not available: the permissions proof is refused'));
      expect(native, contains('attachCryptCoreLibrary'));
      expect(native, contains('nativeCryptPrimitives'));
      expect(verify, contains('viaCore'));
      expect(verify, contains('the object key of algorithm 3.1 never crosses'));
      expect(worker, contains('wait for the crypt session'));
    });

    test('the smoke oracle keeps the retired vectors', () {
      expect(smoke, contains('testObjectKey'));
      expect(smoke, contains('testObjectDecoy'));
      expect(smoke, contains('testSession'));
      expect(smoke, contains('testWholeFile'));
    });

    test('the docs record the retirement', () {
      expect(adr, contains('Lot 612'));
      expect(adr, contains('The Dart cryptography twins leave the repository'));
      expect(pubspec, contains('1.7.27+328'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });

  group('Lot 614 CI pins the deferred first ask of the visible grid', () {
    final rendered =
        File('lib/pdf_editor/ui/viewer/rendered_page.dart').readAsStringSync();
    final viewerState =
        File('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart').readAsStringSync();
    final impl = File('lib/pdf_editor/screen_impl.dart').readAsStringSync();
    final suite = File('test/visible_page_test.dart').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the first ask of a page walks after the mount', () {
      expect(rendered, contains('_ready = true;'));
      expect(rendered, contains('_reconcile(notify: false);'));
      expect(rendered, contains('if (!_ready || dpr == null) return;'));
      expect(rendered, contains('_failCell(k, generation,'));
      expect(rendered, contains('cell.failed = true;'));
      expect(rendered, contains("pdfViewLog('visible "));
      expect(rendered, contains('the zoom answered white tiles and white pages'));
    });

    test('the viewer owns the key of the open document', () {
      expect(impl, contains("key: ValueKey(_doc?.path ?? '')"));
      /* lot 609: the viewer publishes the map of the window in its
         own post-frame, the parent registers its callback before
         the children mount: the seats of a new document always
         read the rect of their own window */
      expect(viewerState, contains('_reportGeometry();'));
    });

    test('the suite walks the ask after the frame', () {
      expect(suite, contains('implements PdfRenderClient'));
      expect(suite, contains('the first ask walks after the frame'));
      expect(suite, contains('the window that moves asks the cells'));
    });

    test('the committed plan of the shards owns the suite', () {
      final plan = File('tools/ci/shard_plan.json').readAsStringSync();
      expect(plan, contains('visible_page_test.dart'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });

  group('Lot 615 CI pins the crop wall of the worker', () {
    final workerMain =
        File('lib/render_worker/pdf_worker_main.dart').readAsStringSync();
    final rendered =
        File('lib/pdf_editor/ui/viewer/rendered_page.dart').readAsStringSync();
    final ask = File('test/render_ask_test.dart').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the wall of the worker reads the crop the ask names', () {
      expect(workerMain, contains('double cropWallOf('));
      expect(workerMain, contains('16384 / cropW'));
      expect(workerMain,
          contains('final vs = cropWallOf(scale, pts[2], pts[3]);'));
      expect(workerMain, isNot(contains('16384 / dispW')));
      expect(workerMain, isNot(contains('16384 / dispH')));
    });

    test('the suite walks the wall of the crop asks', () {
      expect(ask, contains('cropWallOf'));
      expect(ask, contains('an honest ask of a giant page keeps its scale'));
    });

    test('the seat refuses a short answer instead of fitting it', () {
      expect(rendered, contains('mismatch want='));
      expect(rendered, contains('t.width != tile.width'));
      expect(rendered, contains('t.height != tile.height'));
      expect(rendered,
          contains('t.pixels.length != tile.width * tile.height * 4'));
      expect(rendered, contains('fit: BoxFit.none'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });


  group('Lot 616 CI pins the doubled wall of the 8K screens', () {
    final workerMain =
        File('lib/render_worker/pdf_worker_main.dart').readAsStringSync();
    final workerStitched = _pdfWorkerMainSource();
    final adr = File('docs/adr/0017-visible-area-raw-rendering.md')
        .readAsStringSync();
    final ask = File('test/render_ask_test.dart').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the wall of the raster walks to 16384 pixels a side', () {
      expect(workerMain, contains('16384 / cropW'));
      expect(workerMain, isNot(contains('8192 / cropW')));
      expect(workerMain, contains('Lot 616: the wall doubles'));
      expect(workerStitched, contains('clamp(1, 16384)'));
      expect(workerStitched, isNot(contains('clamp(1, 8192)')));
    });

    test('the docs and the suite record the doubled wall', () {
      expect(adr, contains('## Lot 616: the wall doubles for the 8K screens'));
      expect(adr, contains('the wall of 16384 pixels per side stays'));
      expect(ask, contains('the wall doubles for the 8K screens ( lot 616 )'));
      expect(pubspec, contains('1.7.27+328'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
    });
  });


  group('Lot 617 CI pins the opset 17 switchover of the OCR models', () {
    final assets = File('lib/pdf_editor/ocr/ocr_assets.dart').readAsStringSync();
    final ops =
        File('lib/pdf_editor/ocr/ocr_worker_operations.dart').readAsStringSync();
    final bench =
        File('lib/pdf_editor/ocr/ocr_bench_probe.dart').readAsStringSync();
    final benchTest = File('test/pdf_ocr_bench_test.dart').readAsStringSync();
    final adr =
        File('docs/adr/0020-windows-ml-ocr.md').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the dead variants left the pins and the package', () {
      expect(assets, isNot(contains('ppocrv6_small_det_fp16_io16.onnx')));
      expect(assets, isNot(contains('ppocrv6_small_rec_fp16_io16.onnx')));
      expect(assets, isNot(contains('_int8')));
      expect(assets, contains('Lot 617: the io16 diagnostic control assets'));
      expect(assets, contains(
          'c711182b824cfd29cda72d6372e5fc3c5500de05d4fbbba56f9566a5f8b4319a'));
    });

    test('the benchmark keeps io32 and squeeze alone', () {
      expect(ops, isNot(contains('ocrBenchmarkFp16Io16')));
      expect(bench,
          contains("requestedGpuVariant == 'squeeze' ? 'squeeze' : 'io32'"));
      expect(benchTest,
          contains('the removed'));
      expect(adr,
          contains('## Lot 617: the opset 17 switchover and the FP16 verdicts'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });


  group('Lot 618 CI pins the dml capability check of the probe', () {
    final probe =
        File('native/pdf_ocr/pdf_ocr_winml_probe.cpp').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the capability check queries the DirectML device', () {
      expect(probe, contains('--dml-capability-check'));
      expect(probe, contains('CheckDmlCapabilities'));
      expect(probe, contains('DML_FEATURE_TENSOR_DATA_TYPE_SUPPORT'));
      expect(probe, contains('DML_FEATURE_FEATURE_LEVELS'));
      expect(probe, contains('dml_capability_check='));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });

  group('Lot 619 CI pins the auto-discovery of the crypt test core', () {
    final dart = File(
            'lib/features/pdf_crypt/infrastructure/crypt_primitives_native.dart')
        .readAsStringSync();
    final script = File('tools/build_pdfc_test_lib.ps1').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the resolution walks PDFC_LIB, the linked core, then build', () {
      expect(dart, contains('bool _processCarriesCore()'));
      expect(dart,
          contains("lookupFunction<_HashC, _HashD>('pdfc_md5')"));
      expect(dart, contains('String? _localTestCorePath()'));
      expect(dart, contains(r'build/libpdfc.$ext'));
      expect(dart, contains("io.Platform.environment['PDFC_LIB']"));
    });

    test('a stale local library is refused, never run against', () {
      expect(dart, contains('modified.isAfter(built)'));
      expect(dart, contains("io.Directory('native/pdf_crypt')"));
      expect(dart, contains('lib.absolute.path'));
    });

    test('the versioned build script and the lot ceiling stay intact', () {
      expect(script, contains('auto-discovery of'));
      expect(script, contains('vcvars64.bat'));
      expect(script, contains('cl /nologo /O1 /LD'));
      expect(script, contains('/Fe:build\\libpdfc.dll'));
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(pubspec, contains('1.7.27+328'));
    });
  });

  group('Lot 620 CI pins the native layout module and its assets', () {
    final header =
        File('native/pdf_ocr/pdf_ocr_layout.h').readAsStringSync();
    final core =
        File('native/pdf_ocr/pdf_ocr_layout.cpp').readAsStringSync();
    final ffi =
        File('native/pdf_ocr/pdf_ocr_layout_ex.cpp').readAsStringSync();
    final smoke =
        File('native/pdf_ocr/pdf_ocr_layout_smoke.cpp').readAsStringSync();
    final ort = File('lib/pdf_editor/ocr/ocr_ort.dart').readAsStringSync();
    final assets =
        File('lib/pdf_editor/ocr/ocr_assets.dart').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the native core owns the layout geometry', () {
      expect(header, contains('typedef int (*PdfoLayoutFn)'));
      expect(core, contains('int preprocessRgb('));
      expect(core, contains('int parseBoxes('));
      expect(core, contains('int planBands('));
      expect(ffi, contains('pdfo_layout_last_error'));
      expect(smoke, contains('layout smoke: OK'));
      expect(ci, contains('pdf_ocr_layout_smoke.cpp'));
      expect(ci, contains('./pdfo_layout_smoke'));
      expect(ci, contains('./pdfo_layout_san'));
      expect(ci, contains('pdfo_layout_parse_boxes'));
    });

    test('the Dart bridge keeps the multi input session and the pins', () {
      expect(ort, contains('class OrtModelInputBuffer'));
      expect(ort, contains('List<OrtTensor> runMulti('));
      expect(assets, contains('ocrLayoutFile'));
      expect(assets, contains('assets/ocr/ppdoclayout_s.onnx'));
      expect(assets, contains('ocrLayoutConfigFile'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-619')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });


  group('Lot 639 CI pins the pdfrx 3.9.0 upgrade', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('pdfrx stays an exact pin at 3.9.0 in pubspec and lock', () {
      expect(pubspec, contains('pdfrx: 3.9.0'));
      expect(lock, contains('version: "3.9.0"'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-645')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });


  group('Lot 640 CI pins the printing 6.0.0 upgrade', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('printing stays on the 6.0.0 major in pubspec and lock', () {
      expect(pubspec, contains('printing: ^6.0.0'));
      expect(lock, contains('version: "6.0.0"'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-645')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });


  group('Lot 641 CI pins the lockfile-only dependency updates', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('pubspec constraints stay unchanged, the pdfrx and printing pins hold', () {
      expect(pubspec, contains('sqlite3: ^3.0.0'));
      expect(pubspec, contains('http: ^1.2.0'));
      expect(pubspec, contains('pdf: ^3.10.0'));
      expect(pubspec, contains('image: ^4.2.0'));
      expect(pubspec, contains('printing: ^6.0.0'));
      expect(pubspec, contains('pdfrx: 3.9.0'));
    });

    test('the lockfile carries the updated versions and keeps the pins', () {
      expect(lock, contains('version: "3.9.5"')); // sqlite3
      expect(lock, contains('version: "2.1.7"')); // path_provider
      expect(lock, contains('version: "1.7.0"')); // http
      expect(lock, contains('version: "0.4.2"')); // screen_retriever
      expect(lock, contains('version: "0.7.2"')); // window_manager
      expect(lock, contains('version: "3.14.0"')); // pdf
      expect(lock, contains('version: "2.6.0"')); // flutter_svg
      expect(lock, contains('version: "4.13.1"')); // image stays
      expect(lock, contains('version: "6.0.0"')); // printing
      expect(lock, contains('version: "3.9.0"')); // pdfrx exact pin
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-645')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });


  group('Lot 642 CI pins the xml 7.2.0 lockfile update', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('pdf keeps its xml range and the dependency pins hold', () {
      expect(pubspec, contains('pdf: ^3.10.0'));
      expect(pubspec, contains('pdfrx: 3.9.0'));
      expect(pubspec, contains('printing: ^6.0.0'));
      expect(pubspec, contains('image: ^4.2.0'));
    });

    test('the lockfile carries xml 7.2.0 and keeps the other pins', () {
      final xmlEntry = RegExp(r'\n  xml:\n([\s\S]*?)(?=\n  [a-z]|\nsdks:)')
          .firstMatch(lock)![1];
      expect(xmlEntry, contains('version: "7.2.0"'));
      expect(lock, contains('version: "3.9.0"')); // pdfrx exact pin stays
      expect(lock, contains('version: "6.0.0"')); // printing stays
      expect(lock, contains('version: "4.13.1"')); // image stays
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-645')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });

  group('Lot 643 CI pins the Flutter 3.50.4 SDK', () {
    final fvm = File('.fvmrc').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the Flutter SDK has one version file', () {
      expect(fvm, contains('"flutter": "3.50.4"'));
      expect(ci.contains('flutter-version: 3.50.4'), isFalse);
      expect('flutter-version-file: .fvmrc'.allMatches(ci).length, 4);
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-645')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });

  group('Lot 644 CI pins the physical page pixel grid', () {
    final snap = File('lib/core/pixel_snap.dart').readAsStringSync();
    final rendered = File('lib/pdf_editor/ui/viewer/rendered_page.dart')
        .readAsStringSync();
    final viewer = File('lib/pdf_editor/ui/viewer/pdf_viewer_state.dart')
        .readAsStringSync();
    final facade = File('lib/render_worker/pdf_render_facade.dart')
        .readAsStringSync();
    final channel = File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
    final service = File('macos/XPCCommon/XPCWorkerService.swift')
        .readAsStringSync();
    final core = File('native/worker/main/core.inc').readAsStringSync();
    final apple = File('native/worker/main/render_apple.inc')
        .readAsStringSync();
    final portableCore = File('native/common/pdf_render_core.h')
        .readAsStringSync();
    final portableContract = File('native/common/pdf_render_contract.h')
        .readAsStringSync();
    final selfTest = File('native/worker/main/self_test.inc')
        .readAsStringSync();
    final appDelegate = File('macos/Runner/AppDelegate.swift')
        .readAsStringSync();
    final adr = File('docs/adr/0017-visible-area-raw-rendering.md')
        .readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('the page origin, paint and hit test share one correction', () {
      expect(snap, contains('class PhysicalPixelSnap'));
      expect(snap, contains('localToGlobal(Offset.zero)'));
      expect(snap, contains('Deliberately non-const'));
      expect(snap, contains('context.paintChild(child!, offset + _correction);'));
      expect(snap, contains('transform.translate(_correction.dx, _correction.dy, 0.0);'));
      expect(snap, contains('result.addWithPaintOffset('));
      expect(viewer, contains('repaint: <Listenable>[_horizontal, _vertical]'));
    });

    test('the physical tiles refuse every resampling mismatch', () {
      expect(rendered, contains('class PhysicalTileGrid'));
      expect(rendered, contains('fit: BoxFit.none'));
      expect(rendered, contains('filterQuality: FilterQuality.none'));
      expect(rendered, contains('t.width != tile.width'));
      expect(rendered, contains('t.height != tile.height'));
      expect(rendered, contains('t.pixels.length != tile.width * tile.height * 4'));
    });

    test('the native crop keeps its exact scale and integer origin', () {
      expect(facade, contains('scale: scale, annotations: annotations'));
      expect(channel, contains('scale requires a crop'));
      expect(service, contains('scale requires a crop.'));
      expect(core, contains('if (parsed.has_scale && !parsed.has_crop) return false;'));
      expect(apple, contains('core.RenderTile(document, request, &result)'));
      expect(portableCore, contains('FPDF_RenderPageBitmapWithMatrix'));
      expect(portableContract, contains('static_cast<float>(-crop.x)'));
      expect(selfTest, contains('params_scale_ok'));
      expect(selfTest, contains('params_scale_refused'));
      expect(appDelegate, contains('scale: 0'));
      expect(appDelegate, contains('scale: 150.0 / 72.0'));
      expect(adr, contains('**CI validated; captures pending.**'));
    });

    test('the CI graph and the lot ceiling stay intact', () {
      expect(ci, contains('311-646'));
      expect(ci, isNot(contains('311-645')));
      expect(ci.split('    needs: [changes, runners]').length - 1, 9);
      expect(pubspec, contains('1.7.27+328'));
    });
  });


  group('Lot 645 CI pins the portable native BGRA tile', () {
    final contract = File('native/common/pdf_render_contract.h')
        .readAsStringSync();
    final core = File('native/common/pdf_render_core.h').readAsStringSync();
    final apple = File('native/worker/main/render_apple.inc')
        .readAsStringSync();
    final client = _renderClientSource();
    final channel = File('macos/Runner/XPCWorkerChannel.mm').readAsStringSync();
    final service = File('macos/XPCCommon/XPCWorkerService.swift')
        .readAsStringSync();
    final appDelegate = File('macos/Runner/AppDelegate.swift')
        .readAsStringSync();
    final workerHandle = File('lib/render_worker/pdf_worker_handle.dart')
        .readAsStringSync();
    final protocol = File('lib/render_worker/pdf_worker_protocol.dart')
        .readAsStringSync();
    final rendered = File('lib/pdf_editor/ui/viewer/rendered_page.dart')
        .readAsStringSync();
    final script = File('tools/ci/test_macos_xpc.sh').readAsStringSync();
    final lock = File('pubspec.lock').readAsStringSync();
    final smoke = File('native/common/pdf_render_contract_smoke.cpp')
        .readAsStringSync();

    test('every desktop backend pins the same PDFium release', () {
      expect(contract, contains('kPortablePdfiumVersion = "chromium/8244"'));
      expect(script, contains('chromium%2F8244'));
      expect(
          script,
          contains(
              '507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7'));
      expect(
          RegExp(r'pdfium_dart:[\s\S]*?version: "0\.4\.6"')
              .hasMatch(lock),
          isTrue);
      expect(
          RegExp(r'pdfium_flutter:[\s\S]*?version: "0\.4\.5"')
              .hasMatch(lock),
          isTrue);
      expect(smoke, contains('PdfiumVersionsAlign("chromium/8244"'));
    });

    test('the C++ producer writes packed top-down BGRA and its sidecar', () {
      expect(contract, contains('constexpr int kBytesPerPixel = 4;'));
      expect(contract, contains('constexpr int kPdfiumBitmapBgra = 4;'));
      expect(contract, contains('CopyBgraToPackedTopDown'));
      expect(core, contains('FPDFBitmap_CreateEx'));
      expect(core, contains('buffer != pixels'));
      expect(core, contains('ValidateTileBuffer'));
      expect(apple, contains('core.RenderTile(document, request, &result)'));
      expect(apple, contains('WriteBgraSidecar'));
      expect(apple, contains(r'\"format\":\"bgra8888\"'));
      expect(apple, contains(r'\"orientation\":\"top-down\"'));
    });

    test('the service and channel refuse and relay every mismatch', () {
      expect(service, contains('expectsBgraCrop'));
      expect(service, contains('outputURL.path + ".json"'));
      expect(service, contains('invalid_bgra_metadata'));
      expect(service, contains('outputData.count == expectedBytes'));
      expect(service, contains('expectedBytes <= 32 * 1024 * 1024'));
      expect(channel, contains('33554432'));
      expect(channel, contains('@"outputPixelFormat"'));
      expect(channel, contains('@"outputOrientation"'));
      expect(channel, contains('@"outputStrideBytes"'));
      expect(appDelegate, contains('== 90000'));
      expect(appDelegate, contains('== 600'));
      expect(appDelegate, contains('cropAlphaOk'));
    });

    test('Dart validates and paints the bytes without converting them', () {
      expect(client, contains('bool nativeBgraTileOk'));
      expect(client, isNot(contains('bgraFromBmp24')));
      expect(workerHandle, contains("'stride': tile.stride"));
      expect(workerHandle, contains("'format': 'bgra8888'"));
      expect(workerHandle, contains("'orientation': 'top-down'"));
      expect(protocol, contains('int get stride => width * 4;'));
      expect(rendered, contains('rowBytes: t.stride'));
    });
  });

  group('Lot 645 portable core and real PDFium parity', () {
    final contract = File('native/common/pdf_render_contract.h')
        .readAsStringSync();
    final core = File('native/common/pdf_render_core.h').readAsStringSync();
    final platform = File('native/common/pdf_render_platform.h')
        .readAsStringSync();
    final cApi = File('native/common/pdf_render_c_api.cpp').readAsStringSync();
    final cApiInternal = File('native/common/pdf_render_c_api_internal.h')
        .readAsStringSync();
    final coreSmoke = File('native/common/pdf_render_core_smoke.cpp')
        .readAsStringSync();
    final pdfiumSmoke = File('native/common/pdf_render_pdfium_smoke.cpp')
        .readAsStringSync();
    final fixture = File('test/corpus/pdf-render-quadrants.pdf')
        .readAsStringSync();
    final linuxScript = File('tools/ci/test_pdf_render_core.sh')
        .readAsStringSync();
    final windowsScript = File('tools/ci/test_pdf_render_core.ps1')
        .readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final workerHandle = File('lib/render_worker/pdf_worker_handle.dart')
        .readAsStringSync();
    final workerMain = File('lib/render_worker/pdf_worker_main.dart')
        .readAsStringSync();
    final native = File('lib/render_worker/pdf_render_native.dart')
        .readAsStringSync();
    final linuxCMake = File('linux/runner/CMakeLists.txt').readAsStringSync();
    final windowsCMake =
        File('windows/runner/CMakeLists.txt').readAsStringSync();

    test('one C++ core owns geometry, rotation and direct BGRA rendering', () {
      final worker = _workerMainSource();
      expect(File('native/worker/main.cpp').readAsStringSync(),
          contains('../common/pdf_render_core.h'));
      expect(worker, contains('int RenderPdfCropPortable('));
      expect(worker, contains('return RenderPdfCropPortable('));
      expect(worker, contains('core.RenderTile(document, request, &result)'));
      expect(worker, contains('WriteBgraSidecar(output_path, result.descriptor)'));
      expect(core, contains('class PdfiumCore'));
      expect(core, contains('MakeRenderMatrix'));
      expect(core, contains('DisplayPageSize'));
      expect(core, contains('FPDF_RenderPageBitmapWithMatrix'));
      expect(core, contains('const PdfiumRectF clipping'));
      expect(core, contains('&matrix, &clipping'));
      expect(core, contains('kPdfiumBitmapBgra'));
      expect(core, contains('buffer != pixels'));
      expect(core, contains('ValidateTileBuffer'));
      expect(platform, contains('LoadLibraryW'));
      expect(platform, contains('dlopen'));
      expect(platform, contains('DefaultPdfiumLibraryPath'));
    });

    test('UTF-8 filesystem paths compile as both C++17 and C++20', () {
      expect(platform,
          contains('inline std::filesystem::path FilesystemPathFromUtf8'));
      expect(platform, contains('#if defined(__cpp_char8_t)'));
      expect(platform, contains('std::filesystem::path(converted)'));
      expect(platform, contains('return std::filesystem::u8path(utf8);'));
      expect(platform, contains('FilesystemPathFromUtf8(candidate)'));
      expect(platform,
          isNot(contains('std::filesystem::u8path(candidate)')));
      expect(platform, contains('inline std::string FilesystemPathToUtf8'));
      expect(cApi, contains('FilesystemPathFromUtf8(path)'));
      expect(cApi, isNot(contains('std::filesystem::u8path(path)')));
      expect(pdfiumSmoke, contains('FilesystemPathToUtf8(output)'));
      expect(pdfiumSmoke, isNot(contains('output.u8string()')));
    });

    test('the C ABI owns explicit file and memory document lifetimes', () {
      expect(cApiInternal, contains('std::set<LestangPdfDocument*> documents'));
      expect(cApi, contains('LestangPdfDocumentOpenFile'));
      expect(cApi, contains('LestangPdfDocumentOpenMemory'));
      expect(cApi, contains('context->documents.erase(found)'));
      expect(cApi, contains('VolatileZero(document->memory)'));
      expect(cApi, contains('WritePackedTile'));
      expect(cApi, contains('LestangPdfRenderContextDispose'));
      expect(cApi, contains('LESTANG_PDF_FORMAT_BGRA8888'));
      expect(cApi, contains('LESTANG_PDF_ORIENTATION_TOP_DOWN'));
      expect(cApi, isNot(contains('DocumentKey(')));
      expect(contract, contains('kMaxPortableDocumentBytes = 0xFFFFFFFFull'));
      expect(core, contains('FPDF_LoadMemDocument'));
      expect(core, contains('OpenDocumentMemory'));
    });

    test('Windows and Linux raw crops use the portable C ABI without a fallback', () {
      expect(workerMain, contains("part 'pdf_render_native.dart';"));
      expect(workerMain, contains('required this.portableRender'));
      expect(workerMain, contains('process-lived'));
      expect(workerMain, contains('FPDF_DestroyLibrary'));
      expect(native, contains('ffi.DynamicLibrary.process()'));
      expect(native, contains('LestangPdfDocumentOpenFile'));
      expect(native, contains('LestangPdfDocumentOpenMemory'));
      expect(native, contains('LestangPdfDocumentClose'));
      expect(native, contains('tile.stride != tile.width * 4'));
      expect(native, contains('tile.bytes != tile.stride * tile.height'));
      expect(native, contains('File(outputPath).lengthSync() != tile.bytes'));
      expect(native, contains('toNativeUtf8(allocator: calloc)'));
      expect(workerHandle, contains('portableRender.renderTile(path, page - 1'));
      expect(workerHandle, contains('portable raw render requires a crop'));
      expect(workerHandle, contains('portable raw render refuses invert'));
      expect(workerHandle, contains("'stride': tile.stride"));
      expect(workerHandle, contains("'bytes': tile.bytes"));
      expect(workerHandle, contains('renderBytes: clear.bytes'));
      expect(workerHandle,
          isNot(contains('writeAsBytesSync(rendered.pixels)')));
      final dispose = workerHandle.indexOf('doc?.dispose();');
      final close = workerHandle.indexOf('portableRender.close(path);');
      expect(dispose, greaterThanOrEqualTo(0));
      expect(close, greaterThan(dispose));
      expect(linuxCMake, contains('../native/common/pdf_render_c_api.cpp'));
      expect(linuxCMake, contains(r'${CMAKE_DL_LIBS}'));
      expect(windowsCMake,
          contains('../native/common/pdf_render_c_api.cpp'));
      expect(platform, contains('DefaultPdfiumLibraryPaths'));
      expect(platform, contains('directory + "lib/libpdfium.so"'));
      expect(platform, contains('directory + "pdfium.dll"'));
      expect(platform, contains('The first existing file is selected once'));
    });

    test('the real smoke proves file and memory pixel parity', () {
      expect(pdfiumSmoke, contains('TestMemoryParity'));
      expect(pdfiumSmoke, contains('file_bytes == memory_bytes'));
      expect(pdfiumSmoke,
          contains('static_cast<unsigned char>(0xA5)'));
      expect(pdfiumSmoke, contains('HASH memory'));
      expect(pdfiumSmoke,
          contains('kMaxPortableDocumentBytes + 1ull'));
      expect(pdfiumSmoke, contains('an explicit memory document close'));
      expect(coreSmoke, contains('64-bit C request layout'));
      expect(coreSmoke, contains('file and memory opens refuse'));
    });

    test('the real smoke measures a large tile at the exact requested scale',
        () {
      expect(pdfiumSmoke, contains('TestLargeTile'));
      expect(pdfiumSmoke, contains('output_dir / "large-18mb.bgra"'));
      expect(
          pdfiumSmoke,
          contains(
              '0, 15.0, 0, full, &info, &bytes, &error'));
      expect(pdfiumSmoke, contains('info.width == 3000'));
      expect(pdfiumSmoke, contains('info.height == 1500'));
      expect(pdfiumSmoke, contains('info.bytes == 18000000'));
      expect(pdfiumSmoke, contains('bytes.size() == 18000000u'));
      expect(pdfiumSmoke, contains('HASH large'));
      expect(pdfiumSmoke,
          contains('rotations && fractional && large && memory'));
    });

    test('the same real quadrant, rotation, crop and refusal smoke runs everywhere', () {
      expect(fixture, contains('/MediaBox [0 0 200 100]'));
      expect(fixture, contains('1 0 0 rg 0 50 100 50 re f'));
      expect(pdfiumSmoke, contains('for (int rotation = 0; rotation < 4;'));
      expect(pdfiumSmoke, contains('fractional'));
      expect(pdfiumSmoke, contains('kInvalidScale'));
      expect(pdfiumSmoke, contains('kTileBudget'));
      expect(pdfiumSmoke, contains('fnv1a='));
      expect(pdfiumSmoke, contains('cross-OS golden hash'));
      expect(pdfiumSmoke, contains('0x7e351d79983043c5ull'));
      expect(pdfiumSmoke, contains('0x06c0b7a4a3ab09c5ull'));
      expect(pdfiumSmoke, contains('0x5f02340c7f572bc5ull'));
      expect(pdfiumSmoke, contains('0xf5dd166d604db7c5ull'));
      expect(pdfiumSmoke, contains('0x4ee71b2c9a1b7b6dull'));
      expect(pdfiumSmoke, contains('0x36c26e3e1426b76cull'));
      expect(pdfiumSmoke, contains('0x1b62eec7fd2f07c5ull'));
      expect(pdfiumSmoke, contains('PIXEL rotation='));
      expect(coreSmoke, contains('rotation one maps clockwise'));
      expect(coreSmoke,
          contains('rotation one maps quadrant centers clockwise'));
      expect(coreSmoke,
          contains('rotation three maps quadrant centers counter-clockwise'));
      expect(core, contains('static_cast<float>(s * h - x)'));
      expect(core, contains('static_cast<float>(s * w - y)'));
      expect(coreSmoke, contains('a missing PDFium library'));
    });

    test('the app bundle CI is wired to prove pinned PDFium discovery', () {
      expect(pdfiumSmoke, contains('"--default"'));
      expect(pdfiumSmoke, contains('DefaultPdfiumLibraryPath()'));
      expect(pdfiumSmoke, contains('default_library ? nullptr : argv[1]'));
      expect(linuxScript, contains('bundle_root="\${2:-}"'));
      expect(linuxScript, contains('"\$bundle_root/lib/\$library"'));
      expect(linuxScript, contains('"\$bundle_root/LestangPdfEditor"'));
      expect(linuxScript, contains('"\$bundle_hash" == "\$pinned_hash"'));
      expect(linuxScript,
          contains('./pdf_render_pdfium_bundle_smoke --default'));
      expect(windowsScript, contains(r"param([string]$BundleRoot = '')"));
      expect(windowsScript, contains(r"$bundleHash -ne $pinnedHash"));
      expect(windowsScript, contains('--default \$fixture'));
      expect(ci, contains('test_pdf_render_core.sh Linux "\$bundle"'));
      expect(ci, contains(r'-BundleRoot $bundle'));
      expect(ci, contains(r'build\windows\x64\runner\Debug\LestangPdfEditor.exe'));
      expect(ci, contains('ci-log-linux-build'));
      expect(ci, contains('ci-log-windows-build'));
      expect(ci, contains('pdf-render-bundle.txt'));
    });

    test('the confined C++ worker probe has no Dart child or fallback', () {
      final probe =
          File('windows/runner/pdf_worker_probe.cpp').readAsStringSync();
      final nativeApi =
          File('windows/runner/os_sandbox_native.h').readAsStringSync();
      final sandbox =
          File('windows/runner/os_sandbox.cpp').readAsStringSync();
      final spawn =
          File('windows/runner/os_sandbox/spawn.inc').readAsStringSync();
      final main = File('lib/main.dart').readAsStringSync();
      final windowsMain =
          File('windows/runner/main.cpp').readAsStringSync();
      final runner =
          File('windows/runner/CMakeLists.txt').readAsStringSync();
      expect(probe, contains('SpawnConfinedChild('));
      expect(probe, contains('LestangPdfWorker.exe'));
      expect(probe, contains('CheckConfinedChild(pid)'));
      expect(probe, contains('status.alive && status.in_job'));
      expect(
          probe,
          contains('status.has_integrity && status.integrity <= 0x1000'));
      expect(probe, contains('status.app_container &&'));
      expect(
          probe,
          contains(
              'ChildClient client(work, token, pid, report.last_sandbox,'));
      expect(probe, contains('wholePageRawRefused'));
      expect(probe, contains('TerminateConfinedChild(pid)'));
      expect(probe, contains('report.cleanup_ok'));
      expect(probe, contains('report.open_ok && cases_ok'));
      expect(probe, contains('report.dispose_ok && report.cleanup_ok'));
      expect(probe, contains('14695981039346656037ull'));
      expect(probe, contains('1099511628211ull'));
      expect(probe, isNot(contains('FlutterEngine')));
      expect(probe, isNot(contains('PdfRenderClient')));
      expect(probe, isNot(contains('pdfrx')));
      expect(nativeApi, contains('struct ConfinedChildStatus'));
      expect(nativeApi, contains('std::uint32_t loader_debug_mode = 0'));
      expect(nativeApi, isNot(contains('Encodable')));
      expect(probe, contains('PDF_RENDER_PROBE_LOADER_DEBUG'));
      expect(probe, contains('report.has_last_sandbox = true'));
      expect(probe, contains(r'\"lastSandbox\"'));
      expect(probe, contains(r'\"jobPeakMemoryMb\"'));
      expect(probe, contains(r'\"systemCommitLimitMb\"'));
      expect(sandbox, contains('integrity_known && NativeMapUint'));
      expect(sandbox, contains('NativeMapUint64(values, "jobMemoryLimitMb"'));
      expect(sandbox, contains('NativeMapUint64(values, "systemCommitMb"'));
      expect(spawn, contains('flutter::EncodableValue("integrityKnown")'));
      expect(
          spawn,
          contains('r[flutter::EncodableValue("integrityKnown")] =\n'
              '              flutter::EncodableValue(true);'));
      expect(main, isNot(contains('pdf_render_probe.dart')));
      expect(main, isNot(contains('portablePdfRenderProbeWanted')));
      expect(main, isNot(contains('runPortablePdfRenderProbe')));
      expect(windowsMain, contains('arg == "--portable-pdf-render-probe"'));
      expect(windowsMain, contains('RunPortablePdfWorkerProbe()'));
      final nativeBranch =
          windowsMain.indexOf('arg == "--portable-pdf-render-probe"');
      final headlessBranch =
          windowsMain.indexOf('RunHeadlessWorker(command_line_arguments)');
      expect(nativeBranch, greaterThanOrEqualTo(0));
      expect(headlessBranch, greaterThan(nativeBranch));
      expect(runner, contains('"pdf_worker_probe.cpp"'));
      expect(
          runner, contains('native/pdf_worker/file_protocol_json.cpp'));
      expect(ci, contains('Prove the confined C++ portable render route'));
      expect(ci, contains('--portable-pdf-render-probe'));
      expect(ci, contains('PDF_RENDER_PROBE_DOC'));
      expect(ci, contains('PDF_RENDER_PROBE_OUT'));
      expect(ci, contains('PDF_RENDER_PROBE_LOADER_DEBUG'));
      expect(ci, contains('PDF_RENDER_PROBE_STARTUP_ONLY'));
      expect(ci, contains("pdf-render-worker-probe-\$mode.json"));
      expect(ci, contains("pdf-render-worker-probe-\$mode.log"));
      expect(ci, contains("pdf-render-worker-probe-\$mode.err"));
      expect(ci, contains("Invoke-ConfinedProbe -mode 'startup' -startup \$true"));
      expect(ci, contains("Invoke-ConfinedProbe -mode 'render' -startup \$false"));
      expect(ci, isNot(contains("@('snaps', 'attach', 'none')")));
      expect(ci, contains(r'Copy-Item $debugLog'));
      expect(ci, contains(r'Copy-Item $debugLog $modeDebugLog'));
      expect(ci, contains('ConvertFrom-Json'));
      expect(ci, contains('sharedTransport'));
      expect(ci, contains('sharedGenerationRefused'));
      expect(ci, contains('sharedStateRefused'));
      expect(ci, contains('sharedCapacityRefused'));
      expect(ci, contains('sharedMetadataRefused'));
      expect(probe, contains('oversizedTileRefused'));
      expect(probe, contains('kMaxTileTransportBytes'));
      expect(ci, contains('oversizedTileRefused'));
      expect(ci, contains(r'$files += @(Get-Item $worker)'));
      for (final golden in <String>[
        '7e351d79983043c5',
        '06c0b7a4a3ab09c5',
        '5f02340c7f572bc5',
        'f5dd166d604db7c5',
        '4ee71b2c9a1b7b6d',
        '36c26e3e1426b76c',
        '1b62eec7fd2f07c5',
      ]) {
        expect(probe, contains(golden));
      }
    });

    test('all three pinned archives and the CI steps are present', () {
      expect(linuxScript, contains('pdfium-linux-x64.tgz'));
      expect(linuxScript, contains('pdfium-mac-arm64.tgz'));
      expect(linuxScript,
          contains('ad5d71bf468039425f6022ddcb1e4e30059dba4f5b72c65a22cd1f9b4d9aff44'));
      expect(linuxScript,
          contains('507d694c4da611fd9209459644ec85742db0f134baed0fd547f349fa55b334e7'));
      expect(windowsScript, contains('pdfium-win-x64.tgz'));
      expect(windowsScript, contains(r'bin\pdfium.dll'));
      expect(windowsScript,
          contains('10b05c6add7e0cdc5d675321b794215356c3ec48bff410c673d62a83538b798b'));
      expect(ci, contains('test_pdf_render_core.sh Linux'));
      expect(ci, contains('test_pdf_render_core.sh Darwin'));
      expect(ci, contains('test_pdf_render_core.ps1'));
      expect(ci, contains('pdf_render_c_api.cpp'));
      expect(ci, contains('cp pdf-render-core.txt "\$d/pdf-render-core.txt"'));
      expect(ci,
          contains('cp pdf-render-core-msvc.txt "\$d/pdf-render-core-msvc.txt"'));
      expect(ci,
          contains('cp pdf-render-core-clang.txt "\$d/pdf-render-core-clang.txt"'));
      expect(ci, contains('Publish the portable PDF parity smoke'));
    });
  });

  group('Lot 645 CI pins the AppContainer NT path fallback', () {
    final adapter =
        File('windows/runner/appcontainer_path.cpp').readAsStringSync();
    final header =
        File('windows/runner/appcontainer_path.h').readAsStringSync();
    final main = File('windows/runner/main.cpp').readAsStringSync();
    final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();

    test('the headless worker installs and logs the path fallback', () {
      expect(header, contains('std::size_t InstallFlutterEngineFallback();'));
      expect(header, contains('unsigned long FallbackCount();'));
      expect(main, contains('#include "appcontainer_path.h"'));
      expect(main, contains('appcontainer_path::InstallFlutterEngineFallback()'));
      expect(main, contains('cpp path hooks='));
      expect(main, contains('cpp engine run failed path fallbacks='));
      expect(main, contains('cpp engine run ok path fallbacks='));
      expect('appcontainer_path::InstallFlutterEngineFallback()'
          .allMatches(main)
          .length, 1);
      expect(cmake, contains('"appcontainer_path.cpp"'));
    });

    test('only a refused DOS path retries as NT GLOBALROOT', () {
      expect(adapter, contains('GetModuleHandleW(L"flutter_windows.dll")'));
      expect(
          adapter,
          contains(
              'IMAGE_SNAP_BY_ORDINAL(names[thunk_index].u1.Ordinal)'));
      expect(adapter, isNot(contains('IMAGE_SNAP_BY_ORIGINAL')));
      expect(adapter, contains('direct_error != ERROR_ACCESS_DENIED'));
      expect(adapter,
          contains('(flags & kVolumeNameMask) != VOLUME_NAME_DOS'));
      expect(adapter, contains('| VOLUME_NAME_NT'));
      expect(adapter, contains(r'nt_view.rfind(L"\\Device\\", 0) != 0'));
      expect(adapter, contains('std::copy_n(kGlobalRootPrefix'));
      expect(adapter,
          contains('original_get_final_path(file, path, path_count, flags)'));
      expect(adapter, isNot(contains('GetModuleHandleW(L"flutter_engine.dll")')));
    });

    test('the adapter changes no Job, ACL or capability', () {
      for (final forbidden in <String>[
        'CreateJobObject',
        'SetInformationJobObject',
        'SetSecurityInfo',
        'SetNamedSecurityInfo',
        'CreateAppContainerProfile',
        'DeriveAppContainerSidFromAppContainerName',
        'SetProcessMitigationPolicy',
      ]) {
        expect(adapter, isNot(contains(forbidden)));
      }
      expect(main, contains('RegisterOsSandboxChannel(&engine)'));
    });
  });



  group('Lot 645 CI pins the portable NuGet bootstrap', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('Windows supplies NuGet only when absent and verifies its hash', () {
      const stepName = 'Provide the pinned NuGet CLI when the runner lacks it';
      expect(ci, contains(stepName));
      expect(ci.indexOf(stepName),
          lessThan(ci.indexOf('Build the Windows app in debug')));
      expect(
          ci,
          contains(
              'if (Get-Command nuget.exe -ErrorAction SilentlyContinue) { exit 0 }'));
      expect(
          ci,
          contains(
              'https://dist.nuget.org/win-x86-commandline/v8.0.1/nuget.exe'));
      expect(
          ci,
          contains(
              '9D5477E6945035F9200391F20E42446590F8EAB173A0FEF5DD34C00E6F2E67B7'));
      expect(ci, contains(r'Get-FileHash -Algorithm SHA256 $nugetExe'));
      expect(ci, contains(r'Add-Content $env:GITHUB_PATH $nugetDir'));
      expect(ci, isNot(contains('/latest/nuget.exe')));
    });
  });

  group('Lot 645 CI captures the direct INSTALL failure', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('the failure path separates stdout and stderr', () {
      expect(ci, contains('Capture the direct Windows INSTALL error'));
      expect(ci, contains("'-DBUILD_TYPE=Debug', '-P', 'cmake_install.cmake'"));
      expect(ci, contains(r'-RedirectStandardOutput $stdout'));
      expect(ci, contains(r'-RedirectStandardError $stderr'));
    });
  });

  group('Lot 645 CI publishes complete Windows build evidence', () {
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('the evidence branch receives the full build log', () {
      expect(
          ci,
          contains(
              r'Copy-Item windows-build.txt (Join-Path $d "ci-full-windows-build.txt")'));
    });
  });

  group('Lot 645 CI preserves the final worker diagnostics', () {
    final shard =
        File('lib/render_worker/pdf_render_shard.dart').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('death relays native logs before deleting the work directory', () {
      final death = shard.indexOf('Future<void> _die() async {');
      final relay = shard.indexOf('_relayWorkerLog();', death);
      final deletion = shard.indexOf(
          'Directory(workDir).deleteSync(recursive: true)', death);
      expect(death, greaterThanOrEqualTo(0));
      expect(relay, greaterThan(death));
      expect(deletion, greaterThan(relay));
    });

    test('the bundle evidence is published as UTF-8', () {
      expect(
          ci,
          contains(
              r'Set-Content (Join-Path $d "pdf-render-bundle.txt") -Encoding utf8'));
    });

    test('Windows error events join the evidence', () {
      expect(ci, contains('Get-WinEvent -FilterHashtable'));
      expect(ci, contains('windows-application-events.txt'));
      expect(ci, contains('0xc0000142'));
    });

    test('native imports join the evidence', () {
      expect(ci, contains('vswhere.exe'));
      expect(ci, contains('/dependents'));
      expect(ci, contains('windows-imports.txt'));
      expect(ci, contains('windows-headers.txt'));
      expect(ci, contains('/headers'));
    });
  });

  group('Lot 645 CI traces the confined loader', () {
    final debug =
        File('windows/runner/os_sandbox/debug.inc').readAsStringSync();
    final spawn =
        File('windows/runner/os_sandbox/spawn.inc').readAsStringSync();
    final runner = File('windows/runner/os_sandbox.cpp').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('ordered loader events keep the Job and AppContainer spawn', () {
      expect(spawn, contains('EXTENDED_STARTUPINFO_PRESENT | CREATE_SUSPENDED'));
      expect(spawn, isNot(contains('DEBUG_ONLY_THIS_PROCESS')));
      expect(spawn, contains('AssignProcessToJobObject(job, pi.hProcess)'));
      expect(
          spawn,
          contains(
              'std::thread(DebuggerLoop, pi.dwProcessId, debugProcess,'));
      final attach = spawn.indexOf('const DebugAttachResult attach = attachFuture.get();');
      final resume = spawn.indexOf('ResumeThread(pi.hThread)');
      expect(attach, greaterThanOrEqualTo(0));
      expect(resume, greaterThan(attach));
      expect(runner, contains('#include <future>'));
      expect(runner, contains('#include "os_sandbox/debug.inc"'));
      expect(debug, contains('DebugActiveProcess(pid)'));
      expect(debug, contains('GetMappedFileNameW'));
      expect(debug, contains('EnumProcessModules'));
      expect(debug, contains('exception-module|'));
      expect(debug, contains('WaitForDebugEvent'));
      expect(debug, contains('ContinueDebugEvent'));
      expect(debug, contains('LOAD_DLL_DEBUG_EVENT'));
      expect(debug, contains('EXCEPTION_DEBUG_EVENT'));
      expect(debug, contains('EXIT_PROCESS_DEBUG_EVENT'));
    });

    test('the confined child receives valid inherited standard handles', () {
      expect(spawn, contains('CreatePipe(&inputRead, &inputWrite'));
      expect(spawn, contains('PROC_THREAD_ATTRIBUTE_HANDLE_LIST'));
      expect(
          spawn,
          contains(
              'std::vector<HANDLE> inheritedHandles = {inputRead, pipeWrite};'));
      expect(spawn, contains('extraInheritedHandles'));
      expect(spawn, contains('PROC_THREAD_ATTRIBUTE_HANDLE_LIST'));
      expect(spawn, contains('HANDLE_FLAG_INHERIT'));
      expect(spawn, contains('inheritedHandles.size() * sizeof(HANDLE)'));
      expect(spawn, contains('si.StartupInfo.hStdInput = inputRead;'));
      expect(spawn, contains('si.StartupInfo.hStdOutput = pipeWrite;'));
      expect(spawn, contains('si.StartupInfo.hStdError = pipeWrite;'));
      expect(spawn, contains('GetFileType(inputRead) != FILE_TYPE_PIPE'));
      expect(spawn, contains('GetFileType(pipeWrite) != FILE_TYPE_PIPE'));
      expect(spawn, contains('input=pipe output=pipe error=pipe inherited=2'));
      expect(spawn, isNot(contains('CreateFileW(L"NUL"')));
      expect(spawn, isNot(contains('si.StartupInfo.hStdInput = nullptr;')));
    });

    test('loader diagnostics are selectable and stay process local', () {
      expect(debug, contains('NtQueryInformationProcess'));
      expect(debug, contains('0xBC'));
      expect(debug, contains('flags | 0x2'));
      expect(debug, contains('WriteProcessMemory'));
      expect(debug, contains('loader-snaps|'));
      expect(spawn, contains('if (loaderDebugMode != 0)'));
      expect(spawn, contains('if (loaderDebugMode == 2)'));
      expect(spawn, contains('loader-mode|'));
      final attach = spawn.indexOf('if (loaderDebugMode != 0)');
      final snaps = spawn.indexOf('EnableLoaderSnaps(pi.hProcess, pi.dwProcessId);');
      final resume = spawn.indexOf('ResumeThread(pi.hThread)');
      expect(attach, greaterThanOrEqualTo(0));
      expect(snaps, greaterThan(attach));
      expect(resume, greaterThan(snaps));
      expect(
          ci,
          contains(
              r"param([string]$mode, [bool]$startup, [string]$loader = 'none')"));
      expect(ci, contains(r"$env:PDF_RENDER_PROBE_LOADER_DEBUG = $loader"));
      expect(
          ci,
          contains(
              "Invoke-ConfinedProbe -mode 'render-snaps' -startup \$false -loader 'snaps'"));
      expect(ci, isNot(contains('Image File Execution Options')));
      final startup = ci.indexOf("Invoke-ConfinedProbe -mode 'startup'");
      final render = ci.indexOf("Invoke-ConfinedProbe -mode 'render'");
      expect(startup, greaterThanOrEqualTo(0));
      expect(render, greaterThan(startup));
      expect(ci.indexOf('if (-not \$script:probePassed) { exit 1 }', startup),
          lessThan(render));
    });

    test('the native worker keeps strict handles and production spawns no debugger', () {
      expect(spawn, contains('const bool native_pdf_worker ='));
      expect(spawn, contains('if (!native_pdf_worker) {'));
      expect(spawn, contains('L"LestangPdfWorker.exe"'));
      expect(spawn, contains('Spawn(exe, argv, workDir, net, memoryMb, 0)'));
      expect(spawn, contains('if (native_pdf_worker) creationFlags |= DETACHED_PROCESS;'));
      expect(spawn, contains('(native_pdf_worker ? "detached" : "inherited")'));
      expect(spawn, contains('ProcessSystemCallDisablePolicy'));
      expect(spawn, contains('ProcessImageLoadPolicy'));
      expect(spawn, contains('child mitigation systemCalls='));
      expect(
          File('windows/runner/os_sandbox_native.h').readAsStringSync(),
          contains('std::uint32_t loader_debug_mode = 0'));
    });
  });

  group('Lot 645 CI confines the native PDF worker desktop', () {
    final desktop =
        File('windows/runner/os_sandbox/desktop.inc').readAsStringSync();
    final core = File('windows/runner/os_sandbox/core.inc').readAsStringSync();
    final spawn =
        File('windows/runner/os_sandbox/spawn.inc').readAsStringSync();
    final runner = File('windows/runner/os_sandbox.cpp').readAsStringSync();
    final probe = File('windows/runner/pdf_worker_probe.cpp').readAsStringSync();
    final cmake = File('windows/runner/CMakeLists.txt').readAsStringSync();

    test('only the derived worker SID receives exact object rights', () {
      expect(desktop, contains('*GetSidSubAuthorityCount(sid) != 8'));
      expect(
          desktop,
          contains('auto* value = static_cast<ACCESS_ALLOWED_ACE*>(ace);'));
      expect(desktop, contains('*GetSidSubAuthority(sid, 0) != 2'));
      expect(desktop, contains('authority->Value[5] == 15'));
      expect(desktop, contains('READ_CONTROL | WINSTA_ACCESSGLOBALATOMS'));
      expect(
          desktop,
          contains(
              'DESKTOP_READOBJECTS | DESKTOP_CREATEWINDOW | DESKTOP_WRITEOBJECTS'));
      expect(desktop, contains('station_entry.grfAccessMode = SET_ACCESS;'));
      expect(desktop, contains('ValidateStationContainerAce(station_descriptor)'));
      expect(desktop, isNot(contains('S-1-15-2-1')));
      expect(desktop, isNot(contains('S-1-15-2-2')));
      expect(desktop, isNot(contains('ALL APPLICATION PACKAGES')));
      expect(desktop, isNot(contains('WINSTA_ALL_ACCESS')));
      expect(desktop, isNot(contains('DESKTOP_ALL_ACCESS')));
      expect(desktop, isNot(contains('GENERIC_ALL')));
    });

    test('the private desktop is random, protected and read back', () {
      expect(desktop, contains('BCryptGenRandom'));
      expect(desktop, contains('LestangPdfWorker-'));
      expect(desktop, contains('L"D:P(A;;0xf01ff;;;SY)"'));
      expect(desktop, contains('descriptor_text += L"(A;;0x83;;;"'));
      expect(desktop, contains('(control & SE_DACL_PROTECTED) == 0'));
      expect(
          desktop,
          contains(
              'ValidateDesktopAcl(desktop_descriptor, owner_sid, system_sid)'));
      expect(desktop, contains('station container ACE readback'));
      expect(desktop, contains('desktop ACL readback'));
      expect(desktop, contains('std::thread worker([&result]()'));
      expect(desktop, contains('worker.join();'));
      expect(desktop, isNot(contains('ACCESS_ALLOWED_OBJECT_ACE_TYPE')));
    });

    test('only the render route opts in and the desktop stays owned', () {
      expect(spawn, contains('native_pdf_worker && !native_pdf_startup_smoke'));
      expect(spawn, contains('PrepareNativeWorkerDesktopOnThread()'));
      expect(spawn, contains('si.StartupInfo.lpDesktop ='));
      expect(spawn, contains('desktopGuard.release();'));
      expect(spawn, contains('CloseChildProc(it->second);'));
      expect(spawn, contains('PROC_THREAD_ATTRIBUTE_SECURITY_CAPABILITIES'));
      expect(
          spawn,
          contains(
              'std::vector<HANDLE> inheritedHandles = {inputRead, pipeWrite};'));
      expect(spawn, contains('extraInheritedHandles'));
      expect(spawn, contains('PROC_THREAD_ATTRIBUTE_HANDLE_LIST'));
      expect(spawn, contains('HANDLE_FLAG_INHERIT'));
      expect(core, contains('HDESK desktop = nullptr;'));
      expect(core, contains('if (child.desktop != nullptr) CloseDesktop(child.desktop);'));
      expect(core, contains('JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE |'));
      expect(core, contains('JOB_OBJECT_LIMIT_JOB_MEMORY'));
      expect(runner, contains('#include "os_sandbox/desktop.inc"'));
      expect(cmake, contains('"dwmapi.lib" "user32.lib"'));
    });

    test('the probe proves both confinement walls and desktop evidence', () {
      expect(probe, contains('privateDesktop'));
      expect(probe, contains('desktopName'));
      expect(probe, contains('desktopSddl'));
      expect(probe, contains('stationSddl'));
      expect(probe, contains('const bool desktop_ok ='));
      expect(probe, contains('? !report.sandbox.has_private_desktop'));
      expect(probe, contains('report.sandbox.has_private_desktop &&'));
      expect(probe, contains('SddlReadable(report.sandbox.desktop_sddl)'));
      expect(probe, contains('SddlReadable(report.sandbox.station_sddl)'));
      expect(probe, contains('status.app_container &&'));
      expect(probe, contains('report.sandbox.app_container && low_integrity'));
      expect(probe, isNot(contains('status.app_container || low_integrity')));
      expect(
          probe, isNot(contains('report.sandbox.app_container || low_integrity')));
    });
  });

  group('Lot 645 CI builds the dedicated C++ PDF worker', () {
    final worker =
        File('native/pdf_worker/persistent_pdf_worker.cpp').readAsStringSync();
    final parser =
        File('native/pdf_worker/file_protocol_json.cpp').readAsStringSync();
    final standalone =
        File('windows/worker/CMakeLists.txt').readAsStringSync();
    final runner = File('windows/runner/CMakeLists.txt').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();

    test('the persistent worker owns the native document and pixel route', () {
      expect(worker, contains('OpenNativeDocument'));
      expect(worker, contains('LestangPdfDocumentGetPageSize'));
      expect(worker, contains('LestangPdfRenderTile'));
      expect(worker, contains('portable raw render requires a crop'));
      expect(worker, contains('portable raw render refuses invert'));
      expect(worker, isNot(contains('FlutterEngine')));
      expect(worker, isNot(contains('pdfrx')));
    });

    test('the confined golden route uses validated shared tiles', () {
      final probe =
          File('windows/runner/pdf_worker_probe.cpp').readAsStringSync();
      final shared =
          File('native/common/pdf_shared_tile.h').readAsStringSync();
      final view = File('native/pdf_worker/shared_tile_view.h')
          .readAsStringSync();
      final core = File('native/common/pdf_render_core.h').readAsStringSync();
      final api = File('native/common/pdf_render_c_api.cpp').readAsStringSync();
      expect(probe, contains('CreateFileMappingW('));
      expect(probe, contains('INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE'));
      expect(probe, contains('bin == "shared"'));
      expect(probe, contains('shared->ReadReady(&pixels, &result.error)'));
      expect(probe, contains('SharedCorruption::kGeneration'));
      expect(probe, contains('SharedCorruption::kState'));
      expect(probe, contains('SharedCorruption::kCapacity'));
      expect(probe, contains('SharedCorruption::kMetadata'));
      expect(probe, contains('report.shared_generation_refused'));
      expect(probe, contains('report.shared_state_refused'));
      expect(probe, contains('report.shared_capacity_refused'));
      expect(probe, contains('report.shared_metadata_refused'));
      expect(probe, contains('sidecar_absent'));
      expect(shared, contains('constexpr std::size_t kHeaderBytes = 128u;'));
      expect(shared, contains('kStateReserved'));
      expect(shared, contains('kStateReady'));
      expect(shared, contains('kGenerationOffset'));
      expect(view, contains('MapViewOfFile(mapping_, FILE_MAP_ALL_ACCESS'));
      expect(view, contains('CloseHandle(mapping_)'));
      expect(view, contains('InterlockedExchange'));
      expect(view, contains('the shared tile generation or request is stale'));
      expect(view, contains('the reserved shared tile metadata is invalid'));
      expect(core, contains('unsigned char* external_buffer = nullptr'));
      expect(core, contains('external_capacity < result->descriptor.bytes'));
      expect(core, contains('kPdfiumBitmapBgra, pixels, result->descriptor.stride'));
      expect(api, contains('LestangPdfRenderTileToBuffer'));
      expect(api, contains('const bool buffer_output = output_buffer != nullptr;'));
      expect(worker, contains('LestangPdfRenderTileToBuffer('));
      expect(worker, contains('shared->Publish(tile, &shared_error)'));
    });

    test('the confined startup smoke precedes PDFium and the request loop', () {
      final probe =
          File('windows/runner/pdf_worker_probe.cpp').readAsStringSync();
      final header =
          File('native/pdf_worker/persistent_pdf_worker.h').readAsStringSync();
      final main = File('native/pdf_worker/worker_main.cpp').readAsStringSync();
      final start =
          worker.indexOf('int RunPersistentPdfWorkerStartupSmoke(int argc');
      final end = worker.indexOf('int RunPersistentPdfWorker(int argc', start);
      expect(start, greaterThanOrEqualTo(0));
      expect(end, greaterThan(start));
      final smoke = worker.substring(start, end);
      expect(smoke, contains('startup-smoke.ready'));
      expect(smoke, contains('startup-smoke.release'));
      expect(smoke, contains('content != "release " + token'));
      expect(smoke, isNot(contains('PersistentWorker')));
      expect(smoke, isNot(contains('LestangPdf')));
      expect(header, contains('RunPersistentPdfWorkerStartupSmoke'));
      expect(main, contains('"--pdf-worker-startup-smoke"'));
      expect(probe, contains('PDF_RENDER_PROBE_STARTUP_ONLY'));
      expect(probe, contains('"--pdf-worker-startup-smoke", work_utf8, token'));
      expect(probe, contains('report.startup_ready = true'));
      expect(probe, contains('report.startup_exit_ok'));
      expect(probe, contains('ConfinedPathSddl'));
      expect(probe, contains('runtimeLibraries'));
      expect(probe.indexOf('if (report.startup_only) {'),
          lessThan(probe.indexOf('ChildClient client(')));
    });

    test('the mini-bundle carries the matching CRT and publishes PE evidence', () {
      final runtime =
          File('windows/cmake/pdf_worker_runtime.cmake').readAsStringSync();
      expect(runtime, contains('include(InstallRequiredSystemLibraries)'));
      expect(runtime, contains('CMAKE_INSTALL_DEBUG_LIBRARIES_ONLY TRUE'));
      expect(runtime, contains('CMAKE_INSTALL_UCRT_LIBRARIES TRUE'));
      expect(runner, contains(r'${CMAKE_SOURCE_DIR}/cmake/pdf_worker_runtime.cmake'));
      expect(standalone, contains('../cmake/pdf_worker_runtime.cmake'));
      expect(runner, contains(r'$<$<CONFIG:Debug>:'));
      expect(standalone, contains(r'$<$<NOT:$<CONFIG:Debug>>:'));
      final probe =
          File('windows/runner/pdf_worker_probe.cpp').readAsStringSync();
      for (final library in <String>[
        'MSVCP140D.dll',
        'VCRUNTIME140D.dll',
        'VCRUNTIME140_1D.dll',
        'ucrtbased.dll',
        'MSVCP140.dll',
        'VCRUNTIME140.dll',
        'VCRUNTIME140_1.dll',
        'ucrtbase.dll',
      ]) {
        expect(probe, contains(library));
      }
      expect(ci, contains('LestangPdfWorker.exe full imports'));
      expect(ci, contains('windows-worker-imports.txt'));
      expect(ci, contains('pdfium.dll full imports'));
      expect(ci, contains('windows-pdfium-imports.txt'));
      expect(ci, contains("'LestangPdfWorker.exe', 'pdfium.dll'"));
      expect(ci, contains('windows-worker-bundle.txt'));
      expect(
          ci,
          contains(
              "'LestangPdfWorker.exe', 'pdfium.dll', 'MSVCP140D.dll'"));
    });

    test('the file protocol parser is strict and bounded', () {
      expect(parser, contains('duplicate JSON object key'));
      expect(parser, contains('JSON depth exceeds the bound'));
      expect(parser, contains('JSON request is not valid UTF-8'));
      expect(parser, contains('non-finite or invalid JSON number'));
      expect(parser, contains('high surrogate without its low surrogate'));
    });

    test('both Windows builds compile and run the separate worker', () {
      expect(standalone, contains('add_executable(LestangPdfWorker'));
      expect(runner, contains('add_executable(LestangPdfWorker'));
      expect(runner, contains('<TARGET_FILE:LestangPdfWorker>'));
      expect(ci, contains('--target LestangPdfEditorWorker LestangPdfWorker'));
      expect(ci, contains('LestangPdfWorker.exe --pdf-worker-self-test'));
    });

    test('the native self-test precedes the app and native probe', () {
      final app = ci.indexOf('Build the Windows app in debug');
      final toolchain = ci.lastIndexOf('ilammy/msvc-dev-cmd@v1', app);
      final worker = ci.indexOf('Choose the Windows worker build path');
      final nativeProbe =
          ci.indexOf('Prove the confined C++ portable render route');
      expect(toolchain, greaterThanOrEqualTo(0));
      expect(worker, greaterThan(toolchain));
      expect(app, greaterThan(worker));
      expect(nativeProbe, greaterThan(app));
      expect(ci, contains('call flutter doctor -v >> windows-build.txt'));
    });

    test('the production lease is native, bounded and explicitly released', () {
      final bridge =
          File('windows/runner/pdf_shared_tile_bridge.cpp').readAsStringSync();
      final channel =
          File('lib/core/os_sandbox/src/sandbox_channel.dart').readAsStringSync();
      final spawn = File('windows/runner/os_sandbox/spawn.inc').readAsStringSync();
      final lease =
          File('lib/render_worker/pdf_shared_tile_ffi.dart').readAsStringSync();
      expect(runner, contains('"pdf_shared_tile_bridge.cpp"'));
      expect(bridge, contains('CreateFileMappingW('));
      expect(bridge, contains('INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE'));
      expect(bridge, contains('LestangPdfSharedTileReadReady'));
      expect(bridge, contains('kStateReady'));
      expect(bridge, contains('kMaxTileTransportBytes'));
      expect(bridge, contains('LestangPdfSharedTileRelease'));
      expect(channel, contains('duplicateSpawnedHandle'));
      expect(spawn, contains('call.method_name() == "duplicateHandle"'));
      expect(spawn, contains('g_children.find'));
      expect(spawn, contains('DuplicateHandle'));
      expect(lease, contains('Uint8List.sublistView'));
      expect(lease, contains('nativeSharedCapacityFor'));
      expect(lease, contains('void dispose()'));
    });

    test('shared handles name their owner on both sides of the route', () {
      final view =
          File('native/pdf_worker/shared_tile_view.h').readAsStringSync();
      final probe =
          File('windows/runner/pdf_worker_probe.cpp').readAsStringSync();
      final lease =
          File('lib/render_worker/pdf_shared_tile_ffi.dart').readAsStringSync();
      final worker = File('native/pdf_worker/persistent_pdf_worker.cpp')
          .readAsStringSync();
      expect(view, contains('root.Find("ownsHandle")'));
      expect(view, contains('owns_handle_ = true;'));
      expect(view, contains('owns_handle_ = ownership->boolean;'));
      expect(view, contains('if (owns_handle_ && mapping_ != nullptr'));
      expect(probe, contains(r'\"ownsHandle\":false'));
      expect(lease, contains("'ownsHandle': true"));
      final renderStart =
          worker.indexOf('std::string Render(Value* root, int id)');
      final sharedOpen = worker.indexOf(
          'shared->Open(*shared_value, id, &shared_error)', renderStart);
      final invertRefusal = worker.indexOf(
          'portable raw render refuses invert', renderStart);
      final pageRefusal = worker.indexOf(
          'if (page < 1) return ErrorBody("page out of range");', renderStart);
      expect(sharedOpen, greaterThan(renderStart));
      expect(sharedOpen, lessThan(invertRefusal));
      expect(sharedOpen, lessThan(pageRefusal));
    });

    test('Windows raw production has one supervised route and no fallback', () {
      final client = File('lib/render_worker/pdf_native_raw_client.dart')
          .readAsStringSync();
      final facade =
          File('lib/render_worker/pdf_render_facade.dart').readAsStringSync();
      final reads = File('lib/render_worker/pdf_render_reads.dart')
          .readAsStringSync();
      final structure = File('native/worker/main/structure_read.inc')
          .readAsStringSync();
      final viewer = File('lib/pdf_editor/ui/viewer/rendered_page.dart')
          .readAsStringSync();
      final bundle = File('lib/core/os_sandbox/src/sandbox_bundle.dart')
          .readAsStringSync();
      final spawn = File('lib/core/os_sandbox/src/sandboxed_process.dart')
          .readAsStringSync();
      expect('part of \'pdf_render_client.dart\';'.allMatches(client).length, 1);
      expect(client, contains("['--pdf-worker', workDir.path, token]"));
      expect(client, contains('crop == null || page < 1'));
      expect(client,
          contains("windowsBundleSibling: 'LestangPdfWorker.exe'"));
      expect(client, contains('duplicateSpawnedHandle(pid, owned.handle)'));
      expect(client,
          contains('PdfRawTile(pixels, width, height, onDispose: release)'));
      expect(client, contains("status['integrity'] == 4096"));
      expect(client, contains("status['jobMemoryLimitMb'] == 2048"));
      expect(client, contains('final startupDeadline'));
      expect(client, contains('!DateTime.now().isBefore(startupDeadline)'));
      expect(client, contains('while (DateTime.now().isBefore(deadline))'));
      expect(client, contains('SandboxedProcess? spawned'));
      expect(client, contains('if (!closed && !_dead)'));
      expect(client, contains('var requestStarted = false;'));
      expect(client, contains('var refusalAnswered = false;'));
      expect(client, contains("if (response['ok'] == false) {"));
      expect(client, contains("refusal != 'password'"));
      expect(client, contains("if (response['ok'] != true) {"));
      expect(
          client, contains('if (requestStarted && !refusalAnswered && !_dead)'));
      final oneShotSignatureRefusal = structure.indexOf(
          'if (!open_params.persistent_open && sig_encrypted) {');
      final signatureWalk =
          structure.indexOf('std::vector<RawSigDict> sig_dicts;');
      expect(oneShotSignatureRefusal, greaterThan(-1));
      expect(oneShotSignatureRefusal, lessThan(signatureWalk));
      expect(structure,
          contains('open_params.crypt_report_json != "null"'));
      expect(structure,
          contains('sig_skeleton.find("/ObjStm") != std::string::npos'));
      expect(structure, isNot(contains('raw.find("/ObjStm")')));
      expect(client, contains("if (response['bin'] == 'jpeg')"));
      expect('payloadFileName(token, id)'.allMatches(client).length, 1);
      expect(client, contains('TerminateProcess is asynchronous'));
      expect(client, contains("status['alive'] == false) break"));
      expect(facade, isNot(contains('nativeRawSnapshot')));
      final startupStart = facade.indexOf('static Future<PdfRenderClient> start()');
      final startupWindows = facade.indexOf('if (Platform.isWindows) {', startupStart);
      final startupEnd = facade.indexOf('final front = await _PdfWorkerShard.start()',
          startupWindows);
      final windowsStartup =
          facade.substring(startupWindows, startupEnd);
      expect(windowsStartup, contains('PdfRenderClient._(const [])'));
      expect(windowsStartup, contains('_startNativeRaw(failClosed: true)'));
      expect(windowsStartup, isNot(contains('_PdfWorkerShard.start()')));
      expect(windowsStartup, isNot(contains('_tryStart(')));
      final openStart = facade.indexOf('Future<WorkerDoc?> open');
      final openWindows = facade.indexOf('if (Platform.isWindows) {', openStart);
      final openFallback = facade.indexOf('final w = await _shards[_front].open',
          openWindows);
      final windowsOpen = facade.substring(openWindows, openFallback);
      expect(windowsOpen, contains('await native.open'));
      expect(windowsOpen, isNot(contains('_shards')));
      final jpegStart = facade.indexOf('Future<Uint8List?> _renderJpegSlow');
      final jpegWindows = facade.indexOf('if (Platform.isWindows) {', jpegStart);
      final jpegMac = facade.indexOf('if (Platform.isMacOS) {', jpegWindows);
      final windowsJpeg = facade.substring(jpegWindows, jpegMac);
      expect(windowsJpeg, contains('return native.renderJpeg'));
      expect(windowsJpeg, isNot(contains('s.renderJpeg')));
      String windowsReadRoute(String methodStart) {
        final method = reads.indexOf(methodStart);
        final windows = reads.indexOf('if (Platform.isWindows) {', method);
        final fallback = reads.indexOf('    return _shards[_front]', windows);
        return reads.substring(windows, fallback);
      }
      for (final route in <String>[
        windowsReadRoute('Future<List<SearchHit>> search'),
        windowsReadRoute('Future<PageTextRaw?> text'),
        windowsReadRoute('Future<List<PdfSignatureInfo>> signatures'),
        windowsReadRoute('Future<List<OutlineNode>> outline'),
        windowsReadRoute('Future<List<PageLink>> links'),
        windowsReadRoute('Future<Map<String, dynamic>?> docInfoRaw'),
      ]) {
        expect(route, contains('native.'));
        expect(route, isNot(contains('_shards')));
      }
      final rawStart = facade.indexOf('Future<PdfRawTile?> renderRaw');
      final windowsStart = facade.indexOf('if (Platform.isWindows) {', rawStart);
      final windowsEnd = facade.indexOf('/* lot 231:', windowsStart);
      final windowsRaw = facade.substring(windowsStart, windowsEnd);
      expect(windowsRaw, contains('return _renderRawSlow'));
      expect(windowsRaw, isNot(contains('_rawFlights')));
      final slowStart = facade.indexOf('Future<PdfRawTile?> _renderRawSlow');
      final slowWindowsStart =
          facade.indexOf('if (Platform.isWindows) {', slowStart);
      final slowWindowsEnd =
          facade.indexOf('/* Lot 645: on macOS', slowWindowsStart);
      final slowWindows =
          facade.substring(slowWindowsStart, slowWindowsEnd);
      expect(slowWindows, contains('return native.renderRaw'));
      expect(slowWindows, isNot(contains('s.renderRaw')));
      expect(viewer, contains('t.width != tile.width'));
      expect(viewer, contains('rawTile?.dispose();'));
      expect(viewer, contains('codec?.dispose();'));
      expect(viewer, contains('descriptor?.dispose();'));
      expect(viewer, contains('buffer?.dispose();'));
      expect(bundle, contains('containerBundleSiblingExe'));
      expect(bundle, contains("_nameOf(f.path) == 'LestangPdfWorker.exe'"));
      expect(spawn, contains('String? windowsBundleSibling'));
    });

    test('the production probe proves the real route and its cleanup', () {
      final main = File('lib/main.dart').readAsStringSync();
      final runnerMain = File('windows/runner/main.cpp').readAsStringSync();
      final probe = File('lib/render_worker/pdf_native_raw_probe.dart')
          .readAsStringSync();
      final nativeProbe = File('windows/runner/pdf_worker_probe.cpp')
          .readAsStringSync();
      final sharedContract = File('native/common/pdf_shared_tile.h')
          .readAsStringSync();
      final adr = File('docs/adr/0019-portable-pdf-render-contract.md')
          .readAsStringSync();
      expect('part of \'pdf_render_client.dart\';'.allMatches(probe).length, 1);
      expect(main, contains("'--portable-pdf-production-probe'"));
      expect(runnerMain, contains('arg == "--portable-pdf-production-probe"'));
      expect(ci, contains('Prove the production Dart native command route'));
      expect(ci, contains('PDF_RENDER_PRODUCTION_PROBE_OUT'));
      expect(ci, contains('native-commands-manifest.json'));
      expect(ci, contains('[Convert]::FromBase64String'));
      expect(ci, contains('Get-FileHash -Algorithm SHA256'));
      expect(ci, contains('PDF_RENDER_PROBE_READ_DOC'));
      expect(ci, contains('PDF_RENDER_PROBE_ENCRYPTED_DOC'));
      expect(ci, contains('PDF_RENDER_PROBE_SIGNED_ENCRYPTED_DOC'));
      expect(ci, contains('PDF_RENDER_PROBE_REPAIRED_DOC'));
      expect(ci, contains('PDF_RENDER_PROBE_PASSWORD'));
      expect(ci, contains('PDF_RENDER_PROBE_TRUSTED_LEAF'));
      expect(ci, contains(r'$probeReport.commands.PSObject.Properties'));
      expect(ci,
          contains(r'@($probeReport.commands.PSObject.Properties).Count -eq 15'));
      expect(ci, contains(r'$probeReport.wholePageRawRefused'));
      expect(ci, contains(r'$probeReport.invalidPageRefused'));
      expect(ci, contains(r'$probeReport.oversizedTileRefused'));
      expect(ci, contains(r'$probeReport.close'));
      expect(ci, contains(r'$probeReport.dispose'));
      expect(
          ci.indexOf('Prove the production Dart native command route'),
          greaterThan(
              ci.indexOf('Prove the confined C++ portable render route')));
      expect(probe, contains("'sidecarFree': sidecarFree"));
      expect(probe, contains("'leasesReleased': leasesReleased"));
      expect(probe, contains("'wholePageRawRefused': wholePageRawRefused"));
      expect(probe, contains("'invalidPageRefused': invalidPageRefused"));
      expect(
          probe, contains("'oversizedTileRefused': oversizedTileRefused"));
      expect(probe, isNot(contains('pdfFnv1a64Hex')));
      expect(probe, isNot(contains('expectedHash')));
      expect(probe, isNot(contains("'fnv1a'")));
      expect(probe, isNot(contains('BigInt')));
      expect(probe, contains("'large-18mb'"));
      expect(probe, contains('tile.stride == probe.width * 4'));
      expect(nativeProbe, contains('std::uint64_t Fnv1a'));
      expect(nativeProbe, contains('"large-18mb"'));
      expect(nativeProbe, contains('"1b62eec7fd2f07c5"'));
      expect(nativeProbe, contains('const long long pixel_count'));
      expect(nativeProbe, isNot(contains('const long long pixels =')));
      expect(sharedContract, contains('static_assert(sizeof(void*) == 8'));
      expect(sharedContract, contains('sizeof(std::size_t) == 8'));
      expect(probe, contains('await PdfRenderClient.start()'));
      expect(probe, contains('PDF_RENDER_PROBE_TRUSTED_LEAF'));
      expect(probe, contains('trusted: <String>[trustedLeaf]'));
      expect(probe, contains("details['signedCrypt'] = signedCrypt"));
      expect(probe, contains("encryptedCrypt?['keyLocked'] is bool"));
      expect(probe, contains("encryptedInfoCrypt['keyLocked'] is bool"));
      expect(probe, contains("signedCrypt?['keyLocked'] is bool"));
      expect(probe, contains('runningFacade._shards.isEmpty'));
      expect(probe, contains("'close': closed"));
      expect(probe, contains("'dispose': disposed"));
      expect(probe, contains('closeResults.length == 5'));
      for (final command in <String>[
        'facadeStartup',
        'open',
        'jpeg',
        'text',
        'search',
        'outline',
        'links',
        'docinfo',
        'signatures',
        'encryptedOpen',
        'encryptedRefusal',
        'encryptedText',
        'encryptedDocinfo',
        'signedEncrypted',
        'repairedPage',
      ]) {
        expect(probe, contains("'$command':"));
      }
      expect(probe, contains('await owned.renderJpeg'));
      expect(probe, contains('await owned.text'));
      expect(probe, contains('await owned.search'));
      expect(probe, contains('await owned.outline'));
      expect(probe, contains('await owned.links'));
      expect(probe, contains('await owned.docInfoRaw'));
      expect(probe, contains('await owned.signatures'));
      expect(adr, contains('Lot 645 migrated\nping, open, raw render and close'));
      expect(adr, contains('Lot 646 moves the Windows production open,'));
      expect(adr, contains('Windows starts zero Flutter/pdfrx'));
      expect(adr,
          contains('refuse an encrypted file that contains an\nobject stream'));
      expect(adr, contains('even when the raw walk discovers no signature'));
      expect(adr, contains('Base64 sidecars'));
      expect(adr, contains('Pixel hashing stays in the native C++ probe'));
      expect(adr, contains('not zero-copy end to end'));
    });
  });

  group('Lot 646 CI compiles native reads and direct-memory JPEG', () {
    final open = File('native/pdf_worker/document_open.cpp').readAsStringSync();
    final worker =
        File('native/pdf_worker/persistent_pdf_worker.cpp').readAsStringSync();
    final reads =
        File('native/pdf_worker/document_reads.cpp').readAsStringSync();
    final shared =
        File('native/worker/main/structure_read.inc').readAsStringSync();
    final jpeg =
        File('native/pdf_worker/pdf_jpeg_encoder.cpp').readAsStringSync();
    final api = File('native/common/pdf_render_c_api.cpp').readAsStringSync();
    final apiInternal =
        File('native/common/pdf_render_c_api_internal.h').readAsStringSync();
    final runner = File('windows/runner/CMakeLists.txt').readAsStringSync();
    final standalone = File('windows/worker/CMakeLists.txt').readAsStringSync();
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    final repair =
        File('native/pdf_worker/page_type_repair.h').readAsStringSync();
    final productionProbe =
        File('lib/render_worker/pdf_native_raw_probe.dart').readAsStringSync();
    final parityTest =
        File('test/page_type_repair_test.dart').readAsStringSync();

    test('native open has its fragment includes and honest refusal reasons', () {
      expect(open, contains('#include <cstdio>'));
      expect(open, contains('#include <cstdlib>'));
      expect(open, contains('SessionGuard session;'));
      expect(open, contains('DocumentGuard document(context);'));
      expect(open, contains('bool key_unlocked'));
      expect(open, contains('return key_unlocked ? "broken" : "password";'));
      expect(open, contains('pdfc_session_decrypt_pdf_ex'));
      expect(open, contains('context->core.OpenDocumentMemory'));
      expect(open, contains('PersistentOpenPasswordBytes'));
      expect(open, contains('RunOpenNativeDocumentSelfTest'));
      expect(open, contains('kPersistentOpenPasswordPad[i - length]'));
      expect(worker, contains('RunOpenNativeDocumentSelfTest()'));
      expect(open, isNot(contains('openDebug')));
      expect(open, isNot(contains('pdfc_session_decrypt_file')));
    });

    test('the portable C API keeps crypt linking out of macOS', () {
      expect(apiInternal, isNot(contains('../pdf_crypt/pdf_crypt_native.h')));
      expect(apiInternal, isNot(contains('pdfc_session_close')));
      expect(
          apiInternal,
          contains('void (*close_crypt_session)(std::uint64_t) = nullptr;'));
      expect(
          apiInternal,
          contains(
              'document->close_crypt_session(document->crypt_session);'));
      expect(open, contains('void CloseCryptSession(std::uint64_t handle)'));
      expect(open, contains('(void)pdfc_session_close(handle);'));
      expect(
          open,
          contains(
              'document.document->close_crypt_session = &CloseCryptSession;'));
    });

    test('reads borrow the open document and answer direct shard shapes', () {
      expect(reads, contains('ReadOpenDocumentJson'));
      expect(reads, contains('context->core.library_handle()'));
      expect(reads, contains('ReadPdfStructureDocument'));
      expect(reads, contains(r'\"ok\":true,'));
      expect(shared, contains('const PdfiumApi& api, void* document'));
      expect(shared, isNot(contains('api.close_document(document)')));
      expect(shared, isNot(contains('api.destroy_library()')));
      expect(worker, contains('command->string == "search"'));
      expect(worker, contains('command->string == "signatures"'));
      expect(worker, contains('LestangPdfDocumentReadJson'));
    });

    test('JPEG encodes the C++ vector with hard ceilings and no raw file', () {
      expect(worker, contains('LestangPdfRenderTileToBufferWithBudget'));
      expect(worker, contains('EncodeBgraMemoryToJpeg'));
      expect(worker, contains('pdf_render::JpegRenderBudget()'));
      expect(jpeg, contains('stbi_write_jpg_to_func'));
      expect(jpeg, contains('kMaxJpegEncodedBytes'));
      expect(jpeg, contains('RunPdfJpegEncoderSelfTest'));
      expect(jpeg, isNot(contains('ReadPixelFile')));
      expect(jpeg, isNot(contains('EncodeBgraFileToJpeg')));
      expect(api, contains('invalid portable render budget'));
    });

    test('no unused Dart pixel hash implementation remains', () {
      expect(File('lib/render_worker/pdf_render_probe.dart').existsSync(),
          isFalse);
      expect(File('lib/render_worker/pdf_fnv1a.dart').existsSync(), isFalse);
    });

    test('deterministic fixtures cover plain, repaired and encrypted commands', () {
      final generator = File('tools/ci/pdf_native_commands_fixture_gen.py')
          .readAsStringSync();
      final manifest = jsonDecode(
          File('test/corpus/native-commands-manifest.json').readAsStringSync())
          as Map<String, dynamic>;
      final fixtures = manifest['fixtures'] as Map<String, dynamic>;
      const expectedHashes = <String, String>{
        'pdf-render-probe.pdf':
            'bc82015e84311e5361ad869fc6ec71742eed6385747f6dbc488964c025def9b3',
        'pdf-render-encrypted.pdf':
            'a5301af1601baeefb96f9373aa42c6a18d48d27233498fc9ee9c2637ae36056e',
        'pdf-render-signed-encrypted.pdf':
            'b05e17afdf360624b760c56d6a49c99fe94fedf4888566fe1f9f0db2c1923ea1',
        'pdf-render-repaired.pdf':
            'cc1d644ff328031265d620d416281b0178137ed8af825473d0f6532d0ba4bd2c',
      };
      expect(manifest['password'], 'user123');
      expect(manifest['trustedRoot'],
          'cb1d864470e772d965ff4035ec3b9089ae7fafc7d6eceedb40197c02708a7f16');
      expect(manifest['trustedLeaf'],
          '1db92f840b03dfe9c609a8cdbe61faa0c85731f8a27efd0670db83b383bfcbad');
      expect(manifest['signedEncryptedByteRange'], <int>[0, 1222, 2998, 641]);
      expect(fixtures.length, 4);
      for (final entry in fixtures.entries) {
        final item = entry.value as Map<String, dynamic>;
        final bytes = base64Decode(
            File('test/corpus/${item['base64']}').readAsStringSync().trim());
        expect(bytes.length, item['bytes'], reason: entry.key);
        expect(sha256.convert(bytes).toString(), item['sha256'],
            reason: entry.key);
        expect(item['sha256'], expectedHashes[entry.key], reason: entry.key);
      }
      expect(generator, contains('assert FILE_KEY.hex() == "05502ea2c2"'));
      expect(generator,
          contains('the trailer /Encrypt reference must resolve'));
      expect(generator, contains('encrypted_objects[12] = ENCRYPT_DICTIONARY'));
      expect(generator, contains('"trustedLeaf": sig.out["fixtureLeafFingerprint"]'));
      expect(generator, contains('sig.fixture_cms(digest)'));
      expect(generator, contains('hashlib.sha256'));
      expect(generator, contains('base64.b64encode'));
    });

    test('page repair keeps the Dart whitespace and result parity', () {
      expect(repair, contains('IsDartRegexWhitespace'));
      expect(repair, contains('IsDartTrimWhitespace'));
      expect(repair, contains('SkipDartRegexWhitespace'));
      expect(repair, contains('FindUnsigned'));
      expect(repair, contains('FindNumberPair'));
      expect(repair, isNot(contains('#include <regex>')));
      expect(repair, contains('plain_hit && CarriesBrokenType(bytes)'));
      expect(repair, contains('if (CarriesBrokenType(body))'));
      expect(repair, contains('"Dart RegExp whitespace"'));
      expect(repair, contains('"indirect stream length refusal"'));
      expect(repair, contains('"Dart whitespace in the xref trailer"'));
      expect(repair, contains('"Dart trim and object-header whitespace"'));
      expect(parityTest,
          contains('Dart RegExp whitespace repairs a ProcSet array'));
      expect(parityTest,
          contains('an unrecognized ProcSet string keeps the Dart result shape'));
      expect(parityTest,
          contains('object headers and trimRight keep Dart Unicode semantics'));
    });

    test('a native dispose failure cannot skip the facade cleanup', () {
      final nativeDispose =
          productionProbe.indexOf("failure ??= 'native dispose:");
      final disposalStatus =
          productionProbe.indexOf("failure ??= 'native disposal status:");
      final facadeDispose =
          productionProbe.indexOf("failure ??= 'facade dispose:");
      expect(nativeDispose, greaterThan(-1));
      expect(disposalStatus, greaterThan(nativeDispose));
      expect(facadeDispose, greaterThan(disposalStatus));
    });

    test('every native worker build owns the new translation units', () {
      for (final build in <String>[runner, standalone, ci]) {
        expect(build, contains('document_open.cpp'));
        expect(build, contains('document_reads.cpp'));
        expect(build, contains('pdf_jpeg_encoder.cpp'));
        expect(build, contains('pdf_crypt_native.cpp'));
      }
      expect(ci, contains('pdf_document_open_win.o'));
      expect(ci, contains('pdf_document_reads_win.o'));
      expect(ci, contains('pdf_jpeg_encoder_win.o'));
    });
  });


  group('Lot 647 reusable native tile pool', () {
    test('slots are bounded, reusable and generation safe', () {
      final bridge =
          File('windows/runner/pdf_shared_tile_bridge.cpp').readAsStringSync();
      final ffi = File('lib/render_worker/pdf_shared_tile_ffi.dart')
          .readAsStringSync();
      final client = File('lib/render_worker/pdf_native_raw_client.dart')
          .readAsStringSync();
      expect(bridge, contains('LestangPdfSharedTilePoolAcquire'));
      expect(bridge, contains('BestFit'));
      expect(bridge, contains('state->allocated_bytes'));
      expect(bridge, contains('++slot->generation'));
      expect(bridge, contains('state->disposed'));
      expect(ffi, contains('Future<PdfSharedTileSection> acquire'));
      expect(ffi, contains('Duration(milliseconds: 20)'));
      expect(client, contains('int get pendingCount'));
      expect(client, contains('int get workerCount'));
    });

    test('the production probe proves concurrent workers and slot reuse', () {
      final probe = File('lib/render_worker/pdf_native_raw_probe.dart')
          .readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      expect(probe, contains('slotReuse'));
      expect(probe, contains('generationIncrease'));
      expect(probe, contains('concurrentWorkers'));
      expect(probe, contains('distinctConcurrentSlots'));
      expect(probe, contains('workerDisposal'));
      expect(ci, contains(r'$probeReport.poolOk'));
      expect(ci, contains(r'$probeReport.workerConfinement'));
      expect(ci, contains(r'$probeReport.workerDisposal'));
    });
  });

}



