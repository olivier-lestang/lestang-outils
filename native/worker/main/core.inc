// Fragment of native/worker/main.cpp: portable worker constants, byte helpers, and UTF conversions.
//
// Textually included inside the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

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
  // A raw crop carries its exact physical scale. has_scale false keeps
  // the integer dpi road of the whole-page thumbnails.
  double scale = 0.0;
  bool has_scale = false;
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
  // the page. Decimals ride this crop and the exact scale above; the
  // other scalar keys keep their strict integer shape.
  double crop[4] = {0.0, 0.0, 0.0, 0.0};
  bool has_crop = false;
};

// Strict parser of the validated role params: a compact JSON object with
// optional "page" (1...10000) and "dpi" (10...1200) integers, an exact
// "scale" (0.01...100), an "annotations" boolean and a "crop" array of
// exactly four display-point numbers, in any order. Decimals are accepted
// for scale and crop alone. Anything else, a duplicate key, a decimal on
// page or dpi, a string or an unknown name is a refusal. The parser is
// portable: the standalone self-test of every platform pins its shapes.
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
  bool have_scale = false;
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
      } else if (key == "scale") {
        // The exact scale of a raw crop is the one scalar that accepts
        // decimals beside the crop. Exponents, a duplicate, a boolean,
        // NaN, an infinity or a value outside 0.01...100 is a refusal.
        if (have_scale) return false;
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
        if (!(value >= 0.01 && value <= 100.0)) return false;
        parsed.scale = value;
        parsed.has_scale = true;
        have_scale = true;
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
  // The exact double scale has meaning only for a raw crop. Whole-page
  // thumbnails keep the integer dpi road and never carry this key alone.
  if (parsed.has_scale && !parsed.has_crop) return false;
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


