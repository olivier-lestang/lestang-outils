/* Implementation of UTF conversion utilities. */
#include "utf_utils.h"

// The vendor header never decides the build, the /W4 /WX of the runner
// applies to the code below only ( the idiom of imgc_stb.cpp ).
#if defined(_MSC_VER)
#pragma warning(push, 0)
#endif
#include <unicode/ustring.h>
#if defined(_MSC_VER)
#pragma warning(pop)
#endif

#include <cctype>
#include <cstring>
#include <vector>

namespace lestang::i18n {

std::string UcharToUtf8(const UChar* u_str, std::int32_t u_len) {
  if (u_str == nullptr || u_len <= 0) {
    return "";
  }

  UErrorCode status = U_ZERO_ERROR;

  // Step 1: Compute the required UTF-8 length.
  std::int32_t utf8_len = 0;
  u_strToUTF8(nullptr, 0, &utf8_len, u_str, u_len, &status);

  if (status != U_BUFFER_OVERFLOW_ERROR && U_FAILURE(status)) {
    return "";
  }

  // Step 2: Allocate exact buffer.
  std::vector<char> buffer(static_cast<size_t>(utf8_len) + 1, '\0');

  // Step 3: Perform the conversion.
  status = U_ZERO_ERROR;
  u_strToUTF8(buffer.data(), static_cast<std::int32_t>(buffer.size()),
              nullptr, u_str, u_len, &status);

  if (U_FAILURE(status)) {
    return "";
  }

  return std::string(buffer.data());
}

std::u16string Utf8ToU16String(const char* utf8) {
  if (utf8 == nullptr) {
    return u"";
  }

  UErrorCode status = U_ZERO_ERROR;
  UChar buffer[256];
  std::int32_t len = 0;

  u_strFromUTF8(buffer, 256, &len, utf8, -1, &status);

  if (U_FAILURE(status)) {
    return u"en_US";  // Safe fallback locale.
  }

  return std::u16string(reinterpret_cast<const char16_t*>(buffer),
                        static_cast<std::size_t>(len));
}

bool IsValidLocaleCode(const char* locale) noexcept {
  if (locale == nullptr || strlen(locale) == 0) {
    return false;
  }

  for (const char* p = locale; *p != '\0'; ++p) {
    const unsigned char c = static_cast<unsigned char>(*p);
    if (!std::isalnum(c) && c != '_' && c != '-') {
      return false;
    }
  }
  return true;
}

std::string SafeUcharToUtf8(const UChar* u_str, std::int32_t u_len,
                            const char* fallback) noexcept {
  try {
    std::string result = UcharToUtf8(u_str, u_len);
    return result.empty() ? (fallback != nullptr ? fallback : "Error") : result;
  } catch (...) {
    return fallback != nullptr ? fallback : "Error";
  }
}

}  // namespace lestang::i18n
