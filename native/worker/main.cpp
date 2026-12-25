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
};

// Strict parser of the validated role params: a compact JSON object with
// optional "page" (1...10000) and "dpi" (10...1200) integers and an
// "annotations" boolean, in any order. Anything else, a duplicate key, a
// decimal, a string or an unknown name is a refusal. The parser is
// portable: the standalone self-test of every platform pins its accepted
// and refused shapes.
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
      if (key == "annotations") {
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
// refusing it. The same strictness rides here: a compact JSON
// object, a duplicate key, a decimal, a string or an unknown name is a
// refusal. The portable self-test of every platform pins the accepted
// and refused shapes.
struct ReadJobParams {
  std::string kind;
  int page = 0;
  std::string query;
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
            parsed.kind != "text" && parsed.kind != "search") {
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
  if (width_px > 1600) width_px = 1600;
  if (height_px > 1600) height_px = 1600;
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
  api.render_page_bitmap(bitmap, page, 0, 0, width_px, height_px, 0,
                         render_params.annotations ? 1 : 0);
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
  if (document == nullptr) {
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
  std::string json;
  bool ok = true;
  char count_line[192];
  int written = std::snprintf(
      count_line, sizeof(count_line),
      "{\"event\":\"pdfium_read\",\"ok\":true,\"kind\":\"%s\",\"pages\":%d}\n",
      read_params.kind.c_str(), api.get_page_count(document));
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
  api.close_document(document);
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
    // instead of rendering; OCR and image stay absent.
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
            lestang::sandbox::WorkerRole::kOcr) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kImage);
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
    const bool callbacks_ok = render_handler_registered &&
                              render_fail_closed &&
                              hostile_handlers_absent && callback_fail_closed &&
                              read_handler_registered && read_fail_closed;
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
    const bool render_params_ok =
        params_defaults_ok && params_full_ok && params_order_ok &&
        params_refused && params_annot_true_ok && params_annot_false_ok &&
        params_annot_refused && params_password_refused;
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
        !ParseReadJobParams("{\"kind\":\"docinfo\"}", &accepted_read_params) &&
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
                                read_params_refused && read_params_isolated &&
                                search_helpers_ok;
    const bool ok =
        md5_ok && cli_ok && limits_ok && callbacks_ok && network_ok &&
        render_params_ok && read_params_ok;
    std::fprintf(stderr,
                 R"json({"event":"worker_self_test","core":"pdf_crypt_md5","cli_limits":%s,"resource_limits":%s,"role_handlers":%s,"role_params":%s,"read_params":%s,"network_handler":%s,"ok":%s}
)json",
                 cli_ok ? "true" : "false",
                 limits_ok ? "true" : "false",
                 callbacks_ok ? "true" : "false",
                 render_params_ok ? "true" : "false",
                 read_params_ok ? "true" : "false",
                 network_ok ? "true" : "false",
                 ok ? "true" : "false");
    return ok ? 0 : 1;
  }

  JobRequest request;
  std::string result_json_path;
  bool have_role = false;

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
      return EmitRefusal(request, result);
    }

    if (argument == "--job-id") {
      request.job_id = value;
    } else if (argument == "--role") {
      if (!lestang::worker::ParseJobRole(value, &request.role)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "role must be render, read, ocr, image or network"};
        return EmitRefusal(request, result);
      }
      have_role = true;
    } else if (argument == "--build-mode") {
      if (!lestang::worker::ParseBuildMode(
              value, &request.build_mode)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "build_mode must be debug, profile or release"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--total-ram-mib") {
      if (!ParseNonNegative(value, &request.total_ram_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "total_ram_mib must be a non-negative integer"};
        return EmitRefusal(request, result);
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
        return EmitRefusal(request, result);
      }
    } else if (argument == "--cpu-seconds") {
      if (!ParseNonNegative(value, &request.limits.cpu_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "cpu_seconds must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-input-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_input_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_input_bytes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-output-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_output_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_output_bytes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-processes") {
      if (!ParseNonNegative(value, &request.limits.max_processes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_processes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--wall-clock-seconds") {
      if (!ParseNonNegative(value, &request.limits.wall_clock_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "wall_clock_seconds must be a non-negative integer"};
        return EmitRefusal(request, result);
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
        return EmitRefusal(request, result);
      }
      secret.seekg(0, std::ios::end);
      const std::streamoff secret_size = secret.tellg();
      if (secret_size < 0 || secret_size > 1024) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file exceeds the accepted size"};
        return EmitRefusal(request, result);
      }
      secret.seekg(0, std::ios::beg);
      std::string secret_text(static_cast<size_t>(secret_size), '\0');
      secret.read(&secret_text[0], secret_size);
      if (!secret) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "the password file cannot be read"};
        return EmitRefusal(request, result);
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
          return EmitRefusal(request, result);
        }
      } else {
        RenderJobParams parsed_params;
        if (value[0] != '\0' &&
            !ParseRenderJobParams(value, &parsed_params)) {
          const JobResult result{
              lestang::worker::kExitInvalidRequest,
              "invalid_request",
              "role params must be a compact JSON object of page and dpi"};
          return EmitRefusal(request, result);
        }
      }
      request.role_params = value;
    } else {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "unknown command-line option"};
      return EmitRefusal(request, result);
    }
  }

  if (!have_role) {
    const JobResult result{
        lestang::worker::kExitInvalidRequest,
        "invalid_request",
        "role is required"};
    return EmitRefusal(request, result);
  }

  const JobResult result = lestang::worker::RunJob(request);
  if (result.exit_code == 0) {
    if (!result_json_path.empty() &&
        !WriteResultJson(result_json_path, request, result)) {
      const JobResult write_failure{
          lestang::worker::kExitJobCallbackFailed, "result_write_failed",
          "cannot write the structured worker result"};
      return EmitRefusal(request, write_failure);
    }
    return 0;
  }
  return EmitRefusal(request, result, result_json_path);
}
