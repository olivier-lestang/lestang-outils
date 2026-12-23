/* Headless entry point of the confined native worker.
   SPDX-License-Identifier: MIT. */
#include "job.h"

#include "../pdf_crypt/pdf_crypt_native.h"

#include "../common/worker_measurement.h"

#include <cerrno>
#include <cstring>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <string>

#if defined(_WIN32)
#include <process.h>
#else
#include <unistd.h>
#endif

namespace {

using lestang::worker::JobRequest;
using lestang::worker::JobResult;

int CurrentPid() {
#if defined(_WIN32)
  return _getpid();
#else
  return static_cast<int>(getpid());
#endif
}

void PrintUsage() {
  std::fprintf(stderr,
               "Usage: LestangPdfEditorHelper --job-id ID "
               "--role render|ocr|image|network --input PATH --output PATH "
               "[--memory-mib N] [--cpu-seconds N] [--max-input-bytes N] "
               "[--max-output-bytes N] [--max-processes N] "
               "[--wall-clock-seconds N] "
               "[--build-mode debug|profile|release] "
               "[--total-ram-mib N]\n"
               "The worker fails closed when no sandbox backend is registered.\n");
}

int EmitRefusal(const JobRequest& request, const JobResult& result) {
  const std::string json = lestang::worker::JobRefusalJson(
      request, result, CurrentPid(), lestang::sandbox::NowUtcTimestamp());
  std::fprintf(stderr, "%s\n", json.c_str());
  return result.exit_code;
}

bool ParseNonNegative(const std::string& value, std::int64_t* output) {
  if (value.empty() || output == nullptr) return false;
  errno = 0;
  char* end = nullptr;
  const long long parsed = std::strtoll(value.c_str(), &end, 10);
  if (errno == ERANGE || end != value.c_str() + value.size() || parsed < 0) {
    return false;
  }
  *output = static_cast<std::int64_t>(parsed);
  return true;
}

}  // namespace

int main(int argc, char** argv) {
  if (argc == 2 && std::string(argv[1]) == "--self-test") {
    const uint8_t input[] = { 'a', 'b', 'c' };
    const uint8_t expected[16] = {
        0x90, 0x01, 0x50, 0x98, 0x3c, 0xd2, 0x4f, 0xb0,
        0xd6, 0x96, 0x3f, 0x7d, 0x28, 0xe1, 0x7f, 0x72};
    uint8_t digest[16]{};
    const int rc = pdfc_md5(input, sizeof(input), digest);
    const bool ok = rc == 0 &&
                    std::memcmp(digest, expected, sizeof(expected)) == 0;
    std::fprintf(stderr,
                 "{\"event\":\"worker_self_test\","
                 "\"core\":\"pdf_crypt_md5\",\"ok\":%s}\n",
                 ok ? "true" : "false");
    return ok ? 0 : 1;
  }

  JobRequest request;
  bool have_role = false;

  for (int i = 1; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--help" || argument == "-h") {
      PrintUsage();
      return 0;
    }

    const auto next_value = [&]() -> const char* {
      if (i + 1 >= argc) return nullptr;
      return argv[++i];
    };
    const char* value = next_value();
    if (value == nullptr) {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "missing value for command-line option"};
      return EmitRefusal(request, result);
    }

    if (argument == "--job-id") {
      request.job_id = value;
    } else if (argument == "--role") {
      if (!lestang::worker::ParseJobRole(value, &request.role)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "role must be render, ocr, image or network"};
        return EmitRefusal(request, result);
      }
      have_role = true;
    } else if (argument == "--build-mode") {
      if (!lestang::worker::ParseBuildMode(
              value, &request.build_mode)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "build_mode must be debug, profile or release"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--total-ram-mib") {
      if (!ParseNonNegative(value, &request.total_ram_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "total_ram_mib must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--input") {
      request.input_path = value;
    } else if (argument == "--output") {
      request.output_path = value;
    } else if (argument == "--memory-mib") {
      if (!ParseNonNegative(value, &request.limits.memory_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "memory_mib must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--cpu-seconds") {
      if (!ParseNonNegative(value, &request.limits.cpu_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "cpu_seconds must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-input-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_input_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_input_bytes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-output-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_output_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_output_bytes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-processes") {
      if (!ParseNonNegative(value, &request.limits.max_processes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_processes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--wall-clock-seconds") {
      if (!ParseNonNegative(value, &request.limits.wall_clock_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "wall_clock_seconds must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "unknown command-line option"};
      return EmitRefusal(request, result);
    }
  }

  if (!have_role) {
    const JobResult result{
        lestang::worker::kExitInvalidRequest,
        "invalid_request",
        "role is required"};
    return EmitRefusal(request, result);
  }

  const JobResult result = lestang::worker::RunJob(request);
  if (result.exit_code == 0) return 0;
  return EmitRefusal(request, result);
}
