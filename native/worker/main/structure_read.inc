// Shared document-read body. The caller owns the PDFium library and document;
// this function never initializes, closes or destroys either one. It is textually
// included after the read parameter, crypt and PDFium API fragments.
// Fragment of native/worker/main.cpp: the Apple pdfium document-structure route.
//
// Textually included inside the anonymous namespace and its Apple platform conditional; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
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
                void* action, bool unresolved_is_null = false) {
  void* resolved = dest;
  if (resolved == nullptr && action != nullptr &&
      api.action_get_type(action) == kPdfActionGoto) {
    resolved = api.action_get_dest(document, action);
  }
  if (resolved == nullptr) return unresolved_is_null ? 0 : 1;
  const int page_index = api.dest_get_page_index(document, resolved);
  if (page_index < 0) return unresolved_is_null ? 0 : 1;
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
                 int page_number, bool persistent_open, std::string* json) {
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
  if (persistent_open && uri.empty()) {
    *json += ",\"url\":null";
  } else {
    *json += ",\"url\":\"" + JsonEscapeTitle(uri) + "\"";
  }
  const int dest_page = ReadDestPage(
      api, document, api.link_get_dest(document, link), action, persistent_open);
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

int ReadPdfStructureDocument(
    const PdfiumApi& api, void* document, const std::string& input_path,
    const std::string& output_path, const RenderJobParams& open_params,
    const ReadJobParams& read_params, std::string* output_json,
    JobResult* outcome) {
  const int page_count =
      document != nullptr ? api.get_page_count(document) : 0;
  const std::string& scan_path =
      open_params.persistent_open && !open_params.ciphertext_path.empty()
          ? open_params.ciphertext_path
          : input_path;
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
        ReadOneLink(api, document, link, page_index + 1,
                    open_params.persistent_open, &json);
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
          const int hit_rect_written = std::snprintf(
              rect_line, sizeof(rect_line), "[%.2f,%.2f,%.2f,%.2f]", r.left,
              r.top, r.right, r.bottom);
          if (hit_rect_written > 0) {
            json.append(
                rect_line,
                static_cast<size_t>(hit_rect_written) < sizeof(rect_line) - 1
                    ? static_cast<size_t>(hit_rect_written)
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
    if (!ReadTrustScanWindow(scan_path, &window)) {
      
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the document cannot be read for the trust "
                             "scan"};
      }
      return 4;
    }
    const std::string skeleton = PdfSkeletonOf(window);
    const std::string* stored_report =
        open_params.persistent_open ? &open_params.crypt_report_json : nullptr;
    const std::string* report_password =
        open_params.persistent_open && !open_params.password.empty()
            ? &open_params.password
            : nullptr;
    json = "{\"kind\":\"docinfo\",\"info\":" +
           DocInfoJsonBody(skeleton, page_count, stored_report,
                           report_password) +
           "}";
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
    if (!ReadWholeFile(scan_path, kSigScanBytes, &raw)) {
      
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
    bool sig_encrypted =
        ParseEncryptOf(sig_skeleton, std::vector<unsigned char>(),
                       &sig_crypt_scan);
    if (open_params.persistent_open) {
      // The open report is authoritative on this route. A random /Encrypt
      // marker in an unprotected document must not turn into a false refusal.
      sig_encrypted = !open_params.crypt_report_json.empty() &&
                      open_params.crypt_report_json != "null";
    }
    if (!open_params.persistent_open && sig_encrypted) {
      // The one-shot Apple route keeps its original refusal for every
      // encrypted document, including an empty signature list and an
      // over-budget raw walk. Only the persistent Windows route decrypts.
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
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the signature walk stays inside the "
                             "accepted read budget"};
      }
      return 4;
    }
    const auto sig_refusal = [&outcome](const std::string& message) {
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed", message};
      }
      return 4;
    };
    if (open_params.persistent_open && sig_encrypted &&
        sig_skeleton.find("/ObjStm") != std::string::npos) {
      // The ciphertext object stream needs its own object key before its
      // contained dictionaries can even be discovered. Returning the empty
      // list would claim that no signature exists. This route refuses that
      // unresolved shape; the one-shot Apple behavior remains unchanged.
      return sig_refusal(
          "the signatures inside encrypted object streams are unresolved");
    }
    if (open_params.persistent_open && sig_encrypted &&
        !sig_dicts.empty()) {
      if (open_params.crypt_session == 0) {
        return sig_refusal(
            "the signature contents of an encrypted file wait for the "
            "crypt session");
      }
      for (RawSigDict& sig_dict : sig_dicts) {
        if (!sig_dict.has_object_id) {
          return sig_refusal(
              "an encrypted signature object number cannot be resolved");
        }
        if (!DecryptSignatureContent(open_params.crypt_session, &sig_dict)) {
          return sig_refusal(
              "an encrypted signature content cannot be decrypted");
        }
      }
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
          size_line, sizeof(size_line), "[%.17g,%.17g]", page_width,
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
    if (open_params.persistent_open) {
      json += open_params.crypt_report_json.empty()
                  ? "null"
                  : open_params.crypt_report_json;
    } else if (ReadTrustScanWindow(scan_path, &pages_window)) {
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
        // Keep the one-shot Apple answer byte-for-byte compatible. The
        // persistent open uses its stored report and never appends a twin.
        if (pages_crypt_json.size() >= 2 &&
            pages_crypt_json.front() == '{' &&
            pages_crypt_json.back() == '}') {
          pages_crypt_json.insert(
              pages_crypt_json.size() - 1,
              std::string(",\"signed\":") +
                  (pages_skeleton.find("/ByteRange") != std::string::npos
                       ? "true"
                       : "false"));
        }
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
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the asked page stays outside the document"};
      }
      return 4;
    }
    void* page = api.load_page(document, read_params.page - 1);
    if (page == nullptr) {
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
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "read_failed",
                             "the text of the page cannot be read"};
      }
      return 4;
    }
    if (walk == PageTextWalk::kOverBudget) {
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
      const int text_rect_written = std::snprintf(
          rect_line, sizeof(rect_line), "[%.2f,%.2f,%.2f,%.2f]", r.left,
          r.top, r.right, r.bottom);
      if (text_rect_written > 0) {
        rects_json.append(
            rect_line,
            static_cast<size_t>(text_rect_written) < sizeof(rect_line) - 1
                ? static_cast<size_t>(text_rect_written)
                : sizeof(rect_line) - 1);
      }
    }
    json = "{\"kind\":\"text\",\"page\":" +
           std::to_string(read_params.page) + ",\"text\":\"" +
           JsonEscapeText(Utf16LeToUtf8(text_le.data(), text_le.size())) +
           "\",\"rects\":[" + rects_json + "]}";
  }
  if (!ok) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "read_failed",
                           "the document structure stays inside the "
                           "accepted read budget"};
    }
    return 4;
  }
  if (output_json != nullptr) {
    *output_json = json;
    if (outcome != nullptr) {
      *outcome = JobResult{0, "",
                           "read the " + read_params.kind +
                               " structure of the document, " +
                               std::to_string(json.size()) + " bytes"};
    }
    return 0;
  }
  std::ofstream output(output_path, std::ios::binary | std::ios::trunc);
  if (!output.is_open()) {
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "read_failed",
                           "the output structure cannot be written"};
    }
    return 5;
  }
  json += "\n";
  output.write(json.data(), static_cast<std::streamsize>(json.size()));
  output.flush();
  output.close();
  if (output.fail()) {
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


