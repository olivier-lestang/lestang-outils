/* Existing-document reads shared with the persistent confined PDF worker. */
#ifndef LESTANG_NATIVE_PDF_WORKER_DOCUMENT_READS_H
#define LESTANG_NATIVE_PDF_WORKER_DOCUMENT_READS_H

#include <cstdint>
#include <string>
#include <vector>

struct LestangPdfRenderContext;
struct LestangPdfDocument;

namespace lestang::pdf_worker {

// Borrows an initialized PDFium library and an open document. The caller keeps
// ownership of both. The answer is a direct worker response object with ok=true.
bool ReadOpenDocumentJson(void* pdfium_library, void* document,
                          const LestangPdfRenderContext* context,
                          const LestangPdfDocument* open_document,
                          const std::string& input_path,
                          const std::string& kind, int page,
                          const std::string& query,
                          const std::string& password,
                          const std::vector<std::string>& trusted,
                          std::string* output_json, std::string* error);

}  // namespace lestang::pdf_worker

#endif  // LESTANG_NATIVE_PDF_WORKER_DOCUMENT_READS_H
