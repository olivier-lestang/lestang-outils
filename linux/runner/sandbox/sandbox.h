#ifndef LESTANG_RUNNER_SANDBOX_SANDBOX_H_
#define LESTANG_RUNNER_SANDBOX_SANDBOX_H_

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

// The parent remains unsandboxed. It creates a user namespace in a dedicated
// child, writes the child UID mapping, and waits for the child result. The
// child applies every mandatory boundary before calling child_main.
typedef int (*SandboxChildMain)(void* context);
bool RunSandboxed(const std::string& workdir, SandboxChildMain child_main,
                  void* context, int* exit_code, std::string* error);

// Run isolated escape probes. The caller process is never sandboxed.
bool RunSandboxSmoke(const std::string& workdir, ProbeResult* result,
                     std::string* error);

}  // namespace sandbox
}  // namespace runner
}  // namespace lestang

#endif  // LESTANG_RUNNER_SANDBOX_SANDBOX_H_
