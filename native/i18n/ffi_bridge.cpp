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

namespace {

// Copies an answer into the block the Dart side frees with
// freeStringFFI. memcpy rather than strncpy: the /W4 /WX of the runner
// turns the deprecation of strncpy into a build failure, and the
// length is known here, terminator included.
char* Export(const std::string& text) {
  char* buffer = static_cast<char*>(malloc(text.length() + 1));
  if (buffer != nullptr) {
    memcpy(buffer, text.c_str(), text.length() + 1);
  }
  return buffer;
}

}  // namespace

extern "C" {

// Formats a number. Returns a newly allocated UTF-8 string.
//Caller must free with free().
__declspec(dllexport) char* formatNumberFFI(
    double value, const char* locale, int max_decimals) {
  return Export(lestang::i18n::FormatNumber(value, locale, max_decimals));
}

// Formats a date. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* formatDateFFI(
    int year, int month, int day, const char* locale) {
  return Export(lestang::i18n::FormatDate(year, month, day, locale));
}

// Formats a time. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* formatTimeFFI(
    int hour, int minute, const char* locale) {
  return Export(lestang::i18n::FormatTime(hour, minute, locale));
}

// Formats a currency. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* formatCurrencyFFI(
    double amount, const char* locale, const char* currency_code) {
  return Export(
      lestang::i18n::FormatCurrency(amount, locale, currency_code));
}

// Selects a font for a locale. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* selectFontFFI(const char* locale, int is_windows) {
  return Export(
      lestang::i18n::SelectFontForLocale(locale, is_windows != 0));
}

// Resolves a locale with fallback. Returns a newly allocated UTF-8 string.
__declspec(dllexport) char* resolveLocaleFFI(const char* locale) {
  return Export(lestang::i18n::ResolveLocale(locale));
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
