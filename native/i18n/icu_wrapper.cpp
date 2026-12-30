/* Implementation of ICU wrapper for localized formatting. */
#include "icu_wrapper.h"

#include <unicode/numfmt.h>
#include <unicode/udat.h>
#include <unicode/ucal.h>
#include <unicode/unum.h>

#include <cstring>
#include <memory>
#include <string>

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

}  // namespace

std::string FormatNumber(double value, const char* locale, int max_decimals) {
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

  UniqueDateFormat formatter(udat_open(
      UDAT_SHORT, UDAT_SHORT, locale, nullptr, 0, nullptr, &status));

  if (U_FAILURE(status) || formatter == nullptr) {
    status = U_ZERO_ERROR;
    formatter.reset(udat_open(
        UDAT_SHORT, UDAT_SHORT, "en_US", nullptr, 0, nullptr, &status));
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

  UniqueDateFormat formatter(udat_open(
      UDAT_SHORT, UDAT_SHORT, locale, nullptr, 0, nullptr, &status));

  if (U_FAILURE(status) || formatter == nullptr) {
    status = U_ZERO_ERROR;
    formatter.reset(udat_open(
        UDAT_SHORT, UDAT_SHORT, "en_US", nullptr, 0, nullptr, &status));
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
  if (locale == nullptr || !IsValidLocaleCode(locale)) {
    return "0";
  }

  UErrorCode status = U_ZERO_ERROR;

  // Set the currency code.
  UChar u_currency[4];
  std::int32_t currency_len = 0;
  u_strFromUTF8(u_currency, 4, &currency_len, currency_code, -1, &status);
  if (U_FAILURE(status)) {
    return "0";
  }

  UniqueNumberFormat formatter(
      unum_open(UNUM_CURRENCY, nullptr, 0, locale, nullptr, &status));

  if (U_FAILURE(status) || formatter == nullptr) {
    status = U_ZERO_ERROR;
    formatter.reset(
        unum_open(UNUM_CURRENCY, nullptr, 0, "en_US", nullptr, &status));
    if (U_FAILURE(status)) return "0";
  }

  // Set currency if provided.
  if (currency_code != nullptr && strlen(currency_code) == 3) {
    unum_setTextAttribute(formatter.get(), UNUM_CURRENCY_CODE,
                          u_currency, currency_len);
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
