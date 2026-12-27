/* CLI parser implementation for the confined native worker.
   SPDX-License-Identifier: MIT. */
#include "cli_parser.h"

#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <cstdio>

#if defined(_WIN32)
#include <process.h>
#else
#include <unistd.h>
#endif

namespace lestang {
namespace worker {

int CurrentPid() {
#if defined(_WIN32)
  return _getpid();
#else
  return static_cast<int>(getpid());
#endif
}

void PrintUsage() {
  std::fprintf(stderr,
               "Usage: LestangPdfEditorHelper --job-id ID "
               "--role render|read|ocr|image|network --input PATH --output PATH "
               "[--memory-mib N] [--cpu-seconds N] [--max-input-bytes N] "
               "[--max-output-bytes N] [--max-processes N] "
               "[--wall-clock-seconds N] "
               "[--build-mode debug|profile|release] "
               "[--total-ram-mib N] [--role-params JSON] "
               "[--result-json PATH]\n"
               "The worker fails closed when no sandbox backend is registered.\n");
}

bool ParseNonNegative(const std::string& value, std::int64_t* output) {
  if (value.empty() || output == nullptr) return false;
  errno = 0;
  char* end = nullptr;
  const long long parsed = std::strtoll(value.c_str(), &end, 10);
  if (errno == ERANGE || end != value.c_str() + value.size() || parsed < 0) {
    return false;
  }
  *output = static_cast<std::int64_t>(parsed);
  return true;
}

bool ParseRenderJobParams(const std::string& text, RenderJobParams* params) {
  if (params == nullptr) return false;
  RenderJobParams parsed;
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
  bool have_annotations = false;
  bool have_crop = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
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
      if (key == "crop") {
        if (have_crop) return false;
        if (i >= text.size() || text[i] != '[') return false;
        ++i;
        for (int n = 0; n < 4; ++n) {
          skip_spaces();
          const size_t number_start = i;
          if (i < text.size() && text[i] == '-') ++i;
          const size_t int_digits_start = i;
          while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
          if (i == int_digits_start) return false;
          if (i < text.size() && text[i] == '.') {
            ++i;
            const size_t frac_digits_start = i;
            while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
            if (i == frac_digits_start) return false;
          }
          if (i - number_start > 24) return false;
          const double value = std::strtod(
              text.substr(number_start, i - number_start).c_str(), nullptr);
          if (!(value >= 0 && value <= 10000000)) return false;
          parsed.crop[n] = value;
          skip_spaces();
          if (i >= text.size()) return false;
          if (n < 3) {
            if (text[i] != ',') return false;
          } else {
            if (text[i] != ']') return false;
          }
          ++i;
        }
        parsed.has_crop = true;
        have_crop = true;
      } else if (key == "annotations") {
        if (have_annotations) return false;
        bool flag = false;
        if (text.compare(i, 4, "true") == 0) {
          flag = true;
          i += 4;
        } else if (text.compare(i, 5, "false") == 0) {
          i += 5;
        } else {
          return false;
        }
        parsed.annotations = flag;
        have_annotations = true;
      } else {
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

bool ParseReadJobParams(const std::string& text, ReadJobParams* params) {
  if (params == nullptr) return false;
  ReadJobParams parsed;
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
  bool have_kind = false;
  bool have_page = false;
  bool have_query = false;
  bool have_trusted = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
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
      if (key == "kind") {
        if (have_kind) return false;
        if (i >= text.size() || text[i] != '"') return false;
        ++i;
        const size_t value_start = i;
        while (i < text.size() && text[i] != '"') {
          if (text[i] == '\\') return false;
          ++i;
        }
        if (i >= text.size()) return false;
        parsed.kind = text.substr(value_start, i - value_start);
        ++i;
        if (parsed.kind != "outline" && parsed.kind != "links" &&
            parsed.kind != "text" && parsed.kind != "search" &&
            parsed.kind != "docinfo" && parsed.kind != "signatures" &&
            parsed.kind != "pages") {
          return false;
        }
        have_kind = true;
      } else if (key == "page") {
        if (have_page) return false;
        const size_t digits_start = i;
        if (i < text.size() && text[i] == '-') ++i;
        const size_t number_end = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
        if (i == number_end || i - digits_start > 6) return false;
        const long value =
            std::strtol(text.substr(digits_start, i - digits_start).c_str(),
                        nullptr, 10);
        if (value < 1 || value > 10000) return false;
        parsed.page = static_cast<int>(value);
        have_page = true;
      } else if (key == "query") {
        if (have_query) return false;
        if (i >= text.size() || text[i] != '"') return false;
        ++i;
        const size_t value_start = i;
        while (i < text.size() && text[i] != '"') {
          if (text[i] == '\\') return false;
          ++i;
        }
        if (i >= text.size()) return false;
        parsed.query = text.substr(value_start, i - value_start);
        ++i;
        if (parsed.query.size() < 1 || parsed.query.size() > 1024) {
          return false;
        }
        have_query = true;
      } else if (key == "trusted") {
        if (have_trusted) return false;
        if (i >= text.size() || text[i] != '[') return false;
        ++i;
        skip_spaces();
        std::vector<std::string> list;
        if (i < text.size() && text[i] == '}') return false;
        if (i < text.size() && text[i] == ']') {
          ++i;
        } else {
          for (;;) {
            skip_spaces();
            if (i >= text.size() || text[i] != '"') return false;
            ++i;
            const size_t entry_start = i;
            while (i < text.size() && text[i] != '"') {
              if (text[i] == '\\') return false;
              ++i;
            }
            if (i >= text.size()) return false;
            const std::string entry =
                text.substr(entry_start, i - entry_start);
            ++i;
            if (entry.size() != 64) return false;
            for (size_t k = 0; k < entry.size(); ++k) {
              const char c = entry[k];
              if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) {
                return false;
              }
            }
            if (list.size() >= 64) return false;
            list.push_back(entry);
            skip_spaces();
            if (i >= text.size()) return false;
            if (text[i] == ',') {
              ++i;
              continue;
            }
            if (text[i] == ']') {
              ++i;
              break;
            }
            return false;
          }
        }
        parsed.trusted = list;
        have_trusted = true;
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

bool ParseImageJobParams(const std::string& text, ImageJobParams* params) {
  if (params == nullptr) return false;
  ImageJobParams parsed;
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
  bool have_format = false;
  bool have_quality = false;
  bool have_max_side = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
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
      if (key == "format") {
        if (have_format || i >= text.size() || text[i] != '"') return false;
        ++i;
        const size_t value_start = i;
        while (i < text.size() && text[i] != '"') {
          if (text[i] == '\\') return false;
          ++i;
        }
        if (i >= text.size()) return false;
        const std::string format =
            text.substr(value_start, i - value_start);
        ++i;
        if (format == "jpeg") {
          parsed.target_format = 1;
        } else if (format == "png") {
          parsed.target_format = 2;
        } else {
          return false;
        }
        have_format = true;
      } else if (key == "quality" || key == "maxSide") {
        const size_t digits_start = i;
        if (i < text.size() && text[i] == '-') ++i;
        const size_t number_end = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
        if (i == number_end || i - digits_start > 6) return false;
        const long value =
            std::strtol(text.substr(digits_start, i - digits_start).c_str(),
                        nullptr, 10);
        if (key == "quality") {
          if (have_quality || value < 1 || value > 100) return false;
          parsed.quality = static_cast<int>(value);
          have_quality = true;
        } else {
          if (have_max_side || value < 0 || value > 10000) return false;
          parsed.max_side = static_cast<int>(value);
          have_max_side = true;
        }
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

}  // namespace worker
}  // namespace lestang
