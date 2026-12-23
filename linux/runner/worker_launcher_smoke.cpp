/* Runtime contract tests for the native Linux worker launcher.
   SPDX-License-Identifier: MIT. */
#include "worker_launcher.h"

#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

#include <fstream>
#include <string>
#include <vector>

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

bool FileExists(const std::string& path) {
  struct stat status {};
  return stat(path.c_str(), &status) == 0;
}

std::string ReadSmallFile(const std::string& path) {
  std::ifstream input(path, std::ios::binary);
  char buffer[128]{};
  input.read(buffer, sizeof(buffer));
  return std::string(buffer, static_cast<std::size_t>(input.gcount()));
}

lestang::worker::JobRequest ValidRequest(const std::string& input,
                                         const std::string& output,
                                         lestang::sandbox::WorkerRole role) {
  lestang::worker::JobRequest request;
  request.job_id = "launcher-smoke";
  request.role = role;
  request.input_path = input;
  request.output_path = output;
  request.limits.memory_mib = 1024;
  request.limits.cpu_seconds = 5;
  request.limits.max_input_bytes = 3;
  request.limits.max_output_bytes = 64;
  request.limits.max_processes = 1;
  request.limits.wall_clock_seconds = 30;
  request.build_mode = lestang::sandbox::BuildMode::kRelease;
  request.total_ram_mib = 8192;
  return request;
}

}  // namespace

int main(int argc, char** argv) {
  if (argc != 3) {
    std::fprintf(stderr,
                 "Usage: worker_launcher_smoke WORKER SLEEP_HELPER\n");
    return 2;
  }
  const std::string worker = argv[1];
  const std::string sleep_helper = argv[2];

  const char* temp_root = getenv("TMPDIR");
  if (temp_root == nullptr || temp_root[0] != '/') temp_root = "/tmp";
  std::string directory_template(temp_root);
  if (directory_template.back() != '/') directory_template.push_back('/');
  directory_template += "lestang-launcher-smoke-XXXXXX";
  std::vector<char> directory_buffer(directory_template.begin(),
                                     directory_template.end());
  directory_buffer.push_back(0);
  if (mkdtemp(directory_buffer.data()) == nullptr) {
    std::fprintf(stderr, "cannot create smoke directory\n");
    return 1;
  }
  const std::string root = directory_buffer.data();
  const std::string input = root + "/input.bin";
  const std::string network_output = root + "/network.bin";
  const std::string render_output = root + "/render.bin";
  const std::string missing_output = root + "/missing.bin";
  const std::string true_output = root + "/true.bin";
  const std::string timeout_output = root + "/timeout.bin";
  {
    std::ofstream output(input, std::ios::binary | std::ios::trunc);
    output << "abc";
  }

  lestang::worker::JobRequest invalid =
      ValidRequest(input, missing_output, lestang::sandbox::WorkerRole::kNetwork);
  invalid.job_id = "unsafe job id";
  const auto invalid_result = lestang::runner::RunLinuxWorker(worker, invalid);
  Pin("invalid request is refused before exec",
      invalid_result.exit_code == lestang::worker::kExitInvalidRequest &&
          invalid_result.error_code == "invalid_request" &&
          !invalid_result.has_structured_result);

  const auto missing_worker = lestang::runner::RunLinuxWorker(
      "/tmp/lestang-worker-does-not-exist-578",
      ValidRequest(input, missing_output, lestang::sandbox::WorkerRole::kNetwork));
  Pin("missing packaged worker fails closed",
      missing_worker.error_code == "worker_unavailable" &&
          !missing_worker.has_structured_result &&
          !FileExists(missing_output));

  const auto network = lestang::runner::RunLinuxWorker(
      worker,
      ValidRequest(input, network_output, lestang::sandbox::WorkerRole::kNetwork));
  Pin("network role returns a bounded structured success",
      network.exit_code == 0 && network.has_structured_result &&
          network.result_json.find("\"exit_code\": 0") != std::string::npos &&
          ReadSmallFile(network_output) ==
              "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");

  const auto render = lestang::runner::RunLinuxWorker(
      worker,
      ValidRequest(input, render_output, lestang::sandbox::WorkerRole::kRender));
  Pin("hostile render role stays refused without output",
      render.exit_code == lestang::worker::kExitSandboxUnavailable &&
          render.has_structured_result &&
          render.result_json.find("role_handler_unavailable") !=
              std::string::npos &&
          !FileExists(render_output));

  const char* true_path =
      access("/bin/true", X_OK) == 0 ? "/bin/true" : "/usr/bin/true";
  const auto missing_result = lestang::runner::RunLinuxWorker(
      true_path,
      ValidRequest(input, true_output, lestang::sandbox::WorkerRole::kNetwork));
  Pin("a worker without a structured result is an explicit protocol error",
      !missing_result.has_structured_result &&
          missing_result.error_code == "worker_result_missing");

  auto timeout_request =
      ValidRequest(input, timeout_output, lestang::sandbox::WorkerRole::kNetwork);
  timeout_request.job_id = "launcher-smoke-timeout";
  timeout_request.limits.wall_clock_seconds = 1;
  const auto timeout =
      lestang::runner::RunLinuxWorker(sleep_helper, timeout_request);
  Pin("the watchdog kills a stuck worker process group",
      timeout.timed_out && timeout.error_code == "job_timeout" &&
          !timeout.has_structured_result && !FileExists(timeout_output));

  unlink(input.c_str());
  unlink(network_output.c_str());
  unlink(render_output.c_str());
  unlink(missing_output.c_str());
  unlink(true_output.c_str());
  unlink(timeout_output.c_str());
  rmdir(root.c_str());

  if (g_failures != 0) {
    std::fprintf(stderr, "Linux worker launcher smoke failed: %d pin(s)\n",
                 g_failures);
    return 1;
  }
  std::fprintf(stderr, "Linux worker launcher smoke answered all its pins\n");
  return 0;
}
