/* Runtime escape smoke tests for the Linux native sandbox backend.
   SPDX-License-Identifier: MIT. */
#include "sandbox.h"

#include <cstdio>
#include <cstdlib>
#include <string>
#include <unistd.h>

int main() {
  char workdir[] = "/tmp/lestang-sandbox-smoke-workdir-XXXXXX";
  if (mkdtemp(workdir) == nullptr) {
    std::fprintf(stderr,
                 "{\"event\":\"linux_sandbox_smoke\",\"ok\":false,"
                 "\"error_code\":\"workdir_unavailable\"}\n");
    return 1;
  }

  lestang::runner::sandbox::ProbeResult result;
  std::string error;
  const bool ok = lestang::runner::sandbox::RunSandboxSmoke(workdir, &result, &error);
  const bool all_pins = ok && result.no_new_privs && result.network_blocked &&
                        result.outside_write_blocked && result.inside_write_allowed &&
                        result.ptrace_blocked && result.process_vm_writev_blocked &&
                        result.symlink_outside_write_blocked;

  std::fprintf(stderr,
               "{\"event\":\"linux_sandbox_smoke\",\"ok\":%s,"
               "\"profile\":\"landlock_seccomp\","
               "\"no_new_privs\":%s,\"network_blocked\":%s,"
               "\"outside_write_blocked\":%s,\"inside_write_allowed\":%s,"
               "\"error_code\":\"%s\"}\n",
               all_pins ? "true" : "false",
               result.no_new_privs ? "true" : "false",
               result.network_blocked ? "true" : "false",
               result.outside_write_blocked ? "true" : "false",
               result.inside_write_allowed ? "true" : "false",
               error.empty() ? "none" : "sandbox_probe_failed");
  if (!ok && !error.empty()) {
    std::fprintf(stderr, "linux sandbox diagnostic: %s\n", error.c_str());
  }

  rmdir(workdir);
  return all_pins ? 0 : 1;
}
