/* Font selection utilities for localized text rendering.
   *
   * Lot 637: Selects the appropriate font based on locale and platform.
   * Windows: Segoe UI Variable Display Semibold (with Segoe UI fallback)
   * for languages supported by Segoe UI (Latin, Cyrillic, Greek, Hebrew,
   * Arabic, Armenian, Georgian, etc.).
   * CJK languages: system default font (Microsoft YaHei, etc.).
   * Other platforms: system default font.
   */
#ifndef LESTANG_NATIVE_I18N_FONT_UTILS_H
#define LESTANG_NATIVE_I18N_FONT_UTILS_H

#include <string>

namespace lestang::i18n {

// Checks if a language is supported by Segoe UI font.
// Covers: Latin, Cyrillic, Greek, Hebrew, Arabic, Armenian, Georgian,
// and other scripts supported by Segoe UI.
// Returns false for CJK (zh, ja, ko) and unsupported scripts.
bool IsSegoeUISupported(const char* locale);

// Extracts the language code from a locale string.
// "fr_FR" -> "fr", "en-US" -> "en", "zh_Hans" -> "zh"
std::string ExtractLanguage(const char* locale);

// Selects the font name for a given locale and platform.
// Returns empty string if system default should be used.
// Windows: "Segoe UI Variable Display" or "Segoe UI" (fallback)
// Other platforms: "" (system default)
std::string SelectFontForLocale(const char* locale, bool is_windows);

// Checks if a font is available on the system (Windows Registry).
// Returns true if the font is installed.
bool IsFontAvailable(const char* font_name);

// Gets the font weight for semibold (600).
// Returns FW_SEMIBOLD on Windows, or a generic weight value.
int GetSemiboldWeight();

}  // namespace lestang::i18n

#endif  // LESTANG_NATIVE_I18N_FONT_UTILS_H
