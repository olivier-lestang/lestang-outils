/* Common resource-limit policy for confined native workers.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_NATIVE_COMMON_RESOURCE_LIMITS_H
#define LESTANG_NATIVE_COMMON_RESOURCE_LIMITS_H

#include <cstdint>
#include <string>

namespace lestang::sandbox {

constexpr std::int64_t kMinMemoryMiB = 64;
constexpr std::int64_t kMaxMemoryMiB = 65536;
constexpr std::int64_t kWindowsReleaseFallbackMiB = 512;
constexpr std::int64_t kWindowsDebugFallbackMiB = 1024;

enum class BuildMode {
  kDebug,
  kProfile,
  kRelease,
};

enum class WorkerRole {
  kRender,
  kOcr,
  kImage,
  kNetwork,
};

struct ResourceLimits {
  // Zero means that the platform default is used.
  std::int64_t memory_mib = 0;
  // Zero means that no explicit CPU timeout is requested.
  std::int64_t cpu_seconds = 0;
  // Zero means that no explicit input-size limit is requested.
  std::int64_t max_input_bytes = 0;
  // Zero means that the platform default process count is used.
  std::int64_t max_processes = 0;
};

inline const char* BuildModeName(BuildMode mode) {
  switch (mode) {
    case BuildMode::kDebug:
      return "debug";
    case BuildMode::kProfile:
      return "profile";
    case BuildMode::kRelease:
      return "release";
  }
  return "unknown";
}

inline const char* WorkerRoleName(WorkerRole role) {
  switch (role) {
    case WorkerRole::kRender:
      return "render";
    case WorkerRole::kOcr:
      return "ocr";
    case WorkerRole::kImage:
      return "image";
    case WorkerRole::kNetwork:
      return "network";
  }
  return "unknown";
}

inline bool IsValidMemoryMiB(std::int64_t memory_mib) {
  return memory_mib >= kMinMemoryMiB && memory_mib <= kMaxMemoryMiB;
}

inline bool ValidateResourceLimits(const ResourceLimits& limits,
                                   std::string* error) {
  if (limits.memory_mib != 0 && !IsValidMemoryMiB(limits.memory_mib)) {
    if (error != nullptr) {
      *error = "memory_mib must be zero or between 64 and 65536 MiB";
    }
    return false;
  }
  if (limits.cpu_seconds < 0 || limits.max_input_bytes < 0 ||
      limits.max_processes < 0) {
    if (error != nullptr) {
      *error = "resource limits cannot be negative";
    }
    return false;
  }
  return true;
}

/* Windows is the compatibility reference, not a ceiling to copy blindly.
   total_ram_mib == 0 means that the machine RAM probe failed. */
inline std::int64_t WindowsReferenceMemoryMiB(BuildMode mode,
                                               WorkerRole role,
                                               std::int64_t total_ram_mib) {
  if (mode == BuildMode::kDebug) {
    if (total_ram_mib <= 0) return kWindowsDebugFallbackMiB;
    const std::int64_t eighth = total_ram_mib / 8;
    if (role == WorkerRole::kOcr) {
      // OCR debug may exceed 2048 MiB when one eighth of RAM allows it.
      if (eighth > 2048) return eighth;
    }
    if (eighth < 1024) return 1024;
    if (eighth > 2048) return 2048;
    return eighth;
  }

  // Profile and release use the normal-mode reference.
  if (total_ram_mib <= 0) return kWindowsReleaseFallbackMiB;
  const std::int64_t eighth = total_ram_mib / 8;
  if (eighth < 256) return 256;
  if (eighth > 1024) return 1024;
  return eighth;
}

/* A platform may be more permissive than Windows, never silently more
   restrictive. The caller supplies the platform value after its own probe. */
inline bool IsMemoryCompatibilityOk(BuildMode mode,
                                    WorkerRole role,
                                    std::int64_t total_ram_mib,
                                    std::int64_t platform_memory_mib) {
  if (platform_memory_mib == 0) return true;  // Platform default: no hard cap.
  if (!IsValidMemoryMiB(platform_memory_mib)) return false;
  return platform_memory_mib >=
         WindowsReferenceMemoryMiB(mode, role, total_ram_mib);
}

}  // namespace lestang::sandbox

#endif  // LESTANG_NATIVE_COMMON_RESOURCE_LIMITS_H
