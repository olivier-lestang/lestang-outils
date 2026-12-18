/* Lot 468: the harness and the build of the user see the same warnings.
   MSVC answered C4996 on the getenv of the crypt core, windows/CMakeLists
   compiles that core with /W4 /WX, and the cl lines of the native-msvc job
   passed /D_CRT_SECURE_NO_WARNINGS: the CI stayed green while
   `flutter run -d windows` stopped building on the machine of the user.
   The define is gone from both sides, native/pdf_crypt/pdfc_env.h reads the
   environment on both compilers, and this file pins the three halves of
   that contract: no define anywhere, both sources go through the reader,
   and the /W4 /WX of the real build stays in place.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final cmake = File('windows/CMakeLists.txt').readAsStringSync();
  final env = File('native/pdf_crypt/pdfc_env.h').readAsStringSync();
  final core = File('native/pdf_crypt/pdf_crypt_native.cpp').readAsStringSync();
  final smoke =
      File('native/pdf_crypt/pdf_crypt_smoke.cpp').readAsStringSync();

  /* the comment above the msvc job names the symbol on purpose, so the
     check reads the command lines only: a YAML line that opens on '#' is
     prose, every other line is a flag cl would really receive */
  final commands = ci
      .split('\n')
      .where((String line) => !line.trimLeft().startsWith('#'))
      .join('\n');

  test('no harness defines _CRT_SECURE_NO_WARNINGS', () {
    expect(commands.contains('_CRT_SECURE_NO_WARNINGS'), isFalse,
        reason: 'the CI must see the warnings the build of the user sees');
    expect(cmake.contains('_CRT_SECURE_NO_WARNINGS'), isFalse,
        reason: 'the diagnostic that broke the Windows build stays alive');
  });

  test('the real build still holds the warnings as errors', () {
    expect(cmake.contains('/W4 /WX'), isTrue,
        reason: 'without /WX the C4996 of a getenv comes back unnamed');
  });

  test('the reader owns its buffer on MSVC and leaks nothing', () {
    expect(env.contains('inline std::string pdfcEnv(const char *name)'), isTrue,
        reason: 'the cores share one reader, not two copies');
    expect(env.contains('_dupenv_s(&raw, &len, name)'), isTrue,
        reason: 'MSVC needs the secure twin, getenv is a C4996');
    expect(env.contains('std::free(raw);'), isTrue,
        reason: '_dupenv_s allocates, the reader frees what it took');
  });

  test('the crypt core reads its switch through the reader', () {
    expect(core.contains('#include "pdfc_env.h"'), isTrue);
    expect(core.contains('pdfcEnv("PDFC_NO_AESNI")'), isTrue);
    expect(core.contains('std::getenv('), isFalse,
        reason: 'a getenv in the core breaks the Windows build again');
  });

  test('the smoke reads its temporary folder through the reader', () {
    expect(smoke.contains('#include "pdfc_env.h"'), isTrue);
    expect(smoke.contains('pdfcEnv("TMPDIR")'), isTrue);
    expect(smoke.contains('pdfcEnv("TEMP")'), isTrue);
    expect(smoke.contains('std::getenv('), isFalse,
        reason: 'the smoke compiles under the same /W4 /WX on the runner');
    expect(smoke.contains('_wfopen_s('), isTrue,
        reason: '_wfopen is the C4996 the first green run found');
    expect(smoke.contains('_wfopen('), isFalse,
        reason: 'the wide open answers a handle, not a deprecation');
  });
}
