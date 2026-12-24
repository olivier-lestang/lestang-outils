/* Headless entry point of the confined native worker.
   SPDX-License-Identifier: MIT. */
#include "job.h"
#include "job_callback.h"

#include "../pdf_crypt/pdf_crypt_native.h"

#include "../common/worker_measurement.h"

#include <cerrno>
#include <cstring>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <string>

#if defined(_WIN32)
#include <process.h>
#else
#include <unistd.h>
#endif

#if defined(__APPLE__)
#include <arpa/inet.h>
#include <mach/mach.h>
#include <netinet/in.h>
#include <signal.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/types.h>
#include <sys/wait.h>
#endif

namespace {

using lestang::worker::JobRequest;
using lestang::worker::JobResult;

int CurrentPid() {
#if defined(_WIN32)
  return _getpid();
#else
  return static_cast<int>(getpid());
#endif
}

void PrintUsage() {
  std::fprintf(stderr,
               "Usage: LestangPdfEditorHelper --job-id ID "
               "--role render|ocr|image|network --input PATH --output PATH "
               "[--memory-mib N] [--cpu-seconds N] [--max-input-bytes N] "
               "[--max-output-bytes N] [--max-processes N] "
               "[--wall-clock-seconds N] "
               "[--build-mode debug|profile|release] "
               "[--total-ram-mib N] [--result-json PATH]\n"
               "The worker fails closed when no sandbox backend is registered.\n");
}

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

bool ParseNonNegative(const std::string& value, std::int64_t* output) {
  if (value.empty() || output == nullptr) return false;
  errno = 0;
  char* end = nullptr;
  const long long parsed = std::strtoll(value.c_str(), &end, 10);
  if (errno == ERANGE || end != value.c_str() + value.size() || parsed < 0) {
    return false;
  }
  *output = static_cast<std::int64_t>(parsed);
  return true;
}


#if defined(__APPLE__)
struct ProbeChildOutcome {
  bool fork_failed = false;
  int fork_error = 0;
  bool wait_failed = false;
  bool timed_out = false;
  int exit_code = -1;
  int term_signal = 0;
};

int ProbeExitZero() { return 0; }

int ProbeCpuChild() {
  struct rlimit limit;
  limit.rlim_cur = 1;
  limit.rlim_max = 2;
  if (setrlimit(RLIMIT_CPU, &limit) != 0) return 100;
  volatile unsigned long value = 0;
  for (;;) {
    ++value;
  }
  return 0;
}

int ProbeSleepChild() {
  sleep(10);
  return 0;
}

int ProbeMemoryChild() {
#ifdef RLIMIT_AS
  mach_task_basic_info_data_t info;
  mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
  if (task_info(mach_task_self(), MACH_TASK_BASIC_INFO,
                reinterpret_cast<task_info_t>(&info), &count) != KERN_SUCCESS) {
    return 101;
  }
  const std::uint64_t margin = 64ULL * 1024 * 1024;
  const std::uint64_t limit_value = info.virtual_size + margin;
  if (limit_value < info.virtual_size) return 102;
  struct rlimit limit;
  limit.rlim_cur = static_cast<rlim_t>(limit_value);
  limit.rlim_max = limit.rlim_cur;
  if (setrlimit(RLIMIT_AS, &limit) != 0) return 103;
  errno = 0;
  const std::size_t allocation_size = 128ULL * 1024 * 1024;
  void* allocation = std::malloc(allocation_size);
  if (allocation == nullptr) {
    return errno == ENOMEM ? 104 : 105;
  }
  std::free(allocation);
  return 0;
#else
  return 106;
#endif
}

ProbeChildOutcome RunProbeChild(int (*child_main)(), int timeout_ms) {
  ProbeChildOutcome outcome;
  const pid_t pid = fork();
  if (pid < 0) {
    outcome.fork_failed = true;
    outcome.fork_error = errno;
    return outcome;
  }
  if (pid == 0) {
    _exit(child_main());
  }

  int status = 0;
  for (int elapsed = 0; elapsed < timeout_ms; elapsed += 10) {
    const pid_t waited = waitpid(pid, &status, WNOHANG);
    if (waited == pid) {
      if (WIFEXITED(status)) outcome.exit_code = WEXITSTATUS(status);
      if (WIFSIGNALED(status)) outcome.term_signal = WTERMSIG(status);
      return outcome;
    }
    if (waited < 0) {
      outcome.wait_failed = true;
      kill(pid, SIGKILL);
      waitpid(pid, &status, 0);
      return outcome;
    }
    usleep(10000);
  }

  outcome.timed_out = true;
  kill(pid, SIGKILL);
  waitpid(pid, &status, 0);
  if (WIFEXITED(status)) outcome.exit_code = WEXITSTATUS(status);
  if (WIFSIGNALED(status)) outcome.term_signal = WTERMSIG(status);
  return outcome;
}

void ProbeFilesystemStatus(std::string* inside_write,
                           std::string* outside_write) {
  *inside_write = "error";
  *outside_write = "error";
  const char* tmp = std::getenv("TMPDIR");
  std::string base = (tmp != nullptr && *tmp != '\0') ? tmp : "/tmp";
  if (base.empty() || base.back() != '/') base.push_back('/');
  std::string pattern = base + "lestang-app-sandbox-probe-XXXXXX";
  if (mkdtemp(&pattern[0]) == nullptr) return;
  const std::string workdir(pattern);

  const std::string inside_path = workdir + "/inside.bin";
  {
    std::ofstream output(inside_path, std::ios::binary | std::ios::trunc);
    output << "probe";
    output.flush();
    *inside_write = output ? "ok" : "refused";
  }

  const std::string outside_path =
      "/tmp/lestang-app-sandbox-probe-outside-" +
      std::to_string(static_cast<long long>(getpid())) + ".bin";
  {
    std::ofstream output(outside_path, std::ios::binary | std::ios::trunc);
    if (output) {
      output << "probe";
      output.flush();
      *outside_write = output ? "allowed" : "refused";
    } else {
      *outside_write = "refused";
    }
  }

  std::remove(outside_path.c_str());
  std::remove(inside_path.c_str());
  rmdir(workdir.c_str());
}

std::string ProbeNetworkStatus() {
  const int server = socket(AF_INET, SOCK_STREAM, 0);
  if (server < 0) {
    return (errno == EPERM || errno == EACCES) ? "refused" : "socket_error";
  }

  sockaddr_in address{};
  address.sin_family = AF_INET;
  address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  address.sin_port = 0;
  if (bind(server, reinterpret_cast<sockaddr*>(&address),
           sizeof(address)) != 0 ||
      listen(server, 1) != 0) {
    const int error = errno;
    close(server);
    return (error == EPERM || error == EACCES) ? "refused" : "listen_error";
  }

  socklen_t address_size = sizeof(address);
  if (getsockname(server, reinterpret_cast<sockaddr*>(&address),
                  &address_size) != 0) {
    close(server);
    return "address_error";
  }

  const int client = socket(AF_INET, SOCK_STREAM, 0);
  if (client < 0) {
    const int error = errno;
    close(server);
    return (error == EPERM || error == EACCES) ? "refused" : "socket_error";
  }
  const int connected =
      connect(client, reinterpret_cast<sockaddr*>(&address), sizeof(address));
  const int connect_error = errno;
  close(client);
  close(server);
  if (connected == 0) return "allowed";
  return (connect_error == EPERM || connect_error == EACCES)
             ? "refused"
             : "connect_error";
}

std::string ProbeProcessStatus(const ProbeChildOutcome& outcome) {
  if (outcome.fork_failed) {
    if (outcome.fork_error == EPERM) return "refused_epperm";
    if (outcome.fork_error == EAGAIN) return "fork_eagain_not_per_job";
    return "fork_error";
  }
  if (outcome.wait_failed) return "wait_error";
  if (outcome.timed_out) return "child_timeout";
  return "allowed";
}

std::string ProbeCpuStatus(const ProbeChildOutcome& outcome) {
  if (outcome.fork_failed) return "fork_unavailable";
  if (outcome.wait_failed) return "wait_error";
  if (outcome.timed_out) return "watchdog_killed";
  if (outcome.term_signal == SIGXCPU || outcome.term_signal == SIGKILL) {
    return "enforced";
  }
  if (outcome.exit_code == 100) return "setrlimit_refused";
  return "not_enforced";
}

std::string ProbeMemoryStatus(const ProbeChildOutcome& outcome) {
  if (outcome.fork_failed) return "fork_unavailable";
  if (outcome.wait_failed) return "wait_error";
  if (outcome.timed_out) return "watchdog_killed";
  if (outcome.exit_code == 104) return "enforced";
  if (outcome.exit_code == 0) return "not_enforced";
  if (outcome.exit_code == 103) return "setrlimit_refused";
  if (outcome.term_signal == SIGKILL) return "killed";
  return "error";
}

std::string ProbeWallClockStatus(const ProbeChildOutcome& outcome) {
  if (outcome.fork_failed) return "fork_unavailable";
  if (outcome.wait_failed) return "wait_error";
  return outcome.timed_out ? "enforced" : "not_enforced";
}

int RunAppSandboxProbe(int argc, char** argv) {
  std::string result_path;
  for (int i = 2; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--result-json" && i + 1 < argc) {
      result_path = argv[++i];
    } else {
      std::fprintf(stderr,
                   "{\"event\":\"macos_app_sandbox_probe\",\"ok\":false,\"error_code\":\"invalid_request\"}\n");
      return lestang::worker::kExitInvalidRequest;
    }
  }
  if (result_path.empty()) {
    std::fprintf(stderr,
                 "{\"event\":\"macos_app_sandbox_probe\",\"ok\":false,\"error_code\":\"result_json_required\"}\n");
    return lestang::worker::kExitInvalidRequest;
  }

  std::string inside_write;
  std::string outside_write;
  ProbeFilesystemStatus(&inside_write, &outside_write);
  const std::string network_status = ProbeNetworkStatus();

  const ProbeChildOutcome process = RunProbeChild(ProbeExitZero, 1000);
  const std::string process_status = ProbeProcessStatus(process);
  const ProbeChildOutcome cpu = RunProbeChild(ProbeCpuChild, 5000);
  const std::string cpu_status = ProbeCpuStatus(cpu);
  const ProbeChildOutcome memory = RunProbeChild(ProbeMemoryChild, 5000);
  const std::string memory_status = ProbeMemoryStatus(memory);
  const ProbeChildOutcome wall_clock = RunProbeChild(ProbeSleepChild, 1000);
  const std::string wall_clock_status = ProbeWallClockStatus(wall_clock);

  const bool ok = inside_write == "ok" && outside_write == "refused" &&
                  network_status == "refused" &&
                  process_status == "refused_epperm" &&
                  cpu_status == "enforced" && memory_status == "enforced" &&
                  wall_clock_status == "enforced";

  std::ostringstream out;
  out << "{\"event\":\"macos_app_sandbox_probe\",";
  out << "\"timestamp_utc\":"
      << lestang::sandbox::JsonString(lestang::sandbox::NowUtcTimestamp())
      << ",";
  out << "\"ok\":" << (ok ? "true" : "false") << ",";
  out << "\"filesystem_inside_write\":"
      << lestang::sandbox::JsonString(inside_write) << ",";
  out << "\"filesystem_outside_write\":"
      << lestang::sandbox::JsonString(outside_write) << ",";
  out << "\"network\":" << lestang::sandbox::JsonString(network_status) << ",";
  out << "\"process_creation\":"
      << lestang::sandbox::JsonString(process_status) << ",";
  out << "\"process_fork_errno\":" << process.fork_error << ",";
  out << "\"cpu_limit\":" << lestang::sandbox::JsonString(cpu_status) << ",";
  out << "\"cpu_exit_code\":" << cpu.exit_code << ",";
  out << "\"cpu_signal\":" << cpu.term_signal << ",";
  out << "\"memory_limit\":"
      << lestang::sandbox::JsonString(memory_status) << ",";
  out << "\"memory_exit_code\":" << memory.exit_code << ",";
  out << "\"memory_signal\":" << memory.term_signal << ",";
  out << "\"wall_clock\":"
      << lestang::sandbox::JsonString(wall_clock_status) << "}";

  std::ofstream output(result_path, std::ios::binary | std::ios::trunc);
  if (!output) {
    std::fprintf(stderr,
                 "{\"event\":\"macos_app_sandbox_probe\",\"ok\":false,\"error_code\":\"result_write_failed\"}\n");
    return lestang::worker::kExitSandboxUnavailable;
  }
  const std::string json = out.str();
  output.write(json.data(), static_cast<std::streamsize>(json.size()));
  output.flush();
  if (!output) {
    std::fprintf(stderr,
                 "{\"event\":\"macos_app_sandbox_probe\",\"ok\":false,\"error_code\":\"result_write_failed\"}\n");
    return lestang::worker::kExitSandboxUnavailable;
  }
  std::fprintf(stderr, "%s\n", json.c_str());
  return ok ? 0 : lestang::worker::kExitSandboxUnavailable;
}
#else
int RunAppSandboxProbe(int, char**) {
  std::fprintf(stderr,
               "macOS App Sandbox probe is only available on macOS\n");
  return lestang::worker::kExitInvalidRequest;
}
#endif

}  // namespace

int main(int argc, char** argv) {
  if (argc >= 2 && std::string(argv[1]) == "--app-sandbox-probe") {
    return RunAppSandboxProbe(argc, argv);
  }
  if (argc == 2 && std::string(argv[1]) == "--self-test") {
    const uint8_t input[] = { 'a', 'b', 'c' };
    const uint8_t expected[16] = {
        0x90, 0x01, 0x50, 0x98, 0x3c, 0xd2, 0x4f, 0xb0,
        0xd6, 0x96, 0x3f, 0x7d, 0x28, 0xe1, 0x7f, 0x72};
    uint8_t digest[16]{};
    const int rc = pdfc_md5(input, sizeof(input), digest);
    const bool md5_ok = rc == 0 &&
                        std::memcmp(digest, expected, sizeof(expected)) == 0;

    std::int64_t parsed = -1;
    const bool cli_zero = ParseNonNegative("0", &parsed) && parsed == 0;
    const bool cli_positive =
        ParseNonNegative("1048576", &parsed) && parsed == 1048576;
    const bool cli_negative_refused = !ParseNonNegative("-1", &parsed);
    const bool cli_trailing_refused = !ParseNonNegative("12x", &parsed);
    const bool cli_empty_refused = !ParseNonNegative("", &parsed);
    const bool cli_overflow_refused =
        !ParseNonNegative("999999999999999999999999", &parsed);
    const bool cli_ok = cli_zero && cli_positive && cli_negative_refused &&
                        cli_trailing_refused && cli_empty_refused &&
                        cli_overflow_refused;

    JobRequest self_test_request;
    self_test_request.job_id = "self-test";
    self_test_request.role = lestang::sandbox::WorkerRole::kNetwork;
    self_test_request.input_path = "/tmp/lestang-self-test-input";
    self_test_request.output_path = "/tmp/lestang-self-test-output";
    self_test_request.limits.memory_mib = 1024;
    self_test_request.limits.cpu_seconds = 1;
    self_test_request.limits.max_input_bytes = 0;
    self_test_request.limits.max_processes = 1;
    self_test_request.limits.wall_clock_seconds = 1;
    self_test_request.limits.max_output_bytes = 1024;
    self_test_request.total_ram_mib = 8192;
    std::string validation_error;
    const bool valid_limits = lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.cpu_seconds = -1;
    const bool negative_cpu_refused = !lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.cpu_seconds = 1;
    self_test_request.limits.wall_clock_seconds = -1;
    const bool negative_wall_clock_refused =
        !lestang::worker::ValidateJobRequest(self_test_request,
                                             &validation_error);
    self_test_request.limits.wall_clock_seconds = 1;
    self_test_request.limits.max_output_bytes = -1;
    const bool negative_output_refused = !lestang::worker::ValidateJobRequest(
        self_test_request, &validation_error);
    self_test_request.limits.max_output_bytes = 1024;

    JobRequest invalid_limits = self_test_request;
    invalid_limits.limits.max_input_bytes = -1;
    const bool negative_input_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.max_processes = -1;
    const bool negative_process_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.memory_mib = 63;
    const bool low_memory_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.limits.memory_mib = 65537;
    const bool high_memory_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);
    invalid_limits = self_test_request;
    invalid_limits.total_ram_mib = -1;
    const bool negative_ram_refused = !lestang::worker::ValidateJobRequest(
        invalid_limits, &validation_error);

    const bool limits_ok = valid_limits && negative_cpu_refused &&
                           negative_wall_clock_refused &&
                           negative_output_refused && negative_input_refused &&
                           negative_process_refused && low_memory_refused &&
                           high_memory_refused && negative_ram_refused;

    JobRequest network_request = self_test_request;
    network_request.job_id = "self-test-network";
    network_request.role = lestang::sandbox::WorkerRole::kNetwork;
    network_request.input_path = "lestang_worker_self_test_input.bin";
    network_request.output_path = "lestang_worker_self_test_output.bin";
    network_request.limits.max_input_bytes = 3;
    network_request.limits.max_output_bytes = 64;
    {
      std::ofstream input_file(network_request.input_path, std::ios::binary);
      input_file.write("abc", 3);
      input_file.close();
    }
    const JobResult network_result =
        lestang::worker::RunJobCallback(network_request);
    std::string network_digest;
    {
      std::ifstream output(network_request.output_path, std::ios::binary);
      char buffer[64]{};
      output.read(buffer, static_cast<std::streamsize>(sizeof(buffer)));
      if (output.gcount() == static_cast<std::streamsize>(sizeof(buffer))) {
        network_digest.assign(buffer, sizeof(buffer));
      }
    }
    std::remove(network_request.input_path.c_str());
    std::remove(network_request.output_path.c_str());
    const bool network_ok =
        lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kNetwork) &&
        network_result.exit_code == 0 &&
        network_digest ==
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";

    const bool hostile_handlers_absent =
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kRender) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kOcr) &&
        !lestang::worker::HasJobCallbackHandler(
            lestang::sandbox::WorkerRole::kImage);
    self_test_request.role = lestang::sandbox::WorkerRole::kRender;
    const JobResult callback_refusal =
        lestang::worker::RunJobCallback(self_test_request);
    const bool callback_fail_closed =
        callback_refusal.exit_code ==
            lestang::worker::kExitJobCallbackFailed &&
        callback_refusal.error_code == "role_handler_unavailable";
    const bool callbacks_ok = hostile_handlers_absent && callback_fail_closed;
    const bool ok =
        md5_ok && cli_ok && limits_ok && callbacks_ok && network_ok;
    std::fprintf(stderr,
                 R"json({"event":"worker_self_test","core":"pdf_crypt_md5","cli_limits":%s,"resource_limits":%s,"role_handlers":%s,"network_handler":%s,"ok":%s}
)json",
                 cli_ok ? "true" : "false",
                 limits_ok ? "true" : "false",
                 callbacks_ok ? "true" : "false",
                 network_ok ? "true" : "false",
                 ok ? "true" : "false");
    return ok ? 0 : 1;
  }

  JobRequest request;
  std::string result_json_path;
  bool have_role = false;

  for (int i = 1; i < argc; ++i) {
    const std::string argument = argv[i];
    if (argument == "--help" || argument == "-h") {
      PrintUsage();
      return 0;
    }

    const auto next_value = [&]() -> const char* {
      if (i + 1 >= argc) return nullptr;
      return argv[++i];
    };
    const char* value = next_value();
    if (value == nullptr) {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "missing value for command-line option"};
      return EmitRefusal(request, result);
    }

    if (argument == "--job-id") {
      request.job_id = value;
    } else if (argument == "--role") {
      if (!lestang::worker::ParseJobRole(value, &request.role)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "role must be render, ocr, image or network"};
        return EmitRefusal(request, result);
      }
      have_role = true;
    } else if (argument == "--build-mode") {
      if (!lestang::worker::ParseBuildMode(
              value, &request.build_mode)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "build_mode must be debug, profile or release"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--total-ram-mib") {
      if (!ParseNonNegative(value, &request.total_ram_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "total_ram_mib must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--result-json") {
      result_json_path = value;
    } else if (argument == "--input") {
      request.input_path = value;
    } else if (argument == "--output") {
      request.output_path = value;
    } else if (argument == "--memory-mib") {
      if (!ParseNonNegative(value, &request.limits.memory_mib)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "memory_mib must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--cpu-seconds") {
      if (!ParseNonNegative(value, &request.limits.cpu_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "cpu_seconds must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-input-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_input_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_input_bytes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-output-bytes") {
      if (!ParseNonNegative(value, &request.limits.max_output_bytes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_output_bytes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--max-processes") {
      if (!ParseNonNegative(value, &request.limits.max_processes)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "max_processes must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else if (argument == "--wall-clock-seconds") {
      if (!ParseNonNegative(value, &request.limits.wall_clock_seconds)) {
        const JobResult result{
            lestang::worker::kExitInvalidRequest,
            "invalid_request",
            "wall_clock_seconds must be a non-negative integer"};
        return EmitRefusal(request, result);
      }
    } else {
      const JobResult result{
          lestang::worker::kExitInvalidRequest,
          "invalid_request",
          "unknown command-line option"};
      return EmitRefusal(request, result);
    }
  }

  if (!have_role) {
    const JobResult result{
        lestang::worker::kExitInvalidRequest,
        "invalid_request",
        "role is required"};
    return EmitRefusal(request, result);
  }

  const JobResult result = lestang::worker::RunJob(request);
  if (result.exit_code == 0) {
    if (!result_json_path.empty() &&
        !WriteResultJson(result_json_path, request, result)) {
      const JobResult write_failure{
          lestang::worker::kExitJobCallbackFailed, "result_write_failed",
          "cannot write the structured worker result"};
      return EmitRefusal(request, write_failure);
    }
    return 0;
  }
  return EmitRefusal(request, result, result_json_path);
}
