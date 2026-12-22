/* Fail-closed job contract for the confined native worker.
   SPDX-License-Identifier: MIT. */
#include "job.h"

#include "../common/worker_measurement.h"

#include <sstream>
#include <string>

namespace lestang::worker {
namespace {

bool IsKnownRole(lestang::sandbox::WorkerRole role) {
  return std::string(lestang::sandbox::WorkerRoleName(role)) != "unknown";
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
    return fail("role must be render, ocr, image or network");
  }
  if (request.input_path.empty()) {
    return fail("input_path is required");
  }
  if (request.output_path.empty()) {
    return fail("output_path is required");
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
  JobResult refusal;
  if (!AuthorizeJobBackend(request, SandboxBackend::kUnavailable,
                           SandboxBackendCapabilities{}, &refusal)) {
    return refusal;
  }

  // Defense in depth: no unavailable backend can authorize execution.
  return JobResult{
      kExitSandboxUnavailable,
      "sandbox_backend_unavailable",
      "native sandbox backend is not ready; input was not processed"};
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
