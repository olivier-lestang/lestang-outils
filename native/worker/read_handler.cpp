/* Read handler implementation for PDF structure reading.
   SPDX-License-Identifier: MIT. */
#include "read_handler.h"

#include <cstring>
#include <string>
#include <vector>

#if defined(__APPLE__)
#include <dlfcn.h>
#endif

#include "../pdf_crypt/pdf_crypt_native.h"
#include "../common/worker_measurement.h"

namespace lestang {
namespace worker {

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


}  // namespace worker
}  // namespace lestang
