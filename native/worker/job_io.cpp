/* Bounded job input/output helpers. SPDX-License-Identifier: MIT. */
#include "job_io.h"

#include <fstream>
#include <new>
#include <string>

namespace lestang::worker {
namespace {

JobResult IoFailure(const char* error_code, const char* message) {
  return JobResult{kExitJobCallbackFailed, error_code, message};
}

}  // namespace

std::int64_t JobInputLimitBytes(const JobRequest& request) {
  return request.limits.max_input_bytes > 0
             ? request.limits.max_input_bytes
             : kDefaultMaxInputBytes;
}

std::int64_t JobOutputLimitBytes(const JobRequest& request) {
  return request.limits.max_output_bytes > 0
             ? request.limits.max_output_bytes
             : kDefaultMaxOutputBytes;
}

JobResult ReadJobInput(const JobRequest& request, std::string* data) {
  if (data == nullptr) {
    return JobResult{kExitInvalidRequest, "invalid_request",
                     "input buffer is null"};
  }
  std::ifstream input(request.input_path, std::ios::binary);
  if (!input) {
    return IoFailure("input_unavailable", "cannot open job input");
  }

  data->clear();
  const std::int64_t limit = JobInputLimitBytes(request);
  char buffer[16384];
  while (input) {
    input.read(buffer, sizeof(buffer));
    const std::streamsize count = input.gcount();
    if (count <= 0) continue;
    const std::int64_t chunk_size = static_cast<std::int64_t>(count);
    const std::int64_t used = static_cast<std::int64_t>(data->size());
    if (chunk_size > limit - used) {
      return JobResult{kExitInputTooLarge, "input_too_large",
                       "job input exceeds max_input_bytes"};
    }
    try {
      data->append(buffer, count);
    } catch (const std::bad_alloc&) {
      return IoFailure("input_read_failed",
                       "cannot allocate the bounded input buffer");
    }
  }
  if (!input.eof()) {
    return IoFailure("input_read_failed", "cannot read job input");
  }
  return JobResult{};
}

JobResult WriteJobOutput(const JobRequest& request, const std::string& data,
                         std::int64_t max_bytes) {
  if (max_bytes <= 0) max_bytes = kDefaultMaxOutputBytes;
  if (static_cast<std::int64_t>(data.size()) > max_bytes) {
    return JobResult{kExitOutputTooLarge, "output_too_large",
                     "job output exceeds its byte limit"};
  }
  std::ofstream output(request.output_path,
                       std::ios::binary | std::ios::trunc);
  if (!output) {
    return IoFailure("output_unavailable", "cannot open job output");
  }
  output.write(data.data(), static_cast<std::streamsize>(data.size()));
  output.flush();
  if (!output) {
    return IoFailure("output_write_failed", "cannot write job output");
  }
  return JobResult{};
}

JobResult CopyJobInputToOutput(const JobRequest& request) {
  std::string data;
  const JobResult read_result = ReadJobInput(request, &data);
  if (read_result.exit_code != 0) return read_result;
  return WriteJobOutput(request, data, JobInputLimitBytes(request));
}

}  // namespace lestang::worker
