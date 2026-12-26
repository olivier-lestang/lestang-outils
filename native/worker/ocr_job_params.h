/* Lot 613: the strict OCR role params of the native channel route,
   header-only so every self-test link keeps the parser without a new
   translation unit. An OCR job names exactly one page of the document
   to recognize and the DPI the page raster is rendered at before the
   recognition: the page stays the strict integer of the render parser
   ( 1...10000, default 1 ) and the dpi stays the strict integer of the
   render parser ( 10...1200, default 200, the recognition models read
   a denser raster than the 150 of the render default ). The same
   strictness rides here: a compact JSON object, a duplicate key, a
   decimal, a string or an unknown name is a refusal. The parser keeps
   the roles isolated: it refuses the kind of the read, the format,
   quality and maxSide of the image and the annotations, crop and
   password of the render; the page and dpi it shares with the render
   stay strict integers alone. The standalone self-test of every
   platform pins its accepted and refused shapes. */
#ifndef LESTANG_NATIVE_WORKER_OCR_JOB_PARAMS_H
#define LESTANG_NATIVE_WORKER_OCR_JOB_PARAMS_H

#include <cstdlib>
#include <string>

namespace lestang::worker {

struct OcrJobParams {
  int page = 1;
  int dpi = 200;
};

inline bool ParseOcrJobParams(const std::string& text, OcrJobParams* params) {
  if (params == nullptr) return false;
  OcrJobParams parsed;
  size_t i = 0;
  const auto skip_spaces = [&]() {
    while (i < text.size() && (text[i] == ' ' || text[i] == '\t' ||
                               text[i] == '\n' || text[i] == '\r')) {
      ++i;
    }
  };
  skip_spaces();
  if (i >= text.size() || text[i] != '{') return false;
  ++i;
  skip_spaces();
  bool have_page = false;
  bool have_dpi = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
        // Escapes are not part of the accepted key alphabet.
        if (text[i] == '\\') return false;
        ++i;
      }
      if (i >= text.size()) return false;
      const std::string key = text.substr(key_start, i - key_start);
      ++i;
      skip_spaces();
      if (i >= text.size() || text[i] != ':') return false;
      ++i;
      skip_spaces();
      const size_t digits_start = i;
      if (i < text.size() && text[i] == '-') ++i;
      const size_t number_end = i;
      while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
      if (i == number_end || i - digits_start > 6) return false;
      const long value =
          std::strtol(text.substr(digits_start, i - digits_start).c_str(),
                      nullptr, 10);
      if (key == "page") {
        if (have_page || value < 1 || value > 10000) return false;
        parsed.page = static_cast<int>(value);
        have_page = true;
      } else if (key == "dpi") {
        if (have_dpi || value < 10 || value > 1200) return false;
        parsed.dpi = static_cast<int>(value);
        have_dpi = true;
      } else {
        return false;
      }
      skip_spaces();
      if (i >= text.size()) return false;
      if (text[i] == ',') {
        ++i;
        continue;
      }
      if (text[i] == '}') {
        ++i;
        break;
      }
      return false;
    }
  }
  skip_spaces();
  if (i != text.size()) return false;
  *params = parsed;
  return true;
}

}  // namespace lestang::worker

#endif  // LESTANG_NATIVE_WORKER_OCR_JOB_PARAMS_H
