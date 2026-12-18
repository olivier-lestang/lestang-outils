/* The environment of the crypt core, read without C4996.

   Lot 468: MSVC marks getenv as unsafe and raises C4996, and this project
   compiles every core of native/ with /W4 /WX in windows/CMakeLists.txt,
   so the warning was a fatal C2220 on the machine of the user while the CI
   stayed green: the cl lines of the runner passed
   /D_CRT_SECURE_NO_WARNINGS and the CMake build of windows/ never did. The
   define is gone from both sides now, and this reader is the one way the
   core and its smoke touch the environment, so the compiler of the CI and
   the compiler of the user read the same code with the same warnings.

   pdfcEnv answers the value, or an empty string when the variable is
   unset. _dupenv_s owns the malloc it hands back, so the string takes a
   copy and the buffer goes back at once: no caller owns anything, and the
   bytes of a UTF-8 value survive untouched on both platforms.

   SPDX-License-Identifier: MIT. */

#ifndef PDFC_ENV_H
#define PDFC_ENV_H

#include <cstdlib>
#include <string>

inline std::string pdfcEnv(const char *name) {
  if (name == nullptr) return std::string();
#if defined(_MSC_VER)
  char *raw = nullptr;
  size_t len = 0;
  if (_dupenv_s(&raw, &len, name) != 0 || raw == nullptr) return std::string();
  const std::string value(raw);
  std::free(raw);
  return value;
#else
  const char *raw = std::getenv(name);
  return raw == nullptr ? std::string() : std::string(raw);
#endif
}

#endif /* PDFC_ENV_H */
