/* Headless entry point of the confined native worker (refactored).
   SPDX-License-Identifier: MIT. */
#include <cstdio>
#include <string>

#include "job.h"
#include "job_callback.h"
#include "cli_parser.h"
#include "xpc_probes.h"

#include "../common/worker_measurement.h"

namespace {

using lestang::worker::JobRequest;
using lestang::worker::JobResult;

bool WriteResultJson(const std::string& path, const JobRequest& request,
                     const JobResult& result) {
  if (path.empty()) return true;
  const std::string safe_job_id =
      lestang::sandbox::IsSafeMeasurementId(request.job_id) ? request.job_id
                                                            : "invalid";
  std::ostringstream out;
  out << "{\"event\": \"worker_result\",";
  out << "\"timestamp_utc\": "
      << lestang::sandbox::JsonString(
             lestang::sandbox::NowUtcTimestamp())
      << ",";
  out << "\"job_id\": " << lestang::sandbox::JsonString(safe_job_id) << ",";
  out << "\"role\": "
      << lestang::sandbox::JsonString(
             lestang::sandbox::WorkerRoleName(request.role))
      << ",";
  out << "\"pid\": " << CurrentPid() << ",";
  out << "\"exit_code\": " << result.exit_code << ",";
  out << "\"error_code\": "
      << lestang::sandbox::JsonString(result.error_code) << ",";
  out << "\"message\": " << lestang::sandbox::JsonString(result.message)
      << "}";

  std::ofstream output(path, std::ios::binary | std::ios::trunc);
  if (!output) return false;
  const std::string json = out.str();
  output.write(json.data(), static_cast<std::streamsize>(json.size()));
  output.flush();
  return static_cast<bool>(output);
}

int EmitRefusal(const JobRequest& request, const JobResult& result,
                const std::string& result_json_path = std::string()) {
  if (!result_json_path.empty()) {
    WriteResultJson(result_json_path, request, result);
  }
  const std::string json = lestang::worker::JobRefusalJson(
      request, result, CurrentPid(), lestang::sandbox::NowUtcTimestamp());
  std::fprintf(stderr, "%s\n", json.c_str());
  return result.exit_code;
}

}  // namespace

int main(int argc, char** argv) {
#if defined(__APPLE__)
  // XPC probe commands
  if (argc == 2 && std::string(argv[1]) == "--xpc-self-test") {
    return lestang::worker::RunXPCSelfTest();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-process-probe") {
    return lestang::worker::RunXPCProcessProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-probe") {
    return lestang::worker::RunXPCNetworkProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-external-probe") {
    return lestang::worker::RunXPCExternalNetworkProbe();
  }
  if (argc >= 2 && std::string(argv[1]) == "--apply-limits") {
    return lestang::worker::RunXPCApplyLimits(argc, argv);
  }
  if (argc >= 4 && std::string(argv[1]) == "--xpc-resource-probe") {
    return lestang::worker::RunXPCResourceProbe(argc, argv);
  }
  if (argc >= 8 && std::string(argv[1]) == "--xpc-pdf-render") {
    return lestang::worker::RunXPCPdfRender(argc, argv);
  }
#endif

  JobRequest request;
  JobResult parse_result;
  std::string result_json_path;

  const int parse_code = lestang::worker::ParseCommandLine(
      argc, argv, &request, &parse_result, &result_json_path);
  if (parse_code != 0) {
    return EmitRefusal(request, parse_result, result_json_path);
  }

  const JobResult result = lestang::worker::RunJob(request);
  if (result.exit_code == 0) {
    if (!result_json_path.empty() &&
        !WriteResultJson(result_json_path, request, result)) {
      const JobResult write_failure{
          lestang::worker::kExitJobCallbackFailed, "result_write_failed",
          "cannot write the structured worker result"};
      return EmitRefusal(request, write_failure, result_json_path);
    }
    return 0;
  }
  return EmitRefusal(request, result, result_json_path);
}
