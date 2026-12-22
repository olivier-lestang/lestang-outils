/* Deterministic contract tests for the fail-closed native worker.
   SPDX-License-Identifier: MIT. */
#include "job.h"

#include <cstdio>
#include <string>

namespace {

int g_failures = 0;

void Pin(const char* name, bool condition) {
  if (condition) {
    std::fprintf(stderr, "OK %s\n", name);
  } else {
    std::fprintf(stderr, "NOT OK %s\n", name);
    ++g_failures;
  }
}

lestang::worker::JobRequest ValidRequest() {
  lestang::worker::JobRequest request;
  request.job_id = "ocr-001";
  request.role = lestang::sandbox::WorkerRole::kOcr;
  request.input_path = "/tmp/hostile-input.pdf";
  request.output_path = "/tmp/hostile-output.pdf";
  request.limits.memory_mib = 1024;
  request.limits.cpu_seconds = 30;
  request.limits.max_input_bytes = 104857600;
  request.limits.max_processes = 4;
  return request;
}

}  // namespace

int main() {
  using lestang::worker::JobRequest;
  using lestang::worker::JobResult;

  lestang::sandbox::WorkerRole role = lestang::sandbox::WorkerRole::kRender;
  Pin("parse OCR role", lestang::worker::ParseJobRole("ocr", &role) &&
                           role == lestang::sandbox::WorkerRole::kOcr);
  Pin("reject unknown role", !lestang::worker::ParseJobRole("unknown", &role));

  const JobRequest valid = ValidRequest();
  std::string error;
  Pin("valid request passes validation",
      lestang::worker::ValidateJobRequest(valid, &error));

  const JobResult refused = lestang::worker::RunJob(valid);
  Pin("valid hostile job fails closed", refused.exit_code ==
                                               lestang::worker::kExitSandboxUnavailable);
  Pin("refusal names the unavailable backend",
      refused.error_code == "sandbox_backend_unavailable");

  const std::string json = lestang::worker::JobRefusalJson(
      valid, refused, 42, "2026-12-21T22:15:00Z");
  Pin("log keeps the job id", json.find("\"job_id\": \"ocr-001\"") != std::string::npos);
  Pin("log keeps the pid", json.find("\"pid\": 42") != std::string::npos);
  Pin("log keeps UTC", json.find("2026-12-21T22:15:00Z") != std::string::npos);
  Pin("log keeps the stage", json.find("sandbox_backend") != std::string::npos);
  Pin("log never keeps the input path",
      json.find("hostile-input.pdf") == std::string::npos);
  Pin("log never keeps the output path",
      json.find("hostile-output.pdf") == std::string::npos);

  JobRequest invalid = valid;
  invalid.job_id = "hostile/job";
  Pin("hostile job id is refused",
      !lestang::worker::ValidateJobRequest(invalid, &error));
  const std::string invalid_json = lestang::worker::JobRefusalJson(
      invalid, refused, 42, "2026-12-21T22:15:00Z");
  Pin("invalid job id is replaced in logs",
      invalid_json.find("\"job_id\": \"invalid\"") != std::string::npos);
  Pin("invalid job id never reaches logs",
      invalid_json.find("hostile/job") == std::string::npos);

  invalid = valid;
  invalid.limits.memory_mib = 63;
  Pin("memory below the policy floor is refused",
      !lestang::worker::ValidateJobRequest(invalid, &error));

  invalid = valid;
  invalid.input_path.clear();
  Pin("missing input path is refused",
      !lestang::worker::ValidateJobRequest(invalid, &error));

  if (g_failures != 0) {
    std::fprintf(stderr, "native worker smoke failed: %d pin(s)\n", g_failures);
    return 1;
  }
  std::fprintf(stderr, "native worker smoke answered all its pins\n");
  return 0;
}
