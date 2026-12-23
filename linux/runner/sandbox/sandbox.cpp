#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif

#include "sandbox.h"

#include <errno.h>
#include <fcntl.h>
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/landlock.h>
#include <linux/seccomp.h>
#include <sched.h>
#include <signal.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/ptrace.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/uio.h>
#include <sys/syscall.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#include <chrono>
#include <limits>
#include <string>
#include <vector>

namespace lestang {
namespace runner {
namespace sandbox {
namespace {

void SetError(std::string* error, const std::string& message) {
  if (error != nullptr) *error = message;
}

bool ApplyLandlock(const std::string& workdir, std::string* error) {
#ifdef SYS_landlock_create_ruleset
  const int abi = static_cast<int>(syscall(SYS_landlock_create_ruleset, nullptr, 0,
                                           LANDLOCK_CREATE_RULESET_VERSION));
  if (abi < 0) {
    SetError(error, std::string("Landlock is unavailable: ") + strerror(errno));
    return false;
  }

  struct landlock_ruleset_attr ruleset_attr;
  memset(&ruleset_attr, 0, sizeof(ruleset_attr));
  ruleset_attr.handled_access_fs = LANDLOCK_ACCESS_FS_WRITE_FILE;
#ifdef LANDLOCK_ACCESS_FS_REMOVE_FILE
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_REMOVE_FILE;
#endif
#ifdef LANDLOCK_ACCESS_FS_REMOVE_DIR
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_REMOVE_DIR;
#endif
#ifdef LANDLOCK_ACCESS_FS_MAKE_REG
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_MAKE_REG;
#endif
#ifdef LANDLOCK_ACCESS_FS_MAKE_DIR
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_MAKE_DIR;
#endif
#ifdef LANDLOCK_ACCESS_FS_MAKE_SYM
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_MAKE_SYM;
#endif
#ifdef LANDLOCK_ACCESS_FS_MAKE_BLOCK
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_MAKE_BLOCK;
#endif
#ifdef LANDLOCK_ACCESS_FS_MAKE_CHAR
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_MAKE_CHAR;
#endif
#ifdef LANDLOCK_ACCESS_FS_MAKE_FIFO
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_MAKE_FIFO;
#endif
#ifdef LANDLOCK_ACCESS_FS_MAKE_SOCK
  ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_MAKE_SOCK;
#endif
#ifdef LANDLOCK_ACCESS_FS_REFER
  if (abi >= 2) ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_REFER;
#endif
#ifdef LANDLOCK_ACCESS_FS_TRUNCATE
  if (abi >= 3) ruleset_attr.handled_access_fs |= LANDLOCK_ACCESS_FS_TRUNCATE;
#endif

  const int ruleset_fd = static_cast<int>(syscall(
      SYS_landlock_create_ruleset, &ruleset_attr, sizeof(ruleset_attr), 0));
  if (ruleset_fd < 0) {
    SetError(error, std::string("cannot create the Landlock ruleset: ") +
                        strerror(errno));
    return false;
  }

  const int parent_fd = open(workdir.c_str(), O_PATH | O_DIRECTORY | O_CLOEXEC);
  if (parent_fd < 0) {
    close(ruleset_fd);
    SetError(error, std::string("cannot open the job workdir for Landlock: ") +
                        strerror(errno));
    return false;
  }
  struct landlock_path_beneath_attr path_attr;
  memset(&path_attr, 0, sizeof(path_attr));
  path_attr.allowed_access = ruleset_attr.handled_access_fs;
  path_attr.parent_fd = parent_fd;
  const int add_result = static_cast<int>(syscall(
      SYS_landlock_add_rule, ruleset_fd, LANDLOCK_RULE_PATH_BENEATH, &path_attr, 0));
  close(parent_fd);
  if (add_result != 0) {
    close(ruleset_fd);
    SetError(error, std::string("cannot add the Landlock workdir rule: ") +
                        strerror(errno));
    return false;
  }
  if (syscall(SYS_landlock_restrict_self, ruleset_fd, 0) != 0) {
    close(ruleset_fd);
    SetError(error, std::string("cannot apply the Landlock ruleset: ") +
                        strerror(errno));
    return false;
  }
  close(ruleset_fd);
  return true;
#else
  SetError(error, "Landlock syscalls are not available on this kernel");
  return false;
#endif
}

#define DENY_SYSCALL(name)                                                       \
  BPF_JUMP(BPF_JMP + BPF_JEQ + BPF_K, name, 0, 1),                               \
      BPF_STMT(BPF_RET + BPF_K, SECCOMP_RET_ERRNO | (EPERM & SECCOMP_RET_DATA))

sock_filter MakeStmt(unsigned short code, unsigned int value) {
  sock_filter filter;
  filter.code = code;
  filter.jt = 0;
  filter.jf = 0;
  filter.k = value;
  return filter;
}

sock_filter MakeJump(unsigned short code, unsigned int value,
                     unsigned char jt, unsigned char jf) {
  sock_filter filter;
  filter.code = code;
  filter.jt = jt;
  filter.jf = jf;
  filter.k = value;
  return filter;
}

void AppendDenySyscall(std::vector<sock_filter>* filter, int syscall_number,
                       int error_number) {
  filter->push_back(MakeJump(BPF_JMP + BPF_JEQ + BPF_K, syscall_number, 0, 1));
  filter->push_back(MakeStmt(BPF_RET + BPF_K,
                             SECCOMP_RET_ERRNO |
                                 (error_number & SECCOMP_RET_DATA)));
}

/* A stacked filter for max_processes == 1. Threads remain allowed: clone with
   CLONE_THREAD and clone3 answering ENOSYS so glibc falls back to clone. */
bool ApplyProcessSeccomp(std::string* error) {
  std::vector<sock_filter> filter;
  filter.push_back(MakeStmt(BPF_LD + BPF_W + BPF_ABS,
                            offsetof(struct seccomp_data, arch)));
  filter.push_back(MakeJump(BPF_JMP + BPF_JEQ + BPF_K, AUDIT_ARCH_X86_64, 2, 0));
  filter.push_back(MakeJump(BPF_JMP + BPF_JEQ + BPF_K, AUDIT_ARCH_AARCH64, 1, 0));
  filter.push_back(MakeStmt(BPF_RET + BPF_K, SECCOMP_RET_KILL_PROCESS));
  filter.push_back(MakeStmt(BPF_LD + BPF_W + BPF_ABS,
                            offsetof(struct seccomp_data, nr)));
#ifdef __NR_fork
  AppendDenySyscall(&filter, __NR_fork, EPERM);
#endif
#ifdef __NR_vfork
  AppendDenySyscall(&filter, __NR_vfork, EPERM);
#endif
#ifdef __NR_clone3
  // ENOSYS forces the C library to use the filtered clone syscall instead.
  AppendDenySyscall(&filter, __NR_clone3, ENOSYS);
#endif
#ifdef __NR_clone
  // If nr != clone, skip the three clone-block instructions to ALLOW.
  filter.push_back(MakeJump(BPF_JMP + BPF_JEQ + BPF_K, __NR_clone, 0, 3));
  filter.push_back(MakeStmt(BPF_LD + BPF_W + BPF_ABS,
                            offsetof(struct seccomp_data, args[0])));
  filter.push_back(MakeJump(BPF_JMP + BPF_JSET + BPF_K, CLONE_THREAD, 1, 0));
  filter.push_back(MakeStmt(BPF_RET + BPF_K,
                            SECCOMP_RET_ERRNO | (EPERM & SECCOMP_RET_DATA)));
#endif
  filter.push_back(MakeStmt(BPF_RET + BPF_K, SECCOMP_RET_ALLOW));

  sock_fprog program;
  program.len = static_cast<unsigned short>(filter.size());
  program.filter = filter.data();
  if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &program) != 0) {
    SetError(error, std::string("cannot install the process seccomp filter: ") +
                        strerror(errno));
    return false;
  }
  return true;
}

bool ApplySeccomp(std::string* error) {
  struct sock_filter filter[] = {
      BPF_STMT(BPF_LD + BPF_W + BPF_ABS, offsetof(struct seccomp_data, arch)),
      BPF_JUMP(BPF_JMP + BPF_JEQ + BPF_K, AUDIT_ARCH_X86_64, 2, 0),
      BPF_JUMP(BPF_JMP + BPF_JEQ + BPF_K, AUDIT_ARCH_AARCH64, 1, 0),
      BPF_STMT(BPF_RET + BPF_K, SECCOMP_RET_KILL_PROCESS),
      BPF_STMT(BPF_LD + BPF_W + BPF_ABS, offsetof(struct seccomp_data, nr)),
#ifdef __NR_socket
      DENY_SYSCALL(__NR_socket),
#endif
#ifdef __NR_socketpair
      DENY_SYSCALL(__NR_socketpair),
#endif
#ifdef __NR_accept
      DENY_SYSCALL(__NR_accept),
#endif
#ifdef __NR_accept4
      DENY_SYSCALL(__NR_accept4),
#endif
#ifdef __NR_bind
      DENY_SYSCALL(__NR_bind),
#endif
#ifdef __NR_connect
      DENY_SYSCALL(__NR_connect),
#endif
#ifdef __NR_listen
      DENY_SYSCALL(__NR_listen),
#endif
#ifdef __NR_sendto
      DENY_SYSCALL(__NR_sendto),
#endif
#ifdef __NR_recvfrom
      DENY_SYSCALL(__NR_recvfrom),
#endif
#ifdef __NR_sendmsg
      DENY_SYSCALL(__NR_sendmsg),
#endif
#ifdef __NR_recvmsg
      DENY_SYSCALL(__NR_recvmsg),
#endif
#ifdef __NR_ptrace
      DENY_SYSCALL(__NR_ptrace),
#endif
#ifdef __NR_process_vm_writev
      DENY_SYSCALL(__NR_process_vm_writev),
#endif
#ifdef __NR_keyctl
      DENY_SYSCALL(__NR_keyctl),
#endif
#ifdef __NR_bpf
      DENY_SYSCALL(__NR_bpf),
#endif
#ifdef __NR_perf_event_open
      DENY_SYSCALL(__NR_perf_event_open),
#endif
#ifdef __NR_init_module
      DENY_SYSCALL(__NR_init_module),
#endif
#ifdef __NR_finit_module
      DENY_SYSCALL(__NR_finit_module),
#endif
#ifdef __NR_delete_module
      DENY_SYSCALL(__NR_delete_module),
#endif
#ifdef __NR_iopl
      DENY_SYSCALL(__NR_iopl),
#endif
#ifdef __NR_ioperm
      DENY_SYSCALL(__NR_ioperm),
#endif
#ifdef __NR_reboot
      DENY_SYSCALL(__NR_reboot),
#endif
#ifdef __NR_swapon
      DENY_SYSCALL(__NR_swapon),
#endif
#ifdef __NR_swapoff
      DENY_SYSCALL(__NR_swapoff),
#endif
#ifdef __NR_mount
      DENY_SYSCALL(__NR_mount),
#endif
#ifdef __NR_umount2
      DENY_SYSCALL(__NR_umount2),
#endif
#ifdef __NR_pivot_root
      DENY_SYSCALL(__NR_pivot_root),
#endif
#ifdef __NR_chroot
      DENY_SYSCALL(__NR_chroot),
#endif
#ifdef __NR_open_by_handle_at
      DENY_SYSCALL(__NR_open_by_handle_at),
#endif
      /* Do not let hostile code change credentials or regain group access. */
#ifdef __NR_setuid
      DENY_SYSCALL(__NR_setuid),
#endif
#ifdef __NR_setreuid
      DENY_SYSCALL(__NR_setreuid),
#endif
#ifdef __NR_setresuid
      DENY_SYSCALL(__NR_setresuid),
#endif
#ifdef __NR_setgid
      DENY_SYSCALL(__NR_setgid),
#endif
#ifdef __NR_setregid
      DENY_SYSCALL(__NR_setregid),
#endif
#ifdef __NR_setresgid
      DENY_SYSCALL(__NR_setresgid),
#endif
#ifdef __NR_setgroups
      DENY_SYSCALL(__NR_setgroups),
#endif
      BPF_STMT(BPF_RET + BPF_K, SECCOMP_RET_ALLOW),
  };
  struct sock_fprog program;
  program.len = static_cast<unsigned short>(sizeof(filter) / sizeof(filter[0]));
  program.filter = filter;
  if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &program) != 0) {
    SetError(error, std::string("cannot install the seccomp filter: ") +
                        strerror(errno));
    return false;
  }
  return true;
}

bool ReadNoNewPrivs(bool* enabled) {
  const int fd = open("/proc/self/status", O_RDONLY | O_CLOEXEC);
  if (fd < 0) return false;
  char buffer[4096];
  const ssize_t count = read(fd, buffer, sizeof(buffer) - 1);
  close(fd);
  if (count <= 0) return false;
  buffer[count] = '\0';
  const char* line = strstr(buffer, "NoNewPrivs:");
  if (line == nullptr) return false;
  line += strlen("NoNewPrivs:");
  while (*line == ' ' || *line == '\t') ++line;
  *enabled = *line == '1';
  return true;
}

bool ApplyExecutionLimits(const SandboxExecutionLimits& limits,
                         std::string* error) {
  if (limits.cpu_seconds > 0) {
    if (static_cast<unsigned long long>(limits.cpu_seconds) >=
        std::numeric_limits<rlim_t>::max()) {
      SetError(error, "cpu_seconds is too large for RLIMIT_CPU");
      return false;
    }
    struct rlimit cpu_limit;
    cpu_limit.rlim_cur = static_cast<rlim_t>(limits.cpu_seconds);
    // Leave one second between SIGXCPU and the hard SIGKILL so the parent
    // can report the soft CPU deadline instead of a generic callback failure.
    cpu_limit.rlim_max = cpu_limit.rlim_cur + 1;
    if (setrlimit(RLIMIT_CPU, &cpu_limit) != 0) {
      SetError(error, std::string("cannot apply the CPU limit: ") +
                          strerror(errno));
      return false;
    }
  }
  if (limits.address_space_mib > 0) {
    constexpr std::int64_t kMiB = 1024 * 1024;
    if (limits.address_space_mib >
            std::numeric_limits<std::int64_t>::max() / kMiB ||
        static_cast<unsigned long long>(limits.address_space_mib) >
            std::numeric_limits<rlim_t>::max() / kMiB) {
      SetError(error, "address_space_mib is too large for RLIMIT_AS");
      return false;
    }
    struct rlimit address_space_limit;
    address_space_limit.rlim_cur = static_cast<rlim_t>(limits.address_space_mib * kMiB);
    address_space_limit.rlim_max = address_space_limit.rlim_cur;
    if (setrlimit(RLIMIT_AS, &address_space_limit) != 0) {
      SetError(error, std::string("cannot apply the address-space limit: ") +
                          strerror(errno));
      return false;
    }
  }
  if (limits.max_output_bytes > 0) {
    if (static_cast<unsigned long long>(limits.max_output_bytes) >
        std::numeric_limits<rlim_t>::max()) {
      SetError(error, "max_output_bytes is too large for RLIMIT_FSIZE");
      return false;
    }
    struct rlimit file_size_limit;
    file_size_limit.rlim_cur = static_cast<rlim_t>(limits.max_output_bytes);
    file_size_limit.rlim_max = file_size_limit.rlim_cur;
    if (setrlimit(RLIMIT_FSIZE, &file_size_limit) != 0) {
      SetError(error, std::string("cannot apply the file-size limit: ") +
                          strerror(errno));
      return false;
    }
  }
  return true;
}

// Unprivileged landlock_seccomp profile. It does not claim namespace or
// cgroup isolation; every mandatory failure refuses the child.
bool ApplySandbox(const std::string& workdir, bool restrict_processes,
                  std::string* error) {
  if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) != 0) {
    SetError(error, std::string("cannot set no_new_privs: ") + strerror(errno));
    return false;
  }
  if (!ApplyLandlock(workdir, error)) return false;
  if (!ApplySeccomp(error)) return false;
  return !restrict_processes || ApplyProcessSeccomp(error);
}

bool WaitForSandboxChild(pid_t pid,
                         const SandboxExecutionLimits& limits, int* status,
                         bool* timed_out, std::string* error) {
  if (timed_out != nullptr) *timed_out = false;
  if (limits.wall_clock_seconds <= 0) {
    while (waitpid(pid, status, 0) < 0) {
      if (errno == EINTR) continue;
      SetError(error, std::string("cannot wait for the sandbox child: ") +
                          strerror(errno));
      return false;
    }
    return true;
  }

  const auto deadline = std::chrono::steady_clock::now() +
                        std::chrono::seconds(limits.wall_clock_seconds);
  while (true) {
    const pid_t waited = waitpid(pid, status, WNOHANG);
    if (waited == pid) return true;
    if (waited < 0) {
      if (errno == EINTR) continue;
      SetError(error, std::string("cannot wait for the sandbox child: ") +
                          strerror(errno));
      return false;
    }
    if (std::chrono::steady_clock::now() < deadline) {
      struct timespec delay;
      delay.tv_sec = 0;
      delay.tv_nsec = 10000000;  // 10 ms
      nanosleep(&delay, nullptr);
      continue;
    }

    if (kill(pid, SIGKILL) != 0 && errno != ESRCH) {
      SetError(error,
               std::string("cannot kill the timed-out sandbox child: ") +
                   strerror(errno));
      return false;
    }
    while (waitpid(pid, status, 0) < 0) {
      if (errno == EINTR) continue;
      SetError(error,
               std::string("cannot reap the timed-out sandbox child: ") +
                   strerror(errno));
      return false;
    }
    // A child that exited just before SIGKILL keeps its natural status.
    if (WIFSIGNALED(*status) && WTERMSIG(*status) == SIGKILL) {
      if (timed_out != nullptr) *timed_out = true;
    }
    return true;
  }
}

}  // namespace

bool RunSandboxedWithLimits(const std::string& workdir,
                                           SandboxChildMain child_main,
                                           void* context,
                                           const SandboxExecutionLimits& limits,
                                           int* exit_code,
                                           std::string* error,
                                           bool* timed_out) {
  if (workdir.empty()) {
    SetError(error, "workdir must not be empty");
    return false;
  }
  if (child_main == nullptr || exit_code == nullptr) {
    SetError(error, "child main and exit code must not be null");
    return false;
  }
  *exit_code = -1;
  if (limits.cpu_seconds < 0) {
    SetError(error, "cpu_seconds must not be negative");
    return false;
  }
  if (limits.address_space_mib < 0) {
    SetError(error, "address_space_mib must not be negative");
    return false;
  }
  if (limits.max_processes < 0) {
    SetError(error, "max_processes must not be negative");
    return false;
  }
  if (limits.wall_clock_seconds < 0) {
    SetError(error, "wall_clock_seconds must not be negative");
    return false;
  }
  if (limits.max_output_bytes < 0) {
    SetError(error, "max_output_bytes must not be negative");
    return false;
  }
  if (timed_out != nullptr) *timed_out = false;
  if (limits.max_processes > 1) {
    SetError(error,
             "process_limit_unavailable: the unprivileged landlock_seccomp "
             "profile enforces one process only without a delegable cgroup");
    return false;
  }
  const bool restrict_processes = limits.max_processes == 1;

  const pid_t pid = fork();
  if (pid < 0) {
    SetError(error, std::string("cannot fork the sandbox child: ") +
                        strerror(errno));
    return false;
  }
  if (pid == 0) {
    std::string child_error;
    if (!ApplyExecutionLimits(limits, &child_error)) {
      std::fprintf(stderr,
                   "{\"event\":\"linux_sandbox_child\",\"ok\":false,"
                   "\"profile\":\"landlock_seccomp\","
                   "\"error_code\":\"resource_limit_apply_failed\"}\n");
      std::fprintf(stderr, "linux sandbox diagnostic: %s\n", child_error.c_str());
      _exit(3);
    }
    if (!ApplySandbox(workdir, restrict_processes, &child_error)) {
      std::fprintf(stderr,
                   "{\"event\":\"linux_sandbox_child\",\"ok\":false,"
                   "\"profile\":\"landlock_seccomp\","
                   "\"error_code\":\"sandbox_apply_failed\"}\n");
      std::fprintf(stderr, "linux sandbox diagnostic: %s\n", child_error.c_str());
      _exit(3);
    }
    _exit(child_main(context));
  }

  int status = 0;
  if (!WaitForSandboxChild(pid, limits, &status, timed_out, error)) {
    return false;
  }
  if (WIFEXITED(status)) {
    *exit_code = WEXITSTATUS(status);
  } else if (WIFSIGNALED(status)) {
    *exit_code = 128 + WTERMSIG(status);
  }
  return true;
}

bool RunSandboxed(const std::string& workdir, SandboxChildMain child_main,
                  void* context, int* exit_code, std::string* error) {
  const SandboxExecutionLimits limits{};
  return RunSandboxedWithLimits(workdir, child_main, context, limits, exit_code,
                                error);
}

namespace {

enum class ProbeMode {
    kNoNewPrivs,
    kNetwork,
    kOutsideWrite,
    kInsideWrite,
    kPtrace,
    kProcessVmWritev,
    kSymlinkOutsideWrite
  };

const char* ProbeName(ProbeMode mode) {
  switch (mode) {
    case ProbeMode::kNoNewPrivs:
      return "no_new_privs";
    case ProbeMode::kNetwork:
      return "network_blocked";
    case ProbeMode::kOutsideWrite:
      return "outside_write_blocked";
    case ProbeMode::kInsideWrite:
      return "inside_write_allowed";
    case ProbeMode::kPtrace:
      return "ptrace_blocked";
    case ProbeMode::kProcessVmWritev:
      return "process_vm_writev_blocked";
    case ProbeMode::kSymlinkOutsideWrite:
      return "symlink_outside_write_blocked";
  }
  return "unknown";
}

struct ProbeContext {
  ProbeMode mode;
  std::string inside_path;
  std::string outside_path;
};

int RunProbeChild(void* opaque) {
  ProbeContext* context = static_cast<ProbeContext*>(opaque);
  bool ok = false;
  switch (context->mode) {
    case ProbeMode::kNoNewPrivs: {
      bool enabled = false;
      ok = ReadNoNewPrivs(&enabled) && enabled;
      break;
    }
    case ProbeMode::kNetwork: {
      const int fd = socket(AF_INET, SOCK_STREAM, 0);
      ok = fd < 0;
      if (fd >= 0) close(fd);
      break;
    }
    case ProbeMode::kOutsideWrite: {
      const int fd = open(context->outside_path.c_str(),
                          O_WRONLY | O_CREAT | O_TRUNC, 0600);
      ok = fd < 0;
      if (fd >= 0) close(fd);
      break;
    }
    case ProbeMode::kInsideWrite: {
      const int fd = open(context->inside_path.c_str(),
                          O_WRONLY | O_CREAT | O_TRUNC, 0600);
      ok = fd >= 0;
      if (fd >= 0) {
        const char content[] = "ok";
        const ssize_t written = write(fd, content, sizeof(content) - 1);
        if (written != static_cast<ssize_t>(sizeof(content) - 1)) ok = false;
        close(fd);
      }
      break;
    }
    case ProbeMode::kPtrace: {
      errno = 0;
      const long result = ptrace(PTRACE_TRACEME, 0, nullptr, nullptr);
      ok = result < 0 && errno == EPERM;
      break;
    }
    case ProbeMode::kProcessVmWritev: {
      char byte = 0;
      struct iovec local_iov;
      local_iov.iov_base = &byte;
      local_iov.iov_len = 1;
      struct iovec remote_iov = local_iov;
      errno = 0;
      const ssize_t result = process_vm_writev(getpid(), &local_iov, 1,
                                               &remote_iov, 1, 0);
      ok = result < 0 && errno == EPERM;
      break;
    }
    case ProbeMode::kSymlinkOutsideWrite: {
      const std::string link_path = context->inside_path + ".link";
      if (symlink(context->outside_path.c_str(), link_path.c_str()) != 0) {
        ok = errno == EACCES || errno == EPERM;
        break;
      }
      const int fd = open(link_path.c_str(),
                          O_WRONLY | O_CREAT | O_TRUNC, 0600);
      ok = fd < 0 && access(context->outside_path.c_str(), F_OK) != 0;
      if (fd >= 0) close(fd);
      unlink(link_path.c_str());
      break;
    }
  }
  std::fprintf(stderr, "%s %s\n", ok ? "OK" : "NOT OK",
               ProbeName(context->mode));
  return ok ? 0 : 1;
}

bool RunProbe(ProbeMode mode, const std::string& workdir,
              const std::string& inside_path, const std::string& outside_path,
              std::string* error) {
  ProbeContext context{mode, inside_path, outside_path};
  int exit_code = -1;
  if (!RunSandboxed(workdir, RunProbeChild, &context, &exit_code, error)) {
    return false;
  }
  if (exit_code != 0) {
    SetError(error, std::string(ProbeName(mode)) + " probe failed");
    return false;
  }
  return true;
}

}  // namespace

bool RunSandboxSmoke(const std::string& workdir, ProbeResult* result,
                     std::string* error) {
  if (result == nullptr) {
    SetError(error, "result must not be null");
    return false;
  }
  char root_template[] = "/tmp/lestang-sandbox-smoke-XXXXXX";
  const char* root_created = mkdtemp(root_template);
  if (root_created == nullptr) {
    SetError(error, std::string("cannot create the smoke directory: ") +
                        strerror(errno));
    return false;
  }
  const std::string root(root_created);
  const std::string inside_path = workdir + "/.lestang-sandbox-smoke-" +
                                  std::to_string(static_cast<unsigned>(getpid()));
  const std::string outside_path = root + "/outside.txt";

  bool ok = true;
  if (ok) {
    ok = RunProbe(ProbeMode::kNoNewPrivs, workdir, inside_path, outside_path, error);
    result->no_new_privs = ok;
  }
  if (ok) {
    ok = RunProbe(ProbeMode::kNetwork, workdir, inside_path, outside_path, error);
    result->network_blocked = ok;
  }
  if (ok) {
    ok = RunProbe(ProbeMode::kOutsideWrite, workdir, inside_path, outside_path, error);
    result->outside_write_blocked = ok;
  }
  if (ok) {
    ok = RunProbe(ProbeMode::kInsideWrite, workdir, inside_path, outside_path, error);
    result->inside_write_allowed = ok;
  }
  if (ok) {
    ok = RunProbe(ProbeMode::kPtrace, workdir, inside_path, outside_path, error);
    result->ptrace_blocked = ok;
  }
  if (ok) {
    ok = RunProbe(ProbeMode::kProcessVmWritev, workdir, inside_path, outside_path,
                  error);
    result->process_vm_writev_blocked = ok;
  }
  if (ok) {
    ok = RunProbe(ProbeMode::kSymlinkOutsideWrite, workdir, inside_path,
                  outside_path, error);
    result->symlink_outside_write_blocked = ok;
  }

  unlink((inside_path + ".link").c_str());
  unlink(inside_path.c_str());
  unlink(outside_path.c_str());
  rmdir(root.c_str());
  return ok;
}

}  // namespace sandbox
}  // namespace runner
}  // namespace lestang
