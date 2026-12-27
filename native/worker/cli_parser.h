/* CLI parser for the confined native worker.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_WORKER_CLI_PARSER_H_
#define LESTANG_WORKER_CLI_PARSER_H_

#include <string>

#include "job.h"
#include "job_types.h"

namespace lestang {
namespace worker {

// Parse command-line arguments into a JobRequest.
// Returns 0 on success, exit code on failure.
// On failure, fills result with the refusal details.
int ParseCommandLine(int argc, char** argv,
                     JobRequest* request,
                     JobResult* result,
                     std::string* result_json_path);

// Parse render job parameters from JSON string.
bool ParseRenderJobParams(const std::string& text, RenderJobParams* params);

// Parse read job parameters from JSON string.
bool ParseReadJobParams(const std::string& text, ReadJobParams* params);

// Parse image job parameters from JSON string.
bool ParseImageJobParams(const std::string& text, ImageJobParams* params);

// Parse a non-negative integer from string.
bool ParseNonNegative(const std::string& value, std::int64_t* output);

// Print usage information to stderr.
void PrintUsage();

// Current process ID (platform-aware).
int CurrentPid();

}  // namespace worker
}  // namespace lestang

#endif  // LESTANG_WORKER_CLI_PARSER_H_
