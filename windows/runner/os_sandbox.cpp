#include "os_sandbox.h"
#include "win_command_line.h"

#include <flutter/method_call.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <windows.h>
#include <aclapi.h>
#include <bcrypt.h>
#include <sddl.h>
#include <wintrust.h>
/* the action GUID of the Authenticode check lives here, wintrust.h
   declares the calls only */
#include <softpub.h>
/* the AppContainer profile of the lot 204: the calls live in userenv */
#include <userenv.h>
#include <objbase.h>
/* lot 273: the commit of the child rides the check,
   GetProcessMemoryInfo lives in psapi */
#include <psapi.h>

#include <chrono>
#include <climits>
#include <cstdint>
#include <exception>
#include <cstdio>
#include <cwchar>
#include <filesystem>
#include <future>
#include <limits>
#include <map>
#include <mutex>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace {
#include "os_sandbox/core.inc"
#include "os_sandbox/debug.inc"
#include "os_sandbox/desktop.inc"
#include "os_sandbox/spawn.inc"
}  // namespace

namespace {

bool NativeMapBool(const flutter::EncodableMap& values, const char* key,
                   bool* out) {
  const auto it = values.find(flutter::EncodableValue(std::string(key)));
  if (it == values.end() || out == nullptr) return false;
  const auto* value = std::get_if<bool>(&it->second);
  if (value == nullptr) return false;
  *out = *value;
  return true;
}

bool NativeMapString(const flutter::EncodableMap& values, const char* key,
                     std::string* out) {
  const auto it = values.find(flutter::EncodableValue(std::string(key)));
  if (it == values.end() || out == nullptr) return false;
  const auto* value = std::get_if<std::string>(&it->second);
  if (value == nullptr) return false;
  *out = *value;
  return true;
}

bool NativeMapUint(const flutter::EncodableMap& values, const char* key,
                   std::uint32_t* out) {
  const auto it = values.find(flutter::EncodableValue(std::string(key)));
  if (it == values.end() || out == nullptr) return false;
  std::int64_t value = 0;
  if (const auto* int32_value = std::get_if<std::int32_t>(&it->second)) {
    value = *int32_value;
  } else if (const auto* int64_value = std::get_if<std::int64_t>(&it->second)) {
    value = *int64_value;
  } else {
    return false;
  }
  if (value < 0 || static_cast<std::uint64_t>(value) >
                       std::numeric_limits<std::uint32_t>::max()) {
    return false;
  }
  *out = static_cast<std::uint32_t>(value);
  return true;
}

bool NativeMapUint64(const flutter::EncodableMap& values, const char* key,
                     std::uint64_t* out) {
  const auto it = values.find(flutter::EncodableValue(std::string(key)));
  if (it == values.end() || out == nullptr) return false;
  std::int64_t value = 0;
  if (const auto* int32_value = std::get_if<std::int32_t>(&it->second)) {
    value = *int32_value;
  } else if (const auto* int64_value = std::get_if<std::int64_t>(&it->second)) {
    value = *int64_value;
  } else {
    return false;
  }
  if (value < 0) return false;
  *out = static_cast<std::uint64_t>(value);
  return true;
}

}  // namespace

DWORD SpawnConfinedChild(const std::string& exe,
                         const std::vector<std::string>& args,
                         const std::string& work_dir, bool net,
                         std::uint32_t memory_mb,
                         std::uint32_t loader_debug_mode,
                         const std::vector<HANDLE>& inherited_handles) {
  return Spawn(exe, args, work_dir, net, memory_mb, loader_debug_mode,
               inherited_handles);
}

bool HardenConfinedDirectory(const std::string& path) {
  std::wstring canonical;
  std::error_code error;
  return CanonicalContainerPathUtf8(path, &canonical) &&
         std::filesystem::is_directory(std::filesystem::path(canonical), error) &&
         !error && HardenDir(canonical);
}

std::string ConfinedPathSddl(const std::string& path) {
  std::wstring canonical;
  std::error_code error;
  if (!CanonicalContainerPathUtf8(path, &canonical) ||
      !std::filesystem::exists(std::filesystem::path(canonical), error) ||
      error) {
    return std::string();
  }
  return ReadDirSddl(canonical);
}

ConfinedChildStatus CheckConfinedChild(DWORD pid) {
  ConfinedChildStatus status;
  const flutter::EncodableMap values = CheckChild(pid);
  NativeMapBool(values, "alive", &status.alive);
  NativeMapBool(values, "inJob", &status.in_job);
  NativeMapBool(values, "appContainer", &status.app_container);
  NativeMapBool(values, "privateDesktop", &status.has_private_desktop);
  NativeMapString(values, "desktopName", &status.desktop_name);
  NativeMapString(values, "desktopSddl", &status.desktop_sddl);
  NativeMapString(values, "stationSddl", &status.station_sddl);
  bool integrity_known = false;
  NativeMapBool(values, "integrityKnown", &integrity_known);
  status.has_integrity =
      integrity_known && NativeMapUint(values, "integrity", &status.integrity);
  status.has_exit_code = NativeMapUint(values, "exitCode", &status.exit_code);
  status.has_job_counters =
      NativeMapUint64(values, "jobMemoryLimitMb",
                      &status.job_memory_limit_mb) &&
      NativeMapUint64(values, "jobPeakMemoryMb",
                      &status.job_peak_memory_mb);
  status.has_system_counters =
      NativeMapUint64(values, "systemCommitMb", &status.system_commit_mb) &&
      NativeMapUint64(values, "systemCommitLimitMb",
                      &status.system_commit_limit_mb) &&
      NativeMapUint64(values, "systemCommitPeakMb",
                      &status.system_commit_peak_mb);
  return status;
}

bool TerminateConfinedChild(DWORD pid) {
  const auto it = g_children.find(pid);
  if (it == g_children.end()) return false;
  HANDLE process = it->second.proc;
  TerminateProcess(process, 1);
  const DWORD wait = WaitForSingleObject(process, 5000);
  CloseChildProc(it->second);
  g_children.erase(it);
  return wait == WAIT_OBJECT_0;
}

std::string ConfinedContainerPath() {
  const std::wstring path = ContainerDir();
  return path.empty() ? std::string() : ToUtf8(path);
}

std::string LastConfinedSpawnFailure() {
  return g_spawnFailure;
}

/* lot 259: the sweep of the exit. The window that closes ends
   the process without asking its Dart: the dispose of the pool
   never runs, the kill of the channel never leaves. The job of
   the lot 191 was the only wall, and the lesson of MakeJob
   says its arming can fail in silence: the sweep terminates
   every child the runner still holds, whatever the job says,
   before the process dies. A dead child answers its handle
   alone, its grave closes quietly, and the check of a pid the
   table no longer knows answers alive=false ( the watcher of
   the Dart side reads a death, never an escape ) */
void KillSpawnedChildren() {
  for (auto &entry : g_children) {
    if (WaitForSingleObject(entry.second.proc, 0) == WAIT_TIMEOUT) {
      TerminateProcess(entry.second.proc, 1);
    }
    CloseChildProc(entry.second);
  }
  g_children.clear();
}

void RegisterOsSandboxChannel(flutter::FlutterEngine *engine) {
  if (!engine) return;
  auto channel =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          engine->messenger(), "os_sandbox",
          &flutter::StandardMethodCodec::GetInstance());
  channel->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue> &call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) { HandleCall(call, std::move(result)); });
  // the channel must outlive the registration: a static keeps it
  static auto *keep = channel.release();
  (void)keep;
}
