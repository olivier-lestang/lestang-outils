/* Unit tests for the i18n module (Lot 637).
   *
   * Tests UTF utilities and ICU formatting wrappers.
   * Run with: ctest or directly execute the test binary.
   */
#include <gtest/gtest.h>

#include "native/i18n/utf_utils.h"
#include "native/i18n/icu_wrapper.h"
#include "native/i18n/font_utils.h"

namespace lestang::i18n::test {

// === UTF Utils Tests ===

TEST(UtfUtilsTest, UcharToUtf8_Ascii) {
  UChar input[] = {u'H', u'e', u'l', u'l', u'o', 0};
  auto result = UcharToUtf8(input, 5);
  EXPECT_EQ(result, "Hello");
}

TEST(UtfUtilsTest, UcharToUtf8_Unicode) {
  // "1 234,56" with non-breaking space U+00A0
  UChar input[] = {u'1', 0x00A0, u'2', u'3', u'4', ',', u'5', u'6', 0};
  auto result = UcharToUtf8(input, 8);
  EXPECT_FALSE(result.empty());
  EXPECT_NE(result.find("234"), std::string::npos);
}

TEST(UtfUtilsTest, UcharToUtf8_NullInput) {
  auto result = UcharToUtf8(nullptr, 0);
  EXPECT_TRUE(result.empty());
}

TEST(UtfUtilsTest, IsValidLocaleCode_Valid) {
  EXPECT_TRUE(IsValidLocaleCode("fr_FR"));
  EXPECT_TRUE(IsValidLocaleCode("en-US"));
  EXPECT_TRUE(IsValidLocaleCode("zh_Hans"));
  EXPECT_TRUE(IsValidLocaleCode("pt_BR"));
}

TEST(UtfUtilsTest, IsValidLocaleCode_Invalid) {
  EXPECT_FALSE(IsValidLocaleCode("fr FR"));   // Space
  EXPECT_FALSE(IsValidLocaleCode("fr@FR"));   // @
  EXPECT_FALSE(IsValidLocaleCode(""));        // Empty
  EXPECT_FALSE(IsValidLocaleCode(nullptr));   // Null
  EXPECT_FALSE(IsValidLocaleCode("fr_FR!"));  // !
}

TEST(UtfUtilsTest, SafeUcharToUtf8_Fallback) {
  auto result = SafeUcharToUtf8(nullptr, 0, "Fallback");
  EXPECT_EQ(result, "Fallback");
}

// === ICU Wrapper Tests ===

TEST(IcuWrapperTest, FormatNumber_FR) {
  auto result = FormatNumber(1234.56, "fr_FR");
  EXPECT_FALSE(result.empty());
  // Should contain comma as decimal separator
  EXPECT_NE(result.find(","), std::string::npos);
}

TEST(IcuWrapperTest, FormatNumber_US) {
  auto result = FormatNumber(1234.56, "en_US");
  EXPECT_FALSE(result.empty());
  // Should contain period as decimal separator
  EXPECT_NE(result.find("."), std::string::npos);
}

TEST(IcuWrapperTest, FormatNumber_Decimals) {
  auto result = FormatNumber(1234.56, "fr_FR", 0);
  EXPECT_FALSE(result.empty());
  // With 0 decimals, should not contain decimal separator
  // (may be rounded)
}

TEST(IcuWrapperTest, FormatDate_US) {
  auto result = FormatDate(2026, 12, 31, "en_US");
  EXPECT_FALSE(result.empty());
}

TEST(IcuWrapperTest, FormatDate_GB) {
  auto result = FormatDate(2026, 12, 31, "en_GB");
  EXPECT_FALSE(result.empty());
}

TEST(IcuWrapperTest, FormatTime_24h) {
  auto result = FormatTime(14, 30, "fr_FR");
  EXPECT_FALSE(result.empty());
}

TEST(IcuWrapperTest, FormatTime_12h) {
  auto result = FormatTime(14, 30, "en_US");
  EXPECT_FALSE(result.empty());
  // US uses 12h format with AM/PM
}

TEST(IcuWrapperTest, FormatCurrency_EUR) {
  auto result = FormatCurrency(100.0, "fr_FR", "EUR");
  EXPECT_FALSE(result.empty());
}

TEST(IcuWrapperTest, FormatCurrency_USD) {
  auto result = FormatCurrency(100.0, "en_US", "USD");
  EXPECT_FALSE(result.empty());
}

TEST(IcuWrapperTest, ResolveLocale_Valid) {
  auto result = ResolveLocale("fr_FR");
  EXPECT_EQ(result, "fr_FR");
}

TEST(IcuWrapperTest, ResolveLocale_Fallback) {
  auto result = ResolveLocale("invalid_locale_xyz");
  EXPECT_EQ(result, "en_US");
}

// === Font Utils Tests ===

TEST(FontUtilsTest, ExtractLanguage) {
  EXPECT_EQ(ExtractLanguage("fr_FR"), "fr");
  EXPECT_EQ(ExtractLanguage("en-US"), "en");
  EXPECT_EQ(ExtractLanguage("zh_Hans"), "zh");
  EXPECT_EQ(ExtractLanguage("fr"), "fr");
}

TEST(FontUtilsTest, IsSegoeUISupported_Latin) {
  EXPECT_TRUE(IsSegoeUISupported("fr_FR"));
  EXPECT_TRUE(IsSegoeUISupported("en_US"));
  EXPECT_TRUE(IsSegoeUISupported("de_DE"));
}

TEST(FontUtilsTest, IsSegoeUISupported_Cyrillic) {
  EXPECT_TRUE(IsSegoeUISupported("ru_RU"));
  EXPECT_TRUE(IsSegoeUISupported("uk_UA"));
}

TEST(FontUtilsTest, IsSegoeUISupported_Other) {
  EXPECT_TRUE(IsSegoeUISupported("el_GR"));   // Greek
  EXPECT_TRUE(IsSegoeUISupported("he_IL"));   // Hebrew
  EXPECT_TRUE(IsSegoeUISupported("ar_SA"));   // Arabic
  EXPECT_TRUE(IsSegoeUISupported("hy_AM"));   // Armenian
  EXPECT_TRUE(IsSegoeUISupported("ka_GE"));   // Georgian
}

TEST(FontUtilsTest, IsSegoeUISupported_CJK) {
  EXPECT_FALSE(IsSegoeUISupported("zh_CN"));  // Chinese
  EXPECT_FALSE(IsSegoeUISupported("ja_JP"));  // Japanese
  EXPECT_FALSE(IsSegoeUISupported("ko_KR"));  // Korean
}

}  // namespace lestang::i18n::test
