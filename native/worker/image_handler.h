/* Image handler for image conversion.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_WORKER_IMAGE_HANDLER_H_
#define LESTANG_WORKER_IMAGE_HANDLER_H_

#include <string>

#include "job.h"
#include "job_types.h"

namespace lestang {
namespace worker {

// Convert an image file to the target format.
// Supports JPEG and PNG formats using the vendored stb library.
//
// Parameters:
//   input_path  - Path to the input image file
//   output_path - Path to write the converted image
//   params      - Image parameters (format, quality, max_side)
//   outcome     - Pointer to store the result or refusal reason
//
// Returns true on success, false on honest refusal.
bool ConvertImageFile(const std::string& input_path,
                      const std::string& output_path,
                      const ImageJobParams& params,
                      JobResult* outcome);

}  // namespace worker
}  // namespace lestang

#endif  // LESTANG_WORKER_IMAGE_HANDLER_H_
