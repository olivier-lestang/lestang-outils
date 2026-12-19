#ifndef LESTANG_OUTILS_WIN_COMMAND_LINE_H
#ifndef LESTANG_OUTILS_WIN_COMMAND_LINE_H
#define LESTANG_OUTILS_WIN_COMMAND_LINE_H

#include <string>

namespace os_sandbox {

/* Quotes ONE worker argument for CreateProcessW using the backslash rules
   that CommandLineToArgvW applies from argv[1] onward. The function is
   portable so the native CI can execute its vectors on Linux; the Windows
   smoke additionally performs a real CommandLineToArgvW round trip in that
   argument position. argv[0] is the executable name and follows simpler,
   different parser rules; Windows executable paths cannot contain quotes
   and cannot end in a backslash, so the same wrapper is safe for the valid
   canonical executable paths accepted by Spawn.

   Backslashes only have a special meaning before a quote or at the end
   of the quoted argument. Their count is therefore doubled in those two
   positions, and a literal quote receives one extra escaping backslash. */
inline std::wstring QuoteWindowsArg(const std::wstring &arg) {
  std::wstring out;
  out.push_back(L'"');
  size_t backslashes = 0;
  for (const wchar_t c : arg) {
    if (c == L'\\') {
      backslashes++;
      continue;
    }
    if (c == L'"') {
      out.append(backslashes * 2 + 1, L'\\');
      out.push_back(L'"');
    } else {
      out.append(backslashes, L'\\');
      out.push_back(c);
    }
    backslashes = 0;
  }
  out.append(backslashes * 2, L'\\');
  out.push_back(L'"');
  return out;
}

}  // namespace os_sandbox

#endif  // LESTANG_OUTILS_WIN_COMMAND_LINE_H
