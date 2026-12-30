/* Implementation of font selection utilities. */
#include "font_utils.h"

#include <windows.h>

#include <algorithm>
#include <cctype>
#include <cstring>
#include <unordered_set>

namespace lestang::i18n {

std::string ExtractLanguage(const char* locale) {
  if (locale == nullptr) return "";
  std::string loc(locale);
  size_t pos = loc.find_first_of("_-");
  return pos == std::string::npos ? loc : loc.substr(0, pos);
}

bool IsSegoeUISupported(const char* locale) {
  static const std::unordered_set<std::string> kSupportedLangs = {
    // Latin extended
    "fr", "en", "es", "pt", "it", "de", "nl", "da", "nb", "sv",
    "fi", "pl", "cs", "sk", "sl", "hr", "bs", "sq", "mk", "ro",
    "hu", "et", "lv", "lt", "mt", "ga", "cy", "eu", "ca", "gl",
    "vi", "tr", "az", "kk", "ky", "tg", "uz",
    // Cyrillic
    "ru", "uk", "be", "bg", "sr",
    // Greek
    "el",
    // Hebrew
    "he", "yi",
    // Arabic
    "ar", "fa", "ur", "ps", "sd", "ug", "ku",
    // Armenian
    "hy",
    // Georgian
    "ka",
    // Other scripts supported by Segoe UI
    "hi", "mr", "ne",  // Devanagari (partial)
    "th",              // Thai
    "lo",              // Lao
    "km",              // Khmer
    "my",              // Myanmar
  };

  std::string lang = ExtractLanguage(locale);
  return kSupportedLangs.count(lang) > 0;
}

bool IsFontAvailable(const char* font_name) {
  if (font_name == nullptr) return false;

  HKEY h_key;
  if (RegOpenKeyExA(HKEY_LOCAL_MACHINE,
                    "SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\Fonts",
                    0, KEY_READ, &h_key) != ERROR_SUCCESS) {
    return false;
  }

  char value_name[256];
  DWORD value_size = sizeof(value_name);
  LONG result = RegQueryValueExA(h_key, font_name, nullptr, nullptr,
                                  reinterpret_cast<LPBYTE>(value_name),
                                  &value_size);
  RegCloseKey(h_key);
  return result == ERROR_SUCCESS;
}

std::string SelectFontForLocale(const char* locale, bool is_windows) {
  if (!is_windows) {
    return "";  // System default on macOS, Linux, etc.
  }

  if (!IsSegoeUISupported(locale)) {
    return "";  // CJK or unsupported script: system default
  }

  // Try Segoe UI Variable Display first (Windows 11+).
  if (IsFontAvailable("Segoe UI Variable Display")) {
    return "Segoe UI Variable Display";
  }

  // Fallback to Segoe UI.
  if (IsFontAvailable("Segoe UI")) {
    return "Segoe UI";
  }

  return "";  // System default.
}

int GetSemiboldWeight() {
  return 600;  // FW_SEMIBOLD equivalent
}

}  // namespace lestang::i18n
