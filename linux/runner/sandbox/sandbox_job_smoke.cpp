#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

/* Runtime job callback smoke for the Linux native sandbox backend.
   SPDX-License-Identifier: MIT. */
#include "sandbox.h"

#include "../../../native/worker/job_callback.h"

#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include <string>

namespace {

const char kInput[] = "native sandbox job smoke\n";

bool WriteFile(const std::string& path, const std::string& content) {
  const int fd = open(path.c_str(),
                      O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC, 0600);
  if (fd < 0) return false;
  size_t offset = 0;
  while (offset < content.size()) {
    const ssize_t written =
        write(fd, content.data() + offset, content.size() - offset);
    if (written <= 0) {
      close(fd);
      return false;
    }
    offset += static_cast<size_t>(written);
  }
  return close(fd) == 0;
}

bool ReadFile(const std::string& path, std::string* content) {
  if (content == nullptr) return false;
  const int fd = open(path.c_str(), O_RDONLY | O_CLOEXEC);
  if (fd < 0) return false;
  content->clear();
  char buffer[4096];
  while (true) {
    const ssize_t count = read(fd, buffer, sizeof(buffer));
    if (count < 0) {
      close(fd);
      return false;
    }
    if (count == 0) break;
    content->append(buffer, static_cast<size_t>(count));
  }
  return close(fd) == 0;
}

struct CopyJobContext {
  lestang::worker::JobRequest request;
};

int CopyFileJob(void* opaque) {
  CopyJobContext* context = static_cast<CopyJobContext*>(opaque);
  if (context == nullptr) return 4;
  const lestang::worker::JobResult result =
      lestang::worker::RunJobCallback(context->request);
  return result.exit_code;
}

int Return37(void* opaque) {
  (void)opaque;
  return 37;
}

int CpuSpin(void* opaque) {
  (void)opaque;
  volatile unsigned long value = 0;
  while (true) {
    ++value;
  }
  return 0;
}

}  // namespace

int main() {
  char workdir[] = "/tmp/lestang-sandbox-job-smoke-XXXXXX";
  if (mkdtemp(workdir) == nullptr) {
    std::fprintf(stderr, "%s\n", R"json({"event":"linux_sandbox_job_smoke","ok":false,"error_code":"workdir_unavailable"})json");
    return 1;
  }

  const std::string input_path = std::string(workdir) + "/input.txt";
  const std::string output_path = std::string(workdir) + "/output.txt";
  const bool setup = WriteFile(input_path, kInput);
  CopyJobContext context{};
  context.request.job_id = "linux-job-smoke";
  context.request.role = lestang::sandbox::WorkerRole::kRender;
  context.request.input_path = input_path;
  context.request.output_path = output_path;
  context.request.limits.memory_mib = 1024;
  context.request.limits.cpu_seconds = 60;
  context.request.limits.max_input_bytes = 1024 * 1024;
  // The current profile cannot enforce a per-job process count.
  context.request.limits.max_processes = 0;
  lestang::runner::sandbox::SandboxExecutionLimits job_limits;
  job_limits.cpu_seconds = context.request.limits.cpu_seconds;
  job_limits.max_processes = 0;
  int job_exit_code = -1;
  std::string error;
  bool job_launched = false;
  if (setup) {
    job_launched = lestang::runner::sandbox::RunSandboxedWithLimits(
        workdir, CopyFileJob, &context, job_limits, &job_exit_code, &error);
  }
  std::string actual;
  const bool output_verified =
      job_launched && job_exit_code == 0 && ReadFile(output_path, &actual) &&
      actual == kInput;

  const bool large_setup = WriteFile(input_path, std::string(64, 'x'));
  context.request.limits.max_input_bytes = 4;
  int limited_exit_code = -1;
  bool limited_launched = false;
  if (large_setup) {
    limited_launched = lestang::runner::sandbox::RunSandboxedWithLimits(
        workdir, CopyFileJob, &context, job_limits, &limited_exit_code, &error);
  }
  const bool input_limit_enforced =
      limited_launched &&
      limited_exit_code == lestang::worker::kExitInputTooLarge;

  lestang::runner::sandbox::SandboxExecutionLimits cpu_limits;
  cpu_limits.cpu_seconds = 1;
  cpu_limits.max_processes = 0;
  int cpu_exit_code = -1;
  const bool cpu_launched = lestang::runner::sandbox::RunSandboxedWithLimits(
      workdir, CpuSpin, nullptr, cpu_limits, &cpu_exit_code, &error);
  const bool cpu_limit_enforced =
      cpu_launched && (cpu_exit_code == 128 + SIGXCPU ||
                       cpu_exit_code == 128 + SIGKILL);

  lestang::runner::sandbox::SandboxExecutionLimits unsupported_limits;
  unsupported_limits.cpu_seconds = 0;
  unsupported_limits.max_processes = 2;
  int unsupported_exit_code = -1;
  std::string unsupported_error;
  const bool process_limit_refused =
      !lestang::runner::sandbox::RunSandboxedWithLimits(
          workdir, Return37, nullptr, unsupported_limits, &unsupported_exit_code,
          &unsupported_error) &&
      unsupported_exit_code == -1 &&
      unsupported_error.find("process_limit_unavailable") !=
          std::string::npos;

  int propagated_exit_code = -1;
  const bool propagate_launched = lestang::runner::sandbox::RunSandboxed(
      workdir, Return37, nullptr, &propagated_exit_code, &error);
  const bool exit_code_propagated =
      propagate_launched && propagated_exit_code == 37;
  const bool ok = setup && large_setup && output_verified &&
                  input_limit_enforced && cpu_limit_enforced &&
                  process_limit_refused && exit_code_propagated;
  const char* error_code = !setup || !large_setup
                               ? "setup_failed"
                               : (ok ? "none" : "sandbox_job_failed");
  std::fprintf(stderr,
               R"json({"event":"linux_sandbox_job_smoke","ok":%s,"profile":"landlock_seccomp","output_verified":%s,"exit_code_propagated":%s,"input_limit_enforced":%s,"cpu_limit_enforced":%s,"process_limit_refused":%s,"job_exit_code":%d,"limited_exit_code":%d,"cpu_exit_code":%d,"propagated_exit_code":%d,"error_code":"%s"})json",
               ok ? "true" : "false", output_verified ? "true" : "false",
               exit_code_propagated ? "true" : "false",
               input_limit_enforced ? "true" : "false",
               cpu_limit_enforced ? "true" : "false",
               process_limit_refused ? "true" : "false", job_exit_code,
               limited_exit_code, cpu_exit_code, propagated_exit_code, error_code);
  std::fprintf(stderr, "\n");

  unlink(input_path.c_str());
  unlink(output_path.c_str());
  rmdir(workdir);
  return ok ? 0 : 1;
}
