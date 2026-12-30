/* ICU wrapper for localized number, date, and currency formatting.
   *
   * Lot 637: Regional variants support (fr_FR, fr_CH, en_US, en_GB, etc.)
   * Uses ICU (International Components for Unicode) for CLDR data.
   */
#ifndef LESTANG_NATIVE_I18N_ICU_WRAPPER_H
#define LESTANG_NATIVE_I18N_ICU_WRAPPER_H

#include <string>

namespace lestang::i18n {

// Formats a number according to the locale.
// max_decimals: -1 for locale default, >=0 to force decimal count.
// Examples:
//   FormatNumber(1234.56, "fr_FR")     -> "1 234,56"
//   FormatNumber(1234.56, "fr_CH")     -> "1'234.56"
//   FormatNumber(1234.56, "en_US")     -> "1,234.56"
//   FormatNumber(1234.56, "fr_FR", 0)  -> "1 235"
std::string FormatNumber(double value, const char* locale,
                         int max_decimals = -1);

// Formats a date according to the locale.
// Uses short date format.
// Examples:
//   FormatDate(2026, 12, 31, "en_US") -> "12/31/2026"
//   FormatDate(2026, 12, 31, "en_GB") -> "31/12/2026"
//   FormatDate(2026, 12, 31, "fr_FR") -> "31/12/2026"
std::string FormatDate(int year, int month, int day, const char* locale);

// Formats a time according to the locale (12h vs 24h).
// Examples:
//   FormatTime(14, 30, "fr_FR") -> "14:30"
//   FormatTime(14, 30, "en_US") -> "02:30 PM"
std::string FormatTime(int hour, int minute, const char* locale);

// Formats a currency amount according to the locale.
// Examples:
//   FormatCurrency(100.0, "fr_FR", "EUR") -> "100,00 €"
//   FormatCurrency(100.0, "en_US", "USD") -> "$100.00"
std::string FormatCurrency(double amount, const char* locale,
                           const char* currency_code);

// Resolves a locale with fallback chain.
// Tries: exact locale -> language only -> "en_US".
std::string ResolveLocale(const char* requested);

// === Lot 637: the data of the vendored ICU and the coverage it keeps ===

// Points ICU at the folder of the module, once per process. The data
// of the vendor ( native/i18n/vendor/icu/bin ) rides beside the
// executable, as its own icudt DLL or as icudt79l.dat; the loader of
// Windows finds the DLL alone, the .dat needs a directory and ICU
// reads only the one this call sets. Cheap after the first pass ( a
// call_once ), every formatter of this header walks it first.
void EnsureDataDirectory();

// True when the ICU data of the process answers: the root bundle
// loads and serves en_US. A runner that links this core without the
// vendor folder answers false, lib/core/native_i18n.dart reads it
// through isDataAvailableFFI and refuses to format rather than answer
// the empty defaults of the root bundle.
bool IsDataAvailable();

// True when the data carries a locale of its own instead of the
// patterns of an ancestor. The filter of native/i18n/icu-data-filter.json
// keeps every language, so fr, fr_CA, fr_CH and en_GB answer true,
// while a locale the data does not know ( xx_YY ) reaches the default
// locale and answers false. The formatters above never refuse an
// incomplete locale: they format it as ICU resolves it, and a caller
// that wants to warn the user reads this first.
bool IsLocaleComplete(const char* locale);

}  // namespace lestang::i18n

#endif  // LESTANG_NATIVE_I18N_ICU_WRAPPER_H
