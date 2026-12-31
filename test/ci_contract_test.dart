/* Lot 580: the CI contracts of the lots walk one file. Every
   original suite keeps its header, its lot group and its pins
   verbatim below; the consolidation never rewrites an
   assertion, it only packs the suites ( a colliding private
   class walks the prefix of its lot ). The ceiling pin of
   the living comment walks here too (85 pins of 311-644).
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';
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
  var source = File('native/worker/main.cpp').readAsStringSync();
  const fragments = [
    'core',
    'docinfo',
    'crypt_parser',
    'signature',
    'image_params',
    'image_apple',
    'render_apple',
    'structure_apple',
    'process_apple',
    'entry_platform',
    'self_test',
    'dispatch',
  ];
  for (final fragment in fragments) {
    source = source.replaceFirstMapped(
      '#include "main/$fragment.inc"\n',
      (_) => File('native/worker/main/$fragment.inc').readAsStringSync(),
    );
  }
  return source;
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
        expect(ci, contains('311-644'));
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
