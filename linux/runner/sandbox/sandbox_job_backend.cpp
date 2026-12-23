#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include "sandbox_job_backend.h"

#include "sandbox.h"

#include "../../../native/worker/job_callback.h"
#include "../../../native/worker/job_io.h"

#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#include <fstream>
#include <string>

namespace lestang {
namespace runner {
namespace sandbox {
namespace {

struct LinuxJobContext {
  lestang::worker::JobRequest request;
  std::string result_path;
};

struct WorkdirCleanup {
  std::string root;
  ~WorkdirCleanup() {
    unlink((root + "/input.bin").c_str());
    unlink((root + "/output.bin").c_str());
    unlink((root + "/callback_result.txt").c_str());
    rmdir(root.c_str());
  }
};

int RunLinuxJobChild(void* opaque) {
  LinuxJobContext* context = static_cast<LinuxJobContext*>(opaque);
  if (context == nullptr) return lestang::worker::kExitJobCallbackFailed;
  const lestang::worker::JobResult result =
      lestang::worker::RunJobCallback(context->request);

  // The parent cannot read the child heap after fork. A bounded result file
  // preserves the structured callback refusal without logging hostile paths.
  std::ofstream out(context->result_path,
                    std::ios::binary | std::ios::trunc);
  if (out) {
    out << result.error_code << '\n' << result.message << '\n';
    out.flush();
  }
  return result.exit_code;
}

lestang::worker::JobResult ReadChildResult(const std::string& path,
                                           int exit_code) {
  lestang::worker::JobResult fallback{
      exit_code, "job_callback_failed",
      "sandboxed job callback failed without a structured result"};
  std::ifstream in(path, std::ios::binary);
  if (!in) return fallback;
  char buffer[4096];
  in.read(buffer, sizeof(buffer) - 1);
  const std::streamsize count = in.gcount();
  if (count <= 0) return fallback;
  const std::string content(buffer, static_cast<std::size_t>(count));
  const std::size_t first_newline = content.find('\n');
  const std::string error_code = content.substr(0, first_newline);
  if (error_code.empty()) return fallback;
  std::string message;
  if (first_newline != std::string::npos) {
    message = content.substr(first_newline + 1);
    const std::size_t second_newline = message.find('\n');
    if (second_newline != std::string::npos) {
      message = message.substr(0, second_newline);
    }
  }
  return lestang::worker::JobResult{exit_code, error_code, message};
}

[[maybe_unused]] const bool g_linux_backend_registered =
    lestang::worker::RegisterJobBackend(
        lestang::worker::SandboxBackend::kLinuxLandlockSeccomp,
        RunLinuxJobBackend);

}  // namespace

lestang::worker::JobResult RunLinuxJobBackend(
    const lestang::worker::JobRequest& request) {
  using namespace lestang::worker;

  SandboxBackendCapabilities capabilities;
  capabilities.filesystem_isolation = true;
  capabilities.network_isolation = true;
  capabilities.cpu_limit = true;
  capabilities.memory_limit = true;
  capabilities.process_limit = true;
  JobResult refusal;
  if (!AuthorizeJobBackend(request, SandboxBackend::kLinuxLandlockSeccomp,
                           capabilities, &refusal)) {
    return refusal;
  }
  if (!HasJobCallbackHandler(request.role)) {
    return JobResult{kExitSandboxUnavailable, "role_handler_unavailable",
                     "no native handler is registered for this role"};
  }

  std::int64_t address_space_mib = 0;
  std::string error;
  if (!lestang::sandbox::ResolveLinuxAddressSpaceMiB(
          request.build_mode, request.role, request.total_ram_mib,
          request.limits.memory_mib, &address_space_mib, &error)) {
    return JobResult{kExitSandboxUnavailable, "memory_limit_unavailable", error};
  }

  std::int64_t max_processes = request.limits.max_processes;
  if (max_processes > 1) {
    return JobResult{
        kExitSandboxUnavailable, "process_limit_unavailable",
        "the unprivileged Linux profile enforces one process only"};
  }
  if (max_processes == 0) max_processes = 1;

  char workdir_template[] = "/tmp/lestang-native-job-XXXXXX";
  if (mkdtemp(workdir_template) == nullptr) {
    return JobResult{kExitSandboxUnavailable, "workdir_unavailable",
                     "cannot create the dedicated job workdir"};
  }
  const std::string workdir(workdir_template);
  WorkdirCleanup cleanup{workdir};
  const std::string input_path = workdir + "/input.bin";
  const std::string output_path = workdir + "/output.bin";
  const std::string result_path = workdir + "/callback_result.txt";

  JobRequest copy_request = request;
  copy_request.output_path = input_path;
  const JobResult input_copy = CopyJobInputToOutput(copy_request);
  if (input_copy.exit_code != 0) return input_copy;

  LinuxJobContext context;
  context.request = request;
  context.request.input_path = input_path;
  context.request.output_path = output_path;
  context.request.limits.max_processes = max_processes;
  context.result_path = result_path;

  SandboxExecutionLimits execution_limits;
  execution_limits.cpu_seconds = request.limits.cpu_seconds;
  execution_limits.address_space_mib = address_space_mib;
  execution_limits.max_processes = max_processes;
  execution_limits.wall_clock_seconds = request.limits.wall_clock_seconds;
  execution_limits.max_output_bytes =
      request.limits.max_output_bytes > 0
          ? request.limits.max_output_bytes
          : kDefaultMaxOutputBytes;
  int exit_code = -1;
  bool timed_out = false;
  if (!RunSandboxedWithLimits(workdir, RunLinuxJobChild, &context,
                              execution_limits, &exit_code, &error,
                              &timed_out)) {
    return JobResult{kExitSandboxUnavailable, "sandbox_launch_failed", error};
  }
  if (timed_out) {
    return JobResult{kExitJobTimeout, "job_timeout",
                     "sandboxed job exceeded wall_clock_seconds"};
  }

  if (exit_code == 128 + SIGXCPU) {
    return JobResult{kExitCpuTimeout, "cpu_timeout",
                     "sandboxed job exceeded cpu_seconds"};
  }

  if (exit_code == 128 + SIGXFSZ) {
    return JobResult{kExitOutputTooLarge, "output_too_large",
                     "sandboxed job exceeded max_output_bytes"};
  }

  if (exit_code != 0) return ReadChildResult(result_path, exit_code);

  JobRequest output_copy = context.request;
  output_copy.input_path = output_path;
  output_copy.output_path = request.output_path;
  output_copy.limits.max_input_bytes = JobOutputLimitBytes(request);
  return CopyJobInputToOutput(output_copy);
}

}  // namespace sandbox
}  // namespace runner
}  // namespace lestang
