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
#include <signal.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/syscall.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include <sched.h>
#include <string>

namespace lestang {
namespace runner {
namespace sandbox {
namespace {

void SetError(std::string* error, const std::string& message) {
  if (error != nullptr) *error = message;
}

bool WriteTextFile(const char* path, const std::string& text) {
  const int fd = open(path, O_WRONLY | O_CLOEXEC);
  if (fd < 0) return false;
  size_t offset = 0;
  while (offset < text.size()) {
    const ssize_t written = write(fd, text.data() + offset, text.size() - offset);
    if (written <= 0) {
      close(fd);
      return false;
    }
    offset += static_cast<size_t>(written);
  }
  return close(fd) == 0;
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
      /* The UID-only user namespace intentionally leaves group IDs unmapped.
         Do not let hostile code change credentials or regain group access. */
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

// Called only after the parent has written the child uid_map. The child keeps
// no group mapping and cannot change its credentials after seccomp is installed.
bool ApplySandboxAfterUserNamespace(const std::string& workdir,
                                    std::string* error) {
  if (setresuid(0, 0, 0) != 0) {
    SetError(error, std::string("cannot become root inside the user namespace: ") +
                        strerror(errno));
    return false;
  }
  if (prctl(PR_SET_DUMPABLE, 0, 0, 0, 0) != 0) {
    SetError(error, std::string("cannot close the namespace setup: ") +
                        strerror(errno));
    return false;
  }
  if (unshare(CLONE_NEWNS) != 0 ||
      unshare(CLONE_NEWNET | CLONE_NEWIPC | CLONE_NEWUTS) != 0) {
    SetError(error, std::string("cannot create the sandbox namespaces: ") +
                        strerror(errno));
    return false;
  }
  if (mount(nullptr, "/", nullptr, MS_REC | MS_PRIVATE, nullptr) != 0) {
    SetError(error, std::string("cannot make mounts private: ") + strerror(errno));
    return false;
  }
  if (!ApplyLandlock(workdir, error)) return false;
  return ApplySeccomp(error);
}

struct SandboxLaunchContext {
  int sync_read;
  int sync_write;
  const std::string* workdir;
  SandboxChildMain child_main;
  void* child_context;
};

int SandboxChildEntry(void* opaque) {
  SandboxLaunchContext* context = static_cast<SandboxLaunchContext*>(opaque);
  close(context->sync_read);
  if (prctl(PR_SET_DUMPABLE, 1, 0, 0, 0, 0) != 0) _exit(3);
  const char ready = 'U';
  if (write(context->sync_write, &ready, 1) != 1) _exit(3);
  char go = 0;
  if (read(context->sync_write, &go, 1) != 1 || go != 'G') _exit(3);
  close(context->sync_write);

  std::string child_error;
  if (!ApplySandboxAfterUserNamespace(*context->workdir, &child_error)) {
    std::fprintf(stderr,
                 "{\"event\":\"linux_sandbox_child\",\"ok\":false,"
                 "\"error_code\":\"sandbox_apply_failed\"}\n");
    std::fprintf(stderr, "linux sandbox diagnostic: %s\n", child_error.c_str());
    _exit(3);
  }
  _exit(context->child_main(context->child_context));
}

}  // namespace

bool RunSandboxed(const std::string& workdir, SandboxChildMain child_main,
                  void* context, int* exit_code, std::string* error) {
  if (workdir.empty()) {
    SetError(error, "workdir must not be empty");
    return false;
  }
  if (child_main == nullptr || exit_code == nullptr) {
    SetError(error, "child main and exit code must not be null");
    return false;
  }
  *exit_code = -1;

  int sync_fds[2];
  if (pipe2(sync_fds, O_CLOEXEC) != 0) {
    SetError(error, std::string("cannot create the namespace sync pipe: ") +
                        strerror(errno));
    return false;
  }

  const uid_t uid = geteuid();
  const int old_dumpable = prctl(PR_GET_DUMPABLE, 0, 0, 0, 0);
  if (old_dumpable < 0 || prctl(PR_SET_DUMPABLE, 1, 0, 0, 0, 0) != 0) {
    close(sync_fds[0]);
    close(sync_fds[1]);
    SetError(error, std::string("cannot prepare the namespace parent: ") +
                        strerror(errno));
    return false;
  }

  const size_t stack_size = 1024 * 1024;
  void* stack = malloc(stack_size);
  if (stack == nullptr) {
    prctl(PR_SET_DUMPABLE, old_dumpable, 0, 0, 0);
    close(sync_fds[0]);
    close(sync_fds[1]);
    SetError(error, "cannot allocate the sandbox child stack");
    return false;
  }
  SandboxLaunchContext launch{sync_fds[0], sync_fds[1], &workdir, child_main,
                              context};
  const pid_t pid = clone(SandboxChildEntry,
                          static_cast<char*>(stack) + stack_size,
                          CLONE_NEWUSER | SIGCHLD, &launch);
  if (pid < 0) {
    const int clone_errno = errno;
    free(stack);
    prctl(PR_SET_DUMPABLE, old_dumpable, 0, 0, 0);
    close(sync_fds[0]);
    close(sync_fds[1]);
    SetError(error, std::string("cannot clone the sandbox child: ") +
                        strerror(clone_errno));
    return false;
  }

  close(sync_fds[1]);
  char ready = 0;
  const ssize_t ready_count = read(sync_fds[0], &ready, 1);
  if (ready_count != 1 || ready != 'U') {
    close(sync_fds[0]);
    int status = 0;
    (void)waitpid(pid, &status, 0);
    free(stack);
    prctl(PR_SET_DUMPABLE, old_dumpable, 0, 0, 0);
    SetError(error, "sandbox child could not enter the user namespace");
    return false;
  }

  const std::string map_path =
      "/proc/" + std::to_string(static_cast<long long>(pid)) + "/uid_map";
  const std::string uid_map =
      "0 " + std::to_string(static_cast<unsigned>(uid)) + " 1\n";
  if (!WriteTextFile(map_path.c_str(), uid_map)) {
    const int map_errno = errno;
    close(sync_fds[0]);
    (void)kill(pid, SIGKILL);
    int status = 0;
    (void)waitpid(pid, &status, 0);
    free(stack);
    prctl(PR_SET_DUMPABLE, old_dumpable, 0, 0, 0);
    SetError(error, std::string("parent cannot map the child user namespace: ") +
                        strerror(map_errno));
    return false;
  }
  if (prctl(PR_SET_DUMPABLE, old_dumpable, 0, 0, 0) != 0) {
    close(sync_fds[0]);
    (void)kill(pid, SIGKILL);
    int status = 0;
    (void)waitpid(pid, &status, 0);
    free(stack);
    SetError(error, "cannot restore the namespace parent state");
    return false;
  }

  const char go = 'G';
  if (write(sync_fds[0], &go, 1) != 1) {
    close(sync_fds[0]);
    (void)kill(pid, SIGKILL);
    int status = 0;
    (void)waitpid(pid, &status, 0);
    free(stack);
    SetError(error, "cannot release the sandbox child");
    return false;
  }
  close(sync_fds[0]);

  int status = 0;
  if (waitpid(pid, &status, 0) < 0) {
    free(stack);
    SetError(error, std::string("cannot wait for the sandbox child: ") +
                        strerror(errno));
    return false;
  }
  free(stack);
  if (WIFEXITED(status)) {
    *exit_code = WEXITSTATUS(status);
  } else if (WIFSIGNALED(status)) {
    *exit_code = 128 + WTERMSIG(status);
  }
  return true;
}

namespace {

enum class ProbeMode { kNoNewPrivs, kNetwork, kOutsideWrite, kInsideWrite };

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

  unlink(inside_path.c_str());
  unlink(outside_path.c_str());
  rmdir(root.c_str());
  return ok;
}

}  // namespace sandbox
}  // namespace runner
}  // namespace lestang
