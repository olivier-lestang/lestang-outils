/* Lot 498: source contracts for the Windows-only sandbox boundary.
   The portable quoting vectors and the Windows CommandLineToArgvW round
   trip are dynamic proofs in win_command_line_smoke.cpp. ACLs, AppContainer
   and handle ownership still require the Windows runner; these source
   checks do not pretend to execute them on Linux.
   SPDX-License-Identifier: MIT. */
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final native = File('windows/runner/os_sandbox.cpp').readAsStringSync();
  final quoting = File('windows/runner/win_command_line.h').readAsStringSync();
  final smoke =
      File('windows/runner/win_command_line_smoke.cpp').readAsStringSync();
  final ci = File('.github/workflows/ci.yml').readAsStringSync();
  final docs = File('docs/ffi-robustesse.md').readAsStringSync();
  final client =
      File('lib/render_worker/pdf_render_client.dart').readAsStringSync();
  final bundle =
      File('lib/core/os_sandbox/src/sandbox_bundle.dart').readAsStringSync();

  final spawnAt = native.indexOf('DWORD Spawn(');
  final spawnEnd = native.indexOf('// Locks a directory', spawnAt);
  final spawn = spawnAt >= 0 && spawnEnd > spawnAt
      ? native.substring(spawnAt, spawnEnd)
      : '';

  test('the UTF conversions allocate what Windows writes', () {
    expect(native, contains('s.data(), bytes, nullptr, 0'));
    expect(native, contains("std::wstring w(static_cast<size_t>(n), L'\\0');"));
    expect(native, contains('w.data(), wide, nullptr, 0, nullptr, nullptr'));
    expect(native, contains("std::string s(static_cast<size_t>(n), '\\0');"));
    expect(native, contains('MB_ERR_INVALID_CHARS'));
    expect(native, contains('WC_ERR_INVALID_CHARS'));
    expect(native, isNot(contains('w.c_str(), -1, w.data(), n)')));
  });

  test('the job handle has one owner on every spawn refusal', () {
    expect(spawn, contains('HANDLE job = MakeJob(ocr, memoryMb);'));
    expect(spawn, contains('ScopedHandle jobGuard(job);'));
    expect(spawn, contains('jobGuard.release();'));
    expect(spawn, isNot(contains('CloseHandle(job)')));
    expect(spawn.indexOf('ScopedHandle jobGuard(job);'),
        greaterThan(spawn.indexOf('if (job == nullptr)')));
    expect(native, contains('ScopedHandle(const ScopedHandle &) = delete;'));
  });

  test('the command line uses the checked Windows quoting', () {
    expect(spawn, contains('os_sandbox::QuoteWindowsArg(exePath)'));
    expect(spawn, contains('os_sandbox::QuoteWindowsArg(a)'));
    expect(spawn, contains('TryToWide(a, &wide)'));
    expect(spawn, contains('ScopedHandle processGuard(pi.hProcess)'));
    expect(spawn, contains('ScopedAttributeList attrsGuard(attrs)'));
    expect(spawn, contains('processGuard.release()'));
    expect(spawn, contains('cmd.size() >= 32767'));
    expect(quoting, contains('out.append(backslashes * 2 + 1'));
    expect(quoting, contains('out.append(backslashes * 2, L'));
    expect(smoke, contains('CommandLineToArgvW'));
    expect(smoke, contains('QuoteWindowsArg(L"abc\\\\")'));
    expect(ci, contains('win_command_line_smoke'));
  });

  test('native paths stay under the canonical container root', () {
    expect(native, contains('bool CanonicalContainerPath('));
    expect(native, contains('std::filesystem::canonical'));
    expect(native, contains('_wcsnicmp'));
    expect(spawn, contains('CanonicalContainerPathUtf8(exe, &exePath)'));
    expect(spawn, contains('CanonicalContainerPathUtf8(workDir, &workPath)'));
    expect(native.split('CanonicalContainerPathUtf8(path, &canonical)').length - 1, 2,
        reason: 'hardenDir and dirAcl must share the same boundary');
    expect(client, contains("createTemp('lestang-render-')"));
    expect(bundle, contains('Future<String?> containerBundleExe()'));
  });

  test('the documentation keeps the dynamic and residual limits explicit', () {
    expect(docs, contains('Lot 498'));
    expect(docs, contains('CommandLineToArgvW'));
    expect(docs, contains('course'));
    expect(docs, contains('ACL'));
  });
}
