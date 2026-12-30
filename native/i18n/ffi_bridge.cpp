/* FFI bridge exports for Dart <-> C++ communication.
   *
   * Lot 637: Exposes i18n functions to Dart via C ABI.
   * All strings are UTF-8 at the FFI boundary.
   */
#include <stdlib.h>
#include <string.h>

#include "icu_wrapper.h"
#include "font_utils.h"
#include "utf_utils.h"

extern "C" {

// Formats a number. Returns a newly allocated UTF-8 string.
//Caller must free with free().
__declspec(dllexport) char* formatNumberFFI(
    double value, const char* locale, int max_decimals) {
  std::string result = lestang::i18n::FormatNumber(value, locale, max_decimals);
  char* buffer = static_cast<char*>(malloc(result.length() + 1));
  if (buffer != nullptr) {
    strncpy(buffer, result.c_str(), result.length() + 1);
  }
  return buffer;
}

// Formats a date. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* formatDateFFI(
    int year, int month, int day, const char* locale) {
  std::string result = lestang::i18n::FormatDate(year, month, day, locale);
  char* buffer = static_cast<char*>(malloc(result.length() + 1));
  if (buffer != nullptr) {
    strncpy(buffer, result.c_str(), result.length() + 1);
  }
  return buffer;
}

// Formats a time. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* formatTimeFFI(
    int hour, int minute, const char* locale) {
  std::string result = lestang::i18n::FormatTime(hour, minute, locale);
  char* buffer = static_cast<char*>(malloc(result.length() + 1));
  if (buffer != nullptr) {
    strncpy(buffer, result.c_str(), result.length() + 1);
  }
  return buffer;
}

// Formats a currency. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* formatCurrencyFFI(
    double amount, const char* locale, const char* currency_code) {
  std::string result = lestang::i18n::FormatCurrency(amount, locale, currency_code);
  char* buffer = static_cast<char*>(malloc(result.length() + 1));
  if (buffer != nullptr) {
    strncpy(buffer, result.c_str(), result.length() + 1);
  }
  return buffer;
}

// Selects a font for a locale. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* selectFontFFI(const char* locale, int is_windows) {
  std::string result = lestang::i18n::SelectFontForLocale(
      locale, is_windows != 0);
  char* buffer = static_cast<char*>(malloc(result.length() + 1));
  if (buffer != nullptr) {
    strncpy(buffer, result.c_str(), result.length() + 1);
  }
  return buffer;
}

// Resolves a locale with fallback. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* resolveLocaleFFI(const char* locale) {
  std::string result = lestang::i18n::ResolveLocale(locale);
  char* buffer = static_cast<char*>(malloc(result.length() + 1));
  if (buffer != nullptr) {
    strncpy(buffer, result.c_str(), result.length() + 1);
  }
  return buffer;
}

// True when the ICU data of the vendor answers for the process. 1 or 0.
__declspec(dllexport) int isDataAvailableFFI(void) {
  return lestang::i18n::IsDataAvailable() ? 1 : 0;
}

// True when the shipped data carries the locale of its own. 1 or 0.
__declspec(dllexport) int isLocaleCompleteFFI(const char* locale) {
  return lestang::i18n::IsLocaleComplete(locale) ? 1 : 0;
}

// Frees a string allocated by the FFI functions.
__declspec(dllexport) void freeStringFFI(char* str) {
  if (str != nullptr) {
    free(str);
  }
}

}  // extern "C"
