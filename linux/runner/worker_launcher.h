/* Native Linux launcher for the packaged confined worker.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_RUNNER_WORKER_LAUNCHER_H_
#define LESTANG_RUNNER_WORKER_LAUNCHER_H_

#include <cstddef>
#include <cstdint>
#include <string>

#include "../../native/worker/job.h"

namespace lestang::runner {

/* Zero in JobRequest means the platform default. The launcher always has an
   outer deadline so a broken worker cannot block the Flutter runner forever. */
constexpr std::int64_t kDefaultLinuxWorkerWallClockSeconds = 300;
constexpr std::int64_t kMaxLinuxWorkerWallClockSeconds = 86400;
constexpr std::size_t kMaxLinuxWorkerResultBytes = 16384;

struct LinuxWorkerLaunchResult {
  int exit_code = -1;
  bool timed_out = false;
  bool has_structured_result = false;
  // Bounded JSON written by LestangPdfEditorWorker. It never contains input or
  // output paths. Launch errors use error_code and message instead.
  std::string result_json;
  std::string error_code;
  std::string message;
};

/* The runner and the worker are copied in the same bundle/lib directory. The
   channel derives this path from /proc/self/exe instead of accepting an
   executable path from Dart. */
std::string PackagedLinuxWorkerPath();

/* Runs one job below the packaged worker boundary. The function validates the
   request before fork, drains worker output without retaining hostile text,
   kills the worker process group on timeout and returns a bounded structured
   result when one exists. It never falls back to an in-process job. */
LinuxWorkerLaunchResult RunLinuxWorker(
    const std::string& worker_path,
    const lestang::worker::JobRequest& request);

}  // namespace lestang::runner

#endif  // LESTANG_RUNNER_WORKER_LAUNCHER_H_
