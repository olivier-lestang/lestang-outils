/* Smoke-only portable job callback. SPDX-License-Identifier: MIT. */
#include "job_callback.h"

#include <fstream>
#include <string>

namespace lestang::worker {
namespace {

JobResult CallbackFailure(const char* error_code, const char* message) {
  return JobResult{kExitJobCallbackFailed, error_code, message};
}

}  // namespace

JobResult RunJobCallback(const JobRequest& request) {
  std::string error;
  if (!ValidateJobRequest(request, &error)) {
    return JobResult{kExitInvalidRequest, "invalid_request", error};
  }

  std::ifstream input(request.input_path, std::ios::binary);
  if (!input) {
    return CallbackFailure("input_unavailable", "cannot open job input");
  }
  std::ofstream output(request.output_path,
                       std::ios::binary | std::ios::trunc);
  if (!output) {
    return CallbackFailure("output_unavailable", "cannot open job output");
  }

  std::int64_t total_bytes = 0;
  char buffer[16384];
  while (input) {
    input.read(buffer, sizeof(buffer));
    const std::streamsize count = input.gcount();
    if (count > 0) {
      const std::int64_t chunk_size = static_cast<std::int64_t>(count);
      if (request.limits.max_input_bytes > 0 &&
          chunk_size >
              request.limits.max_input_bytes - total_bytes) {
        return JobResult{kExitInputTooLarge, "input_too_large",
                         "job input exceeds max_input_bytes"};
      }
      if (request.limits.max_input_bytes > 0) total_bytes += chunk_size;
      output.write(buffer, count);
    }
  }
  if (!input.eof()) {
    return CallbackFailure("input_read_failed", "cannot read job input");
  }
  output.flush();
  if (!output) {
    return CallbackFailure("output_write_failed", "cannot write job output");
  }
  return JobResult{0, "", ""};
}

}  // namespace lestang::worker
