#ifndef RUNNER_OS_SANDBOX_NATIVE_H_
#define RUNNER_OS_SANDBOX_NATIVE_H_

#include <windows.h>

#include <cstdint>
#include <string>
#include <vector>

// Native entry points shared by the Flutter channel adapter and native probes.
// No Dart value, engine or isolate crosses this boundary.
struct ConfinedChildStatus {
  bool alive = false;
  bool in_job = false;
  bool app_container = false;
  bool has_private_desktop = false;
  std::string desktop_name;
  std::string desktop_sddl;
  std::string station_sddl;
  bool has_integrity = false;
  std::uint32_t integrity = 0;
  bool has_exit_code = false;
  std::uint32_t exit_code = 0;
  bool has_job_counters = false;
  std::uint64_t job_memory_limit_mb = 0;
  std::uint64_t job_peak_memory_mb = 0;
  bool has_system_counters = false;
  std::uint64_t system_commit_mb = 0;
  std::uint64_t system_commit_limit_mb = 0;
  std::uint64_t system_commit_peak_mb = 0;
};

// Loader diagnostics are temporary lot 645 probes. Mode 0 attaches no
// debugger, mode 1 attaches only the debugger, and mode 2 also enables
// loader snaps. Production and default probe spawns attach neither.
DWORD SpawnConfinedChild(const std::string& exe,
                         const std::vector<std::string>& args,
                         const std::string& work_dir, bool net,
                         std::uint32_t memory_mb,
                         std::uint32_t loader_debug_mode = 0,
                         const std::vector<HANDLE>& inherited_handles = {});
bool HardenConfinedDirectory(const std::string& path);
std::string ConfinedPathSddl(const std::string& path);
ConfinedChildStatus CheckConfinedChild(DWORD pid);
bool TerminateConfinedChild(DWORD pid);
std::string ConfinedContainerPath();
std::string LastConfinedSpawnFailure();

#endif  // RUNNER_OS_SANDBOX_NATIVE_H_

