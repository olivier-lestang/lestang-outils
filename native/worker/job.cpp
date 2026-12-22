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

JobResult RunJob(const JobRequest& request) {
  std::string error;
  if (!ValidateJobRequest(request, &error)) {
    return JobResult{kExitInvalidRequest, "invalid_request", error};
  }

  // The macOS App Sandbox backend is not ready yet. A valid hostile job is
  // refused explicitly; there is no silent in-process fallback.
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
