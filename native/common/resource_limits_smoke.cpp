/* Deterministic smoke tests for the common resource-limit policy.
   SPDX-License-Identifier: MIT. */
#include "resource_limits.h"

#include <cstdio>
#include <string>

namespace {

int g_failures = 0;

void Pin(const char* name, bool condition) {
  if (condition) {
    std::fprintf(stderr, "OK %s\n", name);
  } else {
    std::fprintf(stderr, "NOT OK %s\n", name);
    ++g_failures;
  }
}

}  // namespace

int main() {
  using namespace lestang::sandbox;

  Pin("debug names", std::string(BuildModeName(BuildMode::kDebug)) == "debug");
  Pin("profile names",
      std::string(BuildModeName(BuildMode::kProfile)) == "profile");
  Pin("release names",
      std::string(BuildModeName(BuildMode::kRelease)) == "release");
  Pin("OCR role names", std::string(WorkerRoleName(WorkerRole::kOcr)) == "ocr");

  Pin("minimum memory is accepted", IsValidMemoryMiB(64));
  Pin("maximum memory is accepted", IsValidMemoryMiB(65536));
  Pin("small memory is rejected", !IsValidMemoryMiB(63));
  Pin("large memory is rejected", !IsValidMemoryMiB(65537));

  std::string error;
  Pin("zero limits use platform defaults",
      ValidateResourceLimits(ResourceLimits{}, &error));
  Pin("negative CPU is rejected",
      !ValidateResourceLimits(ResourceLimits{0, -1, 0, 0}, &error));
  Pin("negative input size is rejected",
      !ValidateResourceLimits(ResourceLimits{0, 0, -1, 0}, &error));
  Pin("negative process count is rejected",
      !ValidateResourceLimits(ResourceLimits{0, 0, 0, -1}, &error));
  Pin("invalid memory names the field",
      !ValidateResourceLimits(ResourceLimits{63, 0, 0, 0}, &error) &&
      error.find("memory_mib") != std::string::npos);

  Pin("release fallback", WindowsReferenceMemoryMiB(BuildMode::kRelease,
                                                     WorkerRole::kRender, 0) == 512);
  Pin("release floor",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kRender, 1024) == 256);
  Pin("release eighth",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kRender, 8192) == 1024);
  Pin("release ceiling",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kRender, 65536) == 1024);
  Pin("profile uses release reference",
      WindowsReferenceMemoryMiB(BuildMode::kProfile, WorkerRole::kRender, 4096) == 512);

  Pin("debug fallback", WindowsReferenceMemoryMiB(BuildMode::kDebug,
                                                   WorkerRole::kRender, 0) == 1024);
  Pin("debug floor",
      WindowsReferenceMemoryMiB(BuildMode::kDebug, WorkerRole::kRender, 4096) == 1024);
  Pin("debug ordinary ceiling",
      WindowsReferenceMemoryMiB(BuildMode::kDebug, WorkerRole::kRender, 32768) == 2048);
  Pin("OCR debug can exceed the ordinary ceiling",
      WindowsReferenceMemoryMiB(BuildMode::kDebug, WorkerRole::kOcr, 32768) == 4096);
  Pin("OCR debug keeps the floor",
      WindowsReferenceMemoryMiB(BuildMode::kDebug, WorkerRole::kOcr, 4096) == 1024);

  Pin("platform default has no hard cap",
      IsMemoryCompatibilityOk(BuildMode::kRelease, WorkerRole::kRender, 8192, 0));
  Pin("platform equal to Windows is compatible",
      IsMemoryCompatibilityOk(BuildMode::kRelease, WorkerRole::kRender, 8192, 1024));
  Pin("platform below Windows is refused",
      !IsMemoryCompatibilityOk(BuildMode::kRelease, WorkerRole::kRender, 8192, 512));
  Pin("platform above Windows is compatible",
      IsMemoryCompatibilityOk(BuildMode::kRelease, WorkerRole::kRender, 8192, 2048));
  Pin("invalid platform memory is refused",
      !IsMemoryCompatibilityOk(BuildMode::kRelease, WorkerRole::kRender, 8192, 63));

  if (g_failures != 0) {
    std::fprintf(stderr, "resource limits smoke failed: %d pin(s)\n", g_failures);
    return 1;
  }
  std::fprintf(stderr, "resource limits smoke answered all its pins\n");
  return 0;
}
