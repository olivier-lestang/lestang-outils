/* UTF conversion utilities for the Lestang native i18n layer.
   *
   * Provides safe conversions between UTF-16 (ICU UChar) and UTF-8
   * (FFI boundary with Dart), plus locale code validation.
   *
   * Lot 637: Regional variants and localized formats.
   */
#ifndef LESTANG_NATIVE_I18N_UTF_UTILS_H
#define LESTANG_NATIVE_I18N_UTF_UTILS_H

#include <unicode/umachine.h>

#include <cstdint>
#include <string>

namespace lestang::i18n {

// Converts UTF-16 (UChar) to UTF-8 (std::string).
// Returns an empty string on error (null input, conversion failure).
// Thread-safe: no shared state.
std::string UcharToUtf8(const UChar* u_str, std::int32_t u_len);

// Converts UTF-8 (const char*) to UTF-16 (std::u16string).
// Used for input coming from Dart via FFI.
// Returns u"en_US" as fallback on conversion failure.
std::u16string Utf8ToU16String(const char* utf8);

// Validates a BCP 47 locale code.
// Allowed characters: a-z, A-Z, 0-9, underscore (_), hyphen (-).
// Returns false for null, empty, or invalid characters.
bool IsValidLocaleCode(const char* locale) noexcept;

// Safe conversion with fallback value.
// Guarantees a non-empty result or returns the fallback.
std::string SafeUcharToUtf8(const UChar* u_str, std::int32_t u_len,
                            const char* fallback = "Error") noexcept;

}  // namespace lestang::i18n

#endif  // LESTANG_NATIVE_I18N_UTF_UTILS_H
