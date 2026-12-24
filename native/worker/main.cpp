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
#include <netdb.h>
#include <netinet/in.h>
#include <signal.h>
#include <sys/socket.h>
#include <sys/time.h>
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
int RunXPCSelfTest() {
  std::fprintf(stderr,
               "{\"event\":\"xpc_self_test\",\"ok\":true}\n");
  return 0;
}

int RunXPCProcessProbe() {
  if (setpgid(0, 0) != 0) {
    std::fprintf(stderr, "{\"event\":\"xpc_process_probe\",\"ok\":false,\"error\":\"setpgid_failed\"}\n");
    return 2;
  }
  const pid_t child = fork();
  if (child < 0) {
    std::fprintf(stderr, "{\"event\":\"xpc_process_probe\",\"ok\":false,\"error\":\"fork_failed\"}\n");
    return 3;
  }
  if (child == 0) {
    sleep(30);
    _exit(0);
  }
  int status = 0;
  if (waitpid(child, &status, 0) < 0) {
    kill(child, SIGKILL);
    return 4;
  }
  return 0;
}

int RunXPCNetworkProbe() {
  const int fd = socket(AF_INET, SOCK_STREAM, 0);
  if (fd < 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"socket_error\",\"errno\":%d}\n",
                 errno);
    return 2;
  }
  sockaddr_in address{};
  address.sin_family = AF_INET;
  address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  address.sin_port = htons(9);
  struct timeval timeout;
  timeout.tv_sec = 1;
  timeout.tv_usec = 0;
  setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
  errno = 0;
  const int connected = connect(fd, reinterpret_cast<sockaddr*>(&address), sizeof(address));
  const int connect_error = errno;
  close(fd);
  if (connected == 0 || connect_error == ECONNREFUSED) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"allowed\",\"errno\":%d}\n",
                 connect_error);
    return 0;
  }
  if (connect_error == EPERM || connect_error == EACCES) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_network_probe\",\"network_client\":\"refused\",\"errno\":%d}\n",
                 connect_error);
    return 3;
  }
  std::fprintf(stderr,
               "{\"event\":\"xpc_network_probe\",\"network_client\":\"socket_error\",\"errno\":%d}\n",
               connect_error);
  return 4;
}

int RunXPCExternalNetworkProbe() {
  // Diagnostic only: prove that NetworkXPC can perform a real external HTTP
  // request. The destination is fixed so the XPC probe cannot be used as a
  // generic network relay.
  signal(SIGPIPE, SIG_IGN);
  struct addrinfo hints {};
  hints.ai_family = AF_UNSPEC;
  hints.ai_socktype = SOCK_STREAM;
  struct addrinfo* addresses = nullptr;
  const int dns_result =
      getaddrinfo("example.com", "80", &hints, &addresses);
  if (dns_result != 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"error\":\"dns_failed\",\"detail\":\"%s\"}\n",
                 gai_strerror(dns_result));
    return 2;
  }

  int last_error = 0;
  bool permission_denied = false;
  for (struct addrinfo* address = addresses; address != nullptr;
       address = address->ai_next) {
    const int fd = socket(address->ai_family, address->ai_socktype,
                          address->ai_protocol);
    if (fd < 0) {
      last_error = errno;
      continue;
    }
    struct timeval timeout;
    timeout.tv_sec = 5;
    timeout.tv_usec = 0;
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
    if (connect(fd, address->ai_addr, address->ai_addrlen) != 0) {
      last_error = errno;
      permission_denied = permission_denied || last_error == EPERM ||
                          last_error == EACCES;
      close(fd);
      continue;
    }

    static const char request[] =
        "GET / HTTP/1.1\r\n"
        "Host: example.com\r\n"
        "User-Agent: LestangXPCProbe/1.0\r\n"
        "Connection: close\r\n\r\n";
    size_t sent = 0;
    bool send_failed = false;
    while (sent < sizeof(request) - 1) {
      int flags = 0;
#ifdef MSG_NOSIGNAL
      flags = MSG_NOSIGNAL;
#endif
      const ssize_t count =
          send(fd, request + sent, sizeof(request) - 1 - sent, flags);
      if (count <= 0) {
        last_error = errno;
        send_failed = true;
        break;
      }
      sent += static_cast<size_t>(count);
    }

    std::string response;
    if (!send_failed) {
      char buffer[2048];
      while (response.size() < 16384) {
        const ssize_t count = recv(fd, buffer, sizeof(buffer), 0);
        if (count <= 0) break;
        response.append(buffer, static_cast<size_t>(count));
        if (response.find("Example Domain") != std::string::npos) break;
      }
    }
    close(fd);
    if (!send_failed && response.find("HTTP/") == 0 &&
        response.find("Example Domain") != std::string::npos) {
      freeaddrinfo(addresses);
      std::fprintf(stderr,
                   "{\"event\":\"xpc_external_network_probe\",\"ok\":true,\"network_client\":\"allowed\"}\n");
      return 0;
    }
    if (send_failed && (last_error == EPERM || last_error == EACCES)) {
      permission_denied = true;
    }
  }
  freeaddrinfo(addresses);

  if (permission_denied || last_error == EPERM || last_error == EACCES) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"network_client\":\"refused\",\"errno\":%d}\n",
                 last_error);
    return 3;
  }
  std::fprintf(stderr,
               "{\"event\":\"xpc_external_network_probe\",\"ok\":false,\"network_client\":\"unavailable\",\"errno\":%d}\n",
               last_error);
  return 4;
}
#endif

}  // namespace

int main(int argc, char** argv) {
#if defined(__APPLE__)
  if (argc == 2 && std::string(argv[1]) == "--xpc-self-test") {
    return RunXPCSelfTest();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-process-probe") {
    return RunXPCProcessProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-probe") {
    return RunXPCNetworkProbe();
  }
  if (argc == 2 && std::string(argv[1]) == "--xpc-network-external-probe") {
    return RunXPCExternalNetworkProbe();
  }
#endif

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
