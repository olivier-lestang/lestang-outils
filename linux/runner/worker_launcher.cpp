#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

/* Native Linux launcher for the packaged confined worker.
   SPDX-License-Identifier: MIT. */
#include "worker_launcher.h"

#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <signal.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include <chrono>
#include <string>
#include <vector>

extern char** environ;

namespace lestang::runner {
namespace {

constexpr int kExitWorkerResultMissing = 4;

LinuxWorkerLaunchResult Failure(int exit_code, const std::string& error_code,
                                const std::string& message) {
  LinuxWorkerLaunchResult result;
  result.exit_code = exit_code;
  result.error_code = error_code;
  result.message = message;
  return result;
}

bool ResolveExecutable(const std::string& path, std::string* resolved) {
  if (resolved == nullptr || path.empty()) return false;
  char buffer[PATH_MAX];
  if (realpath(path.c_str(), buffer) == nullptr) return false;
  struct stat status {};
  if (stat(buffer, &status) != 0 || !S_ISREG(status.st_mode)) return false;
  if (access(buffer, X_OK) != 0) return false;
  *resolved = buffer;
  return true;
}

struct TempDirCleanup {
  std::string root;
  std::string result_path;
  ~TempDirCleanup() {
    if (!result_path.empty()) unlink(result_path.c_str());
    if (!root.empty()) rmdir(root.c_str());
  }
};

/* Worker diagnostics can contain host paths. The launcher drains stdout and
   stderr to keep the child from blocking on a full pipe, but never retains the
   bytes in the structured result. */
void DrainDescriptor(int fd) {
  char buffer[1024];
  std::size_t drained = 0;
  // A verbose child must not keep this loop busy forever. Returning after a
  // bounded amount lets WaitForChild check waitpid and its deadline again.
  constexpr std::size_t kMaxDrainBytesPerPass = 65536;
  while (drained < kMaxDrainBytesPerPass) {
    const ssize_t count = read(fd, buffer, sizeof(buffer));
    if (count > 0) {
      drained += static_cast<std::size_t>(count);
      continue;
    }
    if (count < 0 && errno == EINTR) continue;
    break;
  }
}

enum class ResultReadStatus {
  kOk,
  kMissing,
  kInvalid,
};

ResultReadStatus ReadBoundedResult(const std::string& path,
                                   std::string* json) {
  if (json == nullptr) return ResultReadStatus::kInvalid;
  const int fd = open(path.c_str(), O_RDONLY | O_NOFOLLOW | O_CLOEXEC);
  if (fd < 0) {
    return errno == ENOENT ? ResultReadStatus::kMissing
                           : ResultReadStatus::kInvalid;
  }

  struct stat status {};
  if (fstat(fd, &status) != 0 || !S_ISREG(status.st_mode) ||
      status.st_size < 0 ||
      static_cast<std::uint64_t>(status.st_size) > kMaxLinuxWorkerResultBytes) {
    close(fd);
    return ResultReadStatus::kInvalid;
  }

  std::string data;
  char buffer[1024];
  for (;;) {
    const ssize_t count = read(fd, buffer, sizeof(buffer));
    if (count > 0) {
      const std::size_t chunk = static_cast<std::size_t>(count);
      if (chunk > kMaxLinuxWorkerResultBytes - data.size()) {
        close(fd);
        return ResultReadStatus::kInvalid;
      }
      data.append(buffer, chunk);
      continue;
    }
    if (count == 0) break;
    if (errno == EINTR) continue;
    close(fd);
    return ResultReadStatus::kInvalid;
  }
  close(fd);
  if (data.empty()) return ResultReadStatus::kInvalid;
  *json = data;
  return ResultReadStatus::kOk;
}

void KillProcessGroup(pid_t pid) {
  // The child creates a new process group before exec. The second call covers
  // the small race where the group is not visible yet; it never targets the
  // runner's own group.
  kill(-pid, SIGKILL);
  kill(pid, SIGKILL);
}

int WaitForChild(pid_t pid, int output_fd, std::int64_t wall_clock_seconds,
                 bool* timed_out, std::string* error) {
  if (timed_out == nullptr || error == nullptr) return -1;
  *timed_out = false;
  error->clear();
  const auto deadline =
      std::chrono::steady_clock::now() +
      std::chrono::seconds(wall_clock_seconds);
  int status = 0;
  for (;;) {
    DrainDescriptor(output_fd);
    const pid_t waited = waitpid(pid, &status, WNOHANG);
    if (waited == pid) {
      if (WIFEXITED(status)) return WEXITSTATUS(status);
      if (WIFSIGNALED(status)) return 128 + WTERMSIG(status);
      *error = "worker wait status was not an exit or a signal";
      return -1;
    }
    if (waited < 0) {
      if (errno == EINTR) continue;
      KillProcessGroup(pid);
      while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
      }
      *error = "waitpid failed while watching the worker";
      return -1;
    }
    if (std::chrono::steady_clock::now() >= deadline) {
      KillProcessGroup(pid);
      while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
      }
      DrainDescriptor(output_fd);
      *timed_out = true;
      return 128 + SIGKILL;
    }
    usleep(10000);
  }
}

}  // namespace

std::string PackagedLinuxWorkerPath() {
  char buffer[PATH_MAX];
  const ssize_t count = readlink("/proc/self/exe", buffer, sizeof(buffer) - 1);
  if (count <= 0) return std::string();
  const std::string executable(buffer, static_cast<std::size_t>(count));
  const std::size_t slash = executable.find_last_of('/');
  if (slash == std::string::npos) return std::string();
  return executable.substr(0, slash + 1) + "LestangPdfEditorWorker";
}

LinuxWorkerLaunchResult RunLinuxWorker(
    const std::string& worker_path,
    const lestang::worker::JobRequest& request) {
  std::string validation_error;
  if (!lestang::worker::ValidateJobRequest(request, &validation_error)) {
    return Failure(lestang::worker::kExitInvalidRequest, "invalid_request",
                   validation_error);
  }

  std::string executable;
  if (!ResolveExecutable(worker_path, &executable)) {
    return Failure(lestang::worker::kExitSandboxUnavailable,
                   "worker_unavailable",
                   "the packaged Linux worker is unavailable");
  }

  const std::int64_t wall_clock_seconds =
      request.limits.wall_clock_seconds > 0
          ? request.limits.wall_clock_seconds
          : kDefaultLinuxWorkerWallClockSeconds;
  if (wall_clock_seconds > kMaxLinuxWorkerWallClockSeconds) {
    return Failure(lestang::worker::kExitInvalidRequest, "invalid_request",
                   "wall_clock_seconds exceeds the launcher maximum");
  }

  const char* temp_root = getenv("TMPDIR");
  if (temp_root == nullptr || temp_root[0] != '/') temp_root = "/tmp";
  std::string directory_template(temp_root);
  if (directory_template.back() != '/') directory_template.push_back('/');
  directory_template += "lestang-linux-worker-XXXXXX";
  std::vector<char> directory_buffer(directory_template.begin(),
                                     directory_template.end());
  directory_buffer.push_back(0);
  if (mkdtemp(directory_buffer.data()) == nullptr) {
    return Failure(lestang::worker::kExitSandboxUnavailable,
                   "workdir_unavailable",
                   "cannot create the private Linux worker directory");
  }
  TempDirCleanup cleanup{directory_buffer.data(),
                         std::string(directory_buffer.data()) + "/result.json"};

  int output_pipe[2] = {-1, -1};
  if (pipe(output_pipe) != 0) {
    return Failure(lestang::worker::kExitSandboxUnavailable,
                   "worker_launch_failed",
                   "cannot create the bounded worker output pipe");
  }
  if (fcntl(output_pipe[0], F_SETFL, O_NONBLOCK) != 0) {
    close(output_pipe[0]);
    close(output_pipe[1]);
    return Failure(lestang::worker::kExitSandboxUnavailable,
                   "worker_launch_failed",
                   "cannot configure the bounded worker output pipe");
  }

  std::vector<std::string> arguments;
  arguments.push_back(executable);
  const auto add_option = [&arguments](const char* option,
                                       const std::string& value) {
    arguments.push_back(option);
    arguments.push_back(value);
  };
  add_option("--job-id", request.job_id);
  add_option("--role", lestang::sandbox::WorkerRoleName(request.role));
  add_option("--input", request.input_path);
  add_option("--output", request.output_path);
  add_option("--memory-mib", std::to_string(request.limits.memory_mib));
  add_option("--cpu-seconds", std::to_string(request.limits.cpu_seconds));
  add_option("--max-input-bytes",
             std::to_string(request.limits.max_input_bytes));
  add_option("--max-output-bytes",
             std::to_string(request.limits.max_output_bytes));
  add_option("--max-processes", std::to_string(request.limits.max_processes));
  add_option("--wall-clock-seconds",
             std::to_string(request.limits.wall_clock_seconds));
  add_option("--build-mode",
             lestang::sandbox::BuildModeName(request.build_mode));
  add_option("--total-ram-mib", std::to_string(request.total_ram_mib));
  add_option("--result-json", cleanup.result_path);

  std::vector<char*> argv;
  argv.reserve(arguments.size() + 1);
  for (auto& argument : arguments) {
    argv.push_back(const_cast<char*>(argument.c_str()));
  }
  argv.push_back(nullptr);

  const pid_t pid = fork();
  if (pid < 0) {
    close(output_pipe[0]);
    close(output_pipe[1]);
    return Failure(lestang::worker::kExitSandboxUnavailable,
                   "worker_launch_failed", "fork refused the Linux worker");
  }
  if (pid == 0) {
    // Only async-signal-safe operations are allowed after fork in the
    // multithreaded Flutter runner. The argument vector was built before fork.
    if (setpgid(0, 0) != 0) _exit(126);
    close(output_pipe[0]);
    if (dup2(output_pipe[1], STDOUT_FILENO) < 0 ||
        dup2(output_pipe[1], STDERR_FILENO) < 0) {
      _exit(126);
    }
    close(output_pipe[1]);
    execve(executable.c_str(), argv.data(), environ);
    _exit(127);
  }

  close(output_pipe[1]);
  if (setpgid(pid, pid) != 0 && errno != EACCES && errno != ESRCH) {
    KillProcessGroup(pid);
    close(output_pipe[0]);
    int status = 0;
    while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
    }
    return Failure(lestang::worker::kExitSandboxUnavailable,
                   "worker_launch_failed",
                   "cannot isolate the Linux worker process group");
  }

  bool timed_out = false;
  std::string wait_error;
  const int exit_code = WaitForChild(pid, output_pipe[0], wall_clock_seconds,
                                     &timed_out, &wait_error);
  close(output_pipe[0]);
  if (!wait_error.empty()) {
    return Failure(lestang::worker::kExitSandboxUnavailable,
                   "worker_launch_failed", wait_error);
  }
  if (timed_out) {
    LinuxWorkerLaunchResult failure =
        Failure(lestang::worker::kExitJobTimeout, "job_timeout",
                "the Linux worker exceeded its wall-clock deadline");
    failure.timed_out = true;
    return failure;
  }

  LinuxWorkerLaunchResult result;
  result.exit_code = exit_code;
  std::string json;
  const ResultReadStatus read_status =
      ReadBoundedResult(cleanup.result_path, &json);
  if (read_status != ResultReadStatus::kOk) {
    if (exit_code == 127) {
      return Failure(lestang::worker::kExitSandboxUnavailable,
                     "worker_launch_failed",
                     "the packaged Linux worker could not be executed");
    }
    const int protocol_exit =
        exit_code != 0 ? exit_code : kExitWorkerResultMissing;
    if (read_status == ResultReadStatus::kMissing) {
      return Failure(protocol_exit, "worker_result_missing",
                     "the Linux worker exited without a structured result");
    }
    return Failure(protocol_exit, "worker_result_invalid",
                   "the Linux worker result is empty, unsafe or too large");
  }

  result.has_structured_result = true;
  result.result_json = json;
  return result;
}

}  // namespace lestang::runner
