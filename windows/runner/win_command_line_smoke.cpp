/* Dynamic vectors for the portable Windows argument quoting helper.
   Linux proves the exact bytes of the command line. Windows additionally
   asks CommandLineToArgvW to parse them back. No process is spawned.
   SPDX-License-Identifier: MIT. */
#include "win_command_line.h"

#include <cstdio>
#include <string>
#include <vector>

#ifdef _WIN32
#include <windows.h>
#include <shellapi.h>
#endif

namespace {

int failures = 0;

void Check(bool condition, int line) {
  if (!condition) {
    std::printf("NOT OK %d\n", line);
    failures++;
  }
}

void CheckRoundTrip(const std::wstring &input, int line) {
#ifdef _WIN32
  const std::wstring command = os_sandbox::QuoteWindowsArg(input);
  int count = 0;
  LPWSTR *argv = CommandLineToArgvW(command.c_str(), &count);
  Check(argv != nullptr, line);
  if (argv != nullptr) {
    /* Keep the failed vector in the public CI annotations. A line number
       alone cannot distinguish the parser contract from a bad test vector. */
    if (count != 1 || input != argv[0]) {
      std::printf("round trip NOT OK line %d, count %d\n", line, count);
      std::wprintf(L"input=[%ls]\ncommand=[%ls]\n", input.c_str(),
                   command.c_str());
      if (count > 0) std::wprintf(L"actual=[%ls]\n", argv[0]);
      failures++;
    }
    LocalFree(argv);
  }
#else
  (void)input;
  (void)line;
#endif
}

}  // namespace

int main() {
  using os_sandbox::QuoteWindowsArg;
  Check(QuoteWindowsArg(L"") == L"\"\"", __LINE__);
  Check(QuoteWindowsArg(L"abc") == L"\"abc\"", __LINE__);
  Check(QuoteWindowsArg(L"a b") == L"\"a b\"", __LINE__);
  Check(QuoteWindowsArg(L"a\"b") == L"\"a\\\"b\"", __LINE__);
  Check(QuoteWindowsArg(L"abc\\") == L"\"abc\\\\\"", __LINE__);

  std::wstring quoted = L"a";
  quoted.append(2, L'\\');
  quoted.push_back(L'"');
  quoted += L"b";
  std::wstring expected = L"\"a";
  expected.append(5, L'\\');
  expected += L"\"b\"";
  Check(QuoteWindowsArg(quoted) == expected, __LINE__);

  std::wstring ordinary = L"a";
  ordinary.append(2, L'\\');
  ordinary += L"b";
  std::wstring ordinaryExpected = L"\"a";
  ordinaryExpected.append(2, L'\\');
  ordinaryExpected += L"b\"";
  Check(QuoteWindowsArg(ordinary) == ordinaryExpected, __LINE__);

  const std::vector<std::wstring> inputs = {
      L"", L"abc", L"a b", L"a\"b", L"abc\\", quoted, ordinary,
      L"--worker", L"C:\\Program Files\\Lestang Outils\\app.exe"};
  for (const std::wstring &input : inputs) {
    CheckRoundTrip(input, __LINE__);
  }
#ifdef _WIN32
  const std::wstring command =
      QuoteWindowsArg(L"C:\\Program Files\\app.exe") + L" " +
      QuoteWindowsArg(quoted);
  int count = 0;
  LPWSTR *argv = CommandLineToArgvW(command.c_str(), &count);
  Check(argv != nullptr, __LINE__);
  if (argv != nullptr) {
    Check(count == 2, __LINE__);
    if (count == 2) {
      Check(std::wstring(argv[0]) == L"C:\\Program Files\\app.exe", __LINE__);
      Check(std::wstring(argv[1]) == quoted, __LINE__);
    }
    LocalFree(argv);
  }
#endif

  if (failures == 0) {
    std::puts("win command line smoke OK");
    return 0;
  }
  std::printf("win command line smoke NOT OK: %d failures\n", failures);
  return 1;
}
