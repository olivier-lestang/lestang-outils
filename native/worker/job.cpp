/* Fail-closed job contract for the confined native worker.
    */
#include "job.h"

#include "../common/worker_measurement.h"

#include <sstream>
#include <string>

namespace lestang::worker {
namespace {

bool IsKnownRole(lestang::sandbox::WorkerRole role) {
  return std::string(lestang::sandbox::WorkerRoleName(role)) != "unknown";
}

struct BackendRegistryEntry {
  SandboxBackend backend;
  JobBackendAdapter adapter;
};

BackendRegistryEntry g_backend_registry[] = {
    {SandboxBackend::kLinuxLandlockSeccomp, nullptr},
    {SandboxBackend::kMacOSAppSandbox, nullptr},
    {SandboxBackend::kWindowsAppContainer, nullptr},
};

JobBackendAdapter FindJobBackend(SandboxBackend backend) {
  for (auto& entry : g_backend_registry) {
    if (entry.backend == backend) return entry.adapter;
  }
  return nullptr;
}

SandboxBackend CurrentPlatformBackend() {
#if defined(__linux__)
  return SandboxBackend::kLinuxLandlockSeccomp;
#elif defined(__APPLE__)
  return SandboxBackend::kMacOSAppSandbox;
#elif defined(_WIN32)
  return SandboxBackend::kWindowsAppContainer;
#else
  return SandboxBackend::kUnavailable;
#endif
}

}  // namespace

bool ParseJobRole(const std::string& value, lestang::sandbox::WorkerRole* role) {
  if (role == nullptr) return false;
  if (value == "render") {
    *role = lestang::sandbox::WorkerRole::kRender;
    return true;
  }
  if (value == "ocr") {
    *role = lestang::sandbox::WorkerRole::kOcr;
    return true;
  }
  if (value == "image") {
    *role = lestang::sandbox::WorkerRole::kImage;
    return true;
  }
  if (value == "network") {
    *role = lestang::sandbox::WorkerRole::kNetwork;
    return true;
  }
  // Lot 600: the document structure reads ride their own role so the
  // render parser never accepts a kind key and the read parser never
  // accepts a page.
  if (value == "read") {
    *role = lestang::sandbox::WorkerRole::kRead;
    return true;
  }
  return false;
}

bool ParseBuildMode(const std::string& value, lestang::sandbox::BuildMode* mode) {
  if (mode == nullptr) return false;
  if (value == "debug") {
    *mode = lestang::sandbox::BuildMode::kDebug;
    return true;
  }
  if (value == "profile") {
    *mode = lestang::sandbox::BuildMode::kProfile;
    return true;
  }
  if (value == "release") {
    *mode = lestang::sandbox::BuildMode::kRelease;
    return true;
  }
  return false;
}

bool ValidateJobRequest(const JobRequest& request, std::string* error) {
  const auto fail = [error](const char* message) {
    if (error != nullptr) *error = message;
    return false;
  };
  if (!lestang::sandbox::IsSafeMeasurementId(request.job_id)) {
    return fail("job_id must contain only safe identifier characters");
  }
  if (!IsKnownRole(request.role)) {
    return fail("role must be render, read, ocr, image or network");
  }
  if (request.input_path.empty()) {
    return fail("input_path is required");
  }
  if (request.output_path.empty()) {
    return fail("output_path is required");
  }
  if (!lestang::sandbox::IsValidBuildMode(request.build_mode)) {
    return fail("build_mode must be debug, profile or release");
  }
  if (request.total_ram_mib < 0) {
    return fail("total_ram_mib cannot be negative");
  }
  return lestang::sandbox::ValidateResourceLimits(request.limits, error);
}

const char* SandboxBackendName(SandboxBackend backend) {
  switch (backend) {
    case SandboxBackend::kUnavailable:
      return "unavailable";
    case SandboxBackend::kLinuxLandlockSeccomp:
      return "linux_landlock_seccomp";
    case SandboxBackend::kMacOSAppSandbox:
      return "macos_app_sandbox";
    case SandboxBackend::kWindowsAppContainer:
      return "windows_app_container";
  }
  return "unknown";
}

bool RegisterJobBackend(SandboxBackend backend, JobBackendAdapter adapter) {
  if (adapter == nullptr || backend == SandboxBackend::kUnavailable) return false;
  for (auto& entry : g_backend_registry) {
    if (entry.backend == backend) {
      entry.adapter = adapter;
      return true;
    }
  }
  return false;
}

bool AuthorizeJobBackend(const JobRequest& request, SandboxBackend backend,
                         const SandboxBackendCapabilities& capabilities,
                         JobResult* refusal) {
  if (refusal == nullptr) return false;
  *refusal = JobResult{};

  std::string error;
  if (!ValidateJobRequest(request, &error)) {
    *refusal = JobResult{kExitInvalidRequest, "invalid_request", error};
    return false;
  }
  const auto refuse = [refusal](const char* error_code, const char* message) {
    *refusal = JobResult{kExitSandboxUnavailable, error_code, message};
    return false;
  };

  const bool known_backend =
      backend == SandboxBackend::kLinuxLandlockSeccomp ||
      backend == SandboxBackend::kMacOSAppSandbox ||
      backend == SandboxBackend::kWindowsAppContainer;
  if (!known_backend) {
    return refuse("sandbox_backend_unavailable",
                  "native sandbox backend is not ready; input was not processed");
  }
  if (!capabilities.filesystem_isolation ||
      !capabilities.network_isolation || !capabilities.cpu_limit) {
    return refuse("sandbox_capability_unavailable",
                  "selected backend lacks a mandatory sandbox capability");
  }
  if (!capabilities.memory_limit) {
    return refuse("memory_limit_unavailable",
                  "selected backend does not enforce the memory policy");
  }
  if (!capabilities.process_limit) {
    return refuse("process_limit_unavailable",
                  "selected backend does not enforce a per-job process limit");
  }
  return true;
}

JobResult RunJob(const JobRequest& request) {
  std::string error;
  if (!ValidateJobRequest(request, &error)) {
    return JobResult{kExitInvalidRequest, "invalid_request", error};
  }

  const SandboxBackend backend = CurrentPlatformBackend();
  const JobBackendAdapter adapter = FindJobBackend(backend);
  if (backend == SandboxBackend::kUnavailable || adapter == nullptr) {
    // Defense in depth: no unregistered backend can execute a hostile job.
    return JobResult{
        kExitSandboxUnavailable,
        "sandbox_backend_unavailable",
        "native sandbox backend is not ready; input was not processed"};
  }
  return adapter(request);
}

std::string JobRefusalJson(const JobRequest& request,
                           const JobResult& result,
                           int pid,
                           const std::string& timestamp_utc) {
  const std::string safe_job_id =
      lestang::sandbox::IsSafeMeasurementId(request.job_id) ? request.job_id : "invalid";
  std::ostringstream out;
  out << "{\"event\": \"job_refused\",";
  out << "\"timestamp_utc\": " << lestang::sandbox::JsonString(timestamp_utc) << ",";
  out << "\"job_id\": " << lestang::sandbox::JsonString(safe_job_id) << ",";
  out << "\"pid\": " << pid << ",";
  out << "\"role\": "
      << lestang::sandbox::JsonString(lestang::sandbox::WorkerRoleName(request.role)) << ",";
  out << "\"stage\": \"sandbox_backend\",";
  out << "\"error_code\": " << lestang::sandbox::JsonString(result.error_code) << ",";
  out << "\"message\": " << lestang::sandbox::JsonString(result.message) << "}";
  return out.str();
}

}  // namespace lestang::worker
