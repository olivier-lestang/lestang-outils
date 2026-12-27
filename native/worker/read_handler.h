/* Read handler for PDF structure reading.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_WORKER_READ_HANDLER_H_
#define LESTANG_WORKER_READ_HANDLER_H_

#include <string>

#include "job.h"
#include "job_types.h"

namespace lestang {
namespace worker {

// Read PDF structure or content based on the read kind.
// Supported kinds: outline, links, text, search, docinfo, signatures, pages.
//
// Parameters:
//   input_path  - Path to the input PDF file
//   output_path - Path to write the JSON output
//   params      - Read parameters (kind, page, query, trusted)
//   outcome     - Pointer to store the result or refusal reason
//
// Returns true on success, false on honest refusal.
bool ReadPdfStructure(const std::string& input_path,
                      const std::string& output_path,
                      const ReadJobParams& params,
                      JobResult* outcome);

}  // namespace worker
}  // namespace lestang

#endif  // LESTANG_WORKER_READ_HANDLER_H_
