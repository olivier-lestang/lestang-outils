/* XPC probes for macOS sandbox diagnostics.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_WORKER_XPC_PROBES_H_
#define LESTANG_WORKER_XPC_PROBES_H_

#if defined(__APPLE__)

namespace lestang {
namespace worker {

// Apply resource limits to the current process (RLIMIT_CPU, RLIMIT_FSIZE, etc.)
int RunXPCApplyLimits(int argc, char** argv);

// Resource probe: measure file size, CPU, memory and wall-clock limits
int RunXPCResourceProbe(int argc, char** argv);

// External network probe: test HTTP connectivity through NetworkXPC
int RunXPCExternalNetworkProbe();

// PDF render probe through XPC
int RunXPCPdfRender(int argc, char** argv);

}  // namespace worker
}  // namespace lestang

#endif  // __APPLE__

#endif  // LESTANG_WORKER_XPC_PROBES_H_
