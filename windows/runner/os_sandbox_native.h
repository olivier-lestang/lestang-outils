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
  bool has_integrity = false;
  std::uint32_t integrity = 0;
  bool has_exit_code = false;
  std::uint32_t exit_code = 0;
};

DWORD SpawnConfinedChild(const std::string& exe,
                         const std::vector<std::string>& args,
                         const std::string& work_dir, bool net,
                         std::uint32_t memory_mb);
bool HardenConfinedDirectory(const std::string& path);
ConfinedChildStatus CheckConfinedChild(DWORD pid);
bool TerminateConfinedChild(DWORD pid);
std::string ConfinedContainerPath();
std::string LastConfinedSpawnFailure();

#endif  // RUNNER_OS_SANDBOX_NATIVE_H_
