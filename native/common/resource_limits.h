/* Common resource-limit policy for confined native workers.
    */
#ifndef LESTANG_NATIVE_COMMON_RESOURCE_LIMITS_H
#define LESTANG_NATIVE_COMMON_RESOURCE_LIMITS_H

#include <cstdint>
#include <limits>
#include <string>

namespace lestang::sandbox {

constexpr std::int64_t kMinMemoryMiB = 64;
constexpr std::int64_t kMaxMemoryMiB = 65536;
constexpr std::int64_t kWindowsReleaseFallbackMiB = 512;
constexpr std::int64_t kWindowsDebugFallbackMiB = 1024;
constexpr std::int64_t kOcrNonDebugMemoryCeilingMiB = 2734;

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
  // Lot 600: the document structure reads (outline, links) of the
  // documents service. The role stays refused on the platforms whose
  // backend has no registered read handler.
  kRead,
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
  // Zero means that no wall-clock deadline is requested.
  std::int64_t wall_clock_seconds = 0;
  // Zero means that the platform default output-size limit is used.
  std::int64_t max_output_bytes = 0;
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

inline bool IsValidBuildMode(BuildMode mode) {
  return mode == BuildMode::kDebug || mode == BuildMode::kProfile ||
         mode == BuildMode::kRelease;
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
    case WorkerRole::kRead:
      return "read";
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
      limits.max_processes < 0 || limits.wall_clock_seconds < 0 ||
      limits.max_output_bytes < 0) {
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

  // OCR in Release and Profile uses a fixed budget on every platform.
  if (role == WorkerRole::kOcr &&
      (mode == BuildMode::kProfile || mode == BuildMode::kRelease)) {
    return kOcrNonDebugMemoryCeilingMiB;
  }
  // Other roles in Profile and release use the normal-mode reference.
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

/* Linux enforces an address-space rlimit, not an RSS cgroup. The rlimit keeps
   headroom for the runtime, thread stacks and allocator arenas, so it is
   deliberately larger than the Windows compatibility reference. OCR in
   Release and Profile starts from the fixed 2734 MiB budget before that
   headroom is added. An explicit request below the reference is refused
   instead of being silently raised. */
inline bool ResolveLinuxAddressSpaceMiB(BuildMode mode, WorkerRole role,
                                        std::int64_t total_ram_mib,
                                        std::int64_t requested_memory_mib,
                                        std::int64_t* address_space_mib,
                                        std::string* error) {
  const auto fail = [error](const char* message) {
    if (error != nullptr) *error = message;
    return false;
  };
  if (address_space_mib == nullptr) return fail("address_space_mib is null");
  if (!IsValidBuildMode(mode)) return fail("build_mode is invalid");
  if (total_ram_mib < 0) return fail("total_ram_mib cannot be negative");
  if (requested_memory_mib != 0 && !IsValidMemoryMiB(requested_memory_mib)) {
    return fail("memory_mib must be zero or between 64 and 65536 MiB");
  }

  const std::int64_t reference =
      WindowsReferenceMemoryMiB(mode, role, total_ram_mib);
  if (requested_memory_mib != 0 && requested_memory_mib < reference) {
    return fail("memory_mib is below the Windows compatibility reference");
  }
  const std::int64_t base =
      requested_memory_mib == 0 ? reference : requested_memory_mib;
  if (base < reference) {
    return fail("memory_mib is below the Windows compatibility reference");
  }

  // Two bases plus 1 GiB of runtime headroom.
  if (base > (std::numeric_limits<std::int64_t>::max() - 1024) / 2) {
    return fail("memory_mib is too large for the address-space rlimit");
  }
  *address_space_mib = 2 * base + 1024;
  return true;
}

}  // namespace lestang::sandbox

#endif  // LESTANG_NATIVE_COMMON_RESOURCE_LIMITS_H
