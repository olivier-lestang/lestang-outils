/* Structured, privacy-preserving measurements for confined native workers.
   SPDX-License-Identifier: MIT. */
#ifndef LESTANG_NATIVE_COMMON_WORKER_MEASUREMENT_H
#define LESTANG_NATIVE_COMMON_WORKER_MEASUREMENT_H

#include "resource_limits.h"

#include <ctime>
#include <fstream>
#include <sstream>
#include <string>

namespace lestang::sandbox {

struct MeasurementHost {
  std::string id;
  // Either "physical" or "vm".
  std::string kind;
  std::string label;
  // Empty when the hypervisor is not known or not applicable.
  std::string hypervisor;
  // Empty when the physical host is not visible from the VM.
  std::string physical_host;
  std::string cpu_arch;
  std::string os_version;
  std::string runner_name;
};

struct JobMeasurement {
  std::string job_id;
  std::string timestamp_utc;
  std::string os;
  WorkerRole role = WorkerRole::kRender;
  BuildMode build = BuildMode::kRelease;
  MeasurementHost host;
  std::int64_t ram_mib = 0;
  std::int64_t duration_ms = 0;
  std::int64_t peak_memory_mib = 0;
  int exit_code = 0;
  std::int64_t respawns = 0;
  bool timeout = false;
  std::string sandbox;
};

inline bool IsSafeMeasurementId(const std::string& value) {
  if (value.empty() || value.size() > 128) return false;
  for (const unsigned char c : value) {
    const bool alpha_numeric = (c >= 'a' && c <= 'z') ||
                               (c >= 'A' && c <= 'Z') ||
                               (c >= '0' && c <= '9');
    if (!alpha_numeric && c != '-' && c != '_' && c != '.') return false;
  }
  return true;
}

inline bool IsSafeMeasurementText(const std::string& value,
                                  bool allow_empty = true) {
  if (!allow_empty && value.empty()) return false;
  if (value.size() > 256) return false;
  for (const unsigned char c : value) {
    if (c < 32 || c == 127) return false;
  }
  return true;
}

inline std::string JsonEscape(const std::string& value) {
  std::ostringstream out;
  const char* hex = "0123456789abcdef";
  for (const unsigned char c : value) {
    switch (c) {
      case '"':
        out << "\\\"";
        break;
      case '\\':
        out << "\\\\";
        break;
      case '\b':
        out << "\\b";
        break;
      case '\f':
        out << "\\f";
        break;
      case '\n':
        out << "\\n";
        break;
      case '\r':
        out << "\\r";
        break;
      case '\t':
        out << "\\t";
        break;
      default:
        if (c < 32) {
          out << "\\u00" << hex[(c >> 4) & 0x0f] << hex[c & 0x0f];
        } else {
          out << static_cast<char>(c);
        }
    }
  }
  return out.str();
}

inline std::string JsonString(const std::string& value) {
  return "\"" + JsonEscape(value) + "\"";
}

inline std::string FormatUtcTimestamp(std::time_t value) {
  std::tm broken_down{};
#if defined(_WIN32)
  if (gmtime_s(&broken_down, &value) != 0) return std::string();
#else
  const std::tm* parsed = std::gmtime(&value);
  if (parsed == nullptr) return std::string();
  broken_down = *parsed;
#endif
  char buffer[32]{};
  if (std::strftime(buffer, sizeof(buffer), "%Y-%m-%dT%H:%M:%SZ",
                    &broken_down) == 0) {
    return std::string();
  }
  return std::string(buffer);
}

inline std::string NowUtcTimestamp() {
  return FormatUtcTimestamp(std::time(nullptr));
}

inline bool IsUtcTimestamp(const std::string& value) {
  // The writer emits the fixed ISO 8601 UTC form: YYYY-MM-DDTHH:MM:SSZ.
  if (value.size() != 20 || value[4] != '-' || value[7] != '-' ||
      value[10] != 'T' || value[13] != ':' || value[16] != ':' ||
      value[19] != 'Z') {
    return false;
  }
  for (std::size_t i = 0; i < value.size(); ++i) {
    if (i == 4 || i == 7 || i == 10 || i == 13 || i == 16 || i == 19) {
      continue;
    }
    if (value[i] < '0' || value[i] > '9') return false;
  }
  return true;
}

inline bool ValidateJobMeasurement(const JobMeasurement& measurement,
                                   std::string* error) {
  const auto fail = [error](const char* message) {
    if (error != nullptr) *error = message;
    return false;
  };
  if (!IsSafeMeasurementId(measurement.job_id)) {
    return fail("job_id must contain only safe identifier characters");
  }
  if (!IsUtcTimestamp(measurement.timestamp_utc)) {
    return fail("timestamp_utc must use YYYY-MM-DDTHH:MM:SSZ");
  }
  if (!IsSafeMeasurementText(measurement.os, false) ||
      !IsSafeMeasurementText(measurement.sandbox, false)) {
    return fail("os and sandbox must be non-empty safe text");
  }
  if (std::string(BuildModeName(measurement.build)) == "unknown" ||
      std::string(WorkerRoleName(measurement.role)) == "unknown") {
    return fail("build and role must be known values");
  }
  if (!IsSafeMeasurementText(measurement.host.id, false) ||
      !IsSafeMeasurementText(measurement.host.label, false) ||
      !IsSafeMeasurementText(measurement.host.cpu_arch, false) ||
      !IsSafeMeasurementText(measurement.host.os_version, false) ||
      !IsSafeMeasurementText(measurement.host.runner_name, false) ||
      !IsSafeMeasurementText(measurement.host.hypervisor) ||
      !IsSafeMeasurementText(measurement.host.physical_host)) {
    return fail("host metadata must be non-empty safe text where required");
  }
  if (measurement.host.kind != "physical" && measurement.host.kind != "vm") {
    return fail("host.kind must be physical or vm");
  }
  if (measurement.ram_mib <= 0 || measurement.duration_ms < 0 ||
      measurement.peak_memory_mib < 0 || measurement.respawns < 0) {
    return fail("measurement counters must be non-negative and RAM must be known");
  }
  return true;
}

inline std::string MeasurementToJson(const JobMeasurement& measurement) {
  std::ostringstream out;
  out << "{\n";
  out << "  \"job_id\": " << JsonString(measurement.job_id) << ",\n";
  out << "  \"timestamp_utc\": " << JsonString(measurement.timestamp_utc) << ",\n";
  out << "  \"os\": " << JsonString(measurement.os) << ",\n";
  out << "  \"role\": " << JsonString(WorkerRoleName(measurement.role)) << ",\n";
  out << "  \"build\": " << JsonString(BuildModeName(measurement.build)) << ",\n";
  out << "  \"host\": {\n";
  out << "    \"id\": " << JsonString(measurement.host.id) << ",\n";
  out << "    \"kind\": " << JsonString(measurement.host.kind) << ",\n";
  out << "    \"label\": " << JsonString(measurement.host.label) << ",\n";
  out << "    \"hypervisor\": " << JsonString(measurement.host.hypervisor) << ",\n";
  out << "    \"physical_host\": " << JsonString(measurement.host.physical_host) << ",\n";
  out << "    \"cpu_arch\": " << JsonString(measurement.host.cpu_arch) << ",\n";
  out << "    \"os_version\": " << JsonString(measurement.host.os_version) << ",\n";
  out << "    \"runner_name\": " << JsonString(measurement.host.runner_name) << "\n";
  out << "  },\n";
  out << "  \"ram_mib\": " << measurement.ram_mib << ",\n";
  out << "  \"duration_ms\": " << measurement.duration_ms << ",\n";
  out << "  \"peak_memory_mib\": " << measurement.peak_memory_mib << ",\n";
  out << "  \"exit_code\": " << measurement.exit_code << ",\n";
  out << "  \"respawns\": " << measurement.respawns << ",\n";
  out << "  \"timeout\": " << (measurement.timeout ? "true" : "false") << ",\n";
  out << "  \"sandbox\": " << JsonString(measurement.sandbox) << "\n";
  out << "}\n";
  return out.str();
}

inline bool WriteMeasurementJson(const JobMeasurement& measurement,
                                 const std::string& path,
                                 std::string* error) {
  if (!ValidateJobMeasurement(measurement, error)) return false;
  std::ofstream output(path, std::ios::binary | std::ios::trunc);
  if (!output) {
    if (error != nullptr) *error = "cannot open the measurement output";
    return false;
  }
  const std::string json = MeasurementToJson(measurement);
  output.write(json.data(), static_cast<std::streamsize>(json.size()));
  output.flush();
  if (!output) {
    if (error != nullptr) *error = "cannot write the measurement output";
    return false;
  }
  return true;
}

}  // namespace lestang::sandbox

#endif  // LESTANG_NATIVE_COMMON_WORKER_MEASUREMENT_H