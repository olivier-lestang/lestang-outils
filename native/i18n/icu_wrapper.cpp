/* Implementation of ICU wrapper for localized formatting.
 *
 * Lot 637: the ICU that answers here is the vendor of
 * native/i18n/vendor/icu, installed beside the executable by
 * windows/CMakeLists.txt. The data of the lot rides as icudt79.dll, the
 * DLL that icuuc79.dll imports, so the CLDR of the lot answers without
 * the machine carrying any ICU of its own.
 */
#include "icu_wrapper.h"

// The C headers of ICU alone. Its C++ facade ( numfmt.h and its
// siblings ) marks the release classes dllexport and MSVC answers
// C4275 the moment a plain class derives from one of them, a warning
// the /W4 /WX of the runner turns into a build failure. Nothing below
// needs that facade, the C entries of <unicode/ustring.h>, udat.h,
// ucal.h and unum.h carry every call. The push, 0 around them is the
// idiom of imgc_stb.cpp: a vendor header never decides the build, the
// /W4 /WX below applies to the code of the lot only.
#if defined(_MSC_VER)
#pragma warning(push, 0)
#endif
#include <unicode/putil.h>
#include <unicode/ucal.h>
#include <unicode/udat.h>
#include <unicode/unum.h>
#include <unicode/ustring.h>
#if defined(_MSC_VER)
#pragma warning(pop)
#endif

#include <cstdint>
#include <cstring>
#include <memory>
#include <mutex>
#include <string>

#if defined(_WIN32)
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#endif

#include "utf_utils.h"

namespace lestang::i18n {

namespace {

// RAII deleter for ICU NumberFormat.
struct NumberFormatDeleter {
  void operator()(UNumberFormat* fmt) const {
    if (fmt != nullptr) unum_close(fmt);
  }
};
using UniqueNumberFormat = std::unique_ptr<UNumberFormat, NumberFormatDeleter>;

// RAII deleter for ICU DateFormat.
struct DateFormatDeleter {
  void operator()(UDateFormat* fmt) const {
    if (fmt != nullptr) udat_close(fmt);
  }
};
using UniqueDateFormat = std::unique_ptr<UDateFormat, DateFormatDeleter>;

// The folder of the executable, as the system spells it: ICU reads the
// data directory in the charset of the platform, and the wide call
// keeps a profile folder with accents intact.
std::string ExecutableDirectory() {
#if defined(_WIN32)
  wchar_t wide[MAX_PATH];
  const DWORD length = ::GetModuleFileNameW(nullptr, wide, MAX_PATH);
  if (length == 0 || length >= MAX_PATH) return std::string();
  const std::wstring module(wide, length);
  const std::wstring::size_type slash = module.find_last_of(L"\\/");
  if (slash == std::wstring::npos) return std::string();
  const std::wstring folder = module.substr(0, slash);
  const int size = ::WideCharToMultiByte(
      CP_ACP, 0, folder.c_str(), static_cast<int>(folder.size()), nullptr, 0,
      nullptr, nullptr);
  if (size <= 0) return std::string();
  std::string narrow(static_cast<std::size_t>(size), '\0');
  ::WideCharToMultiByte(CP_ACP, 0, folder.c_str(),
                        static_cast<int>(folder.size()), narrow.data(), size,
                        nullptr, nullptr);
  return narrow;
#else
  return std::string();
#endif
}

// One pass per process: the data of the vendor rides as icudt79.dll,
// the DLL that icuuc79.dll imports, so the loader finds it beside the
// executable with no help from here. The call stays for a build of ICU
// that packages its data as a file rather than as a DLL, where ICU
// opens <data dir>/icudt79l.dat and reads only the directory named
// here.
std::once_flag g_data_directory;

void SetDataDirectory() {
  const std::string folder = ExecutableDirectory();
  if (!folder.empty()) {
    u_setDataDirectory(folder.c_str());
  }
}

}  // namespace

void EnsureDataDirectory() {
  std::call_once(g_data_directory, SetDataDirectory);
}

bool IsDataAvailable() {
  EnsureDataDirectory();
  UErrorCode status = U_ZERO_ERROR;
  UniqueNumberFormat probe(
      unum_open(UNUM_DECIMAL, nullptr, 0, "en_US", nullptr, &status));
  // A bundle that falls back raises a warning, a process without any
  // data raises an error: the first one still formats, the second one
  // would answer the empty defaults of the root bundle.
  return probe != nullptr && U_SUCCESS(status);
}

bool IsLocaleComplete(const char* locale) {
  if (locale == nullptr || !IsValidLocaleCode(locale)) {
    return false;
  }
  EnsureDataDirectory();
  UErrorCode status = U_ZERO_ERROR;
  UniqueDateFormat formatter(udat_open(UDAT_NONE, UDAT_SHORT, locale,
                                      nullptr, 0, nullptr, 0, &status));
  if (formatter == nullptr || U_FAILURE(status)) {
    return false;
  }
  // A region that inherits the patterns of its language raises the
  // fallback warning ( fr_CA reads fr ), a locale the data does not
  // know raises the default warning ( xx_YY reads en_US ). Only the
  // second one leaves the coverage of the vendor.
  return status != U_USING_DEFAULT_WARNING;
}

std::string FormatNumber(double value, const char* locale, int max_decimals) {
  EnsureDataDirectory();
  if (locale == nullptr || !IsValidLocaleCode(locale)) {
    return "0";
  }

  UErrorCode status = U_ZERO_ERROR;
  UniqueNumberFormat formatter(
      unum_open(UNUM_DECIMAL, nullptr, 0, locale, nullptr, &status));

  if (U_FAILURE(status) || formatter == nullptr) {
    // Fallback to en_US
    status = U_ZERO_ERROR;
    formatter.reset(
        unum_open(UNUM_DECIMAL, nullptr, 0, "en_US", nullptr, &status));
    if (U_FAILURE(status)) return "0";
  }

  // Set decimal count if specified.
  if (max_decimals >= 0) {
    unum_setAttribute(formatter.get(), UNUM_MAX_FRACTION_DIGITS, max_decimals);
    unum_setAttribute(formatter.get(), UNUM_MIN_FRACTION_DIGITS, max_decimals);
  }

  UChar u_buffer[256];
  std::int32_t u_len = unum_formatDouble(
      formatter.get(), value, u_buffer, 256, nullptr, &status);

  if (U_FAILURE(status)) {
    return "0";
  }

  return SafeUcharToUtf8(u_buffer, u_len, "0");
}

std::string FormatDate(int year, int month, int day, const char* locale) {
  EnsureDataDirectory();
  if (locale == nullptr || !IsValidLocaleCode(locale)) {
    return "1970-01-01";
  }

  UErrorCode status = U_ZERO_ERROR;

  // Create a UDate from year/month/day.
  UCalendar* cal = ucal_open(nullptr, 0, locale, UCAL_GREGORIAN, &status);
  if (U_FAILURE(status) || cal == nullptr) {
    return "1970-01-01";
  }

  ucal_clear(cal);
  ucal_set(cal, UCAL_YEAR, year);
  ucal_set(cal, UCAL_MONTH, month - 1);  // ICU months are 0-based
  ucal_set(cal, UCAL_DAY_OF_MONTH, day);
  UDate date = ucal_getMillis(cal, &status);
  ucal_close(cal);

  if (U_FAILURE(status)) {
    return "1970-01-01";
  }

  // UDAT_NONE on the time side: both sides at UDAT_SHORT would carry
  // the hours in a date, the short date alone is what this answers.
  UniqueDateFormat formatter(
      udat_open(UDAT_NONE, UDAT_SHORT, locale, nullptr, 0, nullptr, 0, &status));

  if (U_FAILURE(status) || formatter == nullptr) {
    status = U_ZERO_ERROR;
    formatter.reset(udat_open(UDAT_NONE, UDAT_SHORT, "en_US", nullptr, 0,
                              nullptr, 0, &status));
    if (U_FAILURE(status)) return "1970-01-01";
  }

  UChar u_buffer[256];
  UFieldPosition pos = {0};
  std::int32_t u_len = udat_format(
      formatter.get(), date, u_buffer, 256, &pos, &status);

  if (U_FAILURE(status)) {
    return "1970-01-01";
  }

  return SafeUcharToUtf8(u_buffer, u_len, "1970-01-01");
}

std::string FormatTime(int hour, int minute, const char* locale) {
  EnsureDataDirectory();
  if (locale == nullptr || !IsValidLocaleCode(locale)) {
    return "00:00";
  }

  UErrorCode status = U_ZERO_ERROR;

  UCalendar* cal = ucal_open(nullptr, 0, locale, UCAL_GREGORIAN, &status);
  if (U_FAILURE(status) || cal == nullptr) {
    return "00:00";
  }

  ucal_clear(cal);
  ucal_set(cal, UCAL_HOUR_OF_DAY, hour);
  ucal_set(cal, UCAL_MINUTE, minute);
  UDate date = ucal_getMillis(cal, &status);
  ucal_close(cal);

  if (U_FAILURE(status)) {
    return "00:00";
  }

  // The mirror of FormatDate: no date on the left, the short time of
  // the locale alone, fr_FR answering 14:30 and en_US 02:30 PM.
  UniqueDateFormat formatter(
      udat_open(UDAT_SHORT, UDAT_NONE, locale, nullptr, 0, nullptr, 0, &status));

  if (U_FAILURE(status) || formatter == nullptr) {
    status = U_ZERO_ERROR;
    formatter.reset(udat_open(UDAT_SHORT, UDAT_NONE, "en_US", nullptr, 0,
                              nullptr, 0, &status));
    if (U_FAILURE(status)) return "00:00";
  }

  UChar u_buffer[256];
  UFieldPosition pos = {0};
  std::int32_t u_len = udat_format(
      formatter.get(), date, u_buffer, 256, &pos, &status);

  if (U_FAILURE(status)) {
    return "00:00";
  }

  return SafeUcharToUtf8(u_buffer, u_len, "00:00");
}

std::string FormatCurrency(double amount, const char* locale,
                           const char* currency_code) {
  EnsureDataDirectory();
  if (locale == nullptr || !IsValidLocaleCode(locale)) {
    return "0";
  }

  UErrorCode status = U_ZERO_ERROR;

  UniqueNumberFormat formatter(
      unum_open(UNUM_CURRENCY, nullptr, 0, locale, nullptr, &status));

  if (U_FAILURE(status) || formatter == nullptr) {
    status = U_ZERO_ERROR;
    formatter.reset(
        unum_open(UNUM_CURRENCY, nullptr, 0, "en_US", nullptr, &status));
    if (U_FAILURE(status)) return "0";
  }

  // Set currency if provided: three characters, so the four UChars of
  // the code and its terminator fit, and the text attribute reports
  // through the status of the call. A code the converter refuses, or
  // one the formatter does not know, would leave the currency of the
  // locale in place and the format below would read the wrong symbol,
  // so both failures stop here.
  if (currency_code != nullptr && strlen(currency_code) == 3u) {
    UChar u_currency[4];
    std::int32_t currency_len = 0;
    u_strFromUTF8(u_currency, 4, &currency_len, currency_code, -1, &status);
    unum_setTextAttribute(formatter.get(), UNUM_CURRENCY_CODE,
                          u_currency, currency_len, &status);
    if (U_FAILURE(status)) {
      return "0";
    }
  }

  UChar u_buffer[256];
  std::int32_t u_len = unum_formatDouble(
      formatter.get(), amount, u_buffer, 256, nullptr, &status);

  if (U_FAILURE(status)) {
    return "0";
  }

  return SafeUcharToUtf8(u_buffer, u_len, "0");
}

std::string ResolveLocale(const char* requested) {
  EnsureDataDirectory();
  if (requested == nullptr || !IsValidLocaleCode(requested)) {
    return "en_US";
  }

  UErrorCode status = U_ZERO_ERROR;
  UniqueNumberFormat test(
      unum_open(UNUM_DECIMAL, nullptr, 0, requested, nullptr, &status));

  if (U_SUCCESS(status) && test != nullptr) {
    return requested;
  }

  // Try language only (e.g., "fr" from "fr_FR").
  std::string req(requested);
  size_t pos = req.find_first_of("_-");
  if (pos != std::string::npos) {
    std::string lang = req.substr(0, pos);
    status = U_ZERO_ERROR;
    test.reset(unum_open(UNUM_DECIMAL, nullptr, 0, lang.c_str(), nullptr, &status));
    if (U_SUCCESS(status) && test != nullptr) {
      return lang;
    }
  }

  return "en_US";  // Final fallback.
}

}  // namespace lestang::i18n
