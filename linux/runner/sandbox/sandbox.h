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

// Apply the mandatory Linux boundary in a dedicated child process before any
// untrusted input is opened. Every failure is fail-closed.
bool ApplySandbox(const std::string& workdir, std::string* error);

// Run isolated escape probes. The caller process is never sandboxed.
bool RunSandboxSmoke(const std::string& workdir, ProbeResult* result,
                     std::string* error);

}  // namespace sandbox
}  // namespace runner
}  // namespace lestang

#endif  // LESTANG_RUNNER_SANDBOX_SANDBOX_H_
