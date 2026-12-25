/* Portable job contract for the confined native worker.
    */
#ifndef LESTANG_NATIVE_WORKER_JOB_H
#define LESTANG_NATIVE_WORKER_JOB_H

#include "../common/resource_limits.h"

#include <string>

namespace lestang::worker {

constexpr int kExitInvalidRequest = 2;
constexpr int kExitSandboxUnavailable = 3;
constexpr int kExitJobTimeout = 7;
constexpr int kExitCpuTimeout = 8;

enum class SandboxBackend {
  kUnavailable,
  kLinuxLandlockSeccomp,
  kMacOSAppSandbox,
  kWindowsAppContainer,
};

struct SandboxBackendCapabilities {
  bool filesystem_isolation = false;
  bool network_isolation = false;
  bool cpu_limit = false;
  // Memory enforcement includes the Windows compatibility policy.
  bool memory_limit = false;
  // This means a per-job process limit, never a per-user RLIMIT_NPROC.
  bool process_limit = false;
};

struct JobRequest {
  std::string job_id;
  lestang::sandbox::WorkerRole role = lestang::sandbox::WorkerRole::kRender;
  std::string input_path;
  std::string output_path;
  lestang::sandbox::ResourceLimits limits;
  lestang::sandbox::BuildMode build_mode = lestang::sandbox::BuildMode::kRelease;
  // Zero means that the machine RAM probe failed or is unavailable.
  std::int64_t total_ram_mib = 0;
  // Lot 597: the validated role parameters of the job, a compact JSON
  // object string such as {"page":2,"dpi":200}. Empty keeps the handler
  // defaults of lot 596. The worker parses the string strictly; anything
  // beyond the accepted page and dpi integers is an invalid_params refusal.
  std::string role_params;
  // Lot 599: the opening secret of the document. It never rides the
  // command line and never walks the role params JSON: the caller
  // writes it into the per-job password file, the worker CLI reads it
  // with --password-file. Empty keeps the passwordless open of the
  // earlier lots.
  std::string password;
};

struct JobResult {
  int exit_code = 0;
  std::string error_code;
  std::string message;
};

bool ParseJobRole(const std::string& value, lestang::sandbox::WorkerRole* role);
bool ParseBuildMode(const std::string& value, lestang::sandbox::BuildMode* mode);
bool ValidateJobRequest(const JobRequest& request, std::string* error);
JobResult RunJob(const JobRequest& request);

/* Production backends register one adapter per sandbox backend. Registration
   happens during static initialization; without a registered adapter RunJob
   remains fail-closed. The registry is not mutated while jobs are running. */
using JobBackendAdapter = JobResult (*)(const JobRequest& request);
bool RegisterJobBackend(SandboxBackend backend, JobBackendAdapter adapter);

/* Authorizes an explicitly selected backend without opening input or output.
   A true result only authorizes a backend adapter; it does not execute a job.
   Every mandatory capability must be present, including memory and per-job
   process limits, before hostile input can be enabled. */
bool AuthorizeJobBackend(const JobRequest& request, SandboxBackend backend,
                         const SandboxBackendCapabilities& capabilities,
                         JobResult* refusal);
const char* SandboxBackendName(SandboxBackend backend);

/* Structured refusal log. Hostile paths never enter the record. */
std::string JobRefusalJson(const JobRequest& request,
                           const JobResult& result,
                           int pid,
                           const std::string& timestamp_utc);

}  // namespace lestang::worker

#endif  // LESTANG_NATIVE_WORKER_JOB_H
