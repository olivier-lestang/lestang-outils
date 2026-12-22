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
};

// The parent remains unsandboxed. The dedicated child applies the explicit
// landlock_seccomp profile before calling child_main; every mandatory failure
// refuses the child instead of falling back to an unsandboxed process.
typedef int (*SandboxChildMain)(void* context);

struct SandboxExecutionLimits {
  // Zero means that no explicit CPU timeout is requested.
  std::int64_t cpu_seconds = 0;
  // The current profile has no per-job process namespace or cgroup. A
  // nonzero value is refused instead of being silently ignored.
  std::int64_t max_processes = 0;
};

bool RunSandboxedWithLimits(const std::string& workdir,
                            SandboxChildMain child_main, void* context,
                            const SandboxExecutionLimits& limits,
                            int* exit_code, std::string* error);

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
