/* Headless entry point of the confined native worker.
   SPDX-License-Identifier: MIT. */
#include "job.h"
#include "job_callback.h"

#include "../pdf_crypt/pdf_crypt_native.h"

#include "../common/worker_measurement.h"

#include <cerrno>
#include <cstring>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <algorithm>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

#if defined(_WIN32)
#include <process.h>
#else
#include <unistd.h>
#endif

#if defined(__APPLE__)
#include <arpa/inet.h>
#include <dlfcn.h>
#include <fcntl.h>
#include <mach-o/dyld.h>
#include <netdb.h>
#include <netinet/in.h>
#include <signal.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/types.h>
#include <sys/wait.h>
// Lot 606: the image role handler rides the same vendored core as the
// smoke of the image_convert module; the capability macros of
// imgc_codec.cpp decide which codec tables the build owns.
#include "../image_convert/image_convert.h"
#endif

namespace {

using lestang::worker::JobRequest;
using lestang::worker::JobResult;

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

bool WriteResultJson(const std::string& path, const JobRequest& request,
                     const JobResult& result) {
  if (path.empty()) return true;
  const std::string safe_job_id =
      lestang::sandbox::IsSafeMeasurementId(request.job_id) ? request.job_id
                                                            : "invalid";
  std::ostringstream out;
  out << "{\"event\": \"worker_result\",";
  out << "\"timestamp_utc\": "
      << lestang::sandbox::JsonString(
             lestang::sandbox::NowUtcTimestamp())
      << ",";
  out << "\"job_id\": " << lestang::sandbox::JsonString(safe_job_id) << ",";
  out << "\"role\": "
      << lestang::sandbox::JsonString(
             lestang::sandbox::WorkerRoleName(request.role))
      << ",";
  out << "\"pid\": " << CurrentPid() << ",";
  out << "\"exit_code\": " << result.exit_code << ",";
  out << "\"error_code\": "
      << lestang::sandbox::JsonString(result.error_code) << ",";
  out << "\"message\": " << lestang::sandbox::JsonString(result.message)
      << "}";

  std::ofstream output(path, std::ios::binary | std::ios::trunc);
  if (!output) return false;
  const std::string json = out.str();
  output.write(json.data(), static_cast<std::streamsize>(json.size()));
  output.flush();
  return static_cast<bool>(output);
}

int EmitRefusal(const JobRequest& request, const JobResult& result,
                const std::string& result_json_path = std::string()) {
  if (!result_json_path.empty()) {
    WriteResultJson(result_json_path, request, result);
  }
  const std::string json = lestang::worker::JobRefusalJson(
      request, result, CurrentPid(), lestang::sandbox::NowUtcTimestamp());
  std::fprintf(stderr, "%s\n", json.c_str());
  return result.exit_code;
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

// Lot 597: the render parameters of the native channel route. The defaults
// keep the lot 596 behavior exactly: page one at 150 DPI under the 1600
// pixel cap. The XPC service validates the same ranges before the job is
// scheduled, and the worker re-validates here so hostile input reaching a
// bare binary is still refused.
struct RenderJobParams {
  int page = 1;
  int dpi = 150;
  // Lot 598: false keeps the bare page of the lots 594 to 597, true asks
  // pdfium to draw the baked annotations of the file ( the stage tiles of
  // the editor hide them behind the imported marks, the thumbnails of the
  // rail show them ).
  bool annotations = false;
  // Lot 599: the opening secret of the document walks the pdfium load
  // call alone. It never comes from the role params JSON ( the strict
  // parser keeps refusing a password key ) and never rides the command
  // line: the CLI fills it from the per-job password file of the
  // service. Empty keeps the passwordless open of the earlier lots.
  std::string password;
  // Lot 609: the crop of the visible area ( ADR 0017 ): x, y, width
  // and height in display points, the rect the stage shows clipped to
  // the page. The decimals the scalar keys still refuse ride the crop
  // alone, the strict parser below pins the shape.
  double crop[4] = {0.0, 0.0, 0.0, 0.0};
  bool has_crop = false;
};

// Strict parser of the validated role params: a compact JSON object with
// optional "page" (1...10000) and "dpi" (10...1200) integers, an
// "annotations" boolean and a "crop" array of exactly four display-point
// numbers ( lot 609, the decimals ride the crop alone ), in any order.
// Anything else, a duplicate key, a decimal on a scalar key, a string or
// an unknown name is a refusal. The parser is portable: the standalone
// self-test of every platform pins its accepted and refused shapes.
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
      if (key == "crop") {
        // Lot 609: the crop of the visible area ( ADR 0017 ): a strict
        // array of exactly four numbers, each zero or more and at most
        // ten million, the point and its decimals ride this key alone.
        // A duplicate, a missing bracket, a fifth number or an unknown
        // spelling is a refusal.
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
        // Lot 598: the annotations flag accepts the strict true and
        // false literals alone, a duplicate, a number or any other
        // spelling is a refusal.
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

// Lot 600: the read parameters of the native channel route. A read job
// names exactly one kind of document structure: the outline ( bookmarks )
// or the links of every page. Lot 601: the page text joins the read with
// its page, the strict integer of the render parser; the two structure
// kinds keep refusing it. Lot 602: the search joins the read with its
// query, one strict string of the password bound; the page kinds keep
// refusing it. Lot 605: the signatures kind joins the read with its
// trusted list, one strict array of at most 64 sha256 fingerprints, each
// a lowercase hex string of exactly 64 characters; every other kind keeps
// refusing the key. The same strictness rides here: a compact JSON
// object, a duplicate key, a decimal, a string or an unknown name is a
// refusal. The portable self-test of every platform pins the accepted
// and refused shapes.
struct ReadJobParams {
  std::string kind;
  int page = 0;
  std::string query;
  std::vector<std::string> trusted;
};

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
      if (key == "kind") {
        // One strict string literal alone, the four accepted kinds.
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
        // Lot 601: the page of the text kind, the strict integer of the
        // render parser ( 1...10000 ). The structure kinds keep refusing
        // the key below, the isolation of the read kinds stays pinned.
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
        // Lot 602: the query of the search kind, one strict escape-free
        // string of 1...1024 code points ( the password bound ): the
        // roles stay isolated, the kinds name their own key alone.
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
        // Lot 605: the trusted fingerprints of the signatures kind, one
        // strict array of at most 64 strings, each the lowercase sha256
        // hex of exactly 64 characters; the empty array names the ask
        // without a trust list. The other kinds keep refusing the key
        // below, the isolation of the read kinds stays pinned.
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
  // The kind is required: a read job without a named structure is a
  // refusal, never a silent default. Lot 601: the text kind names its
  // page, the structure kinds keep refusing it, so the kinds of the
  // read stay isolated. Lot 602: the search kind names its query, the
  // text kind keeps refusing it, one ask still names exactly one read.
  if (!have_kind) return false;
  if (parsed.kind == "text" && !have_page) return false;
  if (parsed.kind != "text" && have_page) return false;
  if (parsed.kind == "search" && !have_query) return false;
  if (parsed.kind != "search" && have_query) return false;
  // Lot 603: the docinfo kind names the trust scan alone, no page and
  // no query rides it ( the isolation above already refuses both for
  // every kind but text and search, the pin stays honest here ).
  if (parsed.kind == "docinfo" && (have_page || have_query)) return false;
  // Lot 605: the signatures kind names the signature read alone, the
  // trusted list rides it and nothing else; the other kinds keep
  // refusing the trusted key.
  // Lot 611: the pages kind names the open ask alone, the page, the
  // query and the trusted list keep refusing it below, so the kinds
  // of the read stay isolated.
  if (parsed.kind == "signatures" && (have_page || have_query)) return false;
  if (parsed.kind != "signatures" && have_trusted) return false;
  *params = parsed;
  return true;
}

/* Lot 602: the search fold of the reader domain ( text_search.dart ),
   the honest C++ twin of the Dart fold so the native channel answers
   the same hits the confined pool answers: lower case, base letters
   for the accented Latin letters, one space for every run of
   whitespace. The map keeps the original code unit index of every
   folded unit, a hit of the folded text walks back to the exact code
   units of the page. The helpers stay portable: the standalone
   self-test pins their parity on every platform. */
struct FoldedText {
  std::vector<unsigned int> text;
  std::vector<int> map;
};

// The fold map of the precomposed Latin letters ( the twin of
// _foldAccents of the domain ): every accented letter of the Latin-1
// supplement and of the Latin extended-A block walks to its base
// letter, one code unit for one code unit, the index map stays exact.
unsigned int FoldAccentForSearch(unsigned int cu) {
  switch (cu) {
    case 0xC0: case 0xC1: case 0xC2: case 0xC3: case 0xC4: case 0xC5:
    case 0xE0: case 0xE1: case 0xE2: case 0xE3: case 0xE4: case 0xE5:
    case 0xC6: case 0xE6: case 0x105:
      return 0x61;
    case 0xC7: case 0xE7: case 0x107: case 0x10D:
      return 0x63;
    case 0xC8: case 0xC9: case 0xCA: case 0xCB:
    case 0xE8: case 0xE9: case 0xEA: case 0xEB: case 0x119: case 0x11B:
      return 0x65;
    case 0xCC: case 0xCD: case 0xCE: case 0xCF:
    case 0xEC: case 0xED: case 0xEE: case 0xEF: case 0x131:
      return 0x69;
    case 0xD1: case 0xF1: case 0x144: case 0x148:
      return 0x6E;
    case 0xD2: case 0xD3: case 0xD4: case 0xD5: case 0xD6: case 0xD8:
    case 0xF2: case 0xF3: case 0xF4: case 0xF5: case 0xF6: case 0xF8:
    case 0x14D: case 0x151:
      return 0x6F;
    case 0xD9: case 0xDA: case 0xDB: case 0xDC:
    case 0xF9: case 0xFA: case 0xFB: case 0xFC: case 0x173:
      return 0x75;
    case 0xDD: case 0xFD: case 0xFF:
      return 0x79;
    case 0xDE: case 0xFE: case 0x165: case 0x163:
      return 0x74;
    case 0xDF: case 0x15A: case 0x15B: case 0x15F:
      return 0x73;
    case 0x141: case 0x142:
      return 0x6C;
    case 0x179: case 0x17A: case 0x17B: case 0x17C:
      return 0x7A;
    case 0x111:
      return 0x64;
    case 0x159:
      return 0x72;
    case 0x175:
      return 0x77;
    default:
      return 0;
  }
}

// Folds the code units of one page text for the search ( the twin of
// foldForSearch of the domain ): a surrogate pair leaves the fold
// untouched, the map keeps its two code units.
FoldedText FoldForSearch(const std::vector<unsigned int>& units) {
  FoldedText out;
  for (size_t i = 0; i < units.size(); ++i) {
    const unsigned int cu = units[i];
    if (cu >= 0xD800 && cu <= 0xDBFF && i + 1 < units.size()) {
      out.text.push_back(cu);
      out.text.push_back(units[i + 1]);
      out.map.push_back(static_cast<int>(i));
      out.map.push_back(static_cast<int>(i + 1));
      ++i;
      continue;
    }
    unsigned int f = cu;
    if (cu >= 0x41 && cu <= 0x5A) {
      f = cu + 32;
    } else {
      const unsigned int m = FoldAccentForSearch(cu);
      if (m != 0) f = m;
    }
    if (f == 0x20 || f == 0x09 || f == 0x0A || f == 0x0D || f == 0xA0) {
      if (!out.text.empty() && out.text.back() == 0x20) {
        continue;
      }
      f = 0x20;
    }
    out.text.push_back(f);
    out.map.push_back(static_cast<int>(i));
  }
  return out;
}

// One hit in the original page text: [start] and [length] are code
// unit indices of the page text ( the twin of SearchHitRaw ).
struct SearchHitRange {
  int start;
  int length;
};

// Every hit of the folded query in the folded page text ( the twin of
// findHits of the domain ): the folded query trims its ends, a hit of
// the folded text walks back through the map.
std::vector<SearchHitRange> FindHits(const FoldedText& page,
                                     const FoldedText& query) {
  size_t b = 0;
  size_t e = query.text.size();
  while (b < e && query.text[b] == 0x20) ++b;
  while (e > b && query.text[e - 1] == 0x20) --e;
  std::vector<SearchHitRange> out;
  if (b >= e) return out;
  const size_t qlen = e - b;
  size_t i = 0;
  for (;;) {
    size_t j = i;
    bool found = false;
    while (j + qlen <= page.text.size()) {
      size_t k = 0;
      while (k < qlen && page.text[j + k] == query.text[b + k]) ++k;
      if (k == qlen) {
        found = true;
        break;
      }
      ++j;
    }
    if (!found) break;
    const int first = page.map[j];
    const int last = page.map[j + qlen - 1];
    out.push_back(SearchHitRange{first, last - first + 1});
    i = j + qlen;
  }
  return out;
}

// One merged rect of a hit, [ left, top, right, bottom ] in PDF page
// coordinates ( y up ).
struct SearchRect {
  double left;
  double top;
  double right;
  double bottom;
};

// Merges the character rects of one hit ( the twin of mergeRects of
// the domain ): the characters of one line share their band, the
// rects of the band that overlap or touch merge into one.
std::vector<SearchRect> MergeRects(std::vector<SearchRect> rects) {
  if (rects.empty()) return {};
  std::sort(rects.begin(), rects.end(),
            [](const SearchRect& a, const SearchRect& b) {
              if (a.top != b.top) return a.top < b.top;
              return a.left < b.left;
            });
  std::vector<SearchRect> out;
  constexpr double kGap = 2.0;
  for (const SearchRect& r : rects) {
    if (!out.empty() &&
        r.top <= out.back().top + (out.back().bottom - out.back().top) * 0.6 &&
        r.left <= out.back().right + kGap) {
      SearchRect& last = out.back();
      last.right = r.right > last.right ? r.right : last.right;
      last.bottom = r.bottom > last.bottom ? r.bottom : last.bottom;
      if (r.top < last.top) last.top = r.top;
    } else {
      out.push_back(r);
    }
  }
  return out;
}

// Lot 602: the query of the search arrives as UTF-8 ( the role params
// JSON ), the fold of the search walks the UTF-16 code units of the
// domain: the conversion keeps the surrogate pairs, an invalid byte
// answers the replacement character instead of running past the
// buffer. The helper stays portable: the standalone self-test pins
// the parity of the fold on every platform.
std::vector<unsigned int> Utf8ToUnits(const std::string& value) {
  std::vector<unsigned int> out;
  const auto push = [&](unsigned int code) {
    if (code >= 0x10000) {
      out.push_back(0xD800 + ((code - 0x10000) >> 10));
      out.push_back(0xDC00 + ((code - 0x10000) & 0x3FF));
    } else {
      out.push_back(code);
    }
  };
  size_t i = 0;
  while (i < value.size()) {
    const unsigned char b0 = static_cast<unsigned char>(value[i]);
    if (b0 < 0x80) {
      push(b0);
      ++i;
    } else if ((b0 & 0xE0) == 0xC0 && i + 1 < value.size()) {
      const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
      push(((b0 & 0x1F) << 6) | (b1 & 0x3F));
      i += 2;
    } else if ((b0 & 0xF0) == 0xE0 && i + 2 < value.size()) {
      const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
      const unsigned char b2 = static_cast<unsigned char>(value[i + 2]);
      push(((b0 & 0x0F) << 12) | ((b1 & 0x3F) << 6) | (b2 & 0x3F));
      i += 3;
    } else if ((b0 & 0xF8) == 0xF0 && i + 3 < value.size()) {
      const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
      const unsigned char b2 = static_cast<unsigned char>(value[i + 2]);
      const unsigned char b3 = static_cast<unsigned char>(value[i + 3]);
      push(((b0 & 0x07) << 18) | ((b1 & 0x3F) << 12) | ((b2 & 0x3F) << 6) |
           (b3 & 0x3F));
      i += 4;
    } else {
      push(0xFFFD);
      ++i;
    }
  }
  return out;
}


/* Lot 603: the trust scan of the document ( docinfo ), the honest C++
   twin of the Dart scan of pdf_docinfo ( doc_info.dart, pdf_skeleton.dart
   and the /Encrypt report of pdf_crypt.dart ): the window of the file (
   its head plus its tail ), the skeleton of the window ( the structural
   text without the content of the streams, the object streams ride
   inflated ), the Info dictionary fields, the markers of the dangerous
   entries and, for an encrypted file, the crypt report through the
   proven primitives of pdf_crypt ( pdfc_check_password with the empty
   password, pdfc_decrypt_perms for the effective /P ). The Dart domain
   reads latin1: every byte of the file walks as one code unit, the
   helpers below keep that spelling ( raw carries the bytes, At() reads
   one as 0...255 ). The regexes of the Dart domain are ECMAScript
   regexes: their \s walks the eight latin1 whitespace codes ( the PDF
   six plus 0x0B, 0x85 and 0xA0 ) while the PDF grammar walks its six
   delimiters alone, the two sets never mix. The helpers stay portable:
   the standalone self-test pins their parity on every platform, and the
   answer keeps the exact key order of the pool shard so the domain
   parse of the facade never sees a moved key. */
// Lot 601: the page text escapes for the JSON answer. The control
// characters walk as their JSON escapes so the selection layer reads
// the character it walks, the quotes and backslashes ride escaped,
// every other byte keeps its UTF-8 shape.
std::string JsonEscapeText(const std::string& value) {
  std::string escaped;
  char unit[8];
  for (char c : value) {
    if (c == '"' || c == '\\') {
      escaped += '\\';
      escaped += c;
    } else if (static_cast<unsigned char>(c) < 0x20) {
      std::snprintf(unit, sizeof(unit), "\\u%04x",
                    static_cast<unsigned>(static_cast<unsigned char>(c)));
      escaped += unit;
    } else {
      escaped += c;
    }
  }
  return escaped;
}

const size_t kScanHeadBytes = 8u * 1024u * 1024u;
const size_t kScanTailBytes = 64u * 1024u;
// The object streams of a hostile file may inflate without end: the
// Dart decoder is unbounded, the native walk refuses past this cap and
// the raw text of the stream answers instead ( the walk never dies ).
const size_t kObjStmInflateCap = 64u * 1024u * 1024u;

unsigned char At(const std::string& s, size_t i) {
  return static_cast<unsigned char>(s[i]);
}

// The PDF whitespace of the keyword grammar ( the _isWs of the domain ).
bool PdfIsSpace(unsigned char c) {
  return c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;
}

// The ECMAScript \s over the latin1 text of a PDF: the PDF six plus
// 0x0B, 0x85 and 0xA0 ( the Dart RegExp of the domain reads these ).
bool PdfIsRegexSpace(unsigned char c) {
  return c == 9 || c == 10 || c == 11 || c == 12 || c == 13 || c == 32 ||
         c == 0x85 || c == 0xA0;
}

bool PdfIsDigit(unsigned char c) { return c >= 48 && c <= 57; }

// The PDF delimiters ( the _isDelim of the domain ).
bool PdfIsDelim(unsigned char c) {
  return PdfIsSpace(c) || c == 40 || c == 41 || c == 60 || c == 62 ||
         c == 91 || c == 93 || c == 47 || c == 37;
}

int PdfHexDigit(unsigned char c) {
  if (c >= 48 && c <= 57) return c - 48;
  if (c >= 65 && c <= 70) return c - 55;
  if (c >= 97 && c <= 102) return c - 87;
  return -1;
}

// The value of one hex pair of the Dart int.tryParse( radix: 16 ): a
// pair of hex digits, or a leading '+' with a single digit behind. A
// '-' pair crashes the Dart scan later ( the pool answers an error
// job ); the native walk refuses it here, the scan stays fail-closed.
int PdfHexPair(unsigned char a, unsigned char b) {
  const int hb = PdfHexDigit(b);
  if (a == 43 && hb >= 0) return hb;
  const int ha = PdfHexDigit(a);
  if (ha < 0 || hb < 0) return -1;
  return ha * 16 + hb;
}

// int.tryParse of a decimal token: a sign then digits, nothing else,
// and the answer must fit the 64-bit range of a Dart int.
bool PdfTryParseInt64(const std::string& token, long long* out) {
  if (token.empty()) return false;
  size_t i = 0;
  bool negative = false;
  if (token[0] == 43 || token[0] == 45) {
    negative = token[0] == 45;
    ++i;
  }
  if (i >= token.size()) return false;
  unsigned long long value = 0;
  for (; i < token.size(); ++i) {
    if (!PdfIsDigit(static_cast<unsigned char>(token[i]))) return false;
    if (value > 0x0FFFFFFFFFFFFFFFull) return false;
    value = value * 10u +
            static_cast<unsigned long long>(token[i] - 48);
  }
  const unsigned long long bound =
      negative ? 0x8000000000000000ull : 0x7FFFFFFFFFFFFFFFull;
  if (value > bound) return false;
  *out = negative ? -static_cast<long long>(value)
                  : static_cast<long long>(value);
  return true;
}

// double.tryParse of a token the grammar built as sign, digits, a dot
// and digits ( the parser never reaches an exponent character ).
bool PdfTryParseDouble(const std::string& token, double* out) {
  if (token.empty()) return false;
  size_t i = 0;
  if (token[0] == 43 || token[0] == 45) ++i;
  bool digits = false;
  for (; i < token.size(); ++i) {
    if (PdfIsDigit(static_cast<unsigned char>(token[i]))) {
      digits = true;
    } else if (token[i] == 46) {
      ++i;
      for (; i < token.size(); ++i) {
        if (!PdfIsDigit(static_cast<unsigned char>(token[i]))) return false;
        digits = true;
      }
      break;
    } else {
      return false;
    }
  }
  if (!digits) return false;
  *out = std::strtod(token.c_str(), nullptr);
  return true;
}

/* The bytes of one literal PDF string ( the shared walk of the Info
   fields and the dictionary parser ): the balanced parentheses, the
   backslash escapes, the octal codes and the line continuations,
   exactly the two Dart copies. */
void AppendLiteralStringBytes(const std::string& raw, size_t i,
                              std::vector<unsigned char>* out) {
  ++i;  // the opening parenthesis
  int depth = 1;
  const size_t n = raw.size();
  while (i < n && depth > 0) {
    const unsigned char c = At(raw, i);
    if (c == 92) {
      if (i + 1 >= n) break;
      const unsigned char e = At(raw, i + 1);
      if (e >= 48 && e <= 55) {
        unsigned int code = e - 48;
        size_t k = i + 2;
        int digits = 1;
        while (k < n && digits < 3) {
          const unsigned char d = At(raw, k);
          if (d < 48 || d > 55) break;
          code = code * 8 + (d - 48);
          ++k;
          ++digits;
        }
        out->push_back(static_cast<unsigned char>(code & 0xFF));
        i = k;
        continue;
      }
      switch (e) {
        case 110:
          out->push_back(10);
          break;
        case 114:
          out->push_back(13);
          break;
        case 116:
          out->push_back(9);
          break;
        case 98:
          out->push_back(8);
          break;
        case 102:
          out->push_back(12);
          break;
        default:
          if (e == 10 || e == 13) {
            i += 2;
            if (i < n && At(raw, i) == 10 && e == 13) ++i;
            continue;
          }
          out->push_back(e);
      }
      i += 2;
      continue;
    }
    if (c == 40) {
      ++depth;
    } else if (c == 41) {
      --depth;
      if (depth == 0) {
        ++i;
        break;
      }
    }
    out->push_back(c);
    ++i;
  }
}

/* The WinAnsi glyphs of the C1 slot ( 0x80-0x9F ): the sanitizer maps
   the slot to its glyph, the unmapped codes stay controls and drop. */
unsigned int C1GlyphOf(unsigned int c) {
  switch (c) {
    case 0x80: return 0x20AC; case 0x82: return 0x201A; case 0x83: return 0x0192;
    case 0x84: return 0x201E; case 0x85: return 0x2026; case 0x86: return 0x2020;
    case 0x87: return 0x2021; case 0x88: return 0x02C6; case 0x89: return 0x2030;
    case 0x8A: return 0x0160; case 0x8B: return 0x2039; case 0x8C: return 0x0152;
    case 0x8E: return 0x017D; case 0x91: return 0x2018; case 0x92: return 0x2019;
    case 0x93: return 0x201C; case 0x94: return 0x201D; case 0x95: return 0x2022;
    case 0x96: return 0x2013; case 0x97: return 0x2014; case 0x98: return 0x02DC;
    case 0x99: return 0x2122; case 0x9A: return 0x0161; case 0x9B: return 0x203A;
    case 0x9C: return 0x0153; case 0x9E: return 0x017E; case 0x9F: return 0x0178;
    default: return 0;
  }
}

// One code point reads printable ( the _printableUnit of the domain on
// code points: a valid pair of the UTF-16 walk arrives combined, the
// astral plane stays ).
bool PrintableCode(unsigned int c) {
  if (c == 9 || c == 10 || c == 13) return true;
  if (c >= 0x20 && c < 0x7F) return true;
  if (c >= 0xA0 && c <= 0xFFFD) return true;
  if (c >= 0x10000) return true;
  return false;
}

// The sanitizer of the domain: the controls and the lone surrogates
// drop, the C1 slot rides its WinAnsi glyphs, the rest stays.
std::vector<unsigned int> SanitizeCodes(
    const std::vector<unsigned int>& codes) {
  bool clean = true;
  for (const unsigned int c : codes) {
    if ((c >= 0xD800 && c <= 0xDFFF) || !PrintableCode(c)) {
      clean = false;
      break;
    }
  }
  if (clean) return codes;
  std::vector<unsigned int> out;
  for (const unsigned int c : codes) {
    if ((c >= 0xD800 && c <= 0xDFFF) || !PrintableCode(c)) {
      const unsigned int glyph = C1GlyphOf(c);
      if (glyph != 0) out.push_back(glyph);
      continue;
    }
    out.push_back(c);
  }
  return out;
}

// The UTF-16 units of [bytes] from [start] as code points: a valid
// surrogate pair combines, a lone unit stays ( the sanitizer drops
// it later, exactly like the Dart walk ).
std::vector<unsigned int> Utf16ToCodes(const std::vector<unsigned char>& b,
                                      size_t start, bool big) {
  std::vector<unsigned int> codes;
  for (size_t k = start; k + 1 < b.size(); k += 2) {
    const unsigned int u =
        big ? b[k] * 256u + b[k + 1] : b[k + 1] * 256u + b[k];
    if (u >= 0xD800 && u <= 0xDBFF && k + 3 < b.size()) {
      const unsigned int lo = big ? b[k + 2] * 256u + b[k + 3]
                                  : b[k + 3] * 256u + b[k + 2];
      if (lo >= 0xDC00 && lo <= 0xDFFF) {
        codes.push_back(0x10000u + ((u - 0xD800u) << 10) + (lo - 0xDC00u));
        k += 2;
        continue;
      }
    }
    codes.push_back(u);
  }
  return codes;
}

// The latin plausibility of the domain ( the high zero bytes of two of
// three units, every unit printable, the pairs whole ).
bool Utf16Plausible(const std::vector<unsigned char>& b, bool big) {
  if (b.size() < 4 || b.size() % 2 != 0) return false;
  const size_t pairs = b.size() / 2;
  size_t zeros_high = 0;
  for (size_t k = 0; k + 1 < b.size(); k += 2) {
    const unsigned int hi = big ? b[k] : b[k + 1];
    if (hi == 0) ++zeros_high;
  }
  if (zeros_high * 3 < pairs * 2) return false;
  for (size_t k = 0; k + 1 < b.size(); k += 2) {
    const unsigned int u =
        big ? b[k] * 256u + b[k + 1] : b[k + 1] * 256u + b[k];
    if (u == 0) return false;
    if (u < 0x20 && u != 9 && u != 10 && u != 13) return false;
    if (u >= 0x7F && u <= 0x9F) return false;
    if (u == 0xFFFE || u == 0xFFFF) return false;
    if (u >= 0xD800 && u <= 0xDFFF) {
      if (u >= 0xDC00) return false;
      if (k + 3 >= b.size()) return false;
      const unsigned int lo = big ? b[k + 2] * 256u + b[k + 3]
                                  : b[k + 3] * 256u + b[k + 2];
      if (lo < 0xDC00 || lo > 0xDFFF) return false;
      k += 2;
    }
  }
  return true;
}

// The known script ranges of the non latin texts.
bool InScriptRange(unsigned int u) {
  return (u >= 0x0370 && u <= 0x03FF) || (u >= 0x0400 && u <= 0x04FF) ||
         (u >= 0x0590 && u <= 0x05FF) || (u >= 0x0600 && u <= 0x06FF) ||
         (u >= 0x0900 && u <= 0x097F) || (u >= 0x0980 && u <= 0x09FF) ||
         (u >= 0x0E00 && u <= 0x0E7F) || (u >= 0x1000 && u <= 0x109F) ||
         (u >= 0x3040 && u <= 0x30FF) || (u >= 0x4E00 && u <= 0x9FFF) ||
         (u >= 0xAC00 && u <= 0xD7AF);
}

// The script plausibility of the domain ( every unit of a known range,
// the ideograph streams ride high bytes ).
bool Utf16ScriptPlausible(const std::vector<unsigned char>& b, bool big) {
  if (b.size() < 4 || b.size() % 2 != 0) return false;
  bool ideographs = false;
  for (size_t k = 0; k + 1 < b.size(); k += 2) {
    const unsigned int u =
        big ? b[k] * 256u + b[k + 1] : b[k + 1] * 256u + b[k];
    if (u == 0) return false;
    if (u < 0x20 && u != 9 && u != 10 && u != 13) return false;
    if (!InScriptRange(u)) return false;
    if (u >= 0x4E00 && u <= 0x9FFF) ideographs = true;
  }
  if (!ideographs) return true;
  for (const unsigned char byte : b) {
    if (byte >= 0x80) return true;
  }
  return false;
}

// The strict UTF-8 pass of the domain ( utf8.decode without
// allowMalformed ): the overlong forms, the surrogate codes and the
// codes past the plane refuse, the latin1 floor answers below.
bool StrictUtf8ToCodes(const std::vector<unsigned char>& b,
                       std::vector<unsigned int>* codes) {
  size_t i = 0;
  while (i < b.size()) {
    const unsigned char c0 = b[i];
    if (c0 < 0x80) {
      codes->push_back(c0);
      ++i;
      continue;
    }
    if ((c0 & 0xE0) == 0xC0 && i + 1 < b.size()) {
      const unsigned char c1 = b[i + 1];
      if ((c1 & 0xC0) != 0x80) return false;
      const unsigned int cp = ((c0 & 0x1Fu) << 6) | (c1 & 0x3Fu);
      if (cp < 0x80) return false;
      codes->push_back(cp);
      i += 2;
      continue;
    }
    if ((c0 & 0xF0) == 0xE0 && i + 2 < b.size()) {
      const unsigned char c1 = b[i + 1];
      const unsigned char c2 = b[i + 2];
      if ((c1 & 0xC0) != 0x80 || (c2 & 0xC0) != 0x80) return false;
      const unsigned int cp =
          ((c0 & 0x0Fu) << 12) | ((c1 & 0x3Fu) << 6) | (c2 & 0x3Fu);
      if (cp < 0x800) return false;
      if (cp >= 0xD800 && cp <= 0xDFFF) return false;
      codes->push_back(cp);
      i += 3;
      continue;
    }
    if ((c0 & 0xF8) == 0xF0 && i + 3 < b.size()) {
      const unsigned char c1 = b[i + 1];
      const unsigned char c2 = b[i + 2];
      const unsigned char c3 = b[i + 3];
      if ((c1 & 0xC0) != 0x80 || (c2 & 0xC0) != 0x80 ||
          (c3 & 0xC0) != 0x80) {
        return false;
      }
      const unsigned int cp = ((c0 & 0x07u) << 18) |
                              ((c1 & 0x3Fu) << 12) | ((c2 & 0x3Fu) << 6) |
                              (c3 & 0x3Fu);
      if (cp < 0x10000 || cp > 0x10FFFF) return false;
      codes->push_back(cp);
      i += 4;
      continue;
    }
    return false;
  }
  return true;
}

std::string CodesToUtf8(const std::vector<unsigned int>& codes) {
  std::string out;
  for (const unsigned int c : codes) {
    if (c < 0x80) {
      out.push_back(static_cast<char>(c));
    } else if (c < 0x800) {
      out.push_back(static_cast<char>(0xC0 | (c >> 6)));
      out.push_back(static_cast<char>(0x80 | (c & 0x3F)));
    } else if (c < 0x10000) {
      out.push_back(static_cast<char>(0xE0 | (c >> 12)));
      out.push_back(static_cast<char>(0x80 | ((c >> 6) & 0x3F)));
      out.push_back(static_cast<char>(0x80 | (c & 0x3F)));
    } else {
      out.push_back(static_cast<char>(0xF0 | (c >> 18)));
      out.push_back(static_cast<char>(0x80 | ((c >> 12) & 0x3F)));
      out.push_back(static_cast<char>(0x80 | ((c >> 6) & 0x3F)));
      out.push_back(static_cast<char>(0x80 | (c & 0x3F)));
    }
  }
  return out;
}

/* The shared decoder of the raw bytes of one PDF text string ( lot 219
   of the domain ): the byte order marks, the plausibility passes of
   the unmarked UTF-16, the strict UTF-8 and the latin1 floor, every
   path sanitized. */
std::string DecodePdfTextBytes(const std::vector<unsigned char>& bytes) {
  if (bytes.empty()) return std::string();
  if (bytes.size() >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 2, true)));
  }
  if (bytes.size() >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 2, false)));
  }
  if (Utf16Plausible(bytes, true)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, true)));
  }
  if (Utf16Plausible(bytes, false)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, false)));
  }
  if (Utf16ScriptPlausible(bytes, true)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, true)));
  }
  if (Utf16ScriptPlausible(bytes, false)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, false)));
  }
  std::vector<unsigned int> codes;
  if (StrictUtf8ToCodes(bytes, &codes)) {
    return CodesToUtf8(SanitizeCodes(codes));
  }
  codes.clear();
  for (const unsigned char b : bytes) codes.push_back(b);
  return CodesToUtf8(SanitizeCodes(codes));
}

/* One field of the Info dictionary: the LAST /name of the raw text
   wins ( the saves stack their dictionaries at the end of the file ),
   its literal or hexadecimal bytes walk the shared decoder. */
std::string InfoFieldText(const std::string& raw, const std::string& name) {
  const std::string marker = "/" + name;
  size_t value_at = std::string::npos;
  size_t scan = 0;
  for (;;) {
    const size_t hit = raw.find(marker, scan);
    if (hit == std::string::npos) break;
    size_t i = hit + marker.size();
    while (i < raw.size() && PdfIsRegexSpace(At(raw, i))) ++i;
    value_at = i;
    scan = hit + 1;
  }
  if (value_at == std::string::npos || value_at >= raw.size()) {
    return std::string();
  }
  if (At(raw, value_at) == 40) {
    std::vector<unsigned char> bytes;
    AppendLiteralStringBytes(raw, value_at, &bytes);
    return DecodePdfTextBytes(bytes);
  }
  if (At(raw, value_at) == 60) {
    const size_t e = raw.find('>', value_at);
    if (e == std::string::npos) return std::string();
    std::string hex;
    for (size_t k = value_at + 1; k < e; ++k) {
      if (!PdfIsRegexSpace(At(raw, k))) hex.push_back(raw[k]);
    }
    if (hex.empty() || hex.size() % 2 == 1) return std::string();
    std::vector<unsigned char> bytes;
    for (size_t k = 0; k + 1 < hex.size(); k += 2) {
      const int value =
          PdfHexPair(static_cast<unsigned char>(hex[k]),
                     static_cast<unsigned char>(hex[k + 1]));
      if (value < 0) return std::string();
      bytes.push_back(static_cast<unsigned char>(value));
    }
    return DecodePdfTextBytes(bytes);
  }
  return std::string();
}

/* The open actions of the skeleton ( lot 221 of the domain ): every
   /OpenAction must resolve to a plain destination, one unresolved or
   foreign value keeps the warning. The answer is true only when at
   least one marker rides and every one of them navigates. */
bool RefIsDestination(const std::string& raw, const std::string& n,
                      const std::string& g) {
  const std::string header = n + " " + g + " obj";
  size_t i = raw.find(header);
  while (i != std::string::npos) {
    if (i == 0 || !PdfIsDigit(At(raw, i - 1))) {
      const size_t after = i + header.size();
      size_t end = raw.find("endobj", after);
      if (end == std::string::npos || end > after + 512) {
        end = raw.size() < after + 512 ? raw.size() : after + 512;
      }
      const std::string win = raw.substr(after, end - after);
      return win.find("/GoTo") != std::string::npos ||
             win.find('[') != std::string::npos;
    }
    i = raw.find(header, i + 1);
  }
  return false;
}

bool IsDestinationValue(const std::string& raw, size_t start) {
  size_t i = start;
  while (i < raw.size() && PdfIsSpace(At(raw, i))) ++i;
  if (i >= raw.size()) return false;
  const unsigned char c = At(raw, i);
  if (c == 91) return true;
  if (c == 60) {
    size_t end = raw.find(">>", i);
    if (end == std::string::npos || end > i + 512) {
      end = raw.size() < i + 512 ? raw.size() : i + 512;
    } else {
      end += 2;
    }
    return raw.substr(i, end - i).find("/GoTo") != std::string::npos;
  }
  // The reference grammar N G R ( the ECMAScript \s of the Dart regex ).
  size_t q = i;
  while (q < raw.size() && PdfIsDigit(At(raw, q))) ++q;
  if (q == i) return false;
  size_t w = q;
  while (w < raw.size() && PdfIsRegexSpace(At(raw, w))) ++w;
  if (w == q) return false;
  const size_t gs = w;
  while (w < raw.size() && PdfIsDigit(At(raw, w))) ++w;
  if (w == gs) return false;
  size_t r = w;
  while (r < raw.size() && PdfIsRegexSpace(At(raw, r))) ++r;
  if (r == w || r >= raw.size() || At(raw, r) != 82) return false;
  return RefIsDestination(raw, raw.substr(i, q - i), raw.substr(gs, w - gs));
}

bool OpenActionsAreDestinations(const std::string& raw) {
  const std::string marker = "/OpenAction";
  bool seen = false;
  size_t i = raw.find(marker);
  while (i != std::string::npos) {
    seen = true;
    if (!IsDestinationValue(raw, i + marker.size())) return false;
    i = raw.find(marker, i + 1);
  }
  return seen;
}

/* The skeleton of the scan window ( lot 217 R2 of the domain ): every
   stream content dies at its declared boundary, the object streams
   ride inflated, everything else stays as it lies. */
bool SkeletonOpensStream(const std::string& raw, size_t k) {
  if (k == 0) return true;
  const unsigned char c = At(raw, k - 1);
  return PdfIsSpace(c) || c == 62;
}

size_t SkeletonObjectStart(const std::string& raw, size_t k) {
  size_t obj_k = std::string::npos;
  if (raw.size() >= 3) {
    const size_t top = k < raw.size() - 3 ? k : raw.size() - 3;
    for (size_t p = top + 1; p-- > 0;) {
      if (raw.compare(p, 3, "obj") == 0) {
        obj_k = p;
        break;
      }
    }
  }
  if (obj_k != std::string::npos && k - obj_k < 4096) return obj_k + 3;
  return k > 2048 ? k - 2048 : 0;
}

// 0 none, 1 direct ( *length ), 2 an indirect reference vetoes.
int SkeletonDeclaredLength(const std::string& w, long long* length) {
  bool found = false;
  size_t scan = 0;
  for (;;) {
    const size_t hit = w.find("/Length", scan);
    if (hit == std::string::npos) break;
    size_t i = hit + 7;
    size_t q = i;
    while (q < w.size() && PdfIsRegexSpace(At(w, q))) ++q;
    if (q == i || q >= w.size() || !PdfIsDigit(At(w, q))) {
      scan = hit + 1;
      continue;
    }
    const size_t ds = q;
    while (q < w.size() && PdfIsDigit(At(w, q))) ++q;
    // The optional reference group vetoes the walk, any match.
    size_t r = q;
    while (r < w.size() && PdfIsRegexSpace(At(w, r))) ++r;
    if (r > q && r < w.size() && PdfIsDigit(At(w, r))) {
      size_t r2 = r;
      while (r2 < w.size() && PdfIsDigit(At(w, r2))) ++r2;
      size_t r3 = r2;
      while (r3 < w.size() && PdfIsRegexSpace(At(w, r3))) ++r3;
      if (r3 < w.size() && At(w, r3) == 82) return 2;
    }
    if (!PdfTryParseInt64(w.substr(ds, q - ds), length)) return 2;
    found = true;
    scan = q;
  }
  return found ? 1 : 0;
}

std::string PdfSkeletonOf(const std::string& raw) {
  std::string out;
  size_t pos = 0;
  for (;;) {
    const size_t k = raw.find("stream", pos);
    if (k == std::string::npos) {
      out.append(raw, pos, std::string::npos);
      break;
    }
    if (!SkeletonOpensStream(raw, k)) {
      out.append(raw, pos, k + 6 - pos);
      pos = k + 6;
      continue;
    }
    size_t a = k + 6;
    if (a < raw.size() && At(raw, a) == 13) ++a;
    if (a < raw.size() && At(raw, a) == 10) ++a;
    out.append(raw, pos, k + 6 - pos);
    const size_t window_start = SkeletonObjectStart(raw, k);
    const std::string window(raw, window_start, k - window_start);
    long long declared = 0;
    const int length_kind = SkeletonDeclaredLength(window, &declared);
    size_t content_end = 0;
    if (length_kind == 1 &&
        static_cast<unsigned long long>(a) +
                static_cast<unsigned long long>(declared) <=
            static_cast<unsigned long long>(raw.size())) {
      content_end = a + static_cast<size_t>(declared);
      pos = content_end;
    } else {
      const size_t word = raw.find("endstream", a);
      if (word == std::string::npos) {
        pos = raw.size();
        break;
      }
      content_end = word;
      pos = word + 9;
    }
    if (window.find("/ObjStm") != std::string::npos && a <= content_end) {
      uint8_t* inflated = nullptr;
      size_t inflated_len = 0;
      if (pdfc_inflate(reinterpret_cast<const uint8_t*>(raw.data() + a),
                       content_end - a, &inflated, &inflated_len,
                       kObjStmInflateCap) == 0) {
        out.append(reinterpret_cast<const char*>(inflated), inflated_len);
      } else {
        out.append(raw, a, content_end - a);
      }
      pdfc_free(inflated);
    }
  }
  return out;
}

/* The first element of the /ID array of the skeleton, the salt of the
   old algorithms ( empty when the trailer carries none ). */
std::vector<unsigned char> Id0Of(const std::string& raw) {
  size_t scan = 0;
  for (;;) {
    const size_t hit = raw.find("/ID", scan);
    if (hit == std::string::npos) return std::vector<unsigned char>();
    size_t i = hit + 3;
    while (i < raw.size() && PdfIsRegexSpace(At(raw, i))) ++i;
    if (i >= raw.size() || At(raw, i) != 91) {
      scan = hit + 1;
      continue;
    }
    ++i;
    while (i < raw.size() && PdfIsRegexSpace(At(raw, i))) ++i;
    if (i >= raw.size() || At(raw, i) != 60) {
      scan = hit + 1;
      continue;
    }
    ++i;
    const size_t cs = i;
    while (i < raw.size() &&
           (PdfHexDigit(At(raw, i)) >= 0 || PdfIsRegexSpace(At(raw, i)))) {
      ++i;
    }
    if (i == cs || i >= raw.size() || At(raw, i) != 62) {
      scan = hit + 1;
      continue;
    }
    std::string clean;
    for (size_t k = cs; k < i; ++k) {
      if (!PdfIsRegexSpace(At(raw, k))) clean.push_back(raw[k]);
    }
    if (clean.empty()) return std::vector<unsigned char>();
    if (clean.size() % 2 == 1) clean.push_back('0');
    std::vector<unsigned char> bytes;
    for (size_t k = 0; k + 1 < clean.size(); k += 2) {
      const int value =
          PdfHexPair(static_cast<unsigned char>(clean[k]),
                     static_cast<unsigned char>(clean[k + 1]));
      if (value < 0) return std::vector<unsigned char>();
      bytes.push_back(static_cast<unsigned char>(value));
    }
    return bytes;
  }
}

/* The bounded dictionary parser of the /Encrypt walk ( the _Parser of
   pdf_crypt.dart ): dictionaries, arrays, names, numbers, references,
   literal and hex strings, with the 4096 guards. The maps keep their
   insertion order, the values answer the kinds the domain reads. */
struct DocinfoValue {
  enum Kind { kNull, kInt, kDouble, kName, kBool, kBytes, kArray, kDict };
  Kind kind = kNull;
  long long i = 0;
  double d = 0.0;
  bool b = false;
  std::string name;
  std::vector<unsigned char> bytes;
  std::vector<DocinfoValue> array;
  std::vector<std::pair<std::string, DocinfoValue>> dict;
};

void SetDictValue(std::vector<std::pair<std::string, DocinfoValue>>* dict,
                  const std::string& key, const DocinfoValue& value) {
  for (auto& pair : *dict) {
    if (pair.first == key) {
      pair.second = value;
      return;
    }
  }
  dict->push_back(std::make_pair(key, value));
}

const DocinfoValue* FindDictValue(
    const std::vector<std::pair<std::string, DocinfoValue>>& dict,
    const std::string& key) {
  for (const auto& pair : dict) {
    if (pair.first == key) return &pair.second;
  }
  return nullptr;
}

class DocinfoParser {
 public:
  DocinfoParser(const std::string& s, size_t at) : s_(s), i_(at) {}

  bool ParseDict(std::vector<std::pair<std::string, DocinfoValue>>* out) {
    SkipWs();
    if (i_ + 1 >= s_.size() || At(s_, i_) != 60 || At(s_, i_ + 1) != 60) {
      return false;
    }
    i_ += 2;
    int guard = 0;
    while (guard++ < 4096) {
      SkipWs();
      if (i_ + 1 >= s_.size()) return false;
      if (At(s_, i_) == 62 && At(s_, i_ + 1) == 62) {
        i_ += 2;
        return true;
      }
      if (At(s_, i_) != 47) {
        ++i_;
        continue;
      }
      ++i_;
      const size_t name_start = i_;
      while (i_ < s_.size() && !PdfIsDelim(At(s_, i_))) ++i_;
      const std::string name = s_.substr(name_start, i_ - name_start);
      const DocinfoValue value = ParseValue();
      if (value.kind != DocinfoValue::kNull) SetDictValue(out, name, value);
    }
    return false;
  }

  bool ParseArray(std::vector<DocinfoValue>* out) {
    SkipWs();
    if (i_ >= s_.size() || At(s_, i_) != 91) return false;
    ++i_;
    int guard = 0;
    while (guard++ < 4096) {
      SkipWs();
      if (i_ >= s_.size()) return false;
      if (At(s_, i_) == 93) {
        ++i_;
        return true;
      }
      const DocinfoValue v = ParseValue();
      if (v.kind != DocinfoValue::kNull) out->push_back(v);
    }
    return false;
  }

  DocinfoValue ParseValue() {
    SkipWs();
    if (i_ >= s_.size()) return DocinfoValue();
    const unsigned char c = At(s_, i_);
    if (c == 60 && i_ + 1 < s_.size() && At(s_, i_ + 1) == 60) {
      DocinfoValue v;
      v.kind = DocinfoValue::kDict;
      if (!ParseDict(&v.dict)) return DocinfoValue();
      return v;
    }
    if (c == 91) {
      DocinfoValue v;
      v.kind = DocinfoValue::kArray;
      if (!ParseArray(&v.array)) return DocinfoValue();
      return v;
    }
    if (c == 60) {
      DocinfoValue v;
      v.kind = DocinfoValue::kBytes;
      ParseHexString(&v.bytes);
      return v;
    }
    if (c == 40) {
      DocinfoValue v;
      v.kind = DocinfoValue::kBytes;
      AppendLiteralStringBytes(s_, i_, &v.bytes);
      return v;
    }
    if (c == 47) {
      ++i_;
      const size_t start = i_;
      while (i_ < s_.size() && !PdfIsDelim(At(s_, i_))) ++i_;
      DocinfoValue v;
      v.kind = DocinfoValue::kName;
      v.name = s_.substr(start, i_ - start);
      return v;
    }
    if (PdfIsDigit(c) || c == 45 || c == 43) {
      const size_t start = i_;
      if (c == 45 || c == 43) ++i_;
      while (i_ < s_.size() && PdfIsDigit(At(s_, i_))) ++i_;
      if (i_ < s_.size() && At(s_, i_) == 46) {
        ++i_;
        while (i_ < s_.size() && PdfIsDigit(At(s_, i_))) ++i_;
        DocinfoValue v;
        double d = 0.0;
        if (!PdfTryParseDouble(s_.substr(start, i_ - start), &d)) {
          return DocinfoValue();
        }
        v.kind = DocinfoValue::kDouble;
        v.d = d;
        return v;
      }
      DocinfoValue num;
      long long parsed = 0;
      if (PdfTryParseInt64(s_.substr(start, i_ - start), &parsed)) {
        num.kind = DocinfoValue::kInt;
        num.i = parsed;
      }
      const size_t save = i_;
      SkipWs();
      const size_t start2 = i_;
      if (i_ < s_.size() && PdfIsDigit(At(s_, i_))) {
        while (i_ < s_.size() && PdfIsDigit(At(s_, i_))) ++i_;
        SkipWs();
        if (i_ < s_.size() && At(s_, i_) == 82 && i_ - start2 > 0) {
          ++i_;
          DocinfoValue v;
          v.kind = DocinfoValue::kArray;
          v.array.push_back(num);
          DocinfoValue gen;
          long long gen_value = 0;
          if (PdfTryParseInt64(s_.substr(start2, i_ - 1 - start2),
                               &gen_value)) {
            gen.kind = DocinfoValue::kInt;
            gen.i = gen_value;
          }
          v.array.push_back(gen);
          return v;
        }
        i_ = save;
      }
      return num;
    }
    if (s_.compare(i_, 4, "true") == 0) {
      i_ += 4;
      DocinfoValue v;
      v.kind = DocinfoValue::kBool;
      v.b = true;
      return v;
    }
    if (s_.compare(i_, 5, "false") == 0) {
      i_ += 5;
      DocinfoValue v;
      v.kind = DocinfoValue::kBool;
      v.b = false;
      return v;
    }
    if (s_.compare(i_, 4, "null") == 0) {
      i_ += 4;
      return DocinfoValue();
    }
    ++i_;
    return DocinfoValue();
  }

 private:
  void SkipWs() {
    while (i_ < s_.size() && PdfIsSpace(At(s_, i_))) ++i_;
  }

  void ParseHexString(std::vector<unsigned char>* out) {
    ++i_;  // '<'
    std::string h;
    while (i_ < s_.size() && At(s_, i_) != 62) {
      const unsigned char c = At(s_, i_);
      if (c != 32 && c != 9 && c != 10 && c != 13 && c != 12 && c != 0) {
        h.push_back(s_[i_]);
      }
      ++i_;
    }
    if (i_ < s_.size()) ++i_;  // '>'
    if (h.size() % 2 == 1) h.push_back('0');
    for (size_t k = 0; k + 1 < h.size(); k += 2) {
      const int hi = PdfHexDigit(static_cast<unsigned char>(h[k]));
      const int lo = PdfHexDigit(static_cast<unsigned char>(h[k + 1]));
      if (hi < 0 || lo < 0) {
        out->clear();
        return;
      }
      out->push_back(static_cast<unsigned char>(hi * 16 + lo));
    }
  }

  const std::string& s_;
  size_t i_;
};

// The dictionary of the object `n g obj` ( the _dictOfObject of the
// domain ): the digit guard before the header, the first guarded
// occurrence answers alone.
bool DictOfObject(const std::string& s, const std::string& n,
                  const std::string& g,
                  std::vector<std::pair<std::string, DocinfoValue>>* out) {
  const std::string header = n + " " + g + " obj";
  size_t i = s.find(header);
  while (i != std::string::npos) {
    if (i == 0 || !PdfIsDigit(At(s, i - 1))) {
      size_t j = i + header.size();
      while (j < s.size() && PdfIsSpace(At(s, j))) ++j;
      if (j + 1 < s.size() && At(s, j) == 60 && At(s, j + 1) == 60) {
        DocinfoParser parser(s, j);
        return parser.ParseDict(out);
      }
      return false;
    }
    i = s.find(header, i + 1);
  }
  return false;
}

/* The parsed /Encrypt dictionary ( the EncryptInfo of the domain ): the
   codes of the scheme ride the C ABI of the core, the entries keep
   their raw bytes, /P keeps the 64-bit value the parser read. */
struct EncryptScanInfo {
  std::string filter = "Standard";
  long long v = 0;
  long long r = 2;
  long long p = 0;
  int length_bytes = 32;
  bool encrypt_metadata = true;
  std::string cfm;
  std::string stm_f = "Identity";
  std::string str_f = "Identity";
  std::vector<unsigned char> u;
  std::vector<unsigned char> o;
  std::vector<unsigned char> ue;
  std::vector<unsigned char> oe;
  std::vector<unsigned char> perms;
  std::vector<unsigned char> id0;
  int scheme = 7;
  bool dict_resolved = true;
};

int ClampLengthBytes(long long v, long long length_bytes) {
  if (v >= 5) return 32;
  if (length_bytes < 5) return 5;
  if (length_bytes > 16) return 16;
  return static_cast<int>(length_bytes);
}

// The code of the C ABI ( the CryptScheme of the domain, lot 494 ).
int SchemeCodeOf(const std::string& filter, long long v, long long r,
                 const std::string& cfm) {
  std::string f = filter;
  std::string c = cfm;
  for (char& ch : f) {
    if (ch >= 'a' && ch <= 'z') ch = static_cast<char>(ch - 32);
  }
  for (char& ch : c) {
    if (ch >= 'a' && ch <= 'z') ch = static_cast<char>(ch - 32);
  }
  if (f.find("PPK") != std::string::npos ||
      f.find("PUBSEC") != std::string::npos) {
    return 6;
  }
  if (v == 1) return 1;
  if (v == 2) return 2;
  if (v == 4) {
    if (c == "AESV2") return 3;
    if (c == "V2") return 2;
    return 7;
  }
  if (v == 5) return r <= 5 ? 4 : 5;
  if (v == 6) {
    if (c == "AESV4") return r >= 7 ? 8 : 7;
    return 7;
  }
  return 7;
}

const char* SchemeNameOf(int code) {
  switch (code) {
    case 0: return "none";
    case 1: return "rc4_40";
    case 2: return "rc4_128";
    case 3: return "aes128";
    case 4: return "aes256R5";
    case 5: return "aes256R6";
    case 6: return "pubSec";
    case 8: return "aesGcm";
    default: return "unknown";
  }
}

const char* CryptLabelKeyOf(int code) {
  switch (code) {
    case 0: return "pdf-crypt-none";
    case 1: return "pdf-crypt-rc4-40";
    case 2: return "pdf-crypt-rc4-128";
    case 3: return "pdf-crypt-aes-128";
    case 4: return "pdf-crypt-aes-256-r5";
    case 5: return "pdf-crypt-aes-256-r6";
    case 6: return "pdf-crypt-pubsec";
    case 8: return "pdf-crypt-aes-gcm";
    default: return "pdf-crypt-unknown";
  }
}

// One parsed dictionary map into an EncryptScanInfo ( the
// _encryptInfoOf of the domain ).
bool EncryptInfoOfDict(
    const std::vector<std::pair<std::string, DocinfoValue>>& dict,
    const std::vector<unsigned char>& id0, EncryptScanInfo* out) {
  EncryptScanInfo e;
  const auto as_int = [&](const std::string& key, long long def) {
    const DocinfoValue* v = FindDictValue(dict, key);
    if (v != nullptr && v->kind == DocinfoValue::kInt) return v->i;
    if (v != nullptr && v->kind == DocinfoValue::kName) {
      long long parsed = 0;
      if (PdfTryParseInt64(v->name, &parsed)) return parsed;
    }
    return def;
  };
  const auto as_name = [&](const std::string& key,
                           const std::string& def) {
    const DocinfoValue* v = FindDictValue(dict, key);
    return v != nullptr && v->kind == DocinfoValue::kName ? v->name : def;
  };
  const auto as_bytes = [&](const std::string& key) {
    const DocinfoValue* v = FindDictValue(dict, key);
    return v != nullptr && v->kind == DocinfoValue::kBytes ? v->bytes
                                                           : std::vector<unsigned char>();
  };
  e.v = as_int("V", 0);
  e.r = as_int("R", 2);
  e.filter = as_name("Filter", "Standard");
  long long cf_length = 0;
  const DocinfoValue* cf = FindDictValue(dict, "CF");
  if (cf != nullptr && cf->kind == DocinfoValue::kDict) {
    for (const auto& entry : cf->dict) {
      if (entry.second.kind != DocinfoValue::kDict) continue;
      const DocinfoValue* c = FindDictValue(entry.second.dict, "CFM");
      if (c != nullptr && c->kind == DocinfoValue::kName) e.cfm = c->name;
      const DocinfoValue* l = FindDictValue(entry.second.dict, "Length");
      if (l != nullptr && l->kind == DocinfoValue::kInt && l->i > 0) {
        cf_length = l->i;
      }
      break;
    }
  }
  if (e.cfm.empty()) e.cfm = as_name("CFM", "");
  const long long length_bits = as_int("Length", e.v <= 2 ? 40 : 128);
  e.length_bytes = ClampLengthBytes(
      e.v, cf_length > 0 ? cf_length : (e.v >= 5 ? 32 : length_bits / 8));
  e.p = as_int("P", -1);
  const DocinfoValue* meta = FindDictValue(dict, "EncryptMetadata");
  e.encrypt_metadata =
      meta != nullptr && meta->kind == DocinfoValue::kBool ? meta->b : true;
  e.stm_f = as_name("StmF", "Identity");
  e.str_f = as_name("StrF", "Identity");
  e.u = as_bytes("U");
  e.o = as_bytes("O");
  e.ue = as_bytes("UE");
  e.oe = as_bytes("OE");
  e.perms = as_bytes("Perms");
  e.id0 = id0;
  e.scheme = SchemeCodeOf(e.filter, e.v, e.r, e.cfm);
  *out = e;
  return true;
}

/* The /Encrypt dictionary of the skeleton ( the parseEncrypt of the
   domain ): inline in the trailer or behind a reference, the first
   readable dictionary answers, an unresolved reference proves the
   encryption alone. */
bool ParseEncryptOf(const std::string& skeleton,
                     const std::vector<unsigned char>& id0_in,
                     EncryptScanInfo* out) {
  std::vector<unsigned char> id0 = id0_in;
  if (id0.empty()) id0 = Id0Of(skeleton);
  bool unresolved_ref = false;
  size_t scan = 0;
  for (;;) {
    const size_t hit = skeleton.find("/Encrypt", scan);
    if (hit == std::string::npos) break;
    if (hit + 8 < skeleton.size()) {
      const unsigned char next = At(skeleton, hit + 8);
      if ((next >= 65 && next <= 90) || (next >= 97 && next <= 122)) {
        scan = hit + 1;
        continue;
      }
    }
    size_t i = hit + 8;
    while (i < skeleton.size() && PdfIsSpace(At(skeleton, i))) ++i;
    if (i >= skeleton.size()) {
      scan = hit + 8;
      continue;
    }
    std::vector<std::pair<std::string, DocinfoValue>> dict;
    bool have_dict = false;
    if (At(skeleton, i) == 60 && i + 1 < skeleton.size() &&
        At(skeleton, i + 1) == 60) {
      DocinfoParser parser(skeleton, i);
      have_dict = parser.ParseDict(&dict);
    } else {
      const size_t ns = i;
      size_t q = i;
      while (q < skeleton.size() && PdfIsDigit(At(skeleton, q))) ++q;
      if (q == ns) {
        scan = hit + 8;
        continue;
      }
      size_t w = q;
      while (w < skeleton.size() && PdfIsRegexSpace(At(skeleton, w))) ++w;
      if (w == q) {
        scan = hit + 8;
        continue;
      }
      const size_t gs = w;
      while (w < skeleton.size() && PdfIsDigit(At(skeleton, w))) ++w;
      if (w == gs) {
        scan = hit + 8;
        continue;
      }
      size_t r = w;
      while (r < skeleton.size() && PdfIsRegexSpace(At(skeleton, r))) ++r;
      if (r == w || r >= skeleton.size() || At(skeleton, r) != 82) {
        scan = hit + 8;
        continue;
      }
      have_dict = DictOfObject(skeleton, skeleton.substr(ns, q - ns),
                               skeleton.substr(gs, w - gs), &dict);
      if (!have_dict) unresolved_ref = true;
    }
    if (!have_dict) {
      scan = hit + 8;
      continue;
    }
    if (EncryptInfoOfDict(dict, id0, out)) return true;
    scan = hit + 8;
  }
  if (unresolved_ref) {
    EncryptScanInfo e;
    e.filter = "Standard";
    e.v = 0;
    e.r = 2;
    e.p = -1;
    e.length_bytes = 5;
    e.cfm = "";
    e.id0 = id0;
    e.scheme = 7;
    e.dict_resolved = false;
    *out = e;
    return true;
  }
  return false;
}

/* The empty password check of the report ( the checkPasswordOf of the
   domain ): the padded 32 bytes of the old revisions, the empty bytes
   of R5+, through the proven core. */
bool CryptCheckEmptyPassword(const EncryptScanInfo& e, int* user_ok,
                             int* owner_ok, uint8_t* file_key,
                             size_t* file_key_len) {
  static const unsigned char kPdfPad[32] = {
      0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E,
      0x56, 0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68,
      0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A};
  static const unsigned char kZero = 0;
  unsigned char pw[32];
  const unsigned char* pw_ptr = &kZero;
  size_t pw_len = 0;
  if (e.r < 5) {
    std::memcpy(pw, kPdfPad, sizeof pw);
    pw_ptr = pw;
    pw_len = sizeof pw;
  }
  const unsigned char* u_ptr = e.u.empty() ? &kZero : e.u.data();
  const unsigned char* o_ptr = e.o.empty() ? &kZero : e.o.data();
  const unsigned char* ue_ptr = e.ue.empty() ? &kZero : e.ue.data();
  const unsigned char* oe_ptr = e.oe.empty() ? &kZero : e.oe.data();
  const unsigned char* id_ptr = e.id0.empty() ? &kZero : e.id0.data();
  *user_ok = 0;
  *owner_ok = 0;
  *file_key_len = 0;
  const int rc = pdfc_check_password(
      e.scheme, static_cast<int>(e.r), e.length_bytes,
      static_cast<int32_t>(e.p), e.encrypt_metadata ? 1 : 0, u_ptr,
      e.u.size(), o_ptr, e.o.size(), ue_ptr, e.ue.size(), oe_ptr,
      e.oe.size(), id_ptr, e.id0.size(), pw_ptr, pw_len, user_ok, owner_ok,
      file_key, file_key_len, 32);
  return rc == 0;
}

/* Lot 611: the SUPPLIED password check of the report of an open ( the
   passwordBytesFor of the domain ): R2-R4 answer the 32 padded bytes
   of the password, R5/R6 its raw bytes truncated to 127, the same one
   encoding the empty check and the Dart twin read, so the two can
   never hash a different password. The password never rides the
   answer, only its verdict. */
bool CryptCheckPasswordOf(const EncryptScanInfo& e,
                          const std::string& password, int* user_ok,
                          int* owner_ok, uint8_t* file_key,
                          size_t* file_key_len) {
  static const unsigned char kPdfPad[32] = {
      0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41, 0x64, 0x00, 0x4E,
      0x56, 0xFF, 0xFA, 0x01, 0x08, 0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68,
      0x3E, 0x80, 0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A};
  static const unsigned char kZero = 0;
  unsigned char pw[128];
  size_t pw_len = 0;
  if (e.r < 5) {
    std::memcpy(pw, kPdfPad, sizeof kPdfPad);
    const size_t len =
        password.size() < 32 ? password.size() : 32;
    std::memcpy(pw, password.data(), len);
    pw_len = sizeof kPdfPad;
  } else {
    pw_len = password.size() < 127 ? password.size() : 127;
    std::memcpy(pw, password.data(), pw_len);
  }
  const unsigned char* u_ptr = e.u.empty() ? &kZero : e.u.data();
  const unsigned char* o_ptr = e.o.empty() ? &kZero : e.o.data();
  const unsigned char* ue_ptr = e.ue.empty() ? &kZero : e.ue.data();
  const unsigned char* oe_ptr = e.oe.empty() ? &kZero : e.oe.data();
  const unsigned char* id_ptr = e.id0.empty() ? &kZero : e.id0.data();
  *user_ok = 0;
  *owner_ok = 0;
  *file_key_len = 0;
  const int rc = pdfc_check_password(
      e.scheme, static_cast<int>(e.r), e.length_bytes,
      static_cast<int32_t>(e.p), e.encrypt_metadata ? 1 : 0, u_ptr,
      e.u.size(), o_ptr, e.o.size(), ue_ptr, e.ue.size(), oe_ptr,
      e.oe.size(), id_ptr, e.id0.size(), pw, pw_len, user_ok, owner_ok,
      file_key, file_key_len, 32);
  return rc == 0;
}

/* The crypt report of the domain ( the cryptReport of pdf_crypt.dart,
   password empty, the same single check ): the exact key order rides
   the answer, the pool shard and the native channel answer the same
   map. */
void CryptReportJson(const EncryptScanInfo& e, std::string* out,
                     const std::string* password = nullptr) {
  out->clear();
  *out += "{\"scheme\":\"";
  *out += SchemeNameOf(e.scheme);
  *out += "\",\"labelKey\":\"";
  *out += CryptLabelKeyOf(e.scheme);
  *out += "\",\"v\":";
  *out += std::to_string(e.v);
  *out += ",\"r\":";
  *out += std::to_string(e.r);
  *out += ",\"p\":";
  *out += std::to_string(e.p);
  *out += ",\"lengthBits\":";
  *out += std::to_string(static_cast<long long>(e.length_bytes) * 8);
  *out += ",\"encryptMetadata\":";
  *out += e.encrypt_metadata ? "true" : "false";
  *out += ",\"cfm\":\"";
  *out += JsonEscapeText(e.cfm);
  *out += "\",\"filter\":\"";
  *out += JsonEscapeText(e.filter);
  *out += "\",\"certificateLocked\":";
  *out += e.filter != "Standard" ? "true" : "false";
  if (!e.dict_resolved) {
    *out += ",\"dictResolved\":false,\"userEmpty\":false,"
            "\"userValid\":false,\"ownerValid\":false,"
            "\"permsGranted\":[],\"permsDenied\":[]";
    return;
  }
  int user_ok = 0;
  int owner_ok = 0;
  uint8_t file_key[32];
  size_t file_key_len = 0;
  /* Lot 611: the report of an open walks the SUPPLIED password ( the
     cryptReport of the domain ): the user and the owner entries
     validate against it, the empty password keeps its own check so
     the free mode of the panel stays honest, and a report without a
     password pays the empty check alone, exactly the one the trust
     scan answered before. */
  bool checked = false;
  bool user_empty = false;
  if (password != nullptr && !password->empty()) {
    checked = CryptCheckPasswordOf(e, *password, &user_ok, &owner_ok,
                                   file_key, &file_key_len);
    int empty_user_ok = 0;
    int empty_owner_ok = 0;
    uint8_t empty_file_key[32];
    size_t empty_file_key_len = 0;
    CryptCheckEmptyPassword(e, &empty_user_ok, &empty_owner_ok,
                           empty_file_key, &empty_file_key_len);
    user_empty = empty_user_ok != 0;
  } else {
    checked = CryptCheckEmptyPassword(e, &user_ok, &owner_ok, file_key,
                                      &file_key_len);
    user_empty = user_ok != 0;
  }
  const bool user_valid = user_empty || user_ok != 0;
  const bool owner_valid = owner_ok != 0;
  *out += ",\"userEmpty\":";
  *out += user_empty ? "true" : "false";
  *out += ",\"userValid\":";
  *out += user_valid ? "true" : "false";
  *out += ",\"ownerValid\":";
  *out += owner_valid ? "true" : "false";
  long long eff_p = e.p;
  if (checked && file_key_len == 32 && e.perms.size() >= 16) {
    int32_t perms_p = 0;
    int perms_meta = 0;
    if (pdfc_decrypt_perms(file_key, 32, e.perms.data(), e.perms.size(),
                           &perms_p, &perms_meta) == 0) {
      eff_p = perms_p;
      *out += ",\"permsEffective\":";
      *out += std::to_string(static_cast<long long>(perms_p));
      *out += ",\"permsMetadata\":";
      *out += perms_meta != 0 ? "true" : "false";
    }
  }
  static const int kPermissionBits[8] = {3, 4, 5, 6, 9, 10, 11, 12};
  static const char* const kPermissionKeys[8] = {
      "pdf-crypt-p-print",   "pdf-crypt-p-modify", "pdf-crypt-p-copy",
      "pdf-crypt-p-annot",   "pdf-crypt-p-fill",   "pdf-crypt-p-extract",
      "pdf-crypt-p-assemble", "pdf-crypt-p-hqprint"};
  *out += ",\"permsGranted\":[";
  bool first = true;
  for (int k = 0; k < 8; ++k) {
    if ((eff_p & (1ll << (kPermissionBits[k] - 1))) != 0) {
      if (!first) *out += ",";
      first = false;
      *out += "\"";
      *out += kPermissionKeys[k];
      *out += "\"";
    }
  }
  *out += "],\"permsDenied\":[";
  first = true;
  for (int k = 0; k < 8; ++k) {
    if ((eff_p & (1ll << (kPermissionBits[k] - 1))) == 0) {
      if (!first) *out += ",";
      first = false;
      *out += "\"";
      *out += kPermissionKeys[k];
      *out += "\"";
    }
  }
  *out += "]";
}

// The crypt report of one skeleton, 'signed' rides last ( the
// cryptReportOf of the domain ).
void CryptReportOfJson(const std::string& skeleton,
                       const EncryptScanInfo& e, std::string* out,
                       const std::string* password = nullptr) {
  CryptReportJson(e, out, password);
  *out += ",\"signed\":";
  *out += skeleton.find("/ByteRange") != std::string::npos ? "true" : "false";
  *out += "}";
}

/* The docinfo body ( the scanDocInfo of the domain ): the Info fields,
   the markers of the dangerous entries, the crypt report, the exact
   key order of the pool answer. */
std::string DocInfoJsonBody(const std::string& raw, int page_count) {
  const std::string title = InfoFieldText(raw, "Title");
  const std::string author = InfoFieldText(raw, "Author");
  const std::string subject = InfoFieldText(raw, "Subject");
  const std::string keywords = InfoFieldText(raw, "Keywords");
  const std::string creator = InfoFieldText(raw, "Creator");
  const std::string producer = InfoFieldText(raw, "Producer");
  const std::string creation_date = InfoFieldText(raw, "CreationDate");
  const std::string mod_date = InfoFieldText(raw, "ModDate");
  const bool navigation = OpenActionsAreDestinations(raw);
  const bool encrypted = raw.find("/Encrypt") != std::string::npos;
  const bool javascript =
      raw.find("/JS") != std::string::npos ||
      raw.find("/JavaScript") != std::string::npos;
  const bool open_action =
      (raw.find("/OpenAction") != std::string::npos && !navigation) ||
      raw.find("/AA") != std::string::npos;
  const bool signature =
      raw.find("/ByteRange") != std::string::npos &&
      raw.find("/Sig") != std::string::npos;
  EncryptScanInfo crypt_scan;
  const bool has_crypt = ParseEncryptOf(raw, std::vector<unsigned char>(),
                                        &crypt_scan);
  std::string body;
  body += "{\"title\":\"";
  body += JsonEscapeText(title);
  body += "\",\"author\":\"";
  body += JsonEscapeText(author);
  body += "\",\"subject\":\"";
  body += JsonEscapeText(subject);
  body += "\",\"keywords\":\"";
  body += JsonEscapeText(keywords);
  body += "\",\"creator\":\"";
  body += JsonEscapeText(creator);
  body += "\",\"producer\":\"";
  body += JsonEscapeText(producer);
  body += "\",\"creationDate\":\"";
  body += JsonEscapeText(creation_date);
  body += "\",\"modDate\":\"";
  body += JsonEscapeText(mod_date);
  body += "\",\"encrypted\":";
  body += encrypted ? "true" : "false";
  body += ",\"javascript\":";
  body += javascript ? "true" : "false";
  body += ",\"openAction\":";
  body += open_action ? "true" : "false";
  body += ",\"openActionNavigation\":";
  body += navigation ? "true" : "false";
  body += ",\"signature\":";
  body += signature ? "true" : "false";
  body += ",\"pageCount\":";
  body += std::to_string(page_count);
  body += ",\"crypt\":";
  if (has_crypt) {
    CryptReportOfJson(raw, crypt_scan, &body);
  } else {
    body += "null";
  }
  body += "}";
  return body;
}

/* The scan window of the trust panel ( the scanWindow of the domain,
   lot 250 ): the whole file while it stays under head plus tail, else
   its head plus its tail ( the trailer rides in the tail, the /Encrypt
   detection of the giant files stays honest ). */
bool ReadTrustScanWindow(const std::string& path, std::string* window) {
  std::ifstream input(path, std::ios::binary);
  if (!input) return false;
  input.seekg(0, std::ios::end);
  const std::streamoff size = input.tellg();
  if (size < 0) return false;
  window->clear();
  if (static_cast<unsigned long long>(size) <=
      static_cast<unsigned long long>(kScanHeadBytes) +
          static_cast<unsigned long long>(kScanTailBytes)) {
    window->resize(static_cast<size_t>(size));
    input.seekg(0, std::ios::beg);
    if (size > 0) {
      input.read(&(*window)[0], size);
    }
    return input.good() || size == 0;
  }
  window->resize(kScanHeadBytes + kScanTailBytes);
  input.seekg(0, std::ios::beg);
  input.read(&(*window)[0], kScanHeadBytes);
  if (!input.good()) return false;
  input.seekg(size - static_cast<std::streamoff>(kScanTailBytes),
              std::ios::beg);
  input.read(&(*window)[kScanHeadBytes], kScanTailBytes);
  return input.good();
}

/* the bytes of a lowercase hex string, the vectors of the self-test */
std::vector<uint8_t> BytesOfHex(const char *hex) {
  std::vector<uint8_t> out;
  const size_t n = std::strlen(hex);
  out.reserve(n / 2);
  for (size_t i = 0; i + 1 < n; i += 2) {
    uint8_t value = 0;
    for (size_t j = 0; j < 2; ++j) {
      const char c = hex[i + j];
      const uint8_t nibble = c <= '9' ? (uint8_t)(c - '0')
                                      : (uint8_t)((c | 32) - 'a' + 10);
      value = (uint8_t)(value << 4) | nibble;
    }
    out.push_back(value);
  }
  return out;
}

/* Lot 604: the native signature core, the walk of the /Sig dictionary
   the Dart verifier ran until this lot. Everything here is portable:
   the DER reader bounds-checks every length before it walks, the X.509
   and CMS walks refuse what they cannot read instead of throwing, and
   the public operation of the key rides pdfc_rsa_verify. The route
   ( the signatures kind, the trusted params, the channel probe )
   stays a matter of the lot 605; the core self-tests on every platform
   with the fixed parity vectors of tools/ci/sig_vector_gen.py, the
   same bytes the Dart twin pins. Fail closed: a length that lies, a
   node that rides past its end, a time the walk cannot read, all
   answer a refusal, never a crash. */
struct DerNode {
  uint8_t tag;
  const uint8_t *content;
  size_t content_len;
  const uint8_t *full;
  size_t full_len;
};

/* the bounds-checked DER reader: the tag rides one byte, the length
   walks at most eight of its own, and a length past the end of the
   buffer answers false before anything reads it */
bool DerReadAt(const uint8_t *b, size_t size, size_t at, DerNode *out) {
  if (at >= size) return false;
  const uint8_t tag = b[at];
  size_t o = at + 1;
  if (o >= size) return false;
  uint8_t l = b[o];
  o += 1;
  size_t len = l;
  if (l & 0x80) {
    const size_t count = l & 0x7f;
    if (count == 0 || count > 8) return false;
    if (count > size - o) return false;
    len = 0;
    for (size_t i = 0; i < count; ++i) {
      len = (len << 8) | b[o + i];
    }
    o += count;
    if (len > size - o) return false;
  }
  out->tag = tag;
  out->content = b + o;
  out->content_len = len;
  out->full = b + at;
  out->full_len = (o + len) - at;
  return true;
}

/* the children of a node, in order; a malformed child answers false */
bool DerKids(const DerNode &n, std::vector<DerNode> *out) {
  out->clear();
  size_t i = 0;
  while (i < n.content_len) {
    DerNode c;
    if (!DerReadAt(n.content, n.content_len, i, &c)) return false;
    out->push_back(c);
    i += c.full_len;
  }
  return true;
}

/* the top-level nodes of a buffer */
bool DerAll(const uint8_t *b, size_t size, std::vector<DerNode> *out) {
  out->clear();
  size_t i = 0;
  while (i < size) {
    DerNode n;
    if (!DerReadAt(b, size, i, &n)) return false;
    out->push_back(n);
    i += n.full_len;
  }
  return true;
}

/* the dotted text of an OID node */
std::string DerOidText(const DerNode &n) {
  if (n.content_len == 0) return std::string();
  std::vector<int> parts;
  parts.push_back(n.content[0] / 40);
  parts.push_back(n.content[0] % 40);
  uint64_t v = 0;
  for (size_t i = 1; i < n.content_len; ++i) {
    v = (v << 7) | (n.content[i] & 0x7f);
    if ((n.content[i] & 0x80) == 0) {
      parts.push_back(static_cast<int>(v));
      v = 0;
    }
  }
  std::string out;
  for (size_t i = 0; i < parts.size(); ++i) {
    if (i != 0) out += ".";
    char buf[24];
    std::snprintf(buf, sizeof buf, "%d", parts[i]);
    out += buf;
  }
  return out;
}

/* the bytes of a positive INTEGER, its zero padding stripped; a
   negative integer answers false, the walk refuses to compare what it
   cannot name */
bool DerIntBytes(const DerNode &n, std::vector<uint8_t> *out) {
  out->clear();
  if (n.content_len == 0) {
    out->push_back(0);
    return true;
  }
  if ((n.content[0] & 0x80) != 0) return false;
  size_t i = 0;
  while (i + 1 < n.content_len && n.content[i] == 0) ++i;
  out->assign(n.content + i, n.content + n.content_len);
  return true;
}

/* a tag change without a re-walk: the signed attributes verify under
   the SET tag the CMS walk re-tagged them with */
bool DerRetag(uint8_t tag, const uint8_t *content, size_t len,
              std::vector<uint8_t> *out) {
  out->clear();
  out->push_back(tag);
  if (len < 128) {
    out->push_back(static_cast<uint8_t>(len));
  } else {
    size_t v = len;
    uint8_t bytes[8];
    size_t count = 0;
    while (v > 0) {
      bytes[count++] = static_cast<uint8_t>(v & 0xff);
      v >>= 8;
    }
    out->push_back(static_cast<uint8_t>(0x80 | count));
    while (count > 0) out->push_back(bytes[--count]);
  }
  out->insert(out->end(), content, content + len);
  return true;
}

/* UTF-8 with every invalid sequence replaced by U+FFFD, the honesty
   of the Dart decoder kept */
std::string Utf8OrFffd(const uint8_t *b, size_t n) {
  static const char kFffd[] = "\xef\xbf\xbd";
  std::string out;
  size_t i = 0;
  while (i < n) {
    const uint8_t c = b[i];
    if (c < 0x80) {
      out.push_back(static_cast<char>(c));
      i += 1;
      continue;
    }
    size_t want = 0;
    uint32_t cp = 0;
    if ((c & 0xe0) == 0xc0) { want = 2; cp = c & 0x1f; }
    else if ((c & 0xf0) == 0xe0) { want = 3; cp = c & 0x0f; }
    else if ((c & 0xf8) == 0xf0) { want = 4; cp = c & 0x07; }
    if (want == 0 || i + want > n) {
      out += kFffd;
      i += 1;
      continue;
    }
    bool ok = true;
    for (size_t j = 1; j < want; ++j) {
      if ((b[i + j] & 0xc0) != 0x80) { ok = false; break; }
      cp = (cp << 6) | (b[i + j] & 0x3f);
    }
    if (!ok || (want == 2 && cp < 0x80) || (want == 3 && cp < 0x800) ||
        (want == 4 && cp < 0x10000) || cp > 0x10ffff ||
        (cp >= 0xd800 && cp <= 0xdfff)) {
      out += kFffd;
      i += 1;
      continue;
    }
    for (size_t j = 0; j < want; ++j) {
      out.push_back(static_cast<char>(b[i + j]));
    }
    i += want;
  }
  return out;
}

/* the text of an X.509 name: the labels of the walk, every other OID
   walks as its dotted text, the value UTF-8 when it says so and
   latin-1 otherwise */
std::string X509NameText(const DerNode &n) {
  static const struct { const char *oid; const char *label; } kLabels[] = {
      {"2.5.4.3", "CN"},   {"2.5.4.6", "C"},    {"2.5.4.7", "L"},
      {"2.5.4.8", "ST"},   {"2.5.4.10", "O"},   {"2.5.4.11", "OU"},
      {"1.2.840.113549.1.9.1", "email"},
  };
  std::vector<DerNode> sets;
  if (!DerKids(n, &sets)) return std::string();
  std::string out;
  for (size_t si = 0; si < sets.size(); ++si) {
    std::vector<DerNode> atvs;
    if (!DerKids(sets[si], &atvs)) continue;
    for (size_t ai = 0; ai < atvs.size(); ++ai) {
      std::vector<DerNode> cs;
      if (!DerKids(atvs[ai], &cs) || cs.size() < 2) continue;
      const std::string oid = DerOidText(cs[0]);
      const char *label = NULL;
      for (size_t k = 0; k < sizeof kLabels / sizeof kLabels[0]; ++k) {
        if (oid == kLabels[k].oid) { label = kLabels[k].label; break; }
      }
      if (!out.empty()) out += ", ";
      out += label != NULL ? label : oid;
      out += "=";
      if (cs[1].tag == 0x0c) {
        out += Utf8OrFffd(cs[1].content, cs[1].content_len);
      } else {
        for (size_t i = 0; i < cs[1].content_len; ++i) {
          const uint8_t c = cs[1].content[i];
          if (c < 0x80) {
            out.push_back(static_cast<char>(c));
          } else {
            out.push_back(static_cast<char>(0xc0 | (c >> 6)));
            out.push_back(static_cast<char>(0x80 | (c & 0x3f)));
          }
        }
      }
    }
  }
  return out;
}

/* the days of a civil date, the unsigned walk of the calendar */
int64_t DaysOfCivil(int y, int m, int d) {
  if (m <= 2) y -= 1;
  const int64_t era = (y >= 0 ? y : y - 399) / 400;
  const int64_t yoe = y - era * 400;
  const int64_t doy = (153 * (m + (m > 2 ? -3 : 9)) + 2) / 5 + d - 1;
  const int64_t doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
  return era * 146097 + doe - 719468;
}

/* the ISO text of an epoch: 1970-01-01T00:00:00.000Z */
std::string IsoOfEpoch(int64_t t) {
  int64_t days = t / 86400;
  int64_t rem = t % 86400;
  if (rem < 0) { rem += 86400; days -= 1; }
  int64_t z = days + 719468;
  const int64_t era = (z >= 0 ? z : z - 146096) / 146097;
  const int64_t doe = z - era * 146097;
  const int64_t yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365;
  const int64_t yy = yoe + era * 400;
  const int64_t doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
  const int64_t mp = (5 * doy + 2) / 153;
  const int64_t dd = doy - (153 * mp + 2) / 5 + 1;
  const int64_t mm = mp + (mp < 10 ? 3 : -9);
  const int64_t year = yy + (mm <= 2);
  char buf[32];
  std::snprintf(buf, sizeof buf, "%04lld-%02lld-%02lldT%02lld:%02lld:%02lld.000Z",
                static_cast<long long>(year), static_cast<long long>(mm),
                static_cast<long long>(dd), static_cast<long long>(rem / 3600),
                static_cast<long long>((rem % 3600) / 60),
                static_cast<long long>(rem % 60));
  return std::string(buf);
}

/* an X.509 time: UTCTime walks yy >= 50 into 19xx else 20xx,
   GeneralizedTime walks its four digits; a time the walk cannot read
   answers the epoch, the refusal the route reports */
bool X509TimeOf(const DerNode &n, int64_t *epoch, std::string *iso) {
  const uint8_t *s = n.content;
  const size_t len = n.content_len;
  int y = 0, mo = 1, d = 1, h = 0, mi = 0, sec = 0;
  if (n.tag == 0x18) {
    if (len < 14) goto refuse;
    y = (s[0] - '0') * 1000 + (s[1] - '0') * 100 + (s[2] - '0') * 10 + (s[3] - '0');
    mo = (s[4] - '0') * 10 + (s[5] - '0');
    d = (s[6] - '0') * 10 + (s[7] - '0');
    h = (s[8] - '0') * 10 + (s[9] - '0');
    mi = (s[10] - '0') * 10 + (s[11] - '0');
    sec = (s[12] - '0') * 10 + (s[13] - '0');
  } else if (n.tag == 0x17) {
    if (len < 12) goto refuse;
    const int yy = (s[0] - '0') * 10 + (s[1] - '0');
    y = yy >= 50 ? yy + 1900 : yy + 2000;
    mo = (s[2] - '0') * 10 + (s[3] - '0');
    d = (s[4] - '0') * 10 + (s[5] - '0');
    h = (s[6] - '0') * 10 + (s[7] - '0');
    mi = (s[8] - '0') * 10 + (s[9] - '0');
    sec = (s[10] - '0') * 10 + (s[11] - '0');
  } else {
    goto refuse;
  }
  if (mo < 1 || mo > 12 || d < 1 || d > 31 || h < 0 || h > 23 || mi < 0 ||
      mi > 59 || sec < 0 || sec > 60) {
    goto refuse;
  }
  *epoch = DaysOfCivil(y, mo, d) * 86400 + h * 3600 + mi * 60 + sec;
  *iso = IsoOfEpoch(*epoch);
  return true;
refuse:
  *epoch = 0;
  *iso = "1970-01-01T00:00:00.000Z";
  return false;
}

/* the certificate of the walk: what the chain needs, nothing more */
struct X509Cert {
  const uint8_t *der;
  size_t der_len;
  const uint8_t *tbs;
  size_t tbs_len;
  std::vector<uint8_t> serial;
  std::string sig_alg;
  std::string issuer;
  std::string subject;
  int64_t not_before;
  int64_t not_after;
  std::string not_before_iso;
  std::string not_after_iso;
  DerNode spki;
  const uint8_t *sig;
  size_t sig_len;
};

bool X509Parse(const uint8_t *der, size_t der_len, X509Cert *out) {
  std::vector<DerNode> top;
  if (!DerAll(der, der_len, &top) || top.size() != 1 || top[0].tag != 0x30) {
    return false;
  }
  std::vector<DerNode> cs;
  if (!DerKids(top[0], &cs) || cs.size() != 3) return false;
  std::vector<DerNode> tbs;
  if (!DerKids(cs[0], &tbs)) return false;
  size_t i = 0;
  if (!tbs.empty() && tbs[0].tag == 0xa0) i = 1;
  if (tbs.size() < i + 6) return false;
  std::vector<DerNode> val;
  if (!DerKids(tbs[i + 3], &val) || val.size() < 2) return false;
  if (!DerIntBytes(tbs[i], &out->serial)) return false;
  std::vector<DerNode> alg;
  if (!DerKids(cs[1], &alg) || alg.empty()) return false;
  out->sig_alg = DerOidText(alg[0]);
  out->issuer = X509NameText(tbs[i + 2]);
  out->subject = X509NameText(tbs[i + 4]);
  if (!X509TimeOf(val[0], &out->not_before, &out->not_before_iso)) return false;
  if (!X509TimeOf(val[1], &out->not_after, &out->not_after_iso)) return false;
  out->spki = tbs[i + 5];
  if (cs[2].tag != 0x03 || cs[2].content_len < 1) return false;
  out->sig = cs[2].content + 1;
  out->sig_len = cs[2].content_len - 1;
  out->der = der;
  out->der_len = der_len;
  out->tbs = cs[0].full;
  out->tbs_len = cs[0].full_len;
  return true;
}

/* the RSA public key of a SubjectPublicKeyInfo: the modulus and the
   exponent as big-endian bytes, their padding stripped */
bool RsaKeyOf(const DerNode &spki, std::vector<uint8_t> *n,
              std::vector<uint8_t> *e) {
  n->clear();
  e->clear();
  std::vector<DerNode> s;
  if (!DerAll(spki.full, spki.full_len, &s) || s.size() != 1) return false;
  std::vector<DerNode> cs;
  if (!DerKids(s[0], &cs) || cs.size() < 2 || cs[1].tag != 0x03 ||
      cs[1].content_len < 1) {
    return false;
  }
  const uint8_t *bits = cs[1].content + 1;
  const size_t bits_len = cs[1].content_len - 1;
  std::vector<DerNode> k;
  if (!DerAll(bits, bits_len, &k) || k.size() != 1) return false;
  std::vector<DerNode> ks;
  if (!DerKids(k[0], &ks) || ks.size() < 2) return false;
  if (!DerIntBytes(ks[0], n) || !DerIntBytes(ks[1], e)) return false;
  if (n->size() > 1024) return false;
  return true;
}

/* the signer of a CMS: the serial it signs under, the digest it names,
   the attributes it signed, the signature it left */
struct CmsSigner {
  DerNode sid_issuer;
  std::vector<uint8_t> serial;
  std::string digest_oid;
  bool has_attrs;
  DerNode attrs;
  bool has_md;
  uint8_t md[64];
  size_t md_len;
  std::string sig_alg;
  std::vector<uint8_t> sig;
  bool has_when;
  int64_t when_epoch;
  std::string when_iso;
};

struct CmsBundle {
  std::vector<X509Cert> certs;
  std::vector<CmsSigner> signers;
};

/* the CMS walk: one SignedData under its [0] wrapper, the certificates
   of its bundle, the signers of its last SET. Everything the walk
   cannot read answers false: the Dart exception of a malformed node
   walks here as a refusal */
bool CmsParse(const uint8_t *cms, size_t cms_len, CmsBundle *out) {
  out->certs.clear();
  out->signers.clear();
  std::vector<DerNode> top;
  if (!DerAll(cms, cms_len, &top) || top.size() != 1 || top[0].tag != 0x30) {
    return false;
  }
  std::vector<DerNode> ci;
  if (!DerKids(top[0], &ci) || ci.size() < 2) return false;
  if (DerOidText(ci[0]) != "1.2.840.113549.1.7.2") return false;
  std::vector<DerNode> wrap;
  if (!DerKids(ci[1], &wrap) || wrap.size() != 1) return false;
  std::vector<DerNode> sd;
  if (!DerKids(wrap[0], &sd)) return false;
  const DerNode *si_node = NULL;
  for (size_t i = 0; i < sd.size(); ++i) {
    if (sd[i].tag == 0xa0) {
      size_t at = 0;
      while (at < sd[i].content_len) {
        DerNode c;
        if (!DerReadAt(sd[i].content, sd[i].content_len, at, &c)) {
          return false;
        }
        X509Cert cert;
        if (!X509Parse(c.full, c.full_len, &cert)) return false;
        out->certs.push_back(cert);
        at += c.full_len;
      }
    } else if (sd[i].tag == 0x31) {
      si_node = &sd[i];
    }
  }
  if (si_node == NULL) return false;
  std::vector<DerNode> sis;
  if (!DerKids(*si_node, &sis)) return false;
  for (size_t si = 0; si < sis.size(); ++si) {
    std::vector<DerNode> cs;
    if (!DerKids(sis[si], &cs) || cs.size() < 5) return false;
    std::vector<DerNode> sid;
    if (!DerKids(cs[1], &sid) || sid.size() < 2) return false;
    CmsSigner s;
    s.sid_issuer = sid[0];
    if (!DerIntBytes(sid[1], &s.serial)) return false;
    std::vector<DerNode> dig;
    s.digest_oid = std::string();
    if (DerKids(cs[2], &dig) && !dig.empty()) {
      s.digest_oid = DerOidText(dig[0]);
    }
    s.has_attrs = false;
    s.has_md = false;
    s.md_len = 0;
    s.sig_alg = "1.2.840.113549.1.1.1";
    s.has_when = false;
    s.when_epoch = 0;
    s.when_iso = std::string();
    for (size_t k = 3; k < cs.size(); ++k) {
      if (cs[k].tag == 0xa0) {
        s.has_attrs = true;
        s.attrs = cs[k];
        std::vector<DerNode> attrs;
        if (!DerKids(cs[k], &attrs)) return false;
        for (size_t a = 0; a < attrs.size(); ++a) {
          std::vector<DerNode> ac;
          if (!DerKids(attrs[a], &ac) || ac.size() < 2) continue;
          const std::string oid = DerOidText(ac[0]);
          std::vector<DerNode> vs;
          if (!DerKids(ac[1], &vs) || vs.empty()) continue;
          if (oid == "1.2.840.113549.1.9.4") {
            if (vs[0].content_len <= sizeof s.md) {
              std::memcpy(s.md, vs[0].content, vs[0].content_len);
              s.md_len = vs[0].content_len;
              s.has_md = true;
            }
          } else if (oid == "1.2.840.113549.1.9.5") {
            X509TimeOf(vs[0], &s.when_epoch, &s.when_iso);
            s.has_when = true;
          }
        }
      } else if (cs[k].tag == 0x30) {
        std::vector<DerNode> alg;
        if (DerKids(cs[k], &alg) && !alg.empty()) {
          s.sig_alg = DerOidText(alg[0]);
        }
      } else if (cs[k].tag == 0x04) {
        s.sig.assign(cs[k].content, cs[k].content + cs[k].content_len);
      }
    }
    out->signers.push_back(s);
  }
  return !out->signers.empty();
}

/* the digest of the walk: sha256 unless the OID names another */
void DigestOfOid(const std::string &oid, const uint8_t *data, size_t len,
                 uint8_t out[64]) {
  if (oid == "2.16.840.1.101.3.4.2.2") {
    pdfc_sha384(data, len, out);
  } else if (oid == "2.16.840.1.101.3.4.2.3") {
    pdfc_sha512(data, len, out);
  } else {
    pdfc_sha256(data, len, out);
  }
}

/* the digest the RSA signature names: sha384 or sha512 when the
   algorithm says so, sha256 otherwise */
int DigestCodeOfRsa(const std::string &alg) {
  if (alg == "1.2.840.113549.1.1.12") return 1;
  if (alg == "1.2.840.113549.1.1.13") return 2;
  return 0;
}

const char *kDigestOidOfCode[3] = {
    "2.16.840.1.101.3.4.2.1",
    "2.16.840.1.101.3.4.2.2",
    "2.16.840.1.101.3.4.2.3",
};

/* the lowercase hex of bytes */
std::string HexOf(const uint8_t *b, size_t n) {
  static const char *d = "0123456789abcdef";
  std::string out;
  out.reserve(n * 2);
  for (size_t i = 0; i < n; ++i) {
    out.push_back(d[b[i] >> 4]);
    out.push_back(d[b[i] & 15]);
  }
  return out;
}

/* the RSA door of the core: -1 walks as a refusal, the caller bug the
   comment names, never as a verification */
bool RsaVerifyOf(const std::vector<uint8_t> &n, const std::vector<uint8_t> &e,
                 const std::vector<uint8_t> &sig, int digest_code,
                 const uint8_t *digest, size_t digest_len) {
  return pdfc_rsa_verify(n.empty() ? NULL : &n[0], n.size(),
                         e.empty() ? NULL : &e[0], e.size(),
                         sig.empty() ? NULL : &sig[0], sig.size(), digest_code,
                         digest, digest_len) == 1;
}

/* the verdict of one /Sig dictionary: what the Dart verifier reported
   and the native route of the lot 605 will carry to the panel */
struct SignatureVerdict {
  bool valid;
  std::string reason;
  std::string signer;
  std::string issuer;
  std::string not_before_iso;
  std::string not_after_iso;
  std::string signed_at_iso;
  std::string fingerprint;
  bool trusted;
};

SignatureVerdict SignatureVerifyOf(const uint8_t *pdf, size_t pdf_len,
                                   const std::vector<int64_t> &byte_range,
                                   const uint8_t *cms, size_t cms_len,
                                   const std::vector<std::string> &trusted,
                                   int64_t now_epoch) {
  SignatureVerdict v;
  v.valid = false;
  v.trusted = false;
  if (byte_range.size() != 4) {
    v.reason = "bad-sig-dict";
    return v;
  }
  const int64_t br0 = byte_range[0], br1 = byte_range[1];
  const int64_t br2 = byte_range[2], br3 = byte_range[3];
  if (br0 < 0 || br1 < 0 || br2 < 0 || br3 < 0 ||
      br0 > static_cast<int64_t>(pdf_len) || br1 > static_cast<int64_t>(pdf_len) - br0 ||
      br2 > static_cast<int64_t>(pdf_len) || br3 > static_cast<int64_t>(pdf_len) - br2) {
    v.reason = "error";
    return v;
  }
  CmsBundle bundle;
  if (!CmsParse(cms, cms_len, &bundle)) {
    v.reason = "bad-cms";
    return v;
  }
  const CmsSigner &s = bundle.signers[0];
  /* the certificate the signer names: its serial and its issuer walk
     together, the first certificate answers when none matches */
  const X509Cert *cert = NULL;
  const std::string sid_issuer = X509NameText(s.sid_issuer);
  for (size_t i = 0; i < bundle.certs.size(); ++i) {
    if (bundle.certs[i].serial == s.serial &&
        bundle.certs[i].subject == sid_issuer) {
      cert = &bundle.certs[i];
      break;
    }
  }
  if (cert == NULL && !bundle.certs.empty()) cert = &bundle.certs[0];
  if (cert == NULL) {
    v.reason = "no-cert";
    return v;
  }
  /* the covered content: the two segments of the ByteRange, digested
     in one walk */
  std::vector<uint8_t> content;
  content.resize(static_cast<size_t>(br1) + static_cast<size_t>(br3));
  if (br1 > 0) std::memcpy(&content[0], pdf + br0, static_cast<size_t>(br1));
  if (br3 > 0) {
    std::memcpy(&content[static_cast<size_t>(br1)], pdf + br2,
                static_cast<size_t>(br3));
  }
  uint8_t content_digest[64];
  DigestOfOid(s.digest_oid, content.empty() ? NULL : &content[0],
              content.size(), content_digest);
  std::vector<uint8_t> n, e;
  if (!RsaKeyOf(cert->spki, &n, &e)) {
    v.reason = "no-rsa-key";
    return v;
  }
  const int doid = DigestCodeOfRsa(s.sig_alg);
  bool sig_ok = false;
  bool md_ok = true;
  if (s.has_attrs) {
    std::vector<uint8_t> attrs_der;
    DerRetag(0x31, s.attrs.content, s.attrs.content_len, &attrs_der);
    uint8_t attrs_digest[64];
    DigestOfOid(kDigestOidOfCode[doid], attrs_der.empty() ? NULL : &attrs_der[0],
                attrs_der.size(), attrs_digest);
    sig_ok = RsaVerifyOf(n, e, s.sig, doid, attrs_digest,
                         doid == 0 ? 32 : doid == 1 ? 48 : 64);
    if (s.has_md) {
      const size_t want = doid == 0 ? 32 : doid == 1 ? 48 : 64;
      md_ok = s.md_len == want &&
              std::memcmp(s.md, content_digest, want) == 0;
    }
  } else {
    sig_ok = RsaVerifyOf(n, e, s.sig, doid, content_digest,
                         doid == 0 ? 32 : doid == 1 ? 48 : 64);
  }
  /* the chain: every certificate answers the key of the certificate
     that issued it, itself when no issuer walks in the bundle */
  bool chain_ok = true;
  for (size_t i = 0; i < bundle.certs.size(); ++i) {
    const X509Cert &c = bundle.certs[i];
    const X509Cert *issuer = &c;
    for (size_t j = 0; j < bundle.certs.size(); ++j) {
      if (bundle.certs[j].subject == c.issuer) {
        issuer = &bundle.certs[j];
        break;
      }
    }
    std::vector<uint8_t> in, ie;
    if (!RsaKeyOf(issuer->spki, &in, &ie)) {
      chain_ok = false;
      break;
    }
    const int cdoid = DigestCodeOfRsa(c.sig_alg);
    uint8_t tbs_digest[64];
    DigestOfOid(kDigestOidOfCode[cdoid], c.tbs, c.tbs_len, tbs_digest);
    std::vector<uint8_t> csig(c.sig, c.sig + c.sig_len);
    if (!RsaVerifyOf(in, ie, csig, cdoid, tbs_digest,
                     cdoid == 0 ? 32 : cdoid == 1 ? 48 : 64)) {
      chain_ok = false;
      break;
    }
  }
  const bool dates_ok = now_epoch >= cert->not_before &&
                        now_epoch <= cert->not_after;
  uint8_t fp[32];
  pdfc_sha256(cert->der, cert->der_len, fp);
  v.fingerprint = HexOf(fp, sizeof fp);
  for (size_t i = 0; i < trusted.size(); ++i) {
    if (trusted[i] == v.fingerprint) v.trusted = true;
  }
  v.signer = cert->subject;
  v.issuer = cert->issuer;
  v.not_before_iso = cert->not_before_iso;
  v.not_after_iso = cert->not_after_iso;
  v.signed_at_iso = s.has_when ? s.when_iso : std::string();
  v.reason = !sig_ok  ? "signature"
             : !md_ok ? "digest"
             : !chain_ok ? "chain"
             : !dates_ok ? "expired"
                         : "ok";
  v.valid = sig_ok && md_ok && chain_ok && dates_ok;
  return v;
}

/* Lot 605: the whole file inside a cap, the raw walk of the signature
   read needs every byte the ByteRange covers ( the digest walks the
   two segments at their exact offsets ). A file over the cap answers
   the honest refusal of the caller, never a windowed guess. */
bool ReadWholeFile(const std::string& path, size_t cap, std::string* out) {
  std::ifstream input(path, std::ios::binary);
  if (!input) return false;
  input.seekg(0, std::ios::end);
  const std::streamoff size = input.tellg();
  if (size < 0) return false;
  if (static_cast<unsigned long long>(size) >
      static_cast<unsigned long long>(cap)) {
    return false;
  }
  out->clear();
  out->resize(static_cast<size_t>(size));
  input.seekg(0, std::ios::beg);
  if (size > 0) {
    input.read(&(*out)[0], size);
  }
  return input.good() || size == 0;
}

/* Lot 605: the raw signature dictionaries of the file, the honest
   C++ twin of the raw walk of the Dart pool ( readSignaturesRaw of
   pdf_stamper.dart, lot 241 ). The walk reads the structural text
   alone: the skeleton of lot 603 kills the content of every stream,
   so a ByteRange that lives inside an image, a font or a page
   content never answers, and the object streams ride inflated. A
   dictionary names a signature when it carries a /ByteRange of
   exactly four non-negative integers and a /Contents string ( the
   hex form <...> or the literal form ( ... ) ) after it, inside the
   same object: the shape every producer writes. Anything else stays
   invisible, exactly the shapes the Dart walk skipped ( a range of
   another length, a Contents that is not a string ). Fail closed:
   the budgets ( at most 16 dictionaries, 64 KiB of decoded Contents
   each ) answer the over-budget answer, the caller refuses the
   whole read instead of guessing a truncated list. */
const size_t kMaxSigDicts = 16;
const size_t kSigContentsCap = 64u * 1024u;
const size_t kSigContentsSearch = 4u * 1024u;
const size_t kSigScanBytes = 64u * 1024u * 1024u;

struct RawSigDict {
  std::vector<int64_t> byte_range;
  std::vector<uint8_t> cms;
};

enum class RawSigWalk { kOk, kOverBudget };

/* decodes the hex digits of a /Contents string ( the whitespace the
   producers fold inside a long hex dies, an odd tail gains its zero
   the grammar of the spec writes ), false when the cap answers */
bool SigHexBytes(const std::string& hex, std::vector<uint8_t>* out) {
  std::string clean;
  clean.reserve(hex.size());
  for (size_t i = 0; i < hex.size(); ++i) {
    const char c = hex[i];
    if (PdfIsRegexSpace(c)) continue;
    if (PdfHexDigit(c) < 0) return false;
    clean.push_back(c);
    if (clean.size() > 2 * kSigContentsCap) return false;
  }
  if (clean.size() % 2 == 1) clean.push_back('0');
  out->clear();
  out->reserve(clean.size() / 2);
  for (size_t i = 0; i + 1 < clean.size(); i += 2) {
    out->push_back(static_cast<uint8_t>((PdfHexDigit(clean[i]) << 4) |
                                        PdfHexDigit(clean[i + 1])));
  }
  return true;
}

/* decodes a literal /Contents string with the escape grammar of the
   PDF names ( the balanced parens, the backslash pairs and the octal
   digits ), false when the cap answers */
bool SigLiteralBytes(const std::string& text, size_t at,
                     std::vector<uint8_t>* out) {
  out->clear();
  size_t i = at;
  int depth = 0;
  while (i < text.size()) {
    const char c = text[i];
    if (out->size() >= kSigContentsCap) return false;
    if (c == '\\') {
      ++i;
      if (i >= text.size()) return false;
      const char e = text[i];
      if (e == 'n') { out->push_back('\n'); }
      else if (e == 'r') { out->push_back('\r'); }
      else if (e == 't') { out->push_back('\t'); }
      else if (e == 'b') { out->push_back('\b'); }
      else if (e == 'f') { out->push_back('\f'); }
      else if (e >= '0' && e <= '7') {
        int v = e - '0';
        ++i;
        for (int k = 0; k < 2 && i < text.size() && text[i] >= '0' &&
                         text[i] <= '7'; ++k) {
          v = v * 8 + (text[i] - '0');
          ++i;
        }
        out->push_back(static_cast<uint8_t>(v));
        continue;
      } else {
        out->push_back(static_cast<uint8_t>(e));
      }
      ++i;
      continue;
    }
    if (c == '(') {
      ++depth;
      if (depth > 1) out->push_back(static_cast<uint8_t>(c));
      ++i;
      continue;
    }
    if (c == ')') {
      --depth;
      if (depth == 0) return true;
      out->push_back(static_cast<uint8_t>(c));
      ++i;
      continue;
    }
    out->push_back(static_cast<uint8_t>(c));
    ++i;
  }
  return false;
}

RawSigWalk ReadRawSignatures(const std::string& raw,
                             std::vector<RawSigDict>* out) {
  out->clear();
  const std::string skeleton = PdfSkeletonOf(raw);
  size_t pos = 0;
  for (;;) {
    const size_t hit = skeleton.find("/ByteRange", pos);
    if (hit == std::string::npos) break;
    pos = hit + 10;
    size_t i = hit + 10;
    while (i < skeleton.size() && PdfIsRegexSpace(At(skeleton, i))) ++i;
    if (i >= skeleton.size() || At(skeleton, i) != '[') continue;
    ++i;
    std::vector<int64_t> range;
    bool range_ok = true;
    while (range.size() < 4) {
      while (i < skeleton.size() && PdfIsRegexSpace(At(skeleton, i))) ++i;
      const size_t digits_start = i;
      while (i < skeleton.size() && At(skeleton, i) >= '0' &&
             At(skeleton, i) <= '9') {
        ++i;
      }
      if (i == digits_start || i - digits_start > 10) {
        range_ok = false;
        break;
      }
      range.push_back(std::strtoll(
          skeleton.substr(digits_start, i - digits_start).c_str(), nullptr,
          10));
    }
    if (range_ok) {
      while (i < skeleton.size() && PdfIsRegexSpace(At(skeleton, i))) ++i;
      if (i >= skeleton.size() || At(skeleton, i) != ']') {
        range_ok = false;
      } else {
        ++i;
      }
    }
    if (!range_ok || range.size() != 4) continue;
    /* the /Contents of the same dictionary: the search stops at the
       end of the object or at the honest bound, a Contents that
       names no string keeps the dictionary invisible exactly like
       the Dart walk. */
    const size_t endobj = skeleton.find("endobj", i);
    const size_t limit = std::min(
        endobj == std::string::npos ? skeleton.size() : endobj,
        i + kSigContentsSearch);
    const size_t contents_at = skeleton.find("/Contents", i);
    if (contents_at == std::string::npos || contents_at >= limit) continue;
    size_t k = contents_at + 9;
    while (k < skeleton.size() && PdfIsRegexSpace(At(skeleton, k))) ++k;
    if (k >= skeleton.size()) continue;
    const char open = At(skeleton, k);
    RawSigDict dict;
    dict.byte_range = range;
    if (open == '<') {
      ++k;
      const size_t hex_start = k;
      while (k < skeleton.size() && At(skeleton, k) != '>' &&
             k - hex_start < 2 * kSigContentsCap + 16) {
        ++k;
      }
      if (k >= skeleton.size() || At(skeleton, k) != '>') {
        if (k - hex_start >= 2 * kSigContentsCap + 16) {
          return RawSigWalk::kOverBudget;
        }
        continue;
      }
      if (!SigHexBytes(skeleton.substr(hex_start, k - hex_start),
                       &dict.cms)) {
        return RawSigWalk::kOverBudget;
      }
    } else if (open == '(') {
      ++k;
      if (!SigLiteralBytes(skeleton, k, &dict.cms)) {
        return RawSigWalk::kOverBudget;
      }
    } else {
      continue;
    }
    if (out->size() >= kMaxSigDicts) return RawSigWalk::kOverBudget;
    out->push_back(std::move(dict));
  }
  return RawSigWalk::kOk;
}

// Lot 606: the image parameters of the native image route. The image
// role names its target format ( jpeg or png ) and, optionally, the
// encode quality of 1 to 100 ( the import default of the cahier des
// charges is 90 ) and the maxSide ceiling of the shrink ( 0 keeps the
// native size, the core never upscales ). The same strictness rides
// here as the render parser: a compact JSON object, a duplicate key, a
// decimal, a wrong type or an unknown name is a refusal. The parser is
// portable: the standalone self-test of every platform pins its
// accepted and refused shapes.
struct ImageJobParams {
  int target_format = 1;  // ImgcFormat: 1 jpeg, 2 png
  int quality = 90;
  int max_side = 0;
};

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
      if (key == "format") {
        // Lot 606: the two first-party targets of the tool ride the
        // format key, a strict string without an escape, any other
        // spelling is a refusal.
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

// Lot 613: the OCR parameters of the native channel route. An OCR job
// names exactly one page of the document to recognize and the DPI the
// page raster is rendered at before the recognition: the page stays the
// strict integer of the render parser ( 1...10000, default 1 ) and the
// dpi stays the strict integer of the render parser ( 10...1200,
// default 200, the recognition models read a denser raster than the
// 150 of the render default ). The same strictness rides here: a compact
// JSON object, a duplicate key, a decimal, a string or an unknown name
// is a refusal. The parser is portable: the standalone self-test of
// every platform pins its accepted and refused shapes, and the role
// stays isolated ( the ocr parser refuses the kind of the read, the
// format, quality and maxSide of the image and the annotations, crop
// and password of the render; the page and dpi it shares with the
// render stay strict integers alone ).
struct OcrJobParams {
  int page = 1;
  int dpi = 200;
};

bool ParseOcrJobParams(const std::string& text, OcrJobParams* params) {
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


#if defined(__APPLE__)
// Diagnostic plumbing of the resource probe: the events ride a raw fd so
// the SIGXCPU handler keeps its write async-signal-safe.
int g_probe_fd = -1;
char g_cpu_event[256] = {0};
size_t g_cpu_event_len = 0;

void WriteProbeFd(const char* data, size_t size) {
  if (g_probe_fd < 0 || data == nullptr || size == 0) return;
  size_t written = 0;
  while (written < size) {
    const ssize_t count = write(g_probe_fd, data + written, size - written);
    if (count <= 0) return;
    written += static_cast<size_t>(count);
  }
}

void HandleCpuLimit(int) {
  WriteProbeFd(g_cpu_event, g_cpu_event_len);
  _exit(0);
}

// Trampoline of the XPC supervisor: the helper lowers its own rlimits
// before exec'ing the real worker command line. The soft and hard bounds
// match, so a job cannot raise them back. The per-user process rlimit
// of POSIX stays out: the supervisor owns the per-job process ceiling.
// RLIMIT_AS is
// best-effort because modern macOS kernels reject or ignore it: the
// trampoline records the outcome and the supervisor footprint ceiling
// keeps the per-job memory boundary instead.
int RunXPCApplyLimits(int argc, char** argv) {
  std::int64_t cpu_seconds = -1;
  std::int64_t cpu_hard_seconds = -1;
  std::int64_t memory_mib = -1;
  std::int64_t fsize_mib = -1;
  int split = -1;
  for (int i = 2; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--") {
      split = i;
      break;
    }
    if (i + 1 >= argc) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                   "\"error\":\"missing_value\"}\n");
      return 2;
    }
    const std::string value = argv[++i];
    std::int64_t parsed = -1;
    if (!ParseNonNegative(value, &parsed)) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                   "\"error\":\"invalid_value\"}\n");
      return 2;
    }
    if (argument == "--cpu-seconds") {
      cpu_seconds = parsed;
    } else if (argument == "--cpu-hard-seconds") {
      cpu_hard_seconds = parsed;
    } else if (argument == "--memory-mib") {
      memory_mib = parsed;
    } else if (argument == "--fsize-mib") {
      fsize_mib = parsed;
    } else {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                   "\"error\":\"unknown_option\"}\n");
      return 2;
    }
  }
  if (split < 0 || split + 1 >= argc || cpu_seconds <= 0 ||
      memory_mib <= 0 || fsize_mib <= 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                 "\"error\":\"invalid_request\"}\n");
    return 2;
  }
  if (cpu_hard_seconds < cpu_seconds) {
    cpu_hard_seconds = cpu_seconds;
  }
  // The supervised runs swallow stderr, so the refusals ride the probe log
  // the real command line already carries.
  for (int i = split + 1; i + 1 < argc; ++i) {
    if (std::string(argv[i]) == "--probe-json") {
      g_probe_fd = open(argv[i + 1], O_CREAT | O_APPEND | O_WRONLY, 0644);
      break;
    }
  }
  char line[512];
  int written = 0;
  struct rlimit cpu_bounds {};
  cpu_bounds.rlim_cur = static_cast<rlim_t>(cpu_seconds);
  cpu_bounds.rlim_max = static_cast<rlim_t>(cpu_hard_seconds);
  if (setrlimit(RLIMIT_CPU, &cpu_bounds) != 0) {
    written = std::snprintf(line, sizeof(line),
                            "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                            "\"error\":\"cpu_limit_failed\",\"errno\":%d}\n",
                            errno);
    WriteProbeFd(line, static_cast<size_t>(written));
    std::fprintf(stderr, "%s", line);
    return 3;
  }
  const rlim_t memory_bytes = static_cast<rlim_t>(memory_mib) * 1024 * 1024;
  struct rlimit memory_bounds {};
  memory_bounds.rlim_cur = memory_bytes;
  memory_bounds.rlim_max = memory_bytes;
  const int memory_errno =
      setrlimit(RLIMIT_AS, &memory_bounds) == 0 ? 0 : errno;
  const rlim_t file_bytes = static_cast<rlim_t>(fsize_mib) * 1024 * 1024;
  struct rlimit file_bounds {};
  file_bounds.rlim_cur = file_bytes;
  file_bounds.rlim_max = file_bytes;
  if (setrlimit(RLIMIT_FSIZE, &file_bounds) != 0) {
    written = std::snprintf(line, sizeof(line),
                            "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                            "\"error\":\"file_limit_failed\",\"errno\":%d}\n",
                            errno);
    WriteProbeFd(line, static_cast<size_t>(written));
    std::fprintf(stderr, "%s", line);
    return 3;
  }
  written = std::snprintf(
      line, sizeof(line),
      "{\"event\":\"xpc_apply_limits\",\"cpu\":true,\"memory\":%s,"
      "\"memory_errno\":%d,\"file\":true}\n",
      memory_errno == 0 ? "true" : "false", memory_errno);
  WriteProbeFd(line, static_cast<size_t>(written));
  std::fprintf(stderr, "%s", line);
  // The bounds survive execve, so the real command line cannot lift them.
  std::vector<char*> rest;
  rest.push_back(argv[0]);
  for (int i = split + 1; i < argc; ++i) {
    rest.push_back(argv[i]);
  }
  rest.push_back(nullptr);
  execv(argv[0], rest.data());
  written = std::snprintf(line, sizeof(line),
                          "{\"event\":\"xpc_apply_limits\",\"ok\":false,"
                          "\"error\":\"exec_failed\",\"errno\":%d}\n",
                          errno);
  WriteProbeFd(line, static_cast<size_t>(written));
  std::fprintf(stderr, "%s", line);
  return 4;
}

// Physical measurement of the enforced limits beneath App Sandbox: the
// domains ride the command line so one supervised run proves one boundary,
// and the sleep branch lets the supervisor prove the wall clock.
int RunXPCResourceProbe(int argc, char** argv) {
  std::string probe_json;
  std::int64_t sleep_seconds = 0;
  bool probe_file = false;
  bool probe_memory = false;
  bool probe_cpu = false;
  for (int i = 2; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--probe-file") {
      probe_file = true;
      continue;
    }
    if (argument == "--probe-memory") {
      probe_memory = true;
      continue;
    }
    if (argument == "--probe-cpu") {
      probe_cpu = true;
      continue;
    }
    if (i + 1 >= argc) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"missing_value\"}\n");
      return 2;
    }
    const std::string value = argv[++i];
    if (argument == "--probe-json") {
      probe_json = value;
    } else if (argument == "--sleep-seconds") {
      if (!ParseNonNegative(value, &sleep_seconds)) {
        std::fprintf(stderr,
                     "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                     "\"error\":\"invalid_value\"}\n");
        return 2;
      }
    } else {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"unknown_option\"}\n");
      return 2;
    }
  }
  if (probe_json.empty()) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                 "\"error\":\"probe_json_required\"}\n");
    return 2;
  }
  if (!probe_file && !probe_memory && !probe_cpu && sleep_seconds == 0) {
    probe_file = true;
    probe_memory = true;
    probe_cpu = true;
  }
  // The trampoline already appended its events, so keep them and add ours.
  g_probe_fd = open(probe_json.c_str(), O_CREAT | O_APPEND | O_WRONLY, 0644);
  if (g_probe_fd < 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                 "\"error\":\"probe_open_failed\",\"errno\":%d}\n",
                 errno);
    return 2;
  }
  char line[512];
  int written = std::snprintf(line, sizeof(line),
                              "{\"event\":\"resource_probe_start\",\"pid\":%d,"
                              "\"file\":%s,\"memory\":%s,\"cpu\":%s}\n",
                              CurrentPid(), probe_file ? "true" : "false",
                              probe_memory ? "true" : "false",
                              probe_cpu ? "true" : "false");
  WriteProbeFd(line, static_cast<size_t>(written));
  if (sleep_seconds > 0) {
    written = std::snprintf(line, sizeof(line),
                            "{\"event\":\"resource_probe_sleep\","
                            "\"seconds\":%lld}\n",
                            static_cast<long long>(sleep_seconds));
    WriteProbeFd(line, static_cast<size_t>(written));
    sleep(static_cast<unsigned int>(sleep_seconds));
    return 0;
  }

  if (probe_file) {
    struct rlimit file_bounds {};
    if (getrlimit(RLIMIT_FSIZE, &file_bounds) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"file_read_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t file_limit_mib =
        file_bounds.rlim_cur == RLIM_INFINITY
            ? -1
            : static_cast<std::int64_t>(file_bounds.rlim_cur / (1024 * 1024));
    signal(SIGXFSZ, SIG_IGN);
    const std::string file_path = probe_json + ".fsize";
    const int fd = open(file_path.c_str(), O_CREAT | O_TRUNC | O_WRONLY, 0644);
    if (fd < 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"file_open_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t chunk_bytes = 256 * 1024;
    std::vector<char> chunk(static_cast<size_t>(chunk_bytes), 0x7f);
    const std::int64_t file_cap_bytes = (file_limit_mib + 8) * 1024 * 1024;
    std::int64_t file_written_bytes = 0;
    bool file_enforced = false;
    while (file_written_bytes < file_cap_bytes) {
      const ssize_t count =
          write(fd, chunk.data(), static_cast<size_t>(chunk_bytes));
      if (count < 0) {
        if (errno == EFBIG) {
          file_enforced = true;
          break;
        }
        std::fprintf(stderr,
                     "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                     "\"error\":\"file_write_failed\",\"errno\":%d}\n",
                     errno);
        close(fd);
        unlink(file_path.c_str());
        return 2;
      }
      if (count == 0) {
        break;
      }
      file_written_bytes += count;
    }
    close(fd);
    unlink(file_path.c_str());
    written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"resource_probe_file\",\"limitMiB\":%lld,"
        "\"writtenMiB\":%lld,\"enforced\":%s}\n",
        static_cast<long long>(file_limit_mib),
        static_cast<long long>(file_written_bytes / (1024 * 1024)),
        file_enforced ? "true" : "false");
    WriteProbeFd(line, static_cast<size_t>(written));
  }

  if (probe_memory) {
    struct rlimit memory_bounds {};
    if (getrlimit(RLIMIT_AS, &memory_bounds) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"memory_read_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t memory_limit_mib =
        memory_bounds.rlim_cur == RLIM_INFINITY
            ? -1
            : static_cast<std::int64_t>(memory_bounds.rlim_cur / (1024 * 1024));
    const std::int64_t memory_cap_mib =
        memory_limit_mib > 0 ? memory_limit_mib + 96 : 160;
    std::int64_t allocated_mib = 0;
    bool memory_enforced = false;
    bool memory_capped = false;
    std::vector<void*> chunks;
    while (allocated_mib < memory_cap_mib) {
      void* chunk = std::malloc(1024 * 1024);
      if (chunk == nullptr) {
        memory_enforced = true;
        break;
      }
      // Resident, not only reserved: the footprint must grow with the job.
      std::memset(chunk, 0x7f, 1024 * 1024);
      chunks.push_back(chunk);
      ++allocated_mib;
      if (allocated_mib % 16 == 0) {
        written = std::snprintf(line, sizeof(line),
                                "{\"event\":\"resource_probe_memory_burn\","
                                "\"allocatedMiB\":%lld}\n",
                                static_cast<long long>(allocated_mib));
        WriteProbeFd(line, static_cast<size_t>(written));
      }
    }
    if (memory_enforced) {
      for (void* chunk : chunks) {
        std::free(chunk);
      }
    } else {
      memory_capped = true;
    }
    written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"resource_probe_memory\",\"limitMiB\":%lld,"
        "\"allocatedMiB\":%lld,\"enforced\":%s,\"capped\":%s}\n",
        static_cast<long long>(memory_limit_mib),
        static_cast<long long>(allocated_mib),
        memory_enforced ? "true" : "false",
        memory_capped ? "true" : "false");
    WriteProbeFd(line, static_cast<size_t>(written));
    if (memory_capped) {
      // Hold the resident pages: the supervisor footprint ceiling must kill
      // the tree between two polls, which is the per-job boundary.
      sleep(30);
      return 7;
    }
  }

  if (probe_cpu) {
    struct rlimit cpu_bounds {};
    if (getrlimit(RLIMIT_CPU, &cpu_bounds) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"cpu_read_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    const std::int64_t cpu_limit_seconds =
        cpu_bounds.rlim_cur == RLIM_INFINITY
            ? -1
            : static_cast<std::int64_t>(cpu_bounds.rlim_cur);
    if (cpu_limit_seconds <= 0) {
      written = std::snprintf(
          line, sizeof(line),
          "{\"event\":\"resource_probe_cpu\",\"limitSeconds\":%lld,"
          "\"enforced\":false,\"reason\":\"unlimited\"}\n",
          static_cast<long long>(cpu_limit_seconds));
      WriteProbeFd(line, static_cast<size_t>(written));
      return 6;
    }
    g_cpu_event_len = static_cast<size_t>(std::snprintf(
        g_cpu_event, sizeof(g_cpu_event),
        "{\"event\":\"resource_probe_cpu\",\"limitSeconds\":%lld,"
        "\"enforced\":true}\n",
        static_cast<long long>(cpu_limit_seconds)));
    struct sigaction cpu_action {};
    cpu_action.sa_handler = HandleCpuLimit;
    sigemptyset(&cpu_action.sa_mask);
    cpu_action.sa_flags = 0;
    if (sigaction(SIGXCPU, &cpu_action, nullptr) != 0) {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                   "\"error\":\"cpu_handler_failed\",\"errno\":%d}\n",
                   errno);
      return 2;
    }
    written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"resource_probe_cpu_burn\",\"limitSeconds\":%lld}\n",
        static_cast<long long>(cpu_limit_seconds));
    WriteProbeFd(line, static_cast<size_t>(written));
    volatile unsigned long long sink = 0;
    for (;;) {
      for (int i = 0; i < 100000; ++i) {
        sink += static_cast<unsigned long long>(i) * 3ULL;
      }
      if (sink == 1ULL) {
        break;
      }
    }
    // The kernel delivers SIGXCPU at the soft bound; landing here means the
    // burn ended without the signal, so the measurement fails closed.
    std::fprintf(stderr,
                 "{\"event\":\"xpc_resource_probe\",\"ok\":false,"
                 "\"error\":\"cpu_not_enforced\"}\n");
    return 5;
  }
  return 0;
}

int RunXPCSelfTest() {
  std::fprintf(stderr,
               "{\"event\":\"xpc_self_test\",\"ok\":true}\n");
  return 0;
}

// Lot 594: the documents role gains its real render handler. The pinned
// precompiled pdfium rides beside the helper in Contents/Frameworks of the
// XPC service bundle and is resolved at run time with dlopen, so the worker
// binary carries no pdfium build. The handler renders page one into a plain
// 24-bit bitmap: the probe checks real rendered pixels, and the production
// packaging decides the final image format. The per-user process rlimit of
// POSIX stays out of this path.
int RenderPdfPageToBitmap(const std::string& input_path,
                          const std::string& output_path,
                          const RenderJobParams& render_params,
                          JobResult* outcome);

std::string EscapeProbeJson(const std::string& value) {
  std::string escaped;
  for (char c : value) {
    if (c == '"' || c == '\\') {
      escaped += '\\';
      escaped += c;
    } else if (static_cast<unsigned char>(c) < 0x20) {
      escaped += ' ';
    } else {
      escaped += c;
    }
  }
  return escaped;
}

void WriteRenderEvent(const std::string& line) {
  // The supervised run swallows stderr, so every event also rides the
  // probe JSON file the service reads back.
  WriteProbeFd(line.data(), line.size());
  std::fprintf(stderr, "%s", line.c_str());
}

std::string PdfiumLibraryPath() {
  char executable[4096] = {0};
  uint32_t size = sizeof(executable) - 1;
  if (_NSGetExecutablePath(executable, &size) != 0) {
    return {};
  }
  const std::string path(executable);
  const std::string::size_type slash = path.find_last_of('/');
  if (slash == std::string::npos) {
    return {};
  }
  // The helper lives in Contents/MacOS of its XPC service bundle; the
  // pinned library lives in Contents/Frameworks of the same bundle.
  return path.substr(0, slash) + "/../Frameworks/libpdfium.dylib";
}

// The rectangle of the pdfium public headers: left, top, right, bottom
// in PDF page coordinates, y up.
struct PdfiumRectF {
  float left;
  float top;
  float right;
  float bottom;
};

// The quadrilateral points of one link annotation: four corner points
// in PDF page coordinates.
struct PdfiumQuadPointsF {
  float x1;
  float y1;
  float x2;
  float y2;
  float x3;
  float y3;
  float x4;
  float y4;
};

// The action types of the pdfium public headers.
constexpr unsigned long kPdfActionGoto = 1;
constexpr unsigned long kPdfActionUri = 3;

struct PdfiumApi {
  void (*init_library)();
  void* (*load_document)(const char*, const char*);
  int (*get_page_count)(void*);
  unsigned long (*get_last_error)();
  void* (*load_page)(void*, int);
  float (*get_page_width)(void*);
  float (*get_page_height)(void*);
  void* (*bitmap_create)(int, int, int);
  void (*bitmap_fill_rect)(void*, int, int, int, int, unsigned int);
  unsigned char* (*bitmap_buffer)(void*);
  int (*bitmap_stride)(void*);
  void (*render_page_bitmap)(void*, void*, int, int, int, int, int, int);
  void (*close_page)(void*);
  void (*close_document)(void*);
  void (*bitmap_destroy)(void*);
  void (*destroy_library)();
  // Lot 600: the document structure reads walk the bookmark, link and
  // destination surfaces of the same pinned library. The plain C types
  // of the public pdfium headers ride here as pointers and local
  // structs; no pdfium header is needed to build the worker.
  void* (*bookmark_get_first_child)(void*, void*);
  void* (*bookmark_get_next_sibling)(void*, void*);
  unsigned long (*bookmark_get_title)(void*, void*, unsigned long);
  void* (*bookmark_get_dest)(void*, void*);
  void* (*bookmark_get_action)(void*);
  unsigned long (*action_get_type)(void*);
  void* (*action_get_dest)(void*, void*);
  unsigned long (*action_get_uri_path)(void*, void*, void*, unsigned long);
  int (*dest_get_page_index)(void*, void*);
  int (*link_enumerate)(void*, int*, void**);
  int (*link_get_annot_rect)(void*, PdfiumRectF*);
  int (*link_count_quad_points)(void*);
  int (*link_get_quad_points)(void*, int, PdfiumQuadPointsF*);
  void* (*link_get_dest)(void*, void*);
  void* (*link_get_action)(void*);
  // Lot 601: the page text reads walk the text surfaces of the same
  // pinned library, one char box per character, the plain C types of
  // the public pdfium headers ride here as pointers.
  void* (*text_load_page)(void*);
  void (*text_close_page)(void*);
  int (*text_count_chars)(void*);
  unsigned int (*text_get_unicode)(void*, int);
  int (*text_get_char_box)(void*, int, double*, double*, double*,
                           double*);
};

bool ResolvePdfium(void* handle, PdfiumApi* api, std::string* missing) {
  struct Entry {
    const char* name;
    void** target;
  };
  Entry entries[] = {
      {"FPDF_InitLibrary", reinterpret_cast<void**>(&api->init_library)},
      {"FPDF_LoadDocument", reinterpret_cast<void**>(&api->load_document)},
      {"FPDF_GetPageCount", reinterpret_cast<void**>(&api->get_page_count)},
      {"FPDF_GetLastError", reinterpret_cast<void**>(&api->get_last_error)},
      {"FPDF_LoadPage", reinterpret_cast<void**>(&api->load_page)},
      {"FPDF_GetPageWidthF", reinterpret_cast<void**>(&api->get_page_width)},
      {"FPDF_GetPageHeightF", reinterpret_cast<void**>(&api->get_page_height)},
      {"FPDFBitmap_Create", reinterpret_cast<void**>(&api->bitmap_create)},
      {"FPDFBitmap_FillRect", reinterpret_cast<void**>(&api->bitmap_fill_rect)},
      {"FPDFBitmap_GetBuffer", reinterpret_cast<void**>(&api->bitmap_buffer)},
      {"FPDFBitmap_GetStride", reinterpret_cast<void**>(&api->bitmap_stride)},
      {"FPDF_RenderPageBitmap", reinterpret_cast<void**>(&api->render_page_bitmap)},
      {"FPDF_ClosePage", reinterpret_cast<void**>(&api->close_page)},
      {"FPDF_CloseDocument", reinterpret_cast<void**>(&api->close_document)},
      {"FPDFBitmap_Destroy", reinterpret_cast<void**>(&api->bitmap_destroy)},
      {"FPDF_DestroyLibrary", reinterpret_cast<void**>(&api->destroy_library)},
      // Lot 600: the document structure reads resolve their symbols from
      // the same pinned library, so one resolution pins the whole surface.
      {"FPDFBookmark_GetFirstChild",
       reinterpret_cast<void**>(&api->bookmark_get_first_child)},
      {"FPDFBookmark_GetNextSibling",
       reinterpret_cast<void**>(&api->bookmark_get_next_sibling)},
      {"FPDFBookmark_GetTitle",
       reinterpret_cast<void**>(&api->bookmark_get_title)},
      {"FPDFBookmark_GetDest",
       reinterpret_cast<void**>(&api->bookmark_get_dest)},
      {"FPDFBookmark_GetAction",
       reinterpret_cast<void**>(&api->bookmark_get_action)},
      {"FPDFAction_GetType", reinterpret_cast<void**>(&api->action_get_type)},
      {"FPDFAction_GetDest",
       reinterpret_cast<void**>(&api->action_get_dest)},
      {"FPDFAction_GetURIPath",
       reinterpret_cast<void**>(&api->action_get_uri_path)},
      {"FPDFDest_GetDestPageIndex",
       reinterpret_cast<void**>(&api->dest_get_page_index)},
      {"FPDFLink_Enumerate",
       reinterpret_cast<void**>(&api->link_enumerate)},
      {"FPDFLink_GetAnnotRect",
       reinterpret_cast<void**>(&api->link_get_annot_rect)},
      {"FPDFLink_CountQuadPoints",
       reinterpret_cast<void**>(&api->link_count_quad_points)},
      {"FPDFLink_GetQuadPoints",
       reinterpret_cast<void**>(&api->link_get_quad_points)},
      {"FPDFLink_GetDest", reinterpret_cast<void**>(&api->link_get_dest)},
      {"FPDFLink_GetAction",
       reinterpret_cast<void**>(&api->link_get_action)},
      // Lot 601: the page text reads resolve their symbols from the
      // same pinned library, one resolution pins the whole surface.
      {"FPDFText_LoadPage",
       reinterpret_cast<void**>(&api->text_load_page)},
      {"FPDFText_ClosePage",
       reinterpret_cast<void**>(&api->text_close_page)},
      {"FPDFText_CountChars",
       reinterpret_cast<void**>(&api->text_count_chars)},
      {"FPDFText_GetUnicode",
       reinterpret_cast<void**>(&api->text_get_unicode)},
      {"FPDFText_GetCharBox",
       reinterpret_cast<void**>(&api->text_get_char_box)},
  };
  for (const Entry& entry : entries) {
    *entry.target = dlsym(handle, entry.name);
    if (*entry.target == nullptr) {
      *missing = entry.name;
      return false;
    }
  }
  return true;
}

void PutBmp16(unsigned char* target, unsigned int value) {
  target[0] = static_cast<unsigned char>(value & 0xFF);
  target[1] = static_cast<unsigned char>((value >> 8) & 0xFF);
}

void PutBmp32(unsigned char* target, unsigned int value) {
  target[0] = static_cast<unsigned char>(value & 0xFF);
  target[1] = static_cast<unsigned char>((value >> 8) & 0xFF);
  target[2] = static_cast<unsigned char>((value >> 16) & 0xFF);
  target[3] = static_cast<unsigned char>((value >> 24) & 0xFF);
}

int RunXPCPdfRender(int argc, char** argv) {
  std::string input_path;
  std::string output_path;
  std::string probe_json;
  for (int i = 2; i + 1 < argc; i += 2) {
    const std::string argument = argv[i];
    const std::string value = argv[i + 1];
    if (argument == "--input") {
      input_path = value;
    } else if (argument == "--output") {
      output_path = value;
    } else if (argument == "--probe-json") {
      probe_json = value;
    } else {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                   "\"error\":\"unknown_argument\"}\n");
      return 2;
    }
  }
  if (input_path.empty() || output_path.empty() || probe_json.empty()) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                 "\"error\":\"missing_argument\"}\n");
    return 2;
  }
  // The trampoline opened the probe file before exec; the append re-open
  // keeps the trampoline events and adds the render events to the file.
  g_probe_fd = open(probe_json.c_str(), O_CREAT | O_APPEND | O_WRONLY, 0644);
  if (g_probe_fd < 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                 "\"error\":\"probe_open_failed\"}\n");
    return 2;
  }
  JobResult render_outcome;
  RenderJobParams render_params;
  return RenderPdfPageToBitmap(input_path, output_path, render_params,
                               &render_outcome);
}

// Lot 596: the render core shared by the lot 594 CLI probe and the
// activated production role handler. The probe exit codes stay the ones
// the lot 594 script already pins; the outcome carries the honest error
// codes of each refusal for the production job result. The per-user
// process rlimit of POSIX stays out of this path. Lot 597 adds the
// validated render parameters of the channel route: the requested page
// and DPI keep the lot 596 defaults when the params stay empty, and the
// 1600 pixel cap of the bitmap stays.
int RenderPdfPageToBitmap(const std::string& input_path,
                          const std::string& output_path,
                          const RenderJobParams& render_params,
                          JobResult* outcome) {
  const std::string library_path = PdfiumLibraryPath();
  void* library = dlopen(library_path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (library == nullptr) {
    const char* detail = dlerror();
    WriteRenderEvent("{\"event\":\"pdfium_dlopen\",\"ok\":false,"
                     "\"error\":\"dlopen_failed\",\"detail\":\"" +
                     EscapeProbeJson(detail == nullptr ? "" : detail) +
                     "\"}\n");
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pinned pdfium library cannot be opened"};
    }
    return 3;
  }
  PdfiumApi api{};
  std::string missing;
  if (!ResolvePdfium(library, &api, &missing)) {
    WriteRenderEvent("{\"event\":\"pdfium_dlopen\",\"ok\":false,"
                     "\"error\":\"symbol_missing\",\"name\":\"" + missing +
                     "\"}\n");
    dlclose(library);
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pdfium symbol " + missing + " is absent"};
    }
    return 3;
  }
  WriteRenderEvent("{\"event\":\"pdfium_dlopen\",\"ok\":true,\"library\":\"" +
                   EscapeProbeJson(library_path) + "\"}\n");
  api.init_library();
  // Lot 599: the opening secret of the document walks the pdfium load
  // call alone, an empty password keeps the passwordless open of the
  // earlier lots.
  void* document = api.load_document(
      input_path.c_str(),
      render_params.password.empty() ? nullptr : render_params.password.c_str());
  if (document == nullptr) {
    const unsigned long load_error = api.get_last_error();
    // Lot 599: 4 is the pdfium password error, the document asks for a
    // password or refuses the one it got; the honest refusal names it so
    // the door above can tell a locked document from a broken one.
    if (load_error == 4) {
      WriteRenderEvent("{\"event\":\"pdfium_load\",\"ok\":false,"
                       "\"error\":\"password\"}\n");
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "password_refused",
                             "the document refuses the supplied password "
                             "or asks for one"};
      }
      return 4;
    }
    char line[256];
    const int written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"pdfium_load\",\"ok\":false,"
        "\"error\":\"load_failed\",\"pdfium_error\":%lu}\n",
        load_error);
    WriteRenderEvent(std::string(line, static_cast<size_t>(written)));
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the document is not a loadable PDF"};
    }
    return 4;
  }
  const int pages = api.get_page_count(document);
  if (pages < 1) {
    char page_line[128];
    const int page_written = std::snprintf(
        page_line, sizeof(page_line),
        "{\"event\":\"pdfium_load\",\"ok\":false,"
        "\"error\":\"no_pages\",\"pages\":%d}\n",
        pages);
    WriteRenderEvent(std::string(page_line, static_cast<size_t>(page_written)));
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed", "the PDF has no pages"};
    }
    return 4;
  }
  // Lot 597: a page beyond the document answers the honest refusal before
  // pdfium is asked for it.
  if (render_params.page > pages) {
    WriteRenderEvent("{\"event\":\"pdfium_load\",\"ok\":false,"
                     "\"error\":\"page_absent\"}\n");
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the requested page is absent from the document"};
    }
    return 4;
  }
  char load_line[256];
  int written = std::snprintf(load_line, sizeof(load_line),
                              "{\"event\":\"pdfium_load\",\"ok\":true,"
                              "\"pages\":%d}\n",
                              pages);
  WriteRenderEvent(std::string(load_line, static_cast<size_t>(written)));
  void* page = api.load_page(document, render_params.page - 1);
  if (page == nullptr) {
    WriteRenderEvent("{\"event\":\"pdfium_load\",\"ok\":false,"
                     "\"error\":\"page_failed\"}\n");
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the requested page cannot be loaded"};
    }
    return 4;
  }
  const float width_pt = api.get_page_width(page);
  const float height_pt = api.get_page_height(page);
  const double scale = render_params.dpi / 72.0;
  int width_px = static_cast<int>(width_pt * scale + 0.5);
  int height_px = static_cast<int>(height_pt * scale + 0.5);
  if (width_px < 1) width_px = 1;
  if (height_px < 1) height_px = 1;
  // Lot 609: the crop of the visible area ( ADR 0017 ). The rect is
  // display points, the pixels read the same scale as the page, the
  // crop clamps to the page box and the caps keep the raster inside
  // the byte bound of the channel: 4096 pixels a side and five
  // million pixels a raster ( the 24-bit bitmap of five million
  // pixels rides under the 16 MiB output bound of the door ). A crop
  // smaller than one pixel answers the honest refusal: a clamp that
  // shrinks the raster would stretch it on the stage, the exact blur
  // this lot kills. The whole-page road keeps the 1600 pixel cap of
  // the lots 596 to 598 untouched.
  int start_x = 0;
  int start_y = 0;
  if (render_params.has_crop) {
    double crop_x = render_params.crop[0];
    double crop_y = render_params.crop[1];
    double crop_w = render_params.crop[2];
    double crop_h = render_params.crop[3];
    if (crop_x > width_pt) crop_x = width_pt;
    if (crop_y > height_pt) crop_y = height_pt;
    if (crop_x + crop_w > width_pt) crop_w = width_pt - crop_x;
    if (crop_y + crop_h > height_pt) crop_h = height_pt - crop_y;
    const int crop_w_px = static_cast<int>(crop_w * scale + 0.5);
    const int crop_h_px = static_cast<int>(crop_h * scale + 0.5);
    if (crop_w_px < 1 || crop_h_px < 1) {
      WriteRenderEvent("{\"event\":\"pdfium_render\",\"ok\":false,"
                       "\"error\":\"crop_absent\"}\n");
      api.close_page(page);
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "render_failed",
                             "the crop is smaller than one pixel"};
      }
      return 4;
    }
    if (crop_w_px > 4096 || crop_h_px > 4096 ||
        static_cast<long long>(crop_w_px) * crop_h_px > 5000000) {
      WriteRenderEvent("{\"event\":\"pdfium_render\",\"ok\":false,"
                       "\"error\":\"crop_budget\"}\n");
      api.close_page(page);
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "render_failed",
                             "the crop exceeds the bitmap budget"};
      }
      return 4;
    }
    width_px = crop_w_px;
    height_px = crop_h_px;
    start_x = static_cast<int>(crop_x * scale);
    start_y = static_cast<int>(crop_y * scale);
  } else {
    if (width_px > 1600) width_px = 1600;
    if (height_px > 1600) height_px = 1600;
  }
  void* bitmap = api.bitmap_create(width_px, height_px, 0);
  if (bitmap == nullptr) {
    WriteRenderEvent("{\"event\":\"pdfium_render\",\"ok\":false,"
                     "\"error\":\"bitmap_failed\"}\n");
    api.close_page(page);
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the render bitmap cannot be created"};
    }
    return 5;
  }
  api.bitmap_fill_rect(bitmap, 0, 0, width_px, height_px, 0xFFFFFFFFu);
  // Lot 598: the last argument of FPDF_RenderPageBitmap is the flag set,
  // FPDF_ANNOT ( 0x01 ) draws the baked annotations of the page. The bare
  // page of the lots 594 to 597 stays the default of the params.
  // Lot 609: the start coordinates answer the crop of the visible area (
  // ADR 0017 ), the whole-page road keeps its 0, 0 origin.
  api.render_page_bitmap(bitmap, page, start_x, start_y, width_px,
                         height_px, 0, render_params.annotations ? 1 : 0);
  api.close_page(page);
  api.close_document(document);
  unsigned char* buffer = api.bitmap_buffer(bitmap);
  const int stride = api.bitmap_stride(bitmap);
  const int bytes_per_pixel = width_px > 0 ? stride / width_px : 0;
  if (buffer == nullptr || bytes_per_pixel < 3) {
    char layout_line[128];
    const int layout_written = std::snprintf(
        layout_line, sizeof(layout_line),
        "{\"event\":\"pdfium_render\",\"ok\":false,"
        "\"error\":\"bitmap_layout\",\"stride\":%d}\n",
        stride);
    WriteRenderEvent(std::string(layout_line, static_cast<size_t>(layout_written)));
    api.bitmap_destroy(bitmap);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the render bitmap layout is not readable"};
    }
    return 5;
  }
  // Write a plain 24-bit bottom-up bitmap and count the rendered pixels.
  const int row_bytes = ((width_px * 3 + 3) / 4) * 4;
  const long long data_size =
      static_cast<long long>(row_bytes) * height_px;
  const long long file_size = 54 + data_size;
  FILE* output = std::fopen(output_path.c_str(), "wb");
  if (output == nullptr) {
    WriteRenderEvent("{\"event\":\"pdfium_output_written\",\"ok\":false,"
                     "\"error\":\"output_open_failed\"}\n");
    api.bitmap_destroy(bitmap);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the output bitmap cannot be opened"};
    }
    return 5;
  }
  unsigned char header[54] = {0};
  header[0] = 'B';
  header[1] = 'M';
  PutBmp32(header + 2, static_cast<unsigned int>(file_size));
  PutBmp32(header + 10, 54);
  PutBmp32(header + 14, 40);
  PutBmp32(header + 18, static_cast<unsigned int>(width_px));
  PutBmp32(header + 22, static_cast<unsigned int>(height_px));
  PutBmp16(header + 26, 1);
  PutBmp16(header + 28, 24);
  PutBmp32(header + 34, static_cast<unsigned int>(data_size));
  long long non_white = 0;
  bool write_ok = std::fwrite(header, 1, 54, output) == 54;
  std::vector<unsigned char> row(static_cast<size_t>(row_bytes));
  for (int y = height_px - 1; write_ok && y >= 0; --y) {
    std::fill(row.begin(), row.end(), 0);
    const unsigned char* source =
        buffer + static_cast<size_t>(y) * stride;
    for (int x = 0; x < width_px; ++x) {
      const unsigned char blue = source[static_cast<size_t>(x) * bytes_per_pixel];
      const unsigned char green =
          source[static_cast<size_t>(x) * bytes_per_pixel + 1];
      const unsigned char red =
          source[static_cast<size_t>(x) * bytes_per_pixel + 2];
      row[static_cast<size_t>(x) * 3] = blue;
      row[static_cast<size_t>(x) * 3 + 1] = green;
      row[static_cast<size_t>(x) * 3 + 2] = red;
      if (blue < 250 || green < 250 || red < 250) {
        ++non_white;
      }
    }
    write_ok = std::fwrite(row.data(), 1, static_cast<size_t>(row_bytes),
                           output) == static_cast<size_t>(row_bytes);
  }
  std::fclose(output);
  api.bitmap_destroy(bitmap);
  api.destroy_library();
  if (!write_ok) {
    WriteRenderEvent("{\"event\":\"pdfium_output_written\",\"ok\":false,"
                     "\"error\":\"output_write_failed\"}\n");
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the output bitmap cannot be written"};
    }
    return 5;
  }
  written = std::snprintf(
      load_line, sizeof(load_line),
      "{\"event\":\"pdfium_render\",\"ok\":true,\"width_px\":%d,"
      "\"height_px\":%d,\"non_white_pixels\":%lld}\n",
      width_px, height_px, non_white);
  WriteRenderEvent(std::string(load_line, static_cast<size_t>(written)));
  written = std::snprintf(
      load_line, sizeof(load_line),
      "{\"event\":\"pdfium_output_written\",\"ok\":true,\"bytes\":%lld,"
      "\"path\":\"%s\"}\n",
      file_size, EscapeProbeJson(output_path).c_str());
  WriteRenderEvent(std::string(load_line, static_cast<size_t>(written)));
  if (outcome != nullptr) {
    char message_line[160];
    const int message_written = std::snprintf(
        message_line, sizeof(message_line),
        "rendered page %d at %dx%d pixels, %lld non-white pixels, %lld bytes",
        render_params.page, width_px, height_px, non_white, file_size);
    *outcome =
        JobResult{0, "",
                  std::string(message_line,
                              static_cast<size_t>(message_written))};
  }
  return 0;
}

// Lot 600: the document structure read core, the read sibling of the
// render core above. The same pinned pdfium answers the outline ( the
// bookmarks of the document ) or the links of every page, the JSON of
// the answer rides the plain output file of the job, and every refusal
// stays honest: a locked document answers password_refused, a broken
// one read_failed, never a silent empty structure. The per-user
// process rlimit of POSIX stays out of this path.
std::string JsonEscapeTitle(const std::string& value) {
  std::string escaped;
  for (char c : value) {
    if (c == '"' || c == '\\') {
      escaped += '\\';
      escaped += c;
    } else if (static_cast<unsigned char>(c) < 0x20) {
      escaped += ' ';
    } else {
      escaped += c;
    }
  }
  return escaped;
}

// The titles of the bookmarks arrive as UTF-16LE, the answer JSON is
// UTF-8: the conversion keeps the surrogate pairs, a truncated pair
// answers the replacement character instead of running past the buffer.
std::string Utf16LeToUtf8(const unsigned char* bytes, size_t byte_count) {
  std::string out;
  size_t i = 0;
  while (i + 1 < byte_count) {
    const unsigned int unit =
        static_cast<unsigned int>(bytes[i]) |
        (static_cast<unsigned int>(bytes[i + 1]) << 8);
    i += 2;
    unsigned int code = unit;
    if (unit >= 0xD800 && unit <= 0xDBFF && i + 1 < byte_count) {
      const unsigned int low =
          static_cast<unsigned int>(bytes[i]) |
          (static_cast<unsigned int>(bytes[i + 1]) << 8);
      if (low >= 0xDC00 && low <= 0xDFFF) {
        code = 0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00);
        i += 2;
      }
    }
    if (code < 0x80) {
      out += static_cast<char>(code);
    } else if (code < 0x800) {
      out += static_cast<char>(0xC0 | (code >> 6));
      out += static_cast<char>(0x80 | (code & 0x3F));
    } else if (code < 0x10000) {
      out += static_cast<char>(0xE0 | (code >> 12));
      out += static_cast<char>(0x80 | ((code >> 6) & 0x3F));
      out += static_cast<char>(0x80 | (code & 0x3F));
    } else {
      out += static_cast<char>(0xF0 | (code >> 18));
      out += static_cast<char>(0x80 | ((code >> 12) & 0x3F));
      out += static_cast<char>(0x80 | ((code >> 6) & 0x3F));
      out += static_cast<char>(0x80 | (code & 0x3F));
    }
  }
  return out;
}

// The page a bookmark or a link points at: the destination resolves
// through the document, the GoTo action answers the same question, an
// unresolvable destination keeps the page one of the domain contract
// ( never a jump into the void ).
int ReadDestPage(const PdfiumApi& api, void* document, void* dest,
                void* action) {
  void* resolved = dest;
  if (resolved == nullptr && action != nullptr &&
      api.action_get_type(action) == kPdfActionGoto) {
    resolved = api.action_get_dest(document, action);
  }
  if (resolved == nullptr) return 1;
  const int page_index = api.dest_get_page_index(document, resolved);
  if (page_index < 0) return 1;
  return page_index + 1;
}

// The URI of a link action, UTF-8 straight from the library. An empty
// string answers an action without a readable URI.
std::string ReadActionUri(const PdfiumApi& api, void* document, void* action) {
  if (action == nullptr || api.action_get_type(action) != kPdfActionUri) {
    return {};
  }
  const unsigned long needed =
      api.action_get_uri_path(document, action, nullptr, 0);
  if (needed == 0) return {};
  std::vector<unsigned char> buffer(needed + 2, 0);
  const unsigned long written_bytes =
      api.action_get_uri_path(document, action, buffer.data(),
                              static_cast<unsigned long>(buffer.size()));
  if (written_bytes == 0) return {};
  // The library answer keeps a trailing NUL, the JSON never carries it.
  size_t length = written_bytes;
  while (length > 0 && buffer[length - 1] == 0) --length;
  return std::string(reinterpret_cast<const char*>(buffer.data()), length);
}

struct OutlineWalkBudget {
  int nodes = 0;
  int depth = 0;
  static constexpr int kMaxNodes = 4096;
  static constexpr int kMaxDepth = 64;
};

// Lot 601: the budget of a page text read, the honest bound of the
// walk ( one rect per code unit of the answer ): a page over the
// bound answers the read_failed refusal, never a truncated guess.
constexpr int kMaxReadTextChars = 65536;

// Lot 602: the budget of a search walk, the honest bound of the hit
// count: a document over the bound answers the read_failed refusal,
// never a truncated guess.
constexpr int kMaxSearchHits = 4096;

// Lot 611: the open ask of the pages kind walks every page of the
// document for its size; a hostile file with a page bomb answers the
// honest read budget refusal, never a walk without end.
constexpr int kMaxOpenPages = 10000;

// One bookmark of the tree: the title, the destination page and the
// children. A hostile tree ( circular references, a bomb of nodes )
// answers the budget refusals instead of running forever.
bool ReadOutlineNode(const PdfiumApi& api, void* document, void* bookmark,
                     OutlineWalkBudget* budget, std::string* json) {
  if (budget->nodes >= OutlineWalkBudget::kMaxNodes ||
      budget->depth >= OutlineWalkBudget::kMaxDepth) {
    return false;
  }
  ++budget->nodes;
  const unsigned long needed =
      api.bookmark_get_title(bookmark, nullptr, 0);
  std::string title;
  if (needed > 2) {
    std::vector<unsigned char> buffer(needed + 2, 0);
    const unsigned long written_bytes =
        api.bookmark_get_title(bookmark, buffer.data(),
                               static_cast<unsigned long>(buffer.size()));
    if (written_bytes >= 2) {
      title = Utf16LeToUtf8(buffer.data(),
                           static_cast<size_t>(written_bytes - 2));
    }
  }
  const int page = ReadDestPage(api, document,
                                api.bookmark_get_dest(document, bookmark),
                                api.bookmark_get_action(bookmark));
  *json += "{\"title\":\"" + JsonEscapeTitle(title) + "\",\"page\":" +
           std::to_string(page) + ",\"children\":[";
  void* child = api.bookmark_get_first_child(document, bookmark);
  bool budget_refused = false;
  bool first = true;
  while (child != nullptr) {
    if (!first) *json += ",";
    first = false;
    std::string child_json;
    ++budget->depth;
    if (!ReadOutlineNode(api, document, child, budget, &child_json)) {
      --budget->depth;
      budget_refused = true;
      break;
    }
    --budget->depth;
    *json += child_json;
    child = api.bookmark_get_next_sibling(document, child);
  }
  *json += "]}";
  return !budget_refused;
}

// One enumerated link of a page: the rects ( the quad points when the
// annotation carries them, its rectangle otherwise ), the URI of a
// remote action, the destination page of an internal one. The rects
// stay in PDF page coordinates ( y up ), the contract of the reader.
void ReadOneLink(const PdfiumApi& api, void* document, void* link,
                 int page_number, std::string* json) {
  *json += "{\"page\":" + std::to_string(page_number) + ",\"rects\":[";
  const int quads = api.link_count_quad_points(link);
  bool first_rect = true;
  const auto push_rect = [&](float left, float top, float right,
                             float bottom) {
    if (!first_rect) *json += ",";
    first_rect = false;
    char rect_line[128];
    const int written = std::snprintf(
        rect_line, sizeof(rect_line), "[%.2f,%.2f,%.2f,%.2f]",
        static_cast<double>(left), static_cast<double>(top),
        static_cast<double>(right), static_cast<double>(bottom));
    // A refused formatting never reads past the line buffer.
    size_t used = 0;
    if (written > 0) {
      used = static_cast<size_t>(written) < sizeof(rect_line) - 1
                 ? static_cast<size_t>(written)
                 : sizeof(rect_line) - 1;
    }
    *json += std::string(rect_line, used);
  };
  bool have_rect = false;
  for (int q = 0; q < quads; ++q) {
    PdfiumQuadPointsF points {};
    if (api.link_get_quad_points(link, q, &points) == 0) {
      continue;
    }
    const float left = std::min(std::min(std::min(points.x1, points.x2),
                                         points.x3), points.x4);
    const float right = std::max(std::max(std::max(points.x1, points.x2),
                                          points.x3), points.x4);
    const float top = std::max(std::max(std::max(points.y1, points.y2),
                                        points.y3), points.y4);
    const float bottom = std::min(std::min(std::min(points.y1, points.y2),
                                           points.y3), points.y4);
    push_rect(left, top, right, bottom);
    have_rect = true;
  }
  if (!have_rect) {
    PdfiumRectF rect {};
    if (api.link_get_annot_rect(link, &rect) != 0) {
      push_rect(rect.left, rect.top, rect.right, rect.bottom);
    }
  }
  *json += "]";
  void* action = api.link_get_action(link);
  const std::string uri = ReadActionUri(api, document, action);
  *json += ",\"url\":\"" + JsonEscapeTitle(uri) + "\"";
  const int dest_page =
      ReadDestPage(api, document, api.link_get_dest(document, link), action);
  if (dest_page >= 1) {
    *json += ",\"dest\":" + std::to_string(dest_page);
  } else {
    *json += ",\"dest\":null";
  }
  *json += "}";
}

/* Lot 602: the code units and the rects of one page text, the shared
   walk of the text read and the search read. The answer carries one
   UTF-16 code unit per rect ( a surrogate pair carries its rect twice
   ), so the rects align with the code units of the domain parser
   exactly like the pool answer. */
enum class PageTextWalk {
  kOk,
  kNoTextPage,
  kOverBudget,
};

struct PageTextData {
  std::vector<unsigned int> units;
  std::vector<SearchRect> rects;
};

// Walks the text page of the pinned pdfium: the unicode code point of
// every character becomes its UTF-16 code units, the char box of the
// character rides every unit. The page stays owned by the caller.
PageTextWalk ReadPageTextData(const PdfiumApi& api, void* page,
                              PageTextData* data) {
  void* text_page = api.text_load_page(page);
  if (text_page == nullptr) {
    return PageTextWalk::kNoTextPage;
  }
  const int chars = api.text_count_chars(text_page);
  if (chars < 0 || chars > kMaxReadTextChars) {
    api.text_close_page(text_page);
    return PageTextWalk::kOverBudget;
  }
  data->units.clear();
  data->rects.clear();
  for (int ci = 0; ci < chars; ++ci) {
    const unsigned int code = api.text_get_unicode(text_page, ci);
    double left = 0.0, right = 0.0, bottom = 0.0, top = 0.0;
    api.text_get_char_box(text_page, ci, &left, &right, &bottom, &top);
    unsigned int units[2] = {code, 0};
    int unit_count = 1;
    if (code >= 0x10000) {
      units[0] = 0xD800 + ((code - 0x10000) >> 10);
      units[1] = 0xDC00 + ((code - 0x10000) & 0x3FF);
      unit_count = 2;
    }
    for (int u = 0; u < unit_count; ++u) {
      data->units.push_back(units[u]);
      data->rects.push_back(SearchRect{left, top, right, bottom});
    }
  }
  api.text_close_page(text_page);
  return PageTextWalk::kOk;
}

int ReadPdfStructure(const std::string& input_path,
                     const std::string& output_path,
                     const RenderJobParams& open_params,
                     const ReadJobParams& read_params,
                     JobResult* outcome) {
  const std::string library_path = PdfiumLibraryPath();
  void* library = dlopen(library_path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (library == nullptr) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pinned pdfium library cannot be opened"};
    }
    return 3;
  }
  PdfiumApi api{};
  std::string missing;
  if (!ResolvePdfium(library, &api, &missing)) {
    dlclose(library);
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pdfium symbol " + missing + " is absent"};
    }
    return 3;
  }
  api.init_library();
  void* document = api.load_document(
      input_path.c_str(),
      open_params.password.empty() ? nullptr : open_params.password.c_str());
  if (document == nullptr && read_params.kind != "docinfo" &&
      read_params.kind != "signatures") {
    const unsigned long load_error = api.get_last_error();
    api.destroy_library();
    if (load_error == 4) {
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "password_refused",
                             "the document refuses the supplied password "
                             "or asks for one"};
      }
      return 4;
    }
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "read_failed",
                           "the document is not a loadable PDF"};
    }
    return 4;
  }
  /* Lot 603: the docinfo scan answers the trust panel even when pdfium
     cannot load the document ( a damaged file keeps its markers, the
     pool answers the same scan with a page count of zero ), only the
     missing pdfium library itself stays a refusal. */
  const int page_count =
      document != nullptr ? api.get_page_count(document) : 0;
  std::string json;
  bool ok = true;
  char count_line[192];
  int written = std::snprintf(
      count_line, sizeof(count_line),
      "{\"event\":\"pdfium_read\",\"ok\":true,\"kind\":\"%s\",\"pages\":%d}\n",
      read_params.kind.c_str(), page_count);
  if (written > 0) {
    WriteRenderEvent(std::string(
        count_line, static_cast<size_t>(written) < sizeof(count_line) - 1
                        ? static_cast<size_t>(written)
                        : sizeof(count_line) - 1));
  }
  if (read_params.kind == "outline") {
    json = "{\"kind\":\"outline\",\"outline\":[";
    OutlineWalkBudget budget;
    void* bookmark = api.bookmark_get_first_child(document, nullptr);
    bool first = true;
    while (bookmark != nullptr) {
      if (!first) json += ",";
      first = false;
      std::string node_json;
      ++budget.depth;
      if (!ReadOutlineNode(api, document, bookmark, &budget, &node_json)) {
        --budget.depth;
        ok = false;
        break;
      }
      --budget.depth;
      json += node_json;
      bookmark = api.bookmark_get_next_sibling(document, bookmark);
    }
    json += "]}";
  } else if (read_params.kind == "links") {
    json = "{\"kind\":\"links\",\"links\":[";
    const int pages = api.get_page_count(document);
    bool first = true;
    for (int page_index = 0; page_index < pages; ++page_index) {
      void* page = api.load_page(document, page_index);
      if (page == nullptr) {
        continue;
      }
      int start_pos = 0;
      void* link = nullptr;
      while (api.link_enumerate(page, &start_pos, &link) != 0 &&
             link != nullptr) {
        if (!first) json += ",";
        first = false;
        ReadOneLink(api, document, link, page_index + 1, &json);
      }
      api.close_page(page);
    }
    json += "]}";
  } else if (read_params.kind == "search") {
    // Lot 602: the search of the document. The walk folds the text of
    // every page exactly like the reader domain ( the C++ twin of the
    // Dart fold of text_search.dart ), the hits walk back to the code
    // units of the page text and their merged character rects keep the
    // PDF page coordinates ( y up ), the same answer the confined
    // pool gives. A page over the text budget or a walk over the hit
    // budget answers the honest read_failed refusal, never a
    // truncated guess.
    const FoldedText folded_query =
        FoldForSearch(Utf8ToUnits(read_params.query));
    json = "{\"kind\":\"search\",\"hits\":[";
    bool first_hit = true;
    int hits_count = 0;
    const int pages = api.get_page_count(document);
    for (int page_index = 0; page_index < pages; ++page_index) {
      void* page = api.load_page(document, page_index);
      if (page == nullptr) {
        continue;
      }
      PageTextData data;
      const PageTextWalk walk = ReadPageTextData(api, page, &data);
      api.close_page(page);
      if (walk == PageTextWalk::kNoTextPage) {
        continue;
      }
      if (walk == PageTextWalk::kOverBudget) {
        api.close_document(document);
        api.destroy_library();
        if (outcome != nullptr) {
          *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                               "read_failed",
                               "the page text stays inside the accepted "
                               "read budget"};
        }
        return 4;
      }
      const FoldedText folded_page = FoldForSearch(data.units);
      const std::vector<SearchHitRange> found =
          FindHits(folded_page, folded_query);
      for (const SearchHitRange& hit : found) {
        if (hits_count >= kMaxSearchHits) {
          api.close_document(document);
          api.destroy_library();
          if (outcome != nullptr) {
            *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                                 "read_failed",
                                 "the search hits stay inside the "
                                 "accepted read budget"};
          }
          return 4;
        }
        std::vector<SearchRect> hit_rects;
        const int end = hit.start + hit.length;
        for (int ci = hit.start;
             ci < end && ci < static_cast<int>(data.rects.size()); ++ci) {
          hit_rects.push_back(data.rects[ci]);
        }
        const std::vector<SearchRect> merged =
            MergeRects(std::move(hit_rects));
        if (!first_hit) json += ",";
        first_hit = false;
        json += "{\"page\":" + std::to_string(page_index + 1) +
                ",\"start\":" + std::to_string(hit.start) +
                ",\"len\":" + std::to_string(hit.length) + ",\"rects\":[";
        bool first_rect = true;
        for (const SearchRect& r : merged) {
          if (!first_rect) json += ",";
          first_rect = false;
          char rect_line[128];
          const int written = std::snprintf(
              rect_line, sizeof(rect_line), "[%.2f,%.2f,%.2f,%.2f]", r.left,
              r.top, r.right, r.bottom);
          if (written > 0) {
            json.append(
                rect_line,
                static_cast<size_t>(written) < sizeof(rect_line) - 1
                    ? static_cast<size_t>(written)
                    : sizeof(rect_line) - 1);
          }
        }
        json += "]}";
        ++hits_count;
      }
    }
    json += "]}";
  } else if (read_params.kind == "docinfo") {
    // Lot 603: the trust scan of the document, the honest C++ twin of
    // the Dart scan of pdf_docinfo: the bounded window of the file (
    // its head plus its tail ), the skeleton of the window ( the
    // structural text without the content of the streams, the object
    // streams ride inflated ), the Info fields, the markers of the
    // dangerous entries and the crypt report of an encrypted file (
    // the empty password check and the effective /P through the proven
    // primitives of pdf_crypt ). The scan reads the per-job copy of
    // the ORIGINAL file: an encrypted document stays encrypted here,
    // never the decrypted copy the pool may keep in its sandbox. An
    // unreadable input answers the honest refusal, never a guessed
    // trust panel.
    std::string window;
    if (!ReadTrustScanWindow(input_path, &window)) {
      if (document != nullptr) {
        api.close_document(document);
      }
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the document cannot be read for the trust "
                             "scan"};
      }
      return 4;
    }
    const std::string skeleton = PdfSkeletonOf(window);
    json = "{\"kind\":\"docinfo\",\"info\":" +
           DocInfoJsonBody(skeleton, page_count) + "}";
  } else if (read_params.kind == "signatures") {
    // Lot 605: the signature read answers the panel. The walk needs no
    // pdfium page: it reads the raw bytes of the per-job copy, walks
    // the /Sig dictionaries of the structural text and hands each one
    // to the proven core of lot 604 ( the digest of the ByteRange, the
    // RSA of the CMS, the chain, the dates and the trusted fingerprints
    // of the ask ). An encrypted document answers the honest refusal:
    // its /Contents strings are ciphertext and a verdict walked over
    // them would lie; a file over the scan budget or a walk over its
    // budgets answers the same refusal, never a truncated guess. The
    // document stays open until the walk answers: the tail below
    // closes the library exactly once, a branch that closes it early
    // and falls through answers the same close twice and dies.
    std::string raw;
    if (!ReadWholeFile(input_path, kSigScanBytes, &raw)) {
      if (document != nullptr) {
        api.close_document(document);
      }
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the document cannot be read for the "
                             "signature scan"};
      }
      return 4;
    }
    const std::string sig_skeleton = PdfSkeletonOf(raw);
    EncryptScanInfo sig_crypt_scan;
    if (ParseEncryptOf(sig_skeleton, std::vector<unsigned char>(),
                       &sig_crypt_scan)) {
      if (document != nullptr) {
        api.close_document(document);
      }
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the signatures of an encrypted document "
                             "wait for their own lot"};
      }
      return 4;
    }
    std::vector<RawSigDict> sig_dicts;
    if (ReadRawSignatures(raw, &sig_dicts) == RawSigWalk::kOverBudget) {
      if (document != nullptr) {
        api.close_document(document);
      }
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the signature walk stays inside the "
                             "accepted read budget"};
      }
      return 4;
    }
    const int64_t sig_now = static_cast<int64_t>(std::time(nullptr));
    json = "{\"kind\":\"signatures\",\"signatures\":[";
    bool sig_first = true;
    for (const RawSigDict& sig_dict : sig_dicts) {
      const SignatureVerdict sig_verdict =
          SignatureVerifyOf(raw.empty() ? NULL
                                        : reinterpret_cast<const uint8_t*>(
                                              &raw[0]),
                            raw.size(), sig_dict.byte_range,
                            sig_dict.cms.empty()
                                ? NULL
                                : &sig_dict.cms[0],
                            sig_dict.cms.size(), read_params.trusted,
                            sig_now);
      if (!sig_first) json += ",";
      sig_first = false;
      json += "{\"valid\":";
      json += sig_verdict.valid ? "true" : "false";
      json += ",\"reason\":\"";
      json += JsonEscapeText(sig_verdict.reason);
      json += "\",\"signer\":\"";
      json += JsonEscapeText(sig_verdict.signer);
      json += "\",\"issuer\":\"";
      json += JsonEscapeText(sig_verdict.issuer);
      json += "\",\"notBefore\":\"";
      json += JsonEscapeText(sig_verdict.not_before_iso);
      json += "\",\"notAfter\":\"";
      json += JsonEscapeText(sig_verdict.not_after_iso);
      json += "\",\"signedAt\":\"";
      json += JsonEscapeText(sig_verdict.signed_at_iso);
      json += "\",\"certFingerprint\":\"";
      json += JsonEscapeText(sig_verdict.fingerprint);
      json += "\",\"trusted\":";
      json += sig_verdict.trusted ? "true" : "false";
      json += "}";
    }
    json += "]}";
  } else if (read_params.kind == "pages") {
    // Lot 611: the pages kind answers the open of the facade, the
    // honest native twin of the open answer of the confined pool
    // shard: the page count, the size of every page and the crypt
    // report of the /Encrypt with the SUPPLIED password ( the password
    // itself never rides the answer ). A document over the page
    // budget or a page that refuses its load answers the honest
    // read_failed refusal, never a truncated guess.
    if (page_count < 0 || page_count > kMaxOpenPages) {
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the page sizes stay inside the accepted "
                             "read budget"};
      }
      return 4;
    }
    json = "{\"kind\":\"pages\",\"pages\":" +
           std::to_string(page_count) + ",\"sizes\":[";
    bool first_size = true;
    for (int page_index = 0; page_index < page_count; ++page_index) {
      void* page = api.load_page(document, page_index);
      if (page == nullptr) {
        api.close_document(document);
        api.destroy_library();
        if (outcome != nullptr) {
          *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                               "read_failed",
                               "a page of the document cannot be "
                               "loaded"};
        }
        return 4;
      }
      const double page_width =
          static_cast<double>(api.get_page_width(page));
      const double page_height =
          static_cast<double>(api.get_page_height(page));
      api.close_page(page);
      if (!first_size) json += ",";
      first_size = false;
      char size_line[128];
      const int size_written = std::snprintf(
          size_line, sizeof(size_line), "[%.2f,%.2f]", page_width,
          page_height);
      if (size_written > 0) {
        json.append(
            size_line,
            static_cast<size_t>(size_written) < sizeof(size_line) - 1
                ? static_cast<size_t>(size_written)
                : sizeof(size_line) - 1);
      }
    }
    json += "],\"crypt\":";
    std::string pages_window;
    if (ReadTrustScanWindow(input_path, &pages_window)) {
      const std::string pages_skeleton = PdfSkeletonOf(pages_window);
      EncryptScanInfo pages_crypt_scan;
      if (ParseEncryptOf(pages_skeleton, std::vector<unsigned char>(),
                         &pages_crypt_scan)) {
        std::string pages_crypt_json;
        CryptReportOfJson(pages_skeleton, pages_crypt_scan,
                          &pages_crypt_json,
                          open_params.password.empty()
                              ? nullptr
                              : &open_params.password);
        json += pages_crypt_json;
      } else {
        json += "null";
      }
    } else {
      json += "null";
    }
    json += "}";
  } else {
    // Lot 601: the page text with the rect of every character. The
    // answer string carries one UTF-16 code unit per rect ( a
    // surrogate pair carries its rect twice ), the selection layer
    // walks the alignment of the pool answer; the rects keep the PDF
    // page coordinates ( y up ). A page outside the document or over
    // the text budget answers the honest read_failed refusal, never
    // a truncated guess.
    const int pages = api.get_page_count(document);
    if (read_params.page < 1 || read_params.page > pages) {
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the asked page stays outside the document"};
      }
      return 4;
    }
    void* page = api.load_page(document, read_params.page - 1);
    if (page == nullptr) {
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the asked page cannot be loaded"};
      }
      return 4;
    }
    PageTextData data;
    const PageTextWalk walk = ReadPageTextData(api, page, &data);
    api.close_page(page);
    if (walk == PageTextWalk::kNoTextPage) {
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the text of the page cannot be read"};
      }
      return 4;
    }
    if (walk == PageTextWalk::kOverBudget) {
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the page text stays inside the accepted "
                             "read budget"};
      }
      return 4;
    }
    std::vector<unsigned char> text_le;
    for (const unsigned int unit : data.units) {
      text_le.push_back(static_cast<unsigned char>(unit & 0xFF));
      text_le.push_back(static_cast<unsigned char>((unit >> 8) & 0xFF));
    }
    std::string rects_json;
    for (const SearchRect& r : data.rects) {
      if (!rects_json.empty()) rects_json += ",";
      char rect_line[128];
      const int written = std::snprintf(
          rect_line, sizeof(rect_line), "[%.2f,%.2f,%.2f,%.2f]", r.left,
          r.top, r.right, r.bottom);
      if (written > 0) {
        rects_json.append(
            rect_line,
            static_cast<size_t>(written) < sizeof(rect_line) - 1
                ? static_cast<size_t>(written)
                : sizeof(rect_line) - 1);
      }
    }
    json = "{\"kind\":\"text\",\"page\":" +
           std::to_string(read_params.page) + ",\"text\":\"" +
           JsonEscapeText(Utf16LeToUtf8(text_le.data(), text_le.size())) +
           "\",\"rects\":[" + rects_json + "]}";
  }
  if (document != nullptr) {
    api.close_document(document);
  }
  api.destroy_library();
  if (!ok) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "read_failed",
                           "the document structure stays inside the "
                           "accepted read budget"};
    }
    return 4;
  }
  FILE* output = std::fopen(output_path.c_str(), "wb");
  if (output == nullptr) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "read_failed",
                           "the output structure cannot be written"};
    }
    return 5;
  }
  json += "\n";
  const bool write_ok =
      std::fwrite(json.data(), 1, json.size(), output) == json.size();
  std::fclose(output);
  if (!write_ok) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "read_failed",
                           "the output structure cannot be written"};
    }
    return 5;
  }
  if (outcome != nullptr) {
    *outcome = JobResult{0, "",
                         "read the " + read_params.kind +
                             " structure of the document, " +
                             std::to_string(json.size()) + " bytes"};
  }
  return 0;
}


int RunXPCProcessProbe() {
  if (setpgid(0, 0) != 0) {
    std::fprintf(stderr, "{\"event\":\"xpc_process_probe\",\"ok\":false,\"error\":\"setpgid_failed\"}\n");
    return 2;
  }
  const pid_t child = fork();
  if (child < 0) {
    std::fprintf(stderr, "{\"event\":\"xpc_process_probe\",\"ok\":false,\"error\":\"fork_failed\"}\n");
    return 3;
  }
  if (child == 0) {
    sleep(30);
    _exit(0);
  }
  int status = 0;
  if (waitpid(child, &status, 0) < 0) {
    kill(child, SIGKILL);
    return 4;
  }
  return 0;
}

int RunXPCNetworkProbe() {
  const int fd = socket(AF_INET, SOCK_STREAM, 0);
  if (fd < 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"socket_error\",\"errno\":%d}\n",
                 errno);
    return 2;
  }
  sockaddr_in address{};
  address.sin_family = AF_INET;
  address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  address.sin_port = htons(9);
  struct timeval timeout;
  timeout.tv_sec = 1;
  timeout.tv_usec = 0;
  setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
  errno = 0;
  const int connected = connect(fd, reinterpret_cast<sockaddr*>(&address), sizeof(address));
  const int connect_error = errno;
  close(fd);
  if (connected == 0 || connect_error == ECONNREFUSED) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"allowed\",\"errno\":%d}\n",
                 connect_error);
    return 0;
  }
  if (connect_error == EPERM || connect_error == EACCES) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"refused\",\"errno\":%d}\n",
                 connect_error);
    return 3;
  }
  std::fprintf(stderr,
               "{\"event\":\"xpc_network_probe\",\"network_client\":\"socket_error\",\"errno\":%d}\n",
               connect_error);
  return 4;
}

int RunXPCExternalNetworkProbe() {
  // Diagnostic only: prove that NetworkXPC can perform a real external HTTP
  // request. The destination is fixed so the XPC probe cannot be used as a
  // generic network relay.
  signal(SIGPIPE, SIG_IGN);
  struct addrinfo hints {};
  hints.ai_family = AF_UNSPEC;
  hints.ai_socktype = SOCK_STREAM;
  struct addrinfo* addresses = nullptr;
  const int dns_result =
      getaddrinfo("example.com", "80", &hints, &addresses);
  if (dns_result != 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"error\":\"dns_failed\",\"detail\":\"%s\"}\n",
                 gai_strerror(dns_result));
    return 2;
  }

  int last_error = 0;
  bool permission_denied = false;
  for (struct addrinfo* address = addresses; address != nullptr;
       address = address->ai_next) {
    const int fd = socket(address->ai_family, address->ai_socktype,
                          address->ai_protocol);
    if (fd < 0) {
      last_error = errno;
      continue;
    }
    struct timeval timeout;
    timeout.tv_sec = 5;
    timeout.tv_usec = 0;
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
    if (connect(fd, address->ai_addr, address->ai_addrlen) != 0) {
      last_error = errno;
      permission_denied = permission_denied || last_error == EPERM ||
                          last_error == EACCES;
      close(fd);
      continue;
    }

    static const char request[] =
        "GET / HTTP/1.1\r\n"
        "Host: example.com\r\n"
        "User-Agent: LestangXPCProbe/1.0\r\n"
        "Connection: close\r\n\r\n";
    size_t sent = 0;
    bool send_failed = false;
    while (sent < sizeof(request) - 1) {
      int flags = 0;
#ifdef MSG_NOSIGNAL
      flags = MSG_NOSIGNAL;
#endif
      const ssize_t count =
          send(fd, request + sent, sizeof(request) - 1 - sent, flags);
      if (count <= 0) {
        last_error = errno;
        send_failed = true;
        break;
      }
      sent += static_cast<size_t>(count);
    }

    std::string response;
    if (!send_failed) {
      char buffer[2048];
      while (response.size() < 16384) {
        const ssize_t count = recv(fd, buffer, sizeof(buffer), 0);
        if (count <= 0) break;
        response.append(buffer, static_cast<size_t>(count));
        if (response.find("Example Domain") != std::string::npos) break;
      }
    }
    close(fd);
    if (!send_failed && response.find("HTTP/") == 0 &&
        response.find("Example Domain") != std::string::npos) {
      freeaddrinfo(addresses);
      std::fprintf(stderr,
                   "{\"event\":\"xpc_external_network_probe\",\"ok\":true,\"network_client\":\"allowed\"}\n");
      return 0;
    }
    if (send_failed && (last_error == EPERM || last_error == EACCES)) {
      permission_denied = true;
    }
  }
  freeaddrinfo(addresses);

  if (permission_denied || last_error == EPERM || last_error == EACCES) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"network_client\":\"refused\",\"errno\":%d}\n",
                 last_error);
    return 3;
  }
  std::fprintf(stderr,
               "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"network_client\":\"unavailable\",\"errno\":%d}\n",
               last_error);
  return 4;
}

// Production backend of the macOS worker ( lot 595 ). The helper process is
// the sandbox: it inherits the App Sandbox of its XPC service, the trampoline
// lowered the CPU and file bounds before exec, and the service supervisor
// owns the process tree, the resident footprint ceiling and the wall clock.
// The adapter refuses unless that supervised context is physically present,
// then runs the capability audit backed by the measured gates of ADR 0013
// (lots 589 to 594) and hands the job to the role handler registry. Since
// lot 596 the render role handler is registered behind the adapter; the
// other roles still answer role_handler_unavailable.
bool SupervisedXPCContextPresent(std::string* detail) {
  const char* service = std::getenv("XPC_SERVICE_NAME");
  if (service == nullptr || service[0] == '\0') {
    if (detail != nullptr) *detail = "the XPC service context marker is absent";
    return false;
  }
  struct rlimit cpu_bounds {};
  if (getrlimit(RLIMIT_CPU, &cpu_bounds) != 0) {
    if (detail != nullptr) *detail = "the CPU bound cannot be read";
    return false;
  }
  if (cpu_bounds.rlim_cur == RLIM_INFINITY ||
      cpu_bounds.rlim_max == RLIM_INFINITY) {
    if (detail != nullptr) *detail = "the supervised CPU bound is missing";
    return false;
  }
  struct rlimit file_bounds {};
  if (getrlimit(RLIMIT_FSIZE, &file_bounds) != 0) {
    if (detail != nullptr) *detail = "the file bound cannot be read";
    return false;
  }
  if (file_bounds.rlim_cur == RLIM_INFINITY ||
      file_bounds.rlim_max == RLIM_INFINITY) {
    if (detail != nullptr) *detail = "the supervised file bound is missing";
    return false;
  }
  return true;
}

JobResult RunMacOSJobBackend(const JobRequest& request) {
  std::string supervision_detail;
  if (!SupervisedXPCContextPresent(&supervision_detail)) {
    return JobResult{lestang::worker::kExitSandboxUnavailable, "sandbox_supervision_unverified",
                     supervision_detail +
                         "; the macOS backend only runs jobs launched by a "
                         "supervised XPC service"};
  }
  // The measured capability gates of ADR 0013: the App Sandbox container and
  // the PowerBox document scope for the filesystem, the absent network
  // entitlement of the documents service for the network, the trampoline
  // bounds for the CPU, the supervisor footprint ceiling for the memory and
  // the supervised process tree for the per-job process limit.
  lestang::worker::SandboxBackendCapabilities capabilities;
  capabilities.filesystem_isolation = true;
  capabilities.network_isolation = true;
  capabilities.cpu_limit = true;
  capabilities.memory_limit = true;
  capabilities.process_limit = true;
  JobResult refusal;
  if (!lestang::worker::AuthorizeJobBackend(
          request, lestang::worker::SandboxBackend::kMacOSAppSandbox,
          capabilities, &refusal)) {
    return refusal;
  }
  if (!lestang::worker::HasJobCallbackHandler(request.role)) {
    return JobResult{lestang::worker::kExitSandboxUnavailable, "role_handler_unavailable",
                     "no native handler is registered for this role"};
  }
  return lestang::worker::RunJobCallback(request);
}

// Registration happens during static initialization, like the Linux backend.
// Without a registered adapter RunJob stays fail-closed.
[[maybe_unused]] const bool g_macos_backend_registered =
    lestang::worker::RegisterJobBackend(
        lestang::worker::SandboxBackend::kMacOSAppSandbox, RunMacOSJobBackend);

// Lot 596: the render role handler activation, citing the physical render
// evidence of lot 594. The handler only runs beneath the supervised backend
// adapter: an unsupervised binary answers sandbox_supervision_unverified
// before any handler is consulted, and the pinned pdfium keeps running only
// inside the sandboxed helper. OCR, image and the network production route
// stay refused until their own validation lots. Lot 597: the channel route
// hands its validated page and dpi parameters through the role params
// string; anything the strict parser refuses never reaches pdfium.
JobResult RunRenderJobCallback(const JobRequest& request) {
  RenderJobParams render_params;
  // Empty params keep the lot 596 defaults; only a present string that the
  // strict parser refuses answers invalid_params.
  if (!request.role_params.empty() &&
      !ParseRenderJobParams(request.role_params, &render_params)) {
    return JobResult{lestang::worker::kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted render request"};
  }
  // Lot 599: the opening secret of the document walks the params of the
  // core, the role params JSON never carries it.
  render_params.password = request.password;
  JobResult outcome;
  const int render_exit = RenderPdfPageToBitmap(
      request.input_path, request.output_path, render_params, &outcome);
  if (render_exit != 0 && outcome.error_code.empty()) {
    return JobResult{lestang::worker::kExitJobCallbackFailed, "render_failed",
                     "the render handler refused the job"};
  }
  return outcome;
}

// The one activated role handler of the macOS backend registers during
// static initialization, like the backend adapter itself.
[[maybe_unused]] const bool g_render_handler_registered =
    lestang::worker::RegisterJobCallbackHandler(
        lestang::sandbox::WorkerRole::kRender, RunRenderJobCallback);

// Lot 600: the read role handler activation, the structure sibling of
// the render handler. The handler only runs beneath the supervised
// backend adapter, reads the outline, the links, the page text or the
// search hits of the document through the same pinned pdfium, and never
// touches a page bitmap: the render parser keeps refusing a kind key and
// the read parser accepts a page for the text kind and a query for the
// search kind alone, so the two roles stay isolated. A locked document
// answers the same honest password refusal as the render route.
JobResult RunReadJobCallback(const JobRequest& request) {
  ReadJobParams read_params;
  // The kind is required: a read job without a named structure is a
  // refusal, never a silent default.
  if (!ParseReadJobParams(request.role_params, &read_params)) {
    return JobResult{lestang::worker::kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted read request"};
  }
  // The opening secret of the document walks the same per-job file of
  // lot 599, the role params JSON never carries it.
  RenderJobParams open_params;
  open_params.password = request.password;
  JobResult outcome;
  const int read_exit = ReadPdfStructure(
      request.input_path, request.output_path, open_params, read_params,
      &outcome);
  if (read_exit != 0 && outcome.error_code.empty()) {
    return JobResult{lestang::worker::kExitJobCallbackFailed, "read_failed",
                     "the read handler refused the job"};
  }
  return outcome;
}

// The read role handler registers beside the render handler during
// static initialization; the other platforms keep the role refused.
[[maybe_unused]] const bool g_read_handler_registered =
    lestang::worker::RegisterJobCallbackHandler(
        lestang::sandbox::WorkerRole::kRead, RunReadJobCallback);

// Lot 606: the image role handler activation, the third native handler
// of the macOS backend. The handler only runs beneath the supervised
// backend adapter, exactly like the render and the read handlers: an
// unsupervised binary answers sandbox_supervision_unverified before any
// handler is consulted. The helper build of this lot owns the stb
// subset of the vendored core ( the capability macros of imgc_codec.cpp
// decide ), so it decodes JPEG, PNG, BMP, GIF, ICO and TGA and encodes
// JPEG and PNG; a WebP, AVIF or JPEG XL input answers the honest
// image_no_codec refusal of the core, the same shape the TIFF read
// already answers, and the HEIC family keeps its royalty refusal. The
// sanitisation rides the pipeline of the core by construction:
// everything the decoder ignores never reaches the answer.
const size_t kImageScanBytes = 64u * 1024u * 1024u;

int ConvertImageFile(const std::string& input_path,
                     const std::string& output_path,
                     const ImageJobParams& image_params,
                     JobResult* outcome) {
  std::string raw;
  if (!ReadWholeFile(input_path, kImageScanBytes, &raw)) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the input image cannot be read inside the "
                           "64 MiB bound"};
    }
    return 4;
  }
  ImgcProbeResult probe{};
  const int probe_rc = imgc_probe(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &probe);
  if (probe_rc == IMGC_ERR_UNSUPPORTED) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_unsupported",
                           "the HEIC family rides the HEVC royalty, the "
                           "core never decodes it"};
    }
    return 4;
  }
  if (probe_rc != IMGC_OK) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the input is not a probeable image"};
    }
    return 4;
  }
  ImgcConvertParams convert{};
  convert.targetFormat = image_params.target_format;
  convert.quality = image_params.quality;
  convert.maxSide = image_params.max_side;
  convert.keepIcc = 1;
  int encoded_len = 0;
  const int plan_rc = imgc_convert(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &convert, nullptr, 0, &encoded_len);
  if (plan_rc < 0 || encoded_len <= 0) {
    const char* detail = imgc_last_error();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           plan_rc == IMGC_ERR_NO_CODEC
                               ? "image_no_codec"
                               : "image_failed",
                           std::string("the image core refused the job: ") +
                               (detail == nullptr ? "" : detail)};
    }
    return 4;
  }
  std::vector<unsigned char> encoded(static_cast<size_t>(encoded_len));
  const int convert_rc = imgc_convert(
      reinterpret_cast<const unsigned char*>(raw.data()),
      static_cast<int>(raw.size()), &convert, encoded.data(),
      static_cast<int>(encoded.size()), &encoded_len);
  if (convert_rc != IMGC_OK) {
    const char* detail = imgc_last_error();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           std::string("the image core refused the encode: ") +
                               (detail == nullptr ? "" : detail)};
    }
    return 4;
  }
  std::ofstream output(output_path, std::ios::binary);
  output.write(reinterpret_cast<const char*>(encoded.data()),
               static_cast<std::streamsize>(encoded.size()));
  if (!output.good()) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "image_failed",
                           "the converted image cannot be written"};
    }
    return 4;
  }
  if (outcome != nullptr) {
    char message_line[160];
    const int message_written = std::snprintf(
        message_line, sizeof(message_line),
        "converted the image to %s, %dx%d pixels, %d bytes",
        image_params.target_format == 2 ? "png" : "jpeg", probe.width,
        probe.height, encoded_len);
    *outcome = JobResult{0, "",
                         std::string(message_line,
                                     static_cast<size_t>(message_written))};
  }
  return 0;
}

JobResult RunImageJobCallback(const JobRequest& request) {
  ImageJobParams image_params;
  // Empty params keep the jpeg defaults of the import ask; only a
  // present string that the strict parser refuses answers
  // invalid_params.
  if (!request.role_params.empty() &&
      !ParseImageJobParams(request.role_params, &image_params)) {
    return JobResult{lestang::worker::kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted image request"};
  }
  JobResult outcome;
  const int image_exit = ConvertImageFile(
      request.input_path, request.output_path, image_params, &outcome);
  if (image_exit != 0 && outcome.error_code.empty()) {
    return JobResult{lestang::worker::kExitJobCallbackFailed, "image_failed",
                     "the image handler refused the job"};
  }
  return outcome;
}

// The image role handler registers beside the render and the read
// handlers during static initialization; the other platforms keep the
// role refused.
[[maybe_unused]] const bool g_image_handler_registered =
    lestang::worker::RegisterJobCallbackHandler(
        lestang::sandbox::WorkerRole::kImage, RunImageJobCallback);
#endif

}  // namespace

int main(int argc, char** argv) {
#if defined(__APPLE__)
  if (argc == 2 && std::string(argv[1]) == "--xpc-self-test") {
    return RunXPCSelfTest();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-process-probe") {
    return RunXPCProcessProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-probe") {
    return RunXPCNetworkProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-external-probe") {
    return RunXPCExternalNetworkProbe();
  }
  if (argc >= 2 && std::string(argv[1]) == "--apply-limits") {
    return RunXPCApplyLimits(argc, argv);
  }
  if (argc >= 4 && std::string(argv[1]) == "--xpc-resource-probe") {
    return RunXPCResourceProbe(argc, argv);
  }
  if (argc >= 8 && std::string(argv[1]) == "--xpc-pdf-render") {
    return RunXPCPdfRender(argc, argv);
  }
#endif
#if !defined(__APPLE__)
  // Fail closed on the other platforms: the pinned pdfium of the macOS
  // documents service has no sibling here yet, so the render command line
  // refuses instead of falling back to any in-process implementation.
  if (argc >= 2 && std::string(argv[1]) == "--xpc-pdf-render") {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                 "\"error\":\"pdfium_backend_unavailable\"}\n");
    return 2;
  }
#endif

  if (argc == 2 && std::string(argv[1]) == "--self-test") {
    const uint8_t input[] = { 'a', 'b', 'c' };
    const uint8_t expected[16] = {
        0x90, 0x01, 0x50, 0x98, 0x3c, 0xd2, 0x4f, 0xb0,
        0xd6, 0x96, 0x3f, 0x7d, 0x28, 0xe1, 0x7f, 0x72};
    uint8_t digest[16]{};
    const int rc = pdfc_md5(input, sizeof(input), digest);
    const bool md5_ok = rc == 0 &&
                        std::memcmp(digest, expected, sizeof(expected)) == 0;

    std::int64_t parsed = -1;
    const bool cli_zero = ParseNonNegative("0", &parsed) && parsed == 0;
    const bool cli_positive =
        ParseNonNegative("1048576", &parsed) && parsed == 1048576;
    const bool cli_negative_refused = !ParseNonNegative("-1", &parsed);
    const bool cli_trailing_refused = !ParseNonNegative("12x", &parsed);
    const bool cli_empty_refused = !ParseNonNegative("", &parsed);
    const bool cli_overflow_refused =
        !ParseNonNegative("999999999999999999999999", &parsed);
    const bool cli_ok = cli_zero && cli_positive && cli_negative_refused &&
                        cli_trailing_refused && cli_empty_refused &&
                        cli_overflow_refused;

    JobRequest self_test_request;
    self_test_request.job_id = "self-test";
    self_test_request.role = lestang::sandbox::WorkerRole::kNetwork;
    self_test_request.input_path = "/tmp/lestang-self-test-input";
    self_test_request.output_path = "/tmp/lestang-self-test-output";
    self_test_request.limits.memory_mib = 1024;
    self_test_request.limits.cpu_seconds = 1;
    self_test_request.limits.max_input_bytes = 0;
    self_test_request.limits.max_processes = 1;
    self_test_request.limits.wall_clock_seconds = 1;
    self_test_request.limits.max_output_bytes = 1024;
    self_test_request.total_ram_mib = 8192;
    std::string validation_error;
    const bool valid_limits = lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.cpu_seconds = -1;
    const bool negative_cpu_refused = !lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.cpu_seconds = 1;
    self_test_request.limits.wall_clock_seconds = -1;
    const bool negative_wall_clock_refused =
        !lestang::worker::ValidateJobRequest(self_test_request,
                                             &validation_error);
    self_test_request.limits.wall_clock_seconds = 1;
    self_test_request.limits.max_output_bytes = -1;
    const bool negative_output_refused = !lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.max_output_bytes = 1024;

    JobRequest invalid_limits = self_test_request;
    invalid_limits.limits.max_input_bytes = -1;
    const bool negative_input_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.max_processes = -1;
    const bool negative_process_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.memory_mib = 63;
    const bool low_memory_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.memory_mib = 65537;
    const bool high_memory_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.total_ram_mib = -1;
    const bool negative_ram_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);

    const bool limits_ok = valid_limits && negative_cpu_refused &&
                           negative_wall_clock_refused &&
                           negative_output_refused && negative_input_refused &&
                           negative_process_refused && low_memory_refused &&
                           high_memory_refused && negative_ram_refused;

    JobRequest network_request = self_test_request;
    network_request.job_id = "self-test-network";
    network_request.role = lestang::sandbox::WorkerRole::kNetwork;
    network_request.input_path = "lestang_worker_self_test_input.bin";
    network_request.output_path = "lestang_worker_self_test_output.bin";
    network_request.limits.max_input_bytes = 3;
    network_request.limits.max_output_bytes = 64;
    {
      std::ofstream input_file(network_request.input_path, std::ios::binary);
      input_file.write("abc", 3);
      input_file.close();
    }
    const JobResult network_result =
        lestang::worker::RunJobCallback(network_request);
    std::string network_digest;
    {
      std::ifstream output(network_request.output_path, std::ios::binary);
      char buffer[64]{};
      output.read(buffer, static_cast<std::streamsize>(sizeof(buffer)));
      if (output.gcount() == static_cast<std::streamsize>(sizeof(buffer))) {
        network_digest.assign(buffer, sizeof(buffer));
      }
    }
    std::remove(network_request.input_path.c_str());
    std::remove(network_request.output_path.c_str());
    const bool network_ok =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kNetwork) &&
        network_result.exit_code == 0 &&
        network_digest ==
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";

#if defined(__APPLE__)
    // Lot 596: the render handler is the one activated role handler of the
    // macOS backend. The standalone self-test binary carries no embedded
    // pdfium, so the activated handler answers its honest library refusal
    // instead of rendering; OCR stays absent, the image
    // handler of lot 606 walks its own pin below.
    const bool render_handler_registered =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRender);
    self_test_request.role = lestang::sandbox::WorkerRole::kRender;
    const JobResult render_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool render_fail_closed =
        render_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        render_refusal.error_code == "pdfium_unavailable";
    const bool hostile_handlers_absent =
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kOcr);
    self_test_request.role = lestang::sandbox::WorkerRole::kOcr;
    const JobResult callback_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool callback_fail_closed =
        callback_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        callback_refusal.error_code == "role_handler_unavailable";
    // Lot 600: the read handler is the second activated role handler
    // of the macOS backend. The standalone self-test binary carries no
    // embedded pdfium, so the handler answers the same honest library
    // refusal as the render handler, through its own kind params.
    const bool read_handler_registered =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRead);
    self_test_request.role = lestang::sandbox::WorkerRole::kRead;
    self_test_request.role_params = "{\"kind\":\"outline\"}";
    const JobResult read_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool read_fail_closed =
        read_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        read_refusal.error_code == "pdfium_unavailable";
    self_test_request.role_params = "";
    // Lot 606: the image handler is the third activated role handler of
    // the macOS backend. The standalone self-test binary links the
    // vendored image core, but the handler still refuses honestly
    // here: the self-test job names no readable input image, so the
    // read of the input answers the honest image refusal.
    const bool image_handler_registered =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kImage);
    JobRequest image_self_test_request = self_test_request;
    image_self_test_request.role = lestang::sandbox::WorkerRole::kImage;
    image_self_test_request.role_params = "{\"format\":\"jpeg\"}";
    image_self_test_request.input_path =
        "/tmp/lestang-self-test-image-absent";
    const JobResult image_refusal =
        lestang::worker::RunJobCallback(image_self_test_request);
    const bool image_fail_closed =
        image_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        image_refusal.error_code == "image_failed";
    const bool callbacks_ok = render_handler_registered &&
                              render_fail_closed &&
                              hostile_handlers_absent && callback_fail_closed &&
                              read_handler_registered && read_fail_closed &&
                              image_handler_registered && image_fail_closed;
    // Lot 606: the vendored image core rides the standalone binary of
    // the macOS self-test with the stb subset of the helper build: the
    // synthetic pixels walk the encode, the probe and the convert of
    // the real core, and a WebP header answers the honest no_codec
    // refusal of the capability macros, so the parity with the smoke
    // of the image_convert module stays pinned.
    ImgcConvertParams encode_params{};
    encode_params.targetFormat = 2;  // png
    encode_params.quality = 90;
    int png_len = 0;
    std::vector<unsigned char> rgb(static_cast<size_t>(16 * 12 * 3), 0);
    for (int y = 0; y < 12; ++y) {
      for (int x = 0; x < 16; ++x) {
        const size_t at = (static_cast<size_t>(y) * 16 + x) * 3;
        rgb[at] = static_cast<unsigned char>(x * 16);
        rgb[at + 1] = static_cast<unsigned char>(y * 21);
        rgb[at + 2] = 0x80;
      }
    }
    int encode_rc = imgc_encode_rgb(rgb.data(), 16, 12, 16 * 3,
                                   &encode_params, nullptr, 0, &png_len);
    if (encode_rc > 0) png_len = encode_rc;
    std::vector<unsigned char> png_bytes;
    if (png_len > 0) {
      png_bytes.resize(static_cast<size_t>(png_len));
      encode_rc = imgc_encode_rgb(rgb.data(), 16, 12, 16 * 3,
                                  &encode_params, png_bytes.data(),
                                  static_cast<int>(png_bytes.size()),
                                  &png_len);
    }
    ImgcProbeResult png_probe{};
    const bool png_probe_ok =
        encode_rc == IMGC_OK && !png_bytes.empty() &&
        imgc_probe(png_bytes.data(), static_cast<int>(png_bytes.size()),
                   &png_probe) == IMGC_OK &&
        png_probe.format == 2 && png_probe.width == 16 &&
        png_probe.height == 12;
    ImgcConvertParams jpeg_params{};
    jpeg_params.targetFormat = 1;  // jpeg
    jpeg_params.quality = 90;
    int jpeg_len = 0;
    int jpeg_rc = imgc_convert(png_bytes.data(),
                               static_cast<int>(png_bytes.size()),
                               &jpeg_params, nullptr, 0, &jpeg_len);
    if (jpeg_rc > 0) jpeg_len = jpeg_rc;
    std::vector<unsigned char> jpeg_bytes;
    if (jpeg_len > 0) {
      jpeg_bytes.resize(static_cast<size_t>(jpeg_len));
      jpeg_rc = imgc_convert(png_bytes.data(),
                             static_cast<int>(png_bytes.size()),
                             &jpeg_params, jpeg_bytes.data(),
                             static_cast<int>(jpeg_bytes.size()),
                             &jpeg_len);
    }
    const bool jpeg_convert_ok =
        jpeg_rc == IMGC_OK && jpeg_bytes.size() >= 3 &&
        jpeg_bytes[0] == 0xFF && jpeg_bytes[1] == 0xD8 &&
        jpeg_bytes[2] == 0xFF;
    const unsigned char webp_header[] = {
        'R', 'I', 'F', 'F', 0, 0, 0, 0, 'W', 'E', 'B', 'P',
        'V', 'P', '8', ' '};
    int webp_len = 0;
    const bool webp_no_codec_ok =
        imgc_convert(webp_header,
                     static_cast<int>(sizeof(webp_header)), &jpeg_params,
                     nullptr, 0, &webp_len) == IMGC_ERR_NO_CODEC;
    const bool image_scan_ok =
        png_probe_ok && jpeg_convert_ok && webp_no_codec_ok;
#else
    const bool hostile_handlers_absent =
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRender) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kOcr) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kImage) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRead);
    self_test_request.role = lestang::sandbox::WorkerRole::kRender;
    const JobResult callback_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool callback_fail_closed =
        callback_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        callback_refusal.error_code == "role_handler_unavailable";
    const bool callbacks_ok = hostile_handlers_absent && callback_fail_closed;
    const bool image_scan_ok = true;
#endif
    // Lot 597: the strict role params parser answers its accepted and
    // refused shapes on every platform; the empty defaults keep the lot
    // 596 render behavior and the channel route validates the same
    // ranges before the job is scheduled. Lot 598: the annotations flag
    // rides the same parser and its shapes walk the same self-test.
    RenderJobParams accepted_params;
    const bool params_defaults_ok =
        ParseRenderJobParams("{}", &accepted_params) &&
        accepted_params.page == 1 && accepted_params.dpi == 150;
    const bool params_full_ok =
        ParseRenderJobParams("{\"page\":3,\"dpi\":200}", &accepted_params) &&
        accepted_params.page == 3 && accepted_params.dpi == 200;
    const bool params_order_ok =
        ParseRenderJobParams("{\"dpi\":72,\"page\":2}", &accepted_params) &&
        accepted_params.page == 2 && accepted_params.dpi == 72;
    const bool params_refused =
        !ParseRenderJobParams("{\"page\":0}", &accepted_params) &&
        !ParseRenderJobParams("{\"dpi\":9}", &accepted_params) &&
        !ParseRenderJobParams("{\"page\":1,\"dpi\":150,\"extra\":1}",
                              &accepted_params) &&
        !ParseRenderJobParams("not json", &accepted_params) &&
        !ParseRenderJobParams("{\"page\":1.5}", &accepted_params);
    // Lot 598: the annotations flag rides the same strict parser: the two
    // literals are accepted in any order beside the numbers, a duplicate,
    // a number or any other spelling is a refusal.
    const bool params_annot_true_ok =
        ParseRenderJobParams("{\"page\":2,\"annotations\":true}",
                             &accepted_params) &&
        accepted_params.page == 2 && accepted_params.annotations;
    const bool params_annot_false_ok =
        ParseRenderJobParams("{\"annotations\":false}", &accepted_params) &&
        !accepted_params.annotations;
    const bool params_annot_refused =
        !ParseRenderJobParams("{\"annotations\":yes}", &accepted_params) &&
        !ParseRenderJobParams("{\"annotations\":1}", &accepted_params) &&
        !ParseRenderJobParams(
            "{\"annotations\":true,\"annotations\":false}", &accepted_params);
    // Lot 599: the opening secret never rides the role params JSON, the
    // strict parser keeps refusing a password key.
    const bool params_password_refused =
        !ParseRenderJobParams("{\"password\":\"secret\"}", &accepted_params);
    // Lot 609: the crop of the visible area rides the same strict parser
    // ( ADR 0017 ): four display-point numbers, the decimals the scalar
    // keys still refuse ride the crop alone, a duplicate, a negative, an
    // oversized number, a fifth number or a missing bracket is a refusal.
    const bool params_crop_ok =
        ParseRenderJobParams(
            "{\"page\":2,\"crop\":[10.5,20.25,300.0,144.75]}",
            &accepted_params) &&
        accepted_params.page == 2 && accepted_params.has_crop &&
        accepted_params.crop[0] == 10.5 &&
        accepted_params.crop[1] == 20.25 &&
        accepted_params.crop[2] == 300.0 &&
        accepted_params.crop[3] == 144.75;
    const bool params_crop_plain_ok =
        ParseRenderJobParams("{\"crop\":[0,0,595,842]}", &accepted_params) &&
        accepted_params.has_crop && accepted_params.crop[0] == 0 &&
        accepted_params.crop[2] == 595;
    const bool params_crop_refused =
        !ParseRenderJobParams("{\"crop\":[10.5,20,300]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[1,2,3,4,5]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[-1,2,3,4]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[1,2,3,10000001]}",
                              &accepted_params) &&
        !ParseRenderJobParams(
            "{\"crop\":[1,2,3,4],\"crop\":[5,6,7,8]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":[1,2,3.]}", &accepted_params) &&
        !ParseRenderJobParams("{\"crop\":\"1,2,3,4\"}", &accepted_params);
    const bool render_params_ok =
        params_defaults_ok && params_full_ok && params_order_ok &&
        params_refused && params_annot_true_ok && params_annot_false_ok &&
        params_annot_refused && params_password_refused && params_crop_ok &&
        params_crop_plain_ok && params_crop_refused;
    // Lot 600: the strict read params parser answers its accepted and
    // refused shapes on every platform: one kind string alone, the
    // accepted kinds ( the text kind names its page since lot 601 ),
    // anything else is a refusal.
    ReadJobParams accepted_read_params;
    const bool read_params_outline_ok =
        ParseReadJobParams("{\"kind\":\"outline\"}", &accepted_read_params) &&
        accepted_read_params.kind == "outline";
    const bool read_params_links_ok =
        ParseReadJobParams("{\"kind\":\"links\"}", &accepted_read_params) &&
        accepted_read_params.kind == "links";
    // Lot 601: the text kind names its page, the strict integer of the
    // render parser.
    const bool read_params_text_ok =
        ParseReadJobParams("{\"kind\":\"text\",\"page\":5}",
                           &accepted_read_params) &&
        accepted_read_params.kind == "text" &&
        accepted_read_params.page == 5;
    // Lot 602: the search kind names its query, one strict string of
    // the password bound.
    const bool read_params_search_ok =
        ParseReadJobParams("{\"kind\":\"search\",\"query\":\"abc\"}",
                           &accepted_read_params) &&
        accepted_read_params.kind == "search" &&
        accepted_read_params.query == "abc";
    // Lot 603: the docinfo kind names the trust scan, no page and no
    // query rides it.
    const bool read_params_docinfo_ok =
        ParseReadJobParams("{\"kind\":\"docinfo\"}", &accepted_read_params) &&
        accepted_read_params.kind == "docinfo";
    // Lot 605: the signatures kind names the signature read, the
    // trusted fingerprints ride it alone: a strict array of at most 64
    // lowercase hex strings of 64 characters, the empty array names
    // the ask without a trust list.
    const bool read_params_signatures_ok =
        ParseReadJobParams("{\"kind\":\"signatures\"}",
                           &accepted_read_params) &&
        accepted_read_params.kind == "signatures" &&
        accepted_read_params.trusted.empty() &&
        ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde\"]}",
            &accepted_read_params) &&
        accepted_read_params.trusted.size() == 1 &&
        accepted_read_params.trusted[0] == "198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde";
    // Lot 611: the pages kind names the open ask alone, the page,
    // the query and the trusted list keep refusing it.
    const bool read_params_pages_ok =
        ParseReadJobParams("{\"kind\":\"pages\"}", &accepted_read_params) &&
        accepted_read_params.kind == "pages";
    std::string trusted_65_json = "[";
    for (int ti = 0; ti < 65; ++ti) {
      if (ti > 0) trusted_65_json += ",";
      trusted_65_json += "\"198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde\"";
    }
    trusted_65_json += "]";
    const bool read_params_refused =
        !ParseReadJobParams("{}", &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\"}", &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\",\"page\":0}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\",\"page\":\"5\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"text\",\"page\":5.5}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"text\",\"page\":5,\"page\":6}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"text\",\"page\":5,\"dpi\":150}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"docinfo\",\"page\":2}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"docinfo\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"kind\":\"links\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":1}", &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"page\":2}",
                            &accepted_read_params) &&
        // Lot 602: the search kind refuses every shape but its own
        // strict query string.
        !ParseReadJobParams("{\"kind\":\"search\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"search\",\"query\":\"\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"search\",\"query\":\"" +
                std::string(1025, 'a') + "\"}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"search\",\"query\":5}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"search\",\"query\":\"a\\b\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"search\",\"query\":\"a\",\"query\":\"b\"}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"search\",\"query\":\"a\",\"page\":2}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"text\",\"page\":5,\"query\":\"a\"}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        // Lot 605: the signatures kind refuses the keys of the other
        // reads, the trusted list stays the strict hex of the
        // signatures kind alone.
        !ParseReadJobParams("{\"kind\":\"signatures\",\"page\":2}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"signatures\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":\"" +
                std::string(64, 'a') + "\"}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"abc\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"" +
                std::string(63, 'a') + "\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"" +
                std::string(65, 'a') + "\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[\"" +
                std::string(64, 'A') + "\"]}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":" + trusted_65_json +
                "}",
            &accepted_read_params) &&
        !ParseReadJobParams(
            "{\"kind\":\"signatures\",\"trusted\":[],\"trusted\":[]}",
            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"docinfo\",\"trusted\":[]}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"outline\",\"trusted\":[]}",
                            &accepted_read_params) &&
        // Lot 611: the pages kind refuses the keys of the other
        // reads, the open ask names its kind alone.
        !ParseReadJobParams("{\"kind\":\"pages\",\"page\":2}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"pages\",\"query\":\"a\"}",
                            &accepted_read_params) &&
        !ParseReadJobParams("{\"kind\":\"pages\",\"trusted\":[]}",
                            &accepted_read_params) &&
        !ParseReadJobParams("not json", &accepted_read_params);
    // The render parser never accepts a kind key and the read parser
    // accepts a page for the text kind and a query for the search kind
    // alone: the roles stay isolated.
    const bool read_params_isolated =
        !ParseRenderJobParams("{\"kind\":\"outline\"}", &accepted_params) &&
        !ParseReadJobParams("{\"page\":2}", &accepted_read_params) &&
        !ParseReadJobParams("{\"query\":\"a\"}", &accepted_read_params);
    // Lot 602: the search fold twins the Dart fold of the reader domain
    // ( text_search.dart ) on every platform: the accents fold to their
    // base letters, the case folds, the whitespace runs collapse, a
    // hit walks back to the exact code units, the merged rects keep
    // the bands of the characters.
    const FoldedText folded_heritage =
        FoldForSearch(Utf8ToUnits("H\xC3\xA9" "ritage"));
    bool search_fold_heritage_ok = folded_heritage.text.size() == 8;
    const unsigned int heritage_units[8] = {'h', 'e', 'r', 'i',
                                            't', 'a', 'g', 'e'};
    for (size_t hu = 0; hu < folded_heritage.text.size() && hu < 8; ++hu) {
      if (folded_heritage.text[hu] != heritage_units[hu]) {
        search_fold_heritage_ok = false;
      }
    }
    bool search_fold_map_ok = true;
    for (size_t hm = 0; hm < folded_heritage.map.size(); ++hm) {
      if (folded_heritage.map[hm] != static_cast<int>(hm)) {
        search_fold_map_ok = false;
      }
    }
    const FoldedText folded_probe_page =
        FoldForSearch(Utf8ToUnits("Lestang probe text.  A second "
                                  "Lestang line."));
    const FoldedText folded_probe_query =
        FoldForSearch(Utf8ToUnits(" Lestang "));
    const std::vector<SearchHitRange> probe_hits =
        FindHits(folded_probe_page, folded_probe_query);
    const bool search_find_ok = probe_hits.size() == 2 &&
                                probe_hits[0].start == 0 &&
                                probe_hits[0].length == 7 &&
                                probe_hits[1].start == 30 &&
                                probe_hits[1].length == 7;
    std::vector<SearchRect> probe_rects;
    probe_rects.push_back(SearchRect{0.0, 700.0, 10.0, 710.0});
    probe_rects.push_back(SearchRect{11.0, 700.0, 20.0, 710.0});
    probe_rects.push_back(SearchRect{30.0, 650.0, 40.0, 660.0});
    const std::vector<SearchRect> probe_merged = MergeRects(probe_rects);
    const bool search_merge_ok = probe_merged.size() == 2 &&
                                 probe_merged[0].left == 30.0 &&
                                 probe_merged[0].right == 40.0 &&
                                 probe_merged[1].left == 0.0 &&
                                 probe_merged[1].right == 20.0 &&
                                 probe_merged[1].top == 700.0 &&
                                 probe_merged[1].bottom == 710.0;
    const bool search_helpers_ok = search_fold_heritage_ok &&
                                  search_fold_map_ok && search_find_ok &&
                                  search_merge_ok;
    const bool read_params_ok = read_params_outline_ok &&
                                read_params_links_ok &&
                                read_params_text_ok &&
                                read_params_search_ok &&
                                read_params_docinfo_ok &&
                                read_params_signatures_ok &&
                                read_params_pages_ok &&
                                read_params_refused && read_params_isolated &&
                                search_helpers_ok;
    // Lot 606: the strict image params parser answers its accepted and
    // refused shapes on every platform: the defaults keep the jpeg of
    // the import ask, the quality and the maxSide ride their pinned
    // ranges, and the service validates the same shapes before the job
    // is scheduled.
    ImageJobParams accepted_image_params;
    const bool image_params_defaults_ok =
        ParseImageJobParams("{}", &accepted_image_params) &&
        accepted_image_params.target_format == 1 &&
        accepted_image_params.quality == 90 &&
        accepted_image_params.max_side == 0;
    const bool image_params_full_ok =
        ParseImageJobParams(
            "{\"format\":\"png\",\"quality\":75,\"maxSide\":1024}",
            &accepted_image_params) &&
        accepted_image_params.target_format == 2 &&
        accepted_image_params.quality == 75 &&
        accepted_image_params.max_side == 1024;
    const bool image_params_order_ok =
        ParseImageJobParams("{\"maxSide\":512,\"format\":\"jpeg\"}",
                            &accepted_image_params) &&
        accepted_image_params.target_format == 1 &&
        accepted_image_params.max_side == 512;
    const bool image_params_refused =
        !ParseImageJobParams("{\"format\":\"webp\"}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"quality\":0}", &accepted_image_params) &&
        !ParseImageJobParams("{\"quality\":101}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"maxSide\":10001}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"format\":\"jpeg\",\"extra\":1}",
                             &accepted_image_params) &&
        !ParseImageJobParams("not json", &accepted_image_params) &&
        !ParseImageJobParams("{\"format\":\"jpeg\",\"format\":\"png\"}",
                             &accepted_image_params) &&
        !ParseImageJobParams("{\"quality\":1.5}",
                             &accepted_image_params);
    const bool image_params_ok =
        image_params_defaults_ok && image_params_full_ok &&
        image_params_order_ok && image_params_refused;
    // Lot 613: the strict OCR params parser answers its accepted and
    // refused shapes on every platform: the defaults keep page one at
    // 200 DPI, the page and the dpi ride their pinned ranges in any
    // order, and a duplicate, a decimal, a string or an unknown key is
    // a refusal. The ocr parser keeps the roles isolated: the kind of
    // the read, the format, quality and maxSide of the image, the
    // annotations, crop and password of the render refuse it, and the
    // page and dpi it shares with the render stay integers alone.
    OcrJobParams accepted_ocr_params;
    const bool ocr_params_defaults_ok =
        ParseOcrJobParams("{}", &accepted_ocr_params) &&
        accepted_ocr_params.page == 1 && accepted_ocr_params.dpi == 200;
    const bool ocr_params_full_ok =
        ParseOcrJobParams("{\"page\":3,\"dpi\":300}",
                          &accepted_ocr_params) &&
        accepted_ocr_params.page == 3 && accepted_ocr_params.dpi == 300;
    const bool ocr_params_order_ok =
        ParseOcrJobParams("{\"dpi\":72,\"page\":2}",
                          &accepted_ocr_params) &&
        accepted_ocr_params.page == 2 && accepted_ocr_params.dpi == 72;
    const bool ocr_params_refused =
        !ParseOcrJobParams("{\"page\":0}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"page\":10001}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"dpi\":9}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"dpi\":1201}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"page\":1,\"dpi\":150,\"extra\":1}",
                           &accepted_ocr_params) &&
        !ParseOcrJobParams("not json", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"page\":1.5}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"page\":\"2\"}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"page\":1,\"page\":2}",
                           &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"kind\":\"text\"}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"format\":\"png\"}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"quality\":90}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"annotations\":true}",
                           &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"crop\":[0,0,595,842]}",
                           &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"query\":\"a\"}", &accepted_ocr_params) &&
        !ParseOcrJobParams("{\"password\":\"secret\"}",
                           &accepted_ocr_params);
    const bool ocr_params_ok =
        ocr_params_defaults_ok && ocr_params_full_ok &&
        ocr_params_order_ok && ocr_params_refused;
    // Lot 603: the trust scan pins its parity on every platform: the
    // Info fields ( the last dictionary wins, the octal and the hex
    // escapes, the strict UTF-8 pass of the naive producers ), the
    // shared decoder ( the byte order marks, the unmarked UTF-16, the
    // latin1 floor and the WinAnsi glyphs of the C1 slot ), the
    // navigation verdict of the open actions, the skeleton ( the
    // content of a stream dies at its declared boundary, the markers
    // inside never answer ), the inflate export ( a real zlib stream
    // decodes, garbage refuses ), the /Encrypt parse and its report
    // ( the short entries refuse the empty password, the declared /P
    // answers the permissions, the exact key order rides ) and the
    // exact body the channel answers.
    const std::string docinfo_field_raw =
        "1 0 obj << /Title (Old) >> endobj "
        "10 0 obj << /Title (Lestang \\160\\162obe) "
        "/Producer <4C657374616E6720776f726b6572> /Author (\xC3\xA9) >> "
        "endobj";
    const bool docinfo_field_ok =
        InfoFieldText(docinfo_field_raw, "Title") == "Lestang probe" &&
        InfoFieldText(docinfo_field_raw, "Producer") == "Lestang worker" &&
        InfoFieldText(docinfo_field_raw, "Author") == "\xC3\xA9" &&
        InfoFieldText(docinfo_field_raw, "Subject").empty();
    const unsigned char docinfo_bom_be[4] = {0xFE, 0xFF, 0x00, 'L'};
    const unsigned char docinfo_unmarked_le[4] = {'a', 0x00, 'b', 0x00};
    const unsigned char docinfo_latin1_floor[1] = {0xE9};
    const unsigned char docinfo_c1_glyph[1] = {0x80};
    const unsigned char docinfo_utf8_pair[2] = {0xC3, 0xA9};
    const std::vector<unsigned char> docinfo_bom_be_bytes(
        docinfo_bom_be, docinfo_bom_be + 4);
    const std::vector<unsigned char> docinfo_unmarked_le_bytes(
        docinfo_unmarked_le, docinfo_unmarked_le + 4);
    const std::vector<unsigned char> docinfo_latin1_floor_bytes(
        docinfo_latin1_floor, docinfo_latin1_floor + 1);
    const std::vector<unsigned char> docinfo_c1_glyph_bytes(
        docinfo_c1_glyph, docinfo_c1_glyph + 1);
    const std::vector<unsigned char> docinfo_utf8_pair_bytes(
        docinfo_utf8_pair, docinfo_utf8_pair + 2);
    const bool docinfo_decode_ok =
        DecodePdfTextBytes(docinfo_bom_be_bytes) == "L" &&
        DecodePdfTextBytes(docinfo_unmarked_le_bytes) == "ab" &&
        DecodePdfTextBytes(docinfo_latin1_floor_bytes) == "\xC3\xA9" &&
        DecodePdfTextBytes(docinfo_c1_glyph_bytes) == "\xE2\x82\xAC" &&
        DecodePdfTextBytes(docinfo_utf8_pair_bytes) == "\xC3\xA9";
    const std::string docinfo_nav_raw =
        "3 0 obj << /OpenAction [5 0 R /Fit] >> endobj "
        "5 0 obj [/Fit] endobj";
    const std::string docinfo_nav_ref_raw =
        "3 0 obj << /OpenAction 7 0 R >> endobj 7 0 obj [/Fit] endobj";
    const std::string docinfo_nav_launch_raw =
        "<< /OpenAction << /S /Launch >> >>";
    const bool docinfo_nav_ok =
        OpenActionsAreDestinations(docinfo_nav_raw) &&
        OpenActionsAreDestinations(docinfo_nav_ref_raw) &&
        !OpenActionsAreDestinations(docinfo_nav_launch_raw);
    const std::string docinfo_skeleton_raw =
        "1 0 obj << /Length 20 >> stream\n/JS /OpenAction\nendstream tail";
    const bool docinfo_skeleton_ok =
        PdfSkeletonOf(docinfo_skeleton_raw) ==
        "1 0 obj << /Length 20 >> streamtream tail";
    const unsigned char docinfo_zlib_vector[71] = {
        120, 156, 51, 52, 80, 48, 80, 200, 79, 202, 82, 176, 177, 81, 208,
        15, 201, 44, 201, 73, 85, 208, 240, 73, 45, 46, 73, 204, 75, 87,
        40, 40, 202, 79, 74, 213, 84, 208, 15, 40, 202, 79, 41, 77, 78,
        45, 66, 200, 148, 231, 23, 101, 167, 22, 105, 42, 216, 217, 41,
        164, 230, 165, 228, 39, 101, 1, 0, 22, 42, 23, 39};
    uint8_t* docinfo_inflated = nullptr;
    size_t docinfo_inflated_len = 0;
    const bool docinfo_inflate_ok =
        pdfc_inflate(docinfo_zlib_vector, sizeof docinfo_zlib_vector,
                     &docinfo_inflated, &docinfo_inflated_len, 1024) == 0 &&
        docinfo_inflated != nullptr &&
        docinfo_inflated_len == 71 &&
        std::string(reinterpret_cast<const char*>(docinfo_inflated),
                    docinfo_inflated_len) ==
            "10 0 obj << /Title (Lestang probe) /Producer "
            "(Lestang worker) >> endobj";
    pdfc_free(docinfo_inflated);
    uint8_t* docinfo_garbage = nullptr;
    size_t docinfo_garbage_len = 0;
    const unsigned char docinfo_refuse_vector[4] = {1, 2, 3, 4};
    const bool docinfo_inflate_refused =
        pdfc_inflate(docinfo_refuse_vector, sizeof docinfo_refuse_vector,
                     &docinfo_garbage, &docinfo_garbage_len, 1024) == 1;
    pdfc_free(docinfo_garbage);
    const std::string docinfo_encrypt_raw =
        "trailer << /Size 11 /Encrypt << /Filter /Standard /V 2 /R 3 "
        "/Length 128 /P -44 /O <0102> /U <0304> >> /ID [<AABBCCDD>] >>";
    EncryptScanInfo docinfo_encrypt;
    const unsigned char docinfo_id0_want[4] = {0xAA, 0xBB, 0xCC, 0xDD};
    const bool docinfo_encrypt_ok =
        ParseEncryptOf(docinfo_encrypt_raw, std::vector<unsigned char>(),
                       &docinfo_encrypt) &&
        docinfo_encrypt.filter == "Standard" &&
        docinfo_encrypt.v == 2 && docinfo_encrypt.r == 3 &&
        docinfo_encrypt.p == -44 &&
        docinfo_encrypt.length_bytes == 16 &&
        docinfo_encrypt.scheme == 2 &&
        docinfo_encrypt.u.size() == 2 && docinfo_encrypt.o.size() == 2 &&
        docinfo_encrypt.id0.size() == 4 &&
        std::equal(docinfo_encrypt.id0.begin(), docinfo_encrypt.id0.end(),
                   docinfo_id0_want);
    std::string docinfo_crypt_json;
    CryptReportOfJson(docinfo_encrypt_raw, docinfo_encrypt,
                     &docinfo_crypt_json);
    const bool docinfo_report_ok =
        docinfo_encrypt_ok &&
        docinfo_crypt_json ==
            "{\"scheme\":\"rc4_128\",\"labelKey\":\"pdf-crypt-rc4-128\","
            "\"v\":2,\"r\":3,\"p\":-44,\"lengthBits\":128,"
            "\"encryptMetadata\":true,\"cfm\":\"\","
            "\"filter\":\"Standard\",\"certificateLocked\":false,"
            "\"userEmpty\":false,\"userValid\":false,"
            "\"ownerValid\":false,\"permsGranted\":["
            "\"pdf-crypt-p-print\",\"pdf-crypt-p-copy\","
            "\"pdf-crypt-p-fill\",\"pdf-crypt-p-extract\","
            "\"pdf-crypt-p-assemble\",\"pdf-crypt-p-hqprint\"],"
            "\"permsDenied\":[\"pdf-crypt-p-modify\","
            "\"pdf-crypt-p-annot\"],\"signed\":false}";
    // Lot 611: the report of an open walks the SUPPLIED password: the
    // toy dictionary of the scan keeps its refusal verdicts ( a wrong
    // password validates nothing ), the exact key order stays pinned
    // and the empty check keeps its own answer for the free mode.
    std::string docinfo_crypt_password_json;
    const std::string docinfo_report_password("secret");
    CryptReportOfJson(docinfo_encrypt_raw, docinfo_encrypt,
                       &docinfo_crypt_password_json,
                       &docinfo_report_password);
    const bool docinfo_password_report_ok =
        docinfo_crypt_password_json ==
            "{\"scheme\":\"rc4_128\",\"labelKey\":\"pdf-crypt-rc4-128\","
            "\"v\":2,\"r\":3,\"p\":-44,\"lengthBits\":128,"
            "\"encryptMetadata\":true,\"cfm\":\"\","
            "\"filter\":\"Standard\",\"certificateLocked\":false,"
            "\"userEmpty\":false,\"userValid\":false,"
            "\"ownerValid\":false,\"permsGranted\":"
            "[\"pdf-crypt-p-print\",\"pdf-crypt-p-copy\","
            "\"pdf-crypt-p-fill\",\"pdf-crypt-p-extract\","
            "\"pdf-crypt-p-assemble\",\"pdf-crypt-p-hqprint\"],"
            "\"permsDenied\":[\"pdf-crypt-p-modify\","
            "\"pdf-crypt-p-annot\"],\"signed\":false}";
    const std::string docinfo_body_raw =
        "1 0 obj << /Title (Lestang probe) /Producer (Lestang worker) >> "
        "endobj trailer << /Size 11 /Root 1 0 R /Info 10 0 R >>";
    const bool docinfo_body_ok =
        DocInfoJsonBody(docinfo_body_raw, 1) ==
            "{\"title\":\"Lestang probe\",\"author\":\"\","
            "\"subject\":\"\",\"keywords\":\"\",\"creator\":\"\","
            "\"producer\":\"Lestang worker\",\"creationDate\":\"\","
            "\"modDate\":\"\",\"encrypted\":false,"
            "\"javascript\":false,\"openAction\":false,"
            "\"openActionNavigation\":false,\"signature\":false,"
            "\"pageCount\":1,\"crypt\":null}" &&
        DocInfoJsonBody(docinfo_nav_launch_raw, 0) ==
            "{\"title\":\"\",\"author\":\"\",\"subject\":\"\","
            "\"keywords\":\"\",\"creator\":\"\",\"producer\":\"\","
            "\"creationDate\":\"\",\"modDate\":\"\","
            "\"encrypted\":false,\"javascript\":false,"
            "\"openAction\":true,\"openActionNavigation\":false,"
            "\"signature\":false,\"pageCount\":0,\"crypt\":null}";
    // Lot 604: the signature core walks the fixed parity vectors of
    // tools/ci/sig_vector_gen.py, the same bytes the Dart twin test
    // pins: the positive verdict ( the signer, the issuer, the dates,
    // the fingerprint the trust list carries ), and the refusals of a
    // tampered document, a corrupted signature, a broken chain, an
    // expired window, a bundle without certificates, a dictionary that
    // lies about its range, a CMS that lies about its bytes.
    const std::vector<uint8_t> sig_doc = BytesOfHex(
        "4c657374616e67207369676e61747572652070617269747920766563746f7220"
        "3630343a200000000000746865206e61746976652077616c6b20747275737473"
        "206e6f206f6e652e747261696c696e67206279746573206f7574736964652074"
        "68652072616e6765");
    const std::vector<uint8_t> sig_cms = BytesOfHex(
        "3082036d06092a864886f70d010702a082035e3082035a3021020101310f300d"
        "06096086480165030402010500300b06092a864886f70d010701a082023f3082"
        "011c3081c7a003020102020102300d06092a864886f70d01010b050030173115"
        "301306035504030c0c4c657374616e6720526f6f74301e170d32363031303130"
        "30303030305a170d3237303130313030303030305a3017311530130603550403"
        "0c0c4c657374616e67204c656166305c300d06092a864886f70d010101050003"
        "4b0030480241009286155f940e07528f19144800238f81eed0a1bffc2d3695d6"
        "753b1a320cdc5ce880093a7d7547c7d644fb73db25d117e7cc6fa9f4b795c0bd"
        "00e4c3cdc764290203010001300d06092a864886f70d01010b050003410010e3"
        "90f5859487efc090909bff4cd872c4d9cb867a3854d7fd031e33c0eea3f58245"
        "0257de02a0ba78512536ad7da8966677a527736830453beed6e1be40bcda3082"
        "011b3081c6a003020102020101300d06092a864886f70d01010b050030173115"
        "301306035504030c0c4c657374616e6720526f6f74301e170d32363031303130"
        "30303030305a170d3237303130313030303030305a3017311530130603550403"
        "0c0c4c657374616e6720526f6f74305b300d06092a864886f70d010101050003"
        "4a003047024075e2c9ef633279b5daa3039f66488e97aa66ffe23a90187305b8"
        "283f59a0633c9c7a813dab3ab431ca6b9e277cabb2e0c2831e973671fe9bea3b"
        "d87e075bd8db0203010001300d06092a864886f70d01010b05000341001b7b7c"
        "61a6e6c2f9df9b303ab58c327f4ddb749a5c7c4b6216b61c37436d04cffe093d"
        "05d79c1793507645d12c384749351b57e3890540ec717f7457adf0c6a73181f1"
        "3081ee020101301c30173115301306035504030c0c4c657374616e6720526f6f"
        "74020102300d06096086480165030402010500a06b301a06092a864886f70d01"
        "0903310d300b06092a864886f70d010701301c06092a864886f70d010905310f"
        "170d3236303631353132303030305a302f06092a864886f70d01090431220420"
        "843a4123a3bfd2c00d9a79839adbdc7a2c425d817f83086540deac75db5a3f71"
        "300d06092a864886f70d01010b050004401758d678f80168d39e7aea54ef4f9d"
        "29c3d41d7fd611d3238c7f86ebd3260fcba927400f40ce7e88077c76068ebd21"
        "e07abef8b10d1120798dacdc1f6f80fa7a");
    const std::vector<uint8_t> sig_cms_nocerts = BytesOfHex(
        "3082012a06092a864886f70d010702a082011b308201173021020101310f300d"
        "06096086480165030402010500300b06092a864886f70d0107013181f13081ee"
        "020101301c30173115301306035504030c0c4c657374616e6720526f6f740201"
        "02300d06096086480165030402010500a06b301a06092a864886f70d01090331"
        "0d300b06092a864886f70d010701301c06092a864886f70d010905310f170d32"
        "36303631353132303030305a302f06092a864886f70d01090431220420843a41"
        "23a3bfd2c00d9a79839adbdc7a2c425d817f83086540deac75db5a3f71300d06"
        "092a864886f70d01010b050004401758d678f80168d39e7aea54ef4f9d29c3d4"
        "1d7fd611d3238c7f86ebd3260fcba927400f40ce7e88077c76068ebd21e07abe"
        "f8b10d1120798dacdc1f6f80fa7a");
    const std::vector<uint8_t> sig_cms_garbage = BytesOfHex("3082000100");
    const std::vector<int64_t> sig_br = {0, 37, 42, 30};
    const std::vector<int64_t> sig_br_short = {0, 37, 42};
    const std::vector<int64_t> sig_br_lying = {0, 37, 42, 900};
    const std::vector<std::string> sig_trusted = {"198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde"};
    const std::vector<std::string> sig_untrusted;
    const SignatureVerdict sig_positive = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_trusted,
        1782864000);
    const bool sig_positive_ok =
        sig_positive.valid && sig_positive.reason == "ok" &&
        sig_positive.trusted &&
        sig_positive.signer == "CN=Lestang Leaf" &&
        sig_positive.issuer == "CN=Lestang Root" &&
        sig_positive.not_before_iso == "2026-01-01T00:00:00.000Z" &&
        sig_positive.not_after_iso == "2027-01-01T00:00:00.000Z" &&
        sig_positive.signed_at_iso == "2026-06-15T12:00:00.000Z" &&
        sig_positive.fingerprint == "198a4fa1ff5d80c36862291f4be0fbc527c1fa02a449e9d032213553eb93ebde";
    const SignatureVerdict sig_untrusted_verdict = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_untrusted_ok = sig_untrusted_verdict.valid &&
                                  !sig_untrusted_verdict.trusted;
    std::vector<uint8_t> sig_doc_tampered = sig_doc;
    sig_doc_tampered[0] ^= 1;
    const SignatureVerdict sig_digest = SignatureVerifyOf(
        sig_doc_tampered.empty() ? NULL : &sig_doc_tampered[0],
        sig_doc_tampered.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_tampered_ok = !sig_digest.valid &&
                                 sig_digest.reason == "digest";
    std::vector<uint8_t> sig_cms_broken = sig_cms;
    sig_cms_broken[sig_cms_broken.size() - 1] ^= 0xff;
    const SignatureVerdict sig_broken = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_broken.empty() ? NULL : &sig_cms_broken[0],
        sig_cms_broken.size(), sig_untrusted, 1782864000);
    const bool sig_broken_ok = !sig_broken.valid &&
                               sig_broken.reason == "signature";
    /* the chain: the root certificate rides second in the bundle, the
       last byte of its DER walks the signature it left */
    CmsBundle sig_bundle;
    const bool sig_bundle_ok =
        CmsParse(sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(),
                 &sig_bundle) &&
        sig_bundle.certs.size() == 2;
    std::vector<uint8_t> sig_cms_chain = sig_cms;
    if (sig_bundle_ok) {
      const size_t root_at = (size_t)(sig_bundle.certs[1].der -
                                      (sig_cms.empty() ? NULL : &sig_cms[0]));
      sig_cms_chain[root_at + sig_bundle.certs[1].der_len - 1] ^= 0xff;
    }
    const SignatureVerdict sig_chain = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_chain.empty() ? NULL : &sig_cms_chain[0],
        sig_cms_chain.size(), sig_untrusted, 1782864000);
    const bool sig_chain_ok = sig_bundle_ok && !sig_chain.valid &&
                              sig_chain.reason == "chain";
    const SignatureVerdict sig_expired = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1798761601);
    const bool sig_expired_ok = !sig_expired.valid &&
                               sig_expired.reason == "expired";
    const SignatureVerdict sig_nocert = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_nocerts.empty() ? NULL : &sig_cms_nocerts[0],
        sig_cms_nocerts.size(), sig_untrusted, 1782864000);
    const bool sig_nocert_ok = !sig_nocert.valid &&
                               sig_nocert.reason == "no-cert";
    const SignatureVerdict sig_badsig = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br_short,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_badsig_ok = !sig_badsig.valid &&
                               sig_badsig.reason == "bad-sig-dict";
    const SignatureVerdict sig_badcms = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br,
        sig_cms_garbage.empty() ? NULL : &sig_cms_garbage[0],
        sig_cms_garbage.size(), sig_untrusted, 1782864000);
    const bool sig_badcms_ok = !sig_badcms.valid &&
                               sig_badcms.reason == "bad-cms";
    const SignatureVerdict sig_lying = SignatureVerifyOf(
        sig_doc.empty() ? NULL : &sig_doc[0], sig_doc.size(), sig_br_lying,
        sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size(), sig_untrusted,
        1782864000);
    const bool sig_lying_ok = !sig_lying.valid && sig_lying.reason == "error";
    /* Lot 605: the raw walk pins its route on every platform: the mini
       PDF answers its /Sig dictionary, a /ByteRange inside a stream
       stays invisible, a short ByteRange walks on and a walk over its
       dictionary budget answers the honest over-budget refusal. */
    const std::string sig_route_pdf =
        "%PDF-1.4\n1 0 obj\n<< /Type /Sig /ByteRange [0 37 42 30] "
        "/Contents <" +
        HexOf(sig_cms.empty() ? NULL : &sig_cms[0], sig_cms.size()) +
        "> /Reason (probe) >>\nendobj\ntrailer << /Size 2 /Root 1 0 R >>";
    std::vector<RawSigDict> sig_route_dicts;
    const bool sig_route_walk_ok =
        ReadRawSignatures(sig_route_pdf, &sig_route_dicts) ==
            RawSigWalk::kOk &&
        sig_route_dicts.size() == 1 &&
        sig_route_dicts[0].byte_range == sig_br &&
        sig_route_dicts[0].cms == sig_cms;
    const std::string sig_route_stream =
        "%PDF-1.4\n1 0 obj\n<< >>\nstream\n/ByteRange [0 37 42 30] "
        "/Contents <303030303030>\nendstream\nendobj\n";
    std::vector<RawSigDict> sig_stream_dicts;
    const bool sig_route_stream_ok =
        ReadRawSignatures(sig_route_stream, &sig_stream_dicts) ==
            RawSigWalk::kOk &&
        sig_stream_dicts.empty();
    const std::string sig_route_short =
        "%PDF-1.4\n1 0 obj\n<< /Type /Sig /ByteRange [0 37 42] /Contents "
        "<3030> >>\nendobj\n";
    std::vector<RawSigDict> sig_short_dicts;
    const bool sig_route_short_ok =
        ReadRawSignatures(sig_route_short, &sig_short_dicts) ==
            RawSigWalk::kOk &&
        sig_short_dicts.empty();
    std::string sig_route_17 = "%PDF-1.4\n";
    for (int si = 0; si < 17; ++si) {
      sig_route_17 += "1 0 obj\n<< /Type /Sig /ByteRange [0 37 42 30] "
                      "/Contents <303030303030> >>\nendobj\n";
    }
    std::vector<RawSigDict> sig_over_dicts;
    const bool sig_route_over_ok =
        ReadRawSignatures(sig_route_17, &sig_over_dicts) ==
        RawSigWalk::kOverBudget;
    const bool signature_scan_ok =
        sig_positive_ok && sig_untrusted_ok && sig_tampered_ok &&
        sig_broken_ok && sig_chain_ok && sig_expired_ok && sig_nocert_ok &&
        sig_badsig_ok && sig_badcms_ok && sig_lying_ok &&
        sig_route_walk_ok && sig_route_stream_ok && sig_route_short_ok &&
        sig_route_over_ok;
    const bool docinfo_scan_ok =
        docinfo_field_ok && docinfo_decode_ok && docinfo_nav_ok &&
        docinfo_skeleton_ok && docinfo_inflate_ok &&
        docinfo_inflate_refused && docinfo_encrypt_ok && docinfo_report_ok &&
        docinfo_password_report_ok && docinfo_body_ok;
    const bool ok =
        md5_ok && cli_ok && limits_ok && callbacks_ok && network_ok &&
        render_params_ok && read_params_ok && image_params_ok &&
        ocr_params_ok && docinfo_scan_ok && signature_scan_ok &&
        image_scan_ok;
    std::fprintf(stderr,
                 R"json({"event":"worker_self_test","core":"pdf_crypt_md5","cli_limits":%s,"resource_limits":%s,"role_handlers":%s,"role_params":%s,"read_params":%s,"image_params":%s,"ocr_params":%s,"docinfo_scan":%s,"signature_scan":%s,"image_scan":%s,"network_handler":%s,"ok":%s}
)json",
                 cli_ok ? "true" : "false",
                 limits_ok ? "true" : "false",
                 callbacks_ok ? "true" : "false",
                 render_params_ok ? "true" : "false",
                 read_params_ok ? "true" : "false",
                 image_params_ok ? "true" : "false",
                 ocr_params_ok ? "true" : "false",
                 docinfo_scan_ok ? "true" : "false",
                 signature_scan_ok ? "true" : "false",
                 image_scan_ok ? "true" : "false",
                 network_ok ? "true" : "false",
                 ok ? "true" : "false");
    return ok ? 0 : 1;
  }

  JobRequest request;
  std::string result_json_path;
  bool have_role = false;

  // Lot 605: a refusal of the argument walk answers through the
  // structured result file as soon as --result-json is known, so the
  // service reports the honest refusal instead of a bare result_missing.
  // A refusal that fires before the option is parsed keeps the empty
  // default and writes nothing.
  for (int i = 1; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--help" || argument == "-h") {
      PrintUsage();
      return 0;
    }

    const auto next_value = [&]() -> const char* {
      if (i + 1 >= argc) return nullptr;
      return argv[++i];
    };
    const char* value = next_value();
    if (value == nullptr) {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "missing value for command-line option"};
      return EmitRefusal(request, result, result_json_path);
    }

    if (argument == "--job-id") {
      request.job_id = value;
    } else if (argument == "--role") {
      if (!lestang::worker::ParseJobRole(value, &request.role)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "role must be render, read, ocr, image or network"};
        return EmitRefusal(request, result, result_json_path);
      }
      have_role = true;
    } else if (argument == "--build-mode") {
      if (!lestang::worker::ParseBuildMode(
              value, &request.build_mode)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "build_mode must be debug, profile or release"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--total-ram-mib") {
      if (!ParseNonNegative(value, &request.total_ram_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "total_ram_mib must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--result-json") {
      result_json_path = value;
    } else if (argument == "--input") {
      request.input_path = value;
    } else if (argument == "--output") {
      request.output_path = value;
    } else if (argument == "--memory-mib") {
      if (!ParseNonNegative(value, &request.limits.memory_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "memory_mib must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--cpu-seconds") {
      if (!ParseNonNegative(value, &request.limits.cpu_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "cpu_seconds must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-input-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_input_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_input_bytes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-output-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_output_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_output_bytes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--max-processes") {
      if (!ParseNonNegative(value, &request.limits.max_processes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_processes must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--wall-clock-seconds") {
      if (!ParseNonNegative(value, &request.limits.wall_clock_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "wall_clock_seconds must be a non-negative integer"};
        return EmitRefusal(request, result, result_json_path);
      }
    } else if (argument == "--password-file") {
      // Lot 599: the opening secret of the document never rides the
      // command line, the service writes it into the per-job password
      // file and the worker reads it here. A missing file, a failed
      // read or an oversized secret is a refusal; the file leaves with
      // the job directory of the service.
      std::ifstream secret(value, std::ios::binary);
      if (!secret) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file cannot be read"};
        return EmitRefusal(request, result, result_json_path);
      }
      secret.seekg(0, std::ios::end);
      const std::streamoff secret_size = secret.tellg();
      if (secret_size < 0 || secret_size > 1024) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file exceeds the accepted size"};
        return EmitRefusal(request, result, result_json_path);
      }
      secret.seekg(0, std::ios::beg);
      std::string secret_text(static_cast<size_t>(secret_size), '\0');
      secret.read(&secret_text[0], secret_size);
      if (!secret) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file cannot be read"};
        return EmitRefusal(request, result, result_json_path);
      }
      request.password = secret_text;
    } else if (argument == "--role-params") {
      // Lot 597: the validated role params of the channel route ride the
      // command line as a strict JSON object string; the handler refuses
      // anything the portable parser does not accept. Lot 600: the read
      // role carries its kind, the strict parser of the role walks here,
      // so the render parser keeps refusing a kind key. Lot 601: the
      // text kind names its page and the read parser accepts a page for
      // the text kind alone. Lot 602: the search kind names its query
      // and the read parser accepts a query for the search kind alone.
      if (request.role == lestang::sandbox::WorkerRole::kRead) {
        ReadJobParams parsed_read_params;
        if (value[0] != '\0' &&
            !ParseReadJobParams(value, &parsed_read_params)) {
          const JobResult result{
              lestang::worker::kExitInvalidRequest,
              "invalid_request",
              "role params must be a compact JSON object of kind"};
          return EmitRefusal(request, result, result_json_path);
        }
      } else if (request.role == lestang::sandbox::WorkerRole::kImage) {
        // Lot 606: the image role names its format, its quality and
        // its maxSide, the strict parser of the image role walks here,
        // so the render parser keeps refusing a format key.
        ImageJobParams parsed_image_params;
        if (value[0] != '\0' &&
            !ParseImageJobParams(value, &parsed_image_params)) {
          const JobResult result{
              lestang::worker::kExitInvalidRequest,
              "invalid_request",
              "role params must be a compact JSON object of format, "
              "quality and maxSide"};
          return EmitRefusal(request, result, result_json_path);
        }
      } else {
        RenderJobParams parsed_params;
        if (value[0] != '\0' &&
            !ParseRenderJobParams(value, &parsed_params)) {
          const JobResult result{
              lestang::worker::kExitInvalidRequest,
              "invalid_request",
              "role params must be a compact JSON object of page, dpi "
              "and crop"};
          return EmitRefusal(request, result, result_json_path);
        }
      }
      request.role_params = value;
    } else {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "unknown command-line option"};
      return EmitRefusal(request, result, result_json_path);
    }
  }

  if (!have_role) {
    const JobResult result{
        lestang::worker::kExitInvalidRequest,
        "invalid_request",
        "role is required"};
    return EmitRefusal(request, result, result_json_path);
  }

  const JobResult result = lestang::worker::RunJob(request);
  if (result.exit_code == 0) {
    if (!result_json_path.empty() &&
        !WriteResultJson(result_json_path, request, result)) {
      const JobResult write_failure{
          lestang::worker::kExitJobCallbackFailed, "result_write_failed",
          "cannot write the structured worker result"};
      return EmitRefusal(request, write_failure, result_json_path);
    }
    return 0;
  }
  return EmitRefusal(request, result, result_json_path);
}
