/* Portable job contract for the confined native worker.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_NATIVE_WORKER_JOB_H
#define LESTANG_NATIVE_WORKER_JOB_H

#include "../common/resource_limits.h"

#include <string>

namespace lestang::worker {

constexpr int kExitInvalidRequest = 2;
constexpr int kExitSandboxUnavailable = 3;

struct JobRequest {
  std::string job_id;
  lestang::sandbox::WorkerRole role = lestang::sandbox::WorkerRole::kRender;
  std::string input_path;
  std::string output_path;
  lestang::sandbox::ResourceLimits limits;
};

struct JobResult {
  int exit_code = 0;
  std::string error_code;
  std::string message;
};

bool ParseJobRole(const std::string& value, lestang::sandbox::WorkerRole* role);
bool ValidateJobRequest(const JobRequest& request, std::string* error);
JobResult RunJob(const JobRequest& request);

/* Structured refusal log. Hostile paths never enter the record. */
std::string JobRefusalJson(const JobRequest& request,
                           const JobResult& result,
                           int pid,
                           const std::string& timestamp_utc);

}  // namespace lestang::worker

#endif  // LESTANG_NATIVE_WORKER_JOB_H
