#pragma once

#include <cstddef>

namespace appcontainer_path {

// Patches only flutter_windows.dll import entries. Returns zero when the
// narrow fallback could not be installed; the caller logs that result.
std::size_t InstallFlutterEngineFallback();

// Number of DOS-path refusals that entered the NT/GLOBALROOT retry.
unsigned long FallbackCount();

}  // namespace appcontainer_path
