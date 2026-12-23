/* Bounded job input/output helpers. SPDX-License-Identifier: MIT. */
#ifndef LESTANG_NATIVE_WORKER_JOB_IO_H
#define LESTANG_NATIVE_WORKER_JOB_IO_H

#include "job.h"

#include <cstdint>
#include <string>

namespace lestang::worker {

constexpr int kExitJobCallbackFailed = 4;
constexpr int kExitInputTooLarge = 5;
constexpr int kExitOutputTooLarge = 6;

constexpr std::int64_t kDefaultMaxInputBytes = 104857600;   // 100 MiB
constexpr std::int64_t kDefaultMaxOutputBytes = 1048576;    // 1 MiB

std::int64_t JobInputLimitBytes(const JobRequest& request);
std::int64_t JobOutputLimitBytes(const JobRequest& request);
JobResult ReadJobInput(const JobRequest& request, std::string* data);
JobResult WriteJobOutput(const JobRequest& request, const std::string& data,
                         std::int64_t max_bytes);

/* Explicit copy handler for smoke tests and compatibility adapters. Production
   role handlers must register their own transformation instead. */
JobResult CopyJobInputToOutput(const JobRequest& request);

}  // namespace lestang::worker

#endif  // LESTANG_NATIVE_WORKER_JOB_IO_H
