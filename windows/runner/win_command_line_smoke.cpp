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

#ifdef _WIN32
/* ASCII-only diagnostics keep the CI annotation readable and avoid mixing
   narrow and wide orientations on the same MSVC stdout stream. */
std::string DebugWide(const std::wstring &value) {
  std::string out;
  for (const wchar_t c : value) {
    const unsigned int u = static_cast<unsigned int>(c);
    if (u >= 0x20 && u <= 0x7e && c != L'\\' && c != L'"') {
      out.push_back(static_cast<char>(u));
    } else {
      char escaped[7];
      std::snprintf(escaped, sizeof(escaped), "\\u%04x", u & 0xffff);
      out += escaped;
    }
  }
  return out;
}
#endif

void CheckRoundTrip(const std::wstring &input, int line) {
#ifdef _WIN32
  /* CommandLineToArgvW parses argv[0], the program name, by different rules:
     backslashes there are literal. Test the quoted value as argv[1], which
     is the position where CreateProcessW places every worker argument. */
  const std::wstring command = os_sandbox::QuoteWindowsArg(L"program.exe") +
                               L" " + os_sandbox::QuoteWindowsArg(input);
  int count = 0;
  LPWSTR *argv = CommandLineToArgvW(command.c_str(), &count);
  Check(argv != nullptr, line);
  if (argv != nullptr) {
    /* Keep the whole failed vector on one public CI annotation line. */
    if (count != 2 || input != argv[1]) {
      const std::string actual =
          count > 1 ? DebugWide(argv[1]) : std::string();
      std::printf(
          "round trip NOT OK line %d, count %d, input=[%s], "
          "command=[%s], actual=[%s]\n",
          line, count, DebugWide(input).c_str(), DebugWide(command).c_str(),
          actual.c_str());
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
