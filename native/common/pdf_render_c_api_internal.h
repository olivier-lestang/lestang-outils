// Private native definitions shared by the portable C ABI implementation and
// the existing-document read adapter. Never install this header as a public API.
#ifndef LESTANG_NATIVE_COMMON_PDF_RENDER_C_API_INTERNAL_H
#define LESTANG_NATIVE_COMMON_PDF_RENDER_C_API_INTERNAL_H

#include "pdf_render_c_api.h"
#include "pdf_render_core.h"

#include <cstdint>
#include <cstdlib>
#include <set>
#include <string>
#include <vector>

struct LestangPdfDocument {
  LestangPdfRenderContext* context = nullptr;
  void* handle = nullptr;
  std::uint64_t crypt_session = 0;
  void (*close_crypt_session)(std::uint64_t) = nullptr;
  std::string ciphertext_path;
  std::string crypt_report_json;
  std::vector<unsigned char> memory;
};

struct LestangPdfRenderContext {
  lestang::pdf_render::PdfiumCore core;
  std::set<LestangPdfDocument*> documents;

  ~LestangPdfRenderContext() {
    for (LestangPdfDocument* document : documents) {
      core.CloseDocument(document->handle);
      ReleaseDocumentExtras(document);
      VolatileZero(document->memory);
      delete document;
    }
    documents.clear();
    core.Close();
  }

  static void ReleaseDocumentExtras(LestangPdfDocument* document) {
    if (document == nullptr) return;
    // The portable C API also links on macOS without the crypt library. The
    // persistent worker installs the closer before transferring session
    // ownership.
    if (document->crypt_session != 0) {
      if (document->close_crypt_session == nullptr) std::abort();
      document->close_crypt_session(document->crypt_session);
      document->crypt_session = 0;
    }
    document->close_crypt_session = nullptr;
    VolatileZero(document->crypt_report_json);
    document->crypt_report_json.clear();
    document->ciphertext_path.clear();
  }

  static void VolatileZero(std::vector<unsigned char>& bytes) {
    volatile unsigned char* data = bytes.data();
    for (std::size_t i = 0; i < bytes.size(); ++i) data[i] = 0;
  }

  static void VolatileZero(std::string& text) {
    volatile char* data = text.empty() ? nullptr : &text[0];
    for (std::size_t i = 0; i < text.size(); ++i) data[i] = 0;
  }
};


#endif  // LESTANG_NATIVE_COMMON_PDF_RENDER_C_API_INTERNAL_H
