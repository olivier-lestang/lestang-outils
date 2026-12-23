#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

/* Runtime job callback and production backend smoke for Linux.
   SPDX-License-Identifier: MIT. */
#include "sandbox.h"
#include "sandbox_job_backend.h"

#include "../../../native/worker/job_callback.h"
#include "../../../native/worker/job_io.h"

#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

#include <string>
#include <thread>

namespace {

const char kInput[] = "native sandbox job smoke\n";
const char kExpectedSha256[] =
    "13fb8f70230cdd5ce310182b44fc27aac2fc5e4b05656cfcbdc55aa79a00381d";

int g_failures = 0;

void Pin(const char* name, bool condition) {
  std::fprintf(stderr, "%s %s\n", condition ? "OK" : "NOT OK", name);
  if (!condition) ++g_failures;
}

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
  if (context == nullptr) return lestang::worker::kExitJobCallbackFailed;
  const lestang::worker::JobResult result =
      lestang::worker::RunJobCallback(context->request);
  return result.exit_code;
}

lestang::worker::JobResult SmokeCopyHandler(
    const lestang::worker::JobRequest& request) {
  if (request.job_id == "linux-cpu-timeout-smoke") {
    volatile unsigned long value = 0;
    while (true) {
      ++value;
    }
  }
  return lestang::worker::CopyJobInputToOutput(request);
}

lestang::worker::JobResult SleepHandler(
    const lestang::worker::JobRequest& request) {
  (void)request;
  sleep(5);
  return lestang::worker::JobResult{};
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

int ForkProbe(void* opaque) {
  (void)opaque;
  errno = 0;
  const pid_t pid = fork();
  if (pid < 0) return errno == EPERM ? 0 : 1;
  if (pid == 0) _exit(0);
  return 1;
}

int ThreadProbe(void* opaque) {
  (void)opaque;
  bool thread_ran = false;
  std::thread thread([&thread_ran]() { thread_ran = true; });
  thread.join();
  return thread_ran ? 0 : 1;
}

int MemoryProbe(void* opaque) {
  (void)opaque;
  const size_t size = 1024ULL * 1024ULL * 1024ULL;
  void* allocation = mmap(nullptr, size, PROT_READ | PROT_WRITE,
                          MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
  if (allocation == MAP_FAILED) return 0;
  munmap(allocation, size);
  return 1;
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
  const bool handler_registered =
      lestang::worker::RegisterJobCallbackHandler(
          lestang::sandbox::WorkerRole::kRender, SmokeCopyHandler);
  const bool timeout_handler_registered =
      lestang::worker::RegisterJobCallbackHandler(
          lestang::sandbox::WorkerRole::kImage, SleepHandler);

  CopyJobContext context{};
  context.request.job_id = "linux-job-smoke";
  context.request.role = lestang::sandbox::WorkerRole::kRender;
  context.request.input_path = input_path;
  context.request.output_path = output_path;
  context.request.limits.memory_mib = 1024;
  context.request.limits.cpu_seconds = 60;
  context.request.limits.max_input_bytes = 1024 * 1024;
  context.request.limits.max_processes = 1;
  context.request.build_mode = lestang::sandbox::BuildMode::kRelease;
  context.request.total_ram_mib = 8192;

  lestang::runner::sandbox::SandboxExecutionLimits job_limits;
  job_limits.cpu_seconds = context.request.limits.cpu_seconds;
  job_limits.address_space_mib = 0;
  job_limits.max_processes = 1;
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
  Pin("output_verified", output_verified);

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
  Pin("input_limit_enforced", input_limit_enforced);

  lestang::runner::sandbox::SandboxExecutionLimits cpu_limits;
  cpu_limits.cpu_seconds = 1;
  cpu_limits.max_processes = 0;
  int cpu_exit_code = -1;
  const bool cpu_launched = lestang::runner::sandbox::RunSandboxedWithLimits(
      workdir, CpuSpin, nullptr, cpu_limits, &cpu_exit_code, &error);
  const bool cpu_limit_enforced =
      cpu_launched && (cpu_exit_code == 128 + SIGXCPU ||
                       cpu_exit_code == 128 + SIGKILL);
  Pin("cpu_limit_enforced", cpu_limit_enforced);

  lestang::runner::sandbox::SandboxExecutionLimits unsupported_limits;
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
  Pin("process_limit_refused", process_limit_refused);

  lestang::runner::sandbox::SandboxExecutionLimits process_limits;
  process_limits.max_processes = 1;
  int fork_exit_code = -1;
  const bool fork_launched = lestang::runner::sandbox::RunSandboxedWithLimits(
      workdir, ForkProbe, nullptr, process_limits, &fork_exit_code, &error);
  const bool fork_refused = fork_launched && fork_exit_code == 0;
  Pin("fork_refused", fork_refused);

  int thread_exit_code = -1;
  const bool thread_launched = lestang::runner::sandbox::RunSandboxedWithLimits(
      workdir, ThreadProbe, nullptr, process_limits, &thread_exit_code, &error);
  const bool thread_allowed = thread_launched && thread_exit_code == 0;
  Pin("thread_allowed", thread_allowed);

  lestang::runner::sandbox::SandboxExecutionLimits memory_limits;
  memory_limits.address_space_mib = 256;
  int memory_exit_code = -1;
  const bool memory_launched = lestang::runner::sandbox::RunSandboxedWithLimits(
      workdir, MemoryProbe, nullptr, memory_limits, &memory_exit_code, &error);
  const bool memory_enforced = memory_launched && memory_exit_code == 0;
  if (!memory_enforced) {
    std::fprintf(stderr,
                 "memory diagnostic: launched=%s exit_code=%d error=%s\n",
                 memory_launched ? "true" : "false", memory_exit_code,
                 error.c_str());
  }
  Pin("memory_enforced", memory_enforced);

  int propagated_exit_code = -1;
  const bool propagate_launched = lestang::runner::sandbox::RunSandboxed(
      workdir, Return37, nullptr, &propagated_exit_code, &error);
  const bool exit_code_propagated =
      propagate_launched && propagated_exit_code == 37;
  Pin("exit_code_propagated", exit_code_propagated);

  // End-to-end production adapter: bounded copy, confined callback and SHA-256.
  const bool production_setup = WriteFile(input_path, kInput);
  lestang::worker::JobRequest production_request;
  production_request.job_id = "linux-production-smoke";
  production_request.role = lestang::sandbox::WorkerRole::kNetwork;
  production_request.input_path = input_path;
  production_request.output_path = output_path;
  production_request.limits.memory_mib = 1024;
  production_request.limits.cpu_seconds = 60;
  production_request.limits.max_input_bytes = 1024 * 1024;
  production_request.limits.max_processes = 1;
  production_request.build_mode = lestang::sandbox::BuildMode::kRelease;
  production_request.total_ram_mib = 8192;
  const lestang::worker::JobResult production_result =
      RunJob(production_request);
  actual.clear();
  const bool production_verified =
      production_setup && production_result.exit_code == 0 &&
      ReadFile(output_path, &actual) && actual == kExpectedSha256;
  Pin("production_sha256_verified", production_verified);

  lestang::worker::JobRequest timeout_request = production_request;
  timeout_request.job_id = "linux-wall-clock-smoke";
  timeout_request.role = lestang::sandbox::WorkerRole::kImage;
  timeout_request.limits.wall_clock_seconds = 1;
  timeout_request.output_path = std::string(workdir) + "/timeout-output.txt";
  const lestang::worker::JobResult timeout_result = RunJob(timeout_request);
  const bool wall_clock_timeout_enforced =
      timeout_handler_registered &&
      timeout_result.exit_code == lestang::worker::kExitJobTimeout &&
      timeout_result.error_code == "job_timeout" &&
      access(timeout_request.output_path.c_str(), F_OK) != 0;
  Pin("wall_clock_timeout_enforced", wall_clock_timeout_enforced);

  lestang::worker::JobRequest quick_request = production_request;
  quick_request.job_id = "linux-wall-clock-quick-smoke";
  quick_request.limits.wall_clock_seconds = 1;
  quick_request.output_path = std::string(workdir) + "/quick-output.txt";
  const lestang::worker::JobResult quick_result = RunJob(quick_request);
  const bool quick_wall_clock_not_timeout =
      quick_result.exit_code == 0 &&
      access(quick_request.output_path.c_str(), F_OK) == 0;
  Pin("quick_wall_clock_not_timeout", quick_wall_clock_not_timeout);

  lestang::worker::JobRequest output_request = production_request;
  output_request.job_id = "linux-output-limit-smoke";
  output_request.limits.max_output_bytes = 1;
  output_request.output_path =
      std::string(workdir) + "/output-limit-output.txt";
  const lestang::worker::JobResult output_result = RunJob(output_request);
  const bool output_limit_enforced =
      output_result.exit_code == lestang::worker::kExitOutputTooLarge &&
      output_result.error_code == "output_too_large" &&
      access(output_request.output_path.c_str(), F_OK) != 0;
  Pin("output_limit_enforced", output_limit_enforced);

  lestang::worker::JobRequest cpu_request = production_request;
  cpu_request.job_id = "linux-cpu-timeout-smoke";
  cpu_request.role = lestang::sandbox::WorkerRole::kRender;
  cpu_request.limits.cpu_seconds = 1;
  cpu_request.output_path = std::string(workdir) + "/cpu-timeout-output.txt";
  const lestang::worker::JobResult cpu_result = RunJob(cpu_request);
  const bool cpu_timeout_enforced =
      handler_registered &&
      cpu_result.exit_code == lestang::worker::kExitCpuTimeout &&
      cpu_result.error_code == "cpu_timeout" &&
      access(cpu_request.output_path.c_str(), F_OK) != 0;
  Pin("cpu_timeout_enforced", cpu_timeout_enforced);

  lestang::worker::JobRequest quick_cpu_request = production_request;
  quick_cpu_request.job_id = "linux-cpu-timeout-quick-smoke";
  quick_cpu_request.limits.cpu_seconds = 1;
  quick_cpu_request.output_path =
      std::string(workdir) + "/quick-cpu-output.txt";
  const lestang::worker::JobResult quick_cpu_result = RunJob(quick_cpu_request);
  const bool quick_cpu_not_timeout =
      quick_cpu_result.exit_code == 0 &&
      access(quick_cpu_request.output_path.c_str(), F_OK) == 0;
  Pin("quick_cpu_not_timeout", quick_cpu_not_timeout);

  lestang::worker::JobRequest small_memory_request = production_request;
  small_memory_request.limits.memory_mib = 512;
  small_memory_request.output_path = std::string(workdir) + "/small-output.txt";
  const lestang::worker::JobResult small_memory_result =
      RunJob(small_memory_request);
  const bool memory_policy_refused =
      small_memory_result.exit_code == lestang::worker::kExitSandboxUnavailable &&
      small_memory_result.error_code == "memory_limit_unavailable" &&
      access(small_memory_request.output_path.c_str(), F_OK) != 0;
  Pin("memory_policy_refused", memory_policy_refused);

  lestang::worker::JobRequest many_processes_request = production_request;
  many_processes_request.limits.max_processes = 2;
  many_processes_request.output_path =
      std::string(workdir) + "/many-processes-output.txt";
  const lestang::worker::JobResult many_processes_result =
      RunJob(many_processes_request);
  const bool adapter_process_refused =
      many_processes_result.exit_code ==
          lestang::worker::kExitSandboxUnavailable &&
      many_processes_result.error_code == "process_limit_unavailable";
  Pin("adapter_process_refused", adapter_process_refused);

  lestang::worker::JobRequest missing_handler_request = production_request;
  missing_handler_request.role = lestang::sandbox::WorkerRole::kOcr;
  missing_handler_request.output_path =
      std::string(workdir) + "/missing-handler-output.txt";
  const lestang::worker::JobResult missing_handler_result =
      RunJob(missing_handler_request);
  const bool role_handler_refused =
      missing_handler_result.exit_code ==
          lestang::worker::kExitSandboxUnavailable &&
      missing_handler_result.error_code == "role_handler_unavailable";
  Pin("role_handler_refused", role_handler_refused);

  Pin("setup", setup && large_setup && production_setup && handler_registered &&
                   timeout_handler_registered);
  const bool ok = g_failures == 0;
  std::fprintf(stderr,
               R"json({"event":"linux_sandbox_job_smoke","ok":%s,"profile":"landlock_seccomp","error_code":"%s"})json",
               ok ? "true" : "false", ok ? "none" : "sandbox_job_failed");
  std::fprintf(stderr, "\n");

  unlink(input_path.c_str());
  unlink(output_path.c_str());
  unlink(small_memory_request.output_path.c_str());
  unlink(many_processes_request.output_path.c_str());
  unlink(missing_handler_request.output_path.c_str());
  unlink(timeout_request.output_path.c_str());
  unlink(quick_request.output_path.c_str());
  unlink(output_request.output_path.c_str());
  unlink(cpu_request.output_path.c_str());
  unlink(quick_cpu_request.output_path.c_str());
  rmdir(workdir);
  return ok ? 0 : 1;
}
