#ifndef LESTANG_RUNNER_SANDBOX_SANDBOX_JOB_BACKEND_H_
#define LESTANG_RUNNER_SANDBOX_SANDBOX_JOB_BACKEND_H_

#include "../../../native/worker/job.h"

namespace lestang {
namespace runner {
namespace sandbox {

// Adapter registered for SandboxBackend::kLinuxLandlockSeccomp. The parent
// copies bounded input/output through a dedicated workdir; the child runs the
// registered role handler under Landlock, seccomp and rlimits.
lestang::worker::JobResult RunLinuxJobBackend(
    const lestang::worker::JobRequest& request);

}  // namespace sandbox
}  // namespace runner
}  // namespace lestang

#endif  // LESTANG_RUNNER_SANDBOX_SANDBOX_JOB_BACKEND_H_
