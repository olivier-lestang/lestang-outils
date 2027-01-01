#ifndef LESTANG_NATIVE_PDF_WORKER_DOCUMENT_OPEN_H
#define LESTANG_NATIVE_PDF_WORKER_DOCUMENT_OPEN_H

#include "../common/pdf_render_c_api.h"

#include <string>

namespace lestang::pdf_worker {

// Opens the sandbox copy with the same page-type repair and encrypted fallback
// as the retired Windows Dart worker. The refusal reason is one of password,
// certificate, unsupported or broken. No pdfrx or in-process fallback exists.
LestangPdfDocument* OpenNativeDocument(LestangPdfRenderContext* context,
                                       const std::string& input_path,
                                       const std::string& password,
                                       std::string* error,
                                       std::string* refusal_reason);

// Pins the persistent route's revision password bytes without logging them.
int RunOpenNativeDocumentSelfTest();

}  // namespace lestang::pdf_worker

#endif  // LESTANG_NATIVE_PDF_WORKER_DOCUMENT_OPEN_H
