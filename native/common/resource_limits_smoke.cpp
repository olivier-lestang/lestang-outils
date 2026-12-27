/* Deterministic smoke tests for the common resource-limit policy.
    */
#include "resource_limits.h"
#include "worker_measurement.h"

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
  ResourceLimits negative_wall_clock;
  negative_wall_clock.wall_clock_seconds = -1;
  Pin("negative wall clock is rejected",
      !ValidateResourceLimits(negative_wall_clock, &error));
  ResourceLimits negative_output;
  negative_output.max_output_bytes = -1;
  Pin("negative output size is rejected",
      !ValidateResourceLimits(negative_output, &error));
  Pin("invalid memory names the field",
      !ValidateResourceLimits(ResourceLimits{63, 0, 0, 0}, &error) &&
      error.find("memory_mib") != std::string::npos);

  // Windows release reference: one eighth of RAM, floor 256, ceiling 1024,
  // fallback 512 when the RAM probe fails. OCR Release and Profile instead
  // use the fixed 2734 MiB budget; Debug keeps its existing policy.
  Pin("release fallback", WindowsReferenceMemoryMiB(BuildMode::kRelease,
                                                     WorkerRole::kRender, 0) == 512);
  Pin("release floor",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kRender, 1024) == 256);
  Pin("release eighth",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kRender, 8192) == 1024);
  Pin("release ceiling",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kRender, 65536) == 1024);
  Pin("OCR release fixed ceiling",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kOcr, 65536) == 2734);
  Pin("OCR profile fixed ceiling",
      WindowsReferenceMemoryMiB(BuildMode::kProfile, WorkerRole::kOcr, 1024) == 2734);
  Pin("OCR release unknown RAM stays fixed",
      WindowsReferenceMemoryMiB(BuildMode::kRelease, WorkerRole::kOcr, 0) == 2734);
  Pin("profile uses release reference",
      WindowsReferenceMemoryMiB(BuildMode::kProfile, WorkerRole::kRender, 4096) == 512);

  // Windows debug reference: floor 1024, ordinary ceiling 2048, fallback 1024.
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

  std::int64_t address_space_mib = 0;
  Pin("Linux default keeps the Windows reference",
      ResolveLinuxAddressSpaceMiB(BuildMode::kRelease, WorkerRole::kRender, 8192,
                                  0, &address_space_mib, &error) &&
          address_space_mib == 3072);
  Pin("Linux explicit reference is accepted",
      ResolveLinuxAddressSpaceMiB(BuildMode::kRelease, WorkerRole::kRender, 8192,
                                  1024, &address_space_mib, &error) &&
          address_space_mib == 3072);
  Pin("Linux explicit headroom is accepted",
      ResolveLinuxAddressSpaceMiB(BuildMode::kRelease, WorkerRole::kRender, 8192,
                                  2048, &address_space_mib, &error) &&
          address_space_mib == 5120);
  Pin("Linux below Windows is refused",
      !ResolveLinuxAddressSpaceMiB(BuildMode::kRelease, WorkerRole::kRender, 8192,
                                   512, &address_space_mib, &error) &&
          error.find("Windows compatibility reference") != std::string::npos);
  Pin("Linux debug fallback keeps the reference",
      ResolveLinuxAddressSpaceMiB(BuildMode::kDebug, WorkerRole::kRender, 0, 0,
                                  &address_space_mib, &error) &&
          address_space_mib == 3072);
  Pin("Linux OCR release fixed budget",
      ResolveLinuxAddressSpaceMiB(BuildMode::kRelease, WorkerRole::kOcr, 8192,
                                  0, &address_space_mib, &error) &&
          address_space_mib == 6492);
  Pin("Linux OCR profile fixed budget",
      ResolveLinuxAddressSpaceMiB(BuildMode::kProfile, WorkerRole::kOcr, 1024,
                                  0, &address_space_mib, &error) &&
          address_space_mib == 6492);
  Pin("Linux OCR debug keeps existing budget",
      ResolveLinuxAddressSpaceMiB(BuildMode::kDebug, WorkerRole::kOcr, 32768,
                                  0, &address_space_mib, &error) &&
          address_space_mib == 9216);
  Pin("Linux OCR release below fixed budget is refused",
      !ResolveLinuxAddressSpaceMiB(BuildMode::kRelease, WorkerRole::kOcr, 8192,
                                   1024, &address_space_mib, &error) &&
          error.find("Windows compatibility reference") != std::string::npos);
  Pin("Linux invalid build mode is refused",
      !ResolveLinuxAddressSpaceMiB(static_cast<BuildMode>(99),
                                   WorkerRole::kRender, 8192, 0,
                                   &address_space_mib, &error));

  // Every published job record keeps its build, origin, and UTC timestamp.
  JobMeasurement measurement;
  measurement.job_id = "ocr-001";
  measurement.timestamp_utc = "2026-12-21T22:15:00Z";
  measurement.os = "linux";
  measurement.role = WorkerRole::kOcr;
  measurement.build = BuildMode::kDebug;
  measurement.host.id = "linuxvm-01";
  measurement.host.kind = "vm";
  measurement.host.label = "LinuxVM";
  measurement.host.hypervisor = "UTM";
  measurement.host.physical_host = "MacBook Neo";
  measurement.host.cpu_arch = "arm64";
  measurement.host.os_version = "Ubuntu 26.04";
  measurement.host.runner_name = "MacVM-Linux-1";
  measurement.ram_mib = 8192;
  measurement.duration_ms = 1234;
  measurement.peak_memory_mib = 512;
  measurement.exit_code = 0;
  measurement.respawns = 0;
  measurement.timeout = false;
  measurement.sandbox = "landlock+seccomp";

  Pin("epoch timestamp is UTC", FormatUtcTimestamp(0) == "1970-01-01T00:00:00Z");
  Pin("measurement is valid", ValidateJobMeasurement(measurement, &error));
  const std::string json = MeasurementToJson(measurement);
  Pin("measurement keeps the build", json.find("\"build\": \"debug\"") != std::string::npos);
  Pin("measurement keeps the origin", json.find("\"physical_host\": \"MacBook Neo\"") != std::string::npos);
  Pin("measurement keeps UTC", json.find("\"timestamp_utc\": \"2026-12-21T22:15:00Z\"") != std::string::npos);
  Pin("measurement keeps the role", json.find("\"role\": \"ocr\"") != std::string::npos);
  Pin("JSON escapes quotes and newlines",
      JsonEscape("a\"b\\c\n") == "a\\\"b\\\\c\\n");

  JobMeasurement invalid = measurement;
  invalid.job_id = "hostile/job";
  Pin("hostile identifiers are refused", !ValidateJobMeasurement(invalid, &error));
  invalid = measurement;
  invalid.timestamp_utc = "2026-12-21 22:15:00";
  Pin("local timestamps are refused", !ValidateJobMeasurement(invalid, &error));
  invalid = measurement;
  invalid.host.kind = "unknown";
  Pin("unknown origins are refused", !ValidateJobMeasurement(invalid, &error));
  invalid = measurement;
  invalid.ram_mib = 0;
  Pin("unknown RAM is refused", !ValidateJobMeasurement(invalid, &error));

  if (g_failures != 0) {
    std::fprintf(stderr, "resource limits smoke failed: %d pin(s)\n", g_failures);
    return 1;
  }
  std::fprintf(stderr, "resource limits smoke answered all its pins\n");
  return 0;
}