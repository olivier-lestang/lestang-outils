#include "document_reads.h"

#include "../common/pdf_render_c_api_internal.h"
#include "../common/pdf_render_platform.h"
#include "../pdf_crypt/pdf_crypt_native.h"
#include "../worker/job_io.h"

#include <algorithm>
#include <cerrno>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <exception>
#include <fstream>
#include <limits>
#include <map>
#include <set>
#include <sstream>
#include <string>
#include <utility>
#include <vector>

namespace {

using lestang::worker::JobResult;

// These are the proven native read fragments of the original headless worker.
// They remain textual includes because that build deliberately keeps one
// anonymous-namespace translation unit. This adapter adds no second implementation.
// The one-shot worker references every fragment from its self-test; this adapter
// intentionally exposes only the persistent read entry, so unused-function
// warnings inside the reused fragments are not errors of this translation unit.
#if defined(_MSC_VER)
#pragma warning(push)
#pragma warning(disable : 4505)
#elif defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#endif
#include "../worker/main/read_protocol_types.inc"
#include "../worker/main/docinfo.inc"
#include "../worker/main/crypt_parser.inc"
#include "../worker/main/signature.inc"
#include "../worker/main/pdfium_read_api.inc"
#include "../worker/main/search_protocol.inc"

void WriteRenderEvent(const std::string& line) { (void)line; }

#include "../worker/main/structure_read.inc"
#if defined(_MSC_VER)
#pragma warning(pop)
#elif defined(__GNUC__)
#pragma GCC diagnostic pop
#endif

void CopyReadError(const std::string& message, char* error,
                   int error_capacity) {
  if (error == nullptr || error_capacity <= 0) return;
  std::snprintf(error, static_cast<std::size_t>(error_capacity), "%s",
                message.c_str());
}

void ZeroReadSecret(std::string* value) {
  if (value == nullptr || value->empty()) return;
  volatile char* data = &(*value)[0];
  for (std::size_t i = 0; i < value->size(); ++i) data[i] = 0;
}

bool OwnsReadDocument(const LestangPdfRenderContext* context,
                      const LestangPdfDocument* document) {
  return context != nullptr && document != nullptr &&
         document->context == context &&
         context->documents.find(const_cast<LestangPdfDocument*>(document)) !=
             context->documents.end();
}

bool TrustedFingerprintOk(const std::string& value) {
  if (value.size() != 64) return false;
  for (const char c : value) {
    if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) return false;
  }
  return true;
}

}  // namespace

namespace lestang::pdf_worker {

bool ReadOpenDocumentJson(void* pdfium_library, void* document,
                          const LestangPdfRenderContext* context,
                          const LestangPdfDocument* open_document,
                          const std::string& input_path,
                          const std::string& kind, int page,
                          const std::string& query,
                          const std::string& password,
                          const std::vector<std::string>& trusted,
                          std::string* output_json, std::string* error) {
  if (output_json != nullptr) output_json->clear();
  if (error != nullptr) error->clear();
  const auto fail = [error](const std::string& message) {
    if (error != nullptr) *error = message;
    return false;
  };
  if (output_json == nullptr || pdfium_library == nullptr ||
      document == nullptr || context == nullptr || open_document == nullptr ||
      !OwnsReadDocument(context, open_document) ||
      open_document->handle != document || input_path.empty() ||
      input_path.find('\0') != std::string::npos) {
    return fail("invalid native document read");
  }
  const bool known_kind = kind == "outline" || kind == "links" ||
                          kind == "search" || kind == "text" ||
                          kind == "docinfo" || kind == "signatures" ||
                          kind == "pages";
  if (!known_kind) return fail("unknown native document read kind");
  if (kind == "search" && (query.empty() || query.size() > 1024)) {
    return fail("the native search query exceeds its bound");
  }
  if (kind == "text" && (page < 1 || page > 10000)) {
    return fail("the native text page is outside its bound");
  }
  if (trusted.size() > 64) return fail("too many trusted fingerprints");
  for (const std::string& fingerprint : trusted) {
    if (!TrustedFingerprintOk(fingerprint)) {
      return fail("invalid trusted fingerprint");
    }
  }

  PdfiumApi api{};
  std::string missing;
  if (!ResolvePdfium(pdfium_library, &api, &missing)) {
    return fail("the pdfium symbol " + missing + " is absent");
  }
  ReadJobParams read_params;
  read_params.kind = kind;
  read_params.page = page;
  read_params.query = query;
  read_params.trusted = trusted;
  RenderJobParams open_params;
  open_params.password = password;
  open_params.crypt_session = open_document->crypt_session;
  open_params.ciphertext_path = open_document->ciphertext_path;
  open_params.crypt_report_json = open_document->crypt_report_json;
  open_params.persistent_open = true;
  JobResult outcome{};
  std::string json;
  const int status = ReadPdfStructureDocument(
      api, document, input_path, std::string(), open_params, read_params,
      &json, &outcome);
  ZeroReadSecret(&open_params.password);
  if (status != 0) {
    return fail(outcome.message.empty() ? "the native document read failed"
                                       : outcome.message);
  }

  // The channel fragments include their kind for the one-shot Apple route.
  // The persistent file protocol instead expects the direct shard response.
  const std::string prefix = "{\"kind\":\"" + kind + "\",";
  if (json.size() < prefix.size() + 2 ||
      json.compare(0, prefix.size(), prefix) != 0 || json.back() != '}') {
    return fail("the native document read returned an invalid envelope");
  }
  std::string body =
      json.substr(prefix.size(), json.size() - prefix.size() - 1);
  if (kind == "text") {
    const std::size_t text = body.find("\"text\":");
    if (text == std::string::npos) {
      return fail("the native text read returned no text field");
    }
    body.erase(0, text);
  }
  *output_json = "{\"ok\":true," + body + "}";
  return true;
}

}  // namespace lestang::pdf_worker

int LestangPdfDocumentReadJson(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const char* input_path, const char* kind, int page, const char* query,
    const char* password, const char* const* trusted, int trusted_count,
    char* output_json, unsigned long long output_capacity, char* error,
    int error_capacity) {
  using lestang::pdf_render::RenderError;
  if (output_json != nullptr && output_capacity != 0) output_json[0] = '\0';
  try {
    if (!OwnsReadDocument(context, document) || input_path == nullptr ||
        kind == nullptr || query == nullptr || password == nullptr ||
        output_json == nullptr || output_capacity == 0 ||
        output_capacity > static_cast<unsigned long long>(
                              std::numeric_limits<std::size_t>::max()) ||
        trusted_count < 0 || trusted_count > 64 ||
        (trusted_count != 0 && trusted == nullptr)) {
      CopyReadError("invalid portable document read request", error,
                    error_capacity);
      return static_cast<int>(RenderError::kInvalidArgument);
    }
    std::vector<std::string> fingerprints;
    fingerprints.reserve(static_cast<std::size_t>(trusted_count));
    for (int i = 0; i < trusted_count; ++i) {
      if (trusted[i] == nullptr) {
        CopyReadError("null trusted fingerprint", error, error_capacity);
        return static_cast<int>(RenderError::kInvalidArgument);
      }
      fingerprints.emplace_back(trusted[i]);
    }
    std::string json;
    std::string read_error;
    if (!lestang::pdf_worker::ReadOpenDocumentJson(
            context->core.library_handle(), document->handle, context, document,
            input_path, kind, page, query, password, fingerprints, &json,
            &read_error)) {
      CopyReadError(read_error, error, error_capacity);
      return static_cast<int>(RenderError::kDocumentLoad);
    }
    if (json.size() >= output_capacity) {
      CopyReadError("the native document read exceeds its output bound", error,
                    error_capacity);
      return static_cast<int>(RenderError::kTransportBudget);
    }
    std::memcpy(output_json, json.c_str(), json.size() + 1);
    return 0;
  } catch (const std::exception& exception) {
    CopyReadError(exception.what(), error, error_capacity);
    return static_cast<int>(RenderError::kDocumentLoad);
  } catch (...) {
    CopyReadError("unknown portable document read failure", error,
                  error_capacity);
    return static_cast<int>(RenderError::kDocumentLoad);
  }
}
