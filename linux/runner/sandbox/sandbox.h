#ifndef LESTANG_RUNNER_SANDBOX_SANDBOX_H_
#define LESTANG_RUNNER_SANDBOX_SANDBOX_H_

#include <cstdint>
#include <string>

namespace lestang {
namespace runner {
namespace sandbox {

struct ProbeResult {
  bool network_blocked = false;
  bool outside_write_blocked = false;
  bool inside_write_allowed = false;
  bool no_new_privs = false;
  bool ptrace_blocked = false;
  bool process_vm_writev_blocked = false;
  bool symlink_outside_write_blocked = false;
};

// The parent remains unsandboxed. The dedicated child applies the explicit
// landlock_seccomp profile before calling child_main; every mandatory failure
// refuses the child instead of falling back to an unsandboxed process.
typedef int (*SandboxChildMain)(void* context);

struct SandboxExecutionLimits {
  // Zero means that no explicit CPU timeout is requested.
  std::int64_t cpu_seconds = 0;
  // Zero means no address-space rlimit. A positive value is enforced with
  // RLIMIT_AS and derived from the Windows-compatible memory policy.
  std::int64_t address_space_mib = 0;
  // Zero preserves the legacy escape-probe behavior. One allows threads but
  // refuses new processes with seccomp. More than one is refused because this
  // unprivileged profile has no delegable cgroup v2 pids controller.
  std::int64_t max_processes = 0;
  // Zero means no wall-clock deadline. The parent kills and reaps the child
  // when a positive deadline expires.
  std::int64_t wall_clock_seconds = 0;
  // Zero means that the platform default output file-size limit is used.
  std::int64_t max_output_bytes = 0;
};

bool RunSandboxedWithLimits(const std::string& workdir,
                            SandboxChildMain child_main, void* context,
                            const SandboxExecutionLimits& limits,
                            int* exit_code, std::string* error,
                            bool* timed_out = nullptr);

// Compatibility entry point for the existing escape probes. It requests no
// execution limits; new job paths must use RunSandboxedWithLimits.
bool RunSandboxed(const std::string& workdir, SandboxChildMain child_main,
                  void* context, int* exit_code, std::string* error);

// Run isolated escape probes. The caller process is never sandboxed.
bool RunSandboxSmoke(const std::string& workdir, ProbeResult* result,
                     std::string* error);

}  // namespace sandbox
}  // namespace runner
}  // namespace lestang

#endif  // LESTANG_RUNNER_SANDBOX_SANDBOX_H_
