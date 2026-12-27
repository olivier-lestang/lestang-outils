/* Render handler for PDF page rendering.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_WORKER_RENDER_HANDLER_H_
#define LESTANG_WORKER_RENDER_HANDLER_H_

#include <string>

#include "job.h"
#include "job_types.h"

namespace lestang {
namespace worker {

// Render a PDF page to a bitmap file.
// Opens the PDF with pdfium, loads the specified page, renders it
// to a 24-bit bitmap, and writes it to the output path.
//
// Parameters:
//   input_path  - Path to the input PDF file
//   output_path - Path to write the output bitmap
//   params      - Render parameters (page, dpi, annotations, crop, password)
//   outcome     - Pointer to store the result or refusal reason
//
// Returns true on success, false on honest refusal.
// On Apple platforms, uses the embedded pdfium library.
bool RenderPdfPageToBitmap(const std::string& input_path,
                           const std::string& output_path,
                           const RenderJobParams& params,
                           JobResult* outcome);

}  // namespace worker
}  // namespace lestang

#endif  // LESTANG_WORKER_RENDER_HANDLER_H_
