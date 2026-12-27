/* CLI parser implementation for the confined native worker.
   SPDX-License-Identifier: MIT. */
#include "cli_parser.h"

#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <cstdio>

#if defined(_WIN32)
#include <process.h>
#else
#include <unistd.h>
#endif

namespace lestang {
namespace worker {

int CurrentPid() {
#if defined(_WIN32)
  return _getpid();
#else
  return static_cast<int>(getpid());
#endif
}

void PrintUsage() {
  std::fprintf(stderr,
               "Usage: LestangPdfEditorHelper --job-id ID "
               "--role render|read|ocr|image|network --input PATH --output PATH "
               "[--memory-mib N] [--cpu-seconds N] [--max-input-bytes N] "
               "[--max-output-bytes N] [--max-processes N] "
               "[--wall-clock-seconds N] "
               "[--build-mode debug|profile|release] "
               "[--total-ram-mib N] [--role-params JSON] "
               "[--result-json PATH]\n"
               "The worker fails closed when no sandbox backend is registered.\n");
}

bool ParseNonNegative(const std::string& value, std::int64_t* output) {
  if (value.empty() || output == nullptr) return false;
  errno = 0;
  char* end = nullptr;
  const long long parsed = std::strtoll(value.c_str(), &end, 10);
  if (errno == ERANGE || end != value.c_str() + value.size() || parsed < 0) {
    return false;
  }
  *output = static_cast<std::int64_t>(parsed);
  return true;
}

bool ParseRenderJobParams(const std::string& text, RenderJobParams* params) {
  if (params == nullptr) return false;
  RenderJobParams parsed;
  size_t i = 0;
  const auto skip_spaces = [&]() {
    while (i < text.size() && (text[i] == ' ' || text[i] == '\t' ||
                               text[i] == '\n' || text[i] == '\r')) {
      ++i;
    }
  };
  skip_spaces();
  if (i >= text.size() || text[i] != '{') return false;
  ++i;
  skip_spaces();
  bool have_page = false;
  bool have_dpi = false;
  bool have_annotations = false;
  bool have_crop = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
        if (text[i] == '\\') return false;
        ++i;
      }
      if (i >= text.size()) return false;
      const std::string key = text.substr(key_start, i - key_start);
      ++i;
      skip_spaces();
      if (i >= text.size() || text[i] != ':') return false;
      ++i;
      skip_spaces();
      if (key == "crop") {
        if (have_crop) return false;
        if (i >= text.size() || text[i] != '[') return false;
        ++i;
        for (int n = 0; n < 4; ++n) {
          skip_spaces();
          const size_t number_start = i;
          if (i < text.size() && text[i] == '-') ++i;
          const size_t int_digits_start = i;
          while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
          if (i == int_digits_start) return false;
          if (i < text.size() && text[i] == '.') {
            ++i;
            const size_t frac_digits_start = i;
            while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
            if (i == frac_digits_start) return false;
          }
          if (i - number_start > 24) return false;
          const double value = std::strtod(
              text.substr(number_start, i - number_start).c_str(), nullptr);
          if (!(value >= 0 && value <= 10000000)) return false;
          parsed.crop[n] = value;
          skip_spaces();
          if (i >= text.size()) return false;
          if (n < 3) {
            if (text[i] != ',') return false;
          } else {
            if (text[i] != ']') return false;
          }
          ++i;
        }
        parsed.has_crop = true;
        have_crop = true;
      } else if (key == "annotations") {
        if (have_annotations) return false;
        bool flag = false;
        if (text.compare(i, 4, "true") == 0) {
          flag = true;
          i += 4;
        } else if (text.compare(i, 5, "false") == 0) {
          i += 5;
        } else {
          return false;
        }
        parsed.annotations = flag;
        have_annotations = true;
      } else {
        const size_t digits_start = i;
        if (i < text.size() && text[i] == '-') ++i;
        const size_t number_end = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
        if (i == number_end || i - digits_start > 6) return false;
        const long value =
            std::strtol(text.substr(digits_start, i - digits_start).c_str(),
                        nullptr, 10);
        if (key == "page") {
          if (have_page || value < 1 || value > 10000) return false;
          parsed.page = static_cast<int>(value);
          have_page = true;
        } else if (key == "dpi") {
          if (have_dpi || value < 10 || value > 1200) return false;
          parsed.dpi = static_cast<int>(value);
          have_dpi = true;
        } else {
          return false;
        }
      }
      skip_spaces();
      if (i >= text.size()) return false;
      if (text[i] == ',') {
        ++i;
        continue;
      }
      if (text[i] == '}') {
        ++i;
        break;
      }
      return false;
    }
  }
  skip_spaces();
  if (i != text.size()) return false;
  *params = parsed;
  return true;
}

bool ParseReadJobParams(const std::string& text, ReadJobParams* params) {
  if (params == nullptr) return false;
  ReadJobParams parsed;
  size_t i = 0;
  const auto skip_spaces = [&]() {
    while (i < text.size() && (text[i] == ' ' || text[i] == '\t' ||
                               text[i] == '\n' || text[i] == '\r')) {
      ++i;
    }
  };
  skip_spaces();
  if (i >= text.size() || text[i] != '{') return false;
  ++i;
  skip_spaces();
  bool have_kind = false;
  bool have_page = false;
  bool have_query = false;
  bool have_trusted = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
        if (text[i] == '\\') return false;
        ++i;
      }
      if (i >= text.size()) return false;
      const std::string key = text.substr(key_start, i - key_start);
      ++i;
      skip_spaces();
      if (i >= text.size() || text[i] != ':') return false;
      ++i;
      skip_spaces();
      if (key == "kind") {
        if (have_kind) return false;
        if (i >= text.size() || text[i] != '"') return false;
        ++i;
        const size_t value_start = i;
        while (i < text.size() && text[i] != '"') {
          if (text[i] == '\\') return false;
          ++i;
        }
        if (i >= text.size()) return false;
        parsed.kind = text.substr(value_start, i - value_start);
        ++i;
        if (parsed.kind != "outline" && parsed.kind != "links" &&
            parsed.kind != "text" && parsed.kind != "search" &&
            parsed.kind != "docinfo" && parsed.kind != "signatures" &&
            parsed.kind != "pages") {
          return false;
        }
        have_kind = true;
      } else if (key == "page") {
        if (have_page) return false;
        const size_t digits_start = i;
        if (i < text.size() && text[i] == '-') ++i;
        const size_t number_end = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
        if (i == number_end || i - digits_start > 6) return false;
        const long value =
            std::strtol(text.substr(digits_start, i - digits_start).c_str(),
                        nullptr, 10);
        if (value < 1 || value > 10000) return false;
        parsed.page = static_cast<int>(value);
        have_page = true;
      } else if (key == "query") {
        if (have_query) return false;
        if (i >= text.size() || text[i] != '"') return false;
        ++i;
        const size_t value_start = i;
        while (i < text.size() && text[i] != '"') {
          if (text[i] == '\\') return false;
          ++i;
        }
        if (i >= text.size()) return false;
        parsed.query = text.substr(value_start, i - value_start);
        ++i;
        if (parsed.query.size() < 1 || parsed.query.size() > 1024) {
          return false;
        }
        have_query = true;
      } else if (key == "trusted") {
        if (have_trusted) return false;
        if (i >= text.size() || text[i] != '[') return false;
        ++i;
        skip_spaces();
        std::vector<std::string> list;
        if (i < text.size() && text[i] == '}') return false;
        if (i < text.size() && text[i] == ']') {
          ++i;
        } else {
          for (;;) {
            skip_spaces();
            if (i >= text.size() || text[i] != '"') return false;
            ++i;
            const size_t entry_start = i;
            while (i < text.size() && text[i] != '"') {
              if (text[i] == '\\') return false;
              ++i;
            }
            if (i >= text.size()) return false;
            const std::string entry =
                text.substr(entry_start, i - entry_start);
            ++i;
            if (entry.size() != 64) return false;
            for (size_t k = 0; k < entry.size(); ++k) {
              const char c = entry[k];
              if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f'))) {
                return false;
              }
            }
            if (list.size() >= 64) return false;
            list.push_back(entry);
            skip_spaces();
            if (i >= text.size()) return false;
            if (text[i] == ',') {
              ++i;
              continue;
            }
            if (text[i] == ']') {
              ++i;
              break;
            }
            return false;
          }
        }
        parsed.trusted = list;
        have_trusted = true;
      } else {
        return false;
      }
      skip_spaces();
      if (i >= text.size()) return false;
      if (text[i] == ',') {
        ++i;
        continue;
      }
      if (text[i] == '}') {
        ++i;
        break;
      }
      return false;
    }
  }
  skip_spaces();
  if (i != text.size()) return false;
  *params = parsed;
  return true;
}

bool ParseImageJobParams(const std::string& text, ImageJobParams* params) {
  if (params == nullptr) return false;
  ImageJobParams parsed;
  size_t i = 0;
  const auto skip_spaces = [&]() {
    while (i < text.size() && (text[i] == ' ' || text[i] == '\t' ||
                               text[i] == '\n' || text[i] == '\r')) {
      ++i;
    }
  };
  skip_spaces();
  if (i >= text.size() || text[i] != '{') return false;
  ++i;
  skip_spaces();
  bool have_format = false;
  bool have_quality = false;
  bool have_max_side = false;
  if (i < text.size() && text[i] == '}') {
    ++i;
  } else {
    for (;;) {
      skip_spaces();
      if (i >= text.size() || text[i] != '"') return false;
      ++i;
      const size_t key_start = i;
      while (i < text.size() && text[i] != '"') {
        if (text[i] == '\\') return false;
        ++i;
      }
      if (i >= text.size()) return false;
      const std::string key = text.substr(key_start, i - key_start);
      ++i;
      skip_spaces();
      if (i >= text.size() || text[i] != ':') return false;
      ++i;
      skip_spaces();
      if (key == "format") {
        if (have_format || i >= text.size() || text[i] != '"') return false;
        ++i;
        const size_t value_start = i;
        while (i < text.size() && text[i] != '"') {
          if (text[i] == '\\') return false;
          ++i;
        }
        if (i >= text.size()) return false;
        const std::string format =
            text.substr(value_start, i - value_start);
        ++i;
        if (format == "jpeg") {
          parsed.target_format = 1;
        } else if (format == "png") {
          parsed.target_format = 2;
        } else {
          return false;
        }
        have_format = true;
      } else if (key == "quality" || key == "maxSide") {
        const size_t digits_start = i;
        if (i < text.size() && text[i] == '-') ++i;
        const size_t number_end = i;
        while (i < text.size() && text[i] >= '0' && text[i] <= '9') ++i;
        if (i == number_end || i - digits_start > 6) return false;
        const long value =
            std::strtol(text.substr(digits_start, i - digits_start).c_str(),
                        nullptr, 10);
        if (key == "quality") {
          if (have_quality || value < 1 || value > 100) return false;
          parsed.quality = static_cast<int>(value);
          have_quality = true;
        } else {
          if (have_max_side || value < 0 || value > 10000) return false;
          parsed.max_side = static_cast<int>(value);
          have_max_side = true;
        }
      } else {
        return false;
      }
      skip_spaces();
      if (i >= text.size()) return false;
      if (text[i] == ',') {
        ++i;
        continue;
      }
      if (text[i] == '}') {
        ++i;
        break;
      }
      return false;
    }
  }
  skip_spaces();
  if (i != text.size()) return false;
  *params = parsed;
  return true;
}


// Parse command-line arguments into a JobRequest.
// Returns 0 on success, exit code on failure.
int ParseCommandLine(int argc, char** argv,
                     JobRequest* request,
                     JobResult* result,
                     std::string* result_json_path) {
  if (request == nullptr || result == nullptr) {
    return kExitInvalidRequest;
  }
  if (result_json_path != nullptr) {
    result_json_path->clear();
  }

  *request = JobRequest();
  bool have_role = false;
  *result = JobResult{kExitInvalidRequest, "invalid_request", "missing arguments"};

  for (int i = 1; i < argc; ++i) {
    const std::string argument = argv[i];
    if (i + 1 >= argc && argument != "--help") {
      *result = JobResult{kExitInvalidRequest, "invalid_request",
                          "option requires a value"};
      return kExitInvalidRequest;
    }
    const std::string value = (i + 1 < argc) ? argv[++i] : "";

    if (argument == "--job-id") {
      request->job_id = value;
    } else if (argument == "--role") {
      if (value == "render") {
        request->role = lestang::sandbox::WorkerRole::kRender;
      } else if (value == "read") {
        request->role = lestang::sandbox::WorkerRole::kRead;
      } else if (value == "ocr") {
        request->role = lestang::sandbox::WorkerRole::kOcr;
      } else if (value == "image") {
        request->role = lestang::sandbox::WorkerRole::kImage;
      } else if (value == "network") {
        request->role = lestang::sandbox::WorkerRole::kNetwork;
      } else {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "unknown role"};
        return kExitInvalidRequest;
      }
      have_role = true;
    } else if (argument == "--input") {
      request->input_path = value;
    } else if (argument == "--output") {
      request->output_path = value;
    } else if (argument == "--memory-mib") {
      std::int64_t parsed = 0;
      if (!ParseNonNegative(value, &parsed)) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "memory-mib must be a non-negative integer"};
        return kExitInvalidRequest;
      }
      request->memory_mib = parsed;
    } else if (argument == "--cpu-seconds") {
      std::int64_t parsed = 0;
      if (!ParseNonNegative(value, &parsed)) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "cpu-seconds must be a non-negative integer"};
        return kExitInvalidRequest;
      }
      request->cpu_seconds = parsed;
    } else if (argument == "--max-input-bytes") {
      std::int64_t parsed = 0;
      if (!ParseNonNegative(value, &parsed)) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "max-input-bytes must be a non-negative integer"};
        return kExitInvalidRequest;
      }
      request->max_input_bytes = parsed;
    } else if (argument == "--max-output-bytes") {
      std::int64_t parsed = 0;
      if (!ParseNonNegative(value, &parsed)) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "max-output-bytes must be a non-negative integer"};
        return kExitInvalidRequest;
      }
      request->max_output_bytes = parsed;
    } else if (argument == "--max-processes") {
      std::int64_t parsed = 0;
      if (!ParseNonNegative(value, &parsed)) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "max-processes must be a non-negative integer"};
        return kExitInvalidRequest;
      }
      request->max_processes = parsed;
    } else if (argument == "--wall-clock-seconds") {
      std::int64_t parsed = 0;
      if (!ParseNonNegative(value, &parsed)) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "wall-clock-seconds must be a non-negative integer"};
        return kExitInvalidRequest;
      }
      request->wall_clock_seconds = parsed;
    } else if (argument == "--build-mode") {
      if (value == "debug") {
        request->build_mode = lestang::sandbox::BuildMode::kDebug;
      } else if (value == "profile") {
        request->build_mode = lestang::sandbox::BuildMode::kProfile;
      } else if (value == "release") {
        request->build_mode = lestang::sandbox::BuildMode::kRelease;
      } else {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "unknown build mode"};
        return kExitInvalidRequest;
      }
    } else if (argument == "--total-ram-mib") {
      std::int64_t parsed = 0;
      if (!ParseNonNegative(value, &parsed)) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "total-ram-mib must be a non-negative integer"};
        return kExitInvalidRequest;
      }
      request->total_ram_mib = parsed;
    } else if (argument == "--password-file") {
      std::ifstream secret(value, std::ios::binary);
      if (!secret) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "the password file cannot be read"};
        return kExitInvalidRequest;
      }
      secret.seekg(0, std::ios::end);
      const std::streamoff secret_size = secret.tellg();
      if (secret_size < 0 || secret_size > 1024) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "the password file exceeds the accepted size"};
        return kExitInvalidRequest;
      }
      secret.seekg(0, std::ios::beg);
      std::string secret_text(static_cast<size_t>(secret_size), '\0');
      secret.read(&secret_text[0], secret_size);
      if (!secret) {
        *result = JobResult{kExitInvalidRequest, "invalid_request",
                            "the password file cannot be read"};
        return kExitInvalidRequest;
      }
      request->password = secret_text;
    } else if (argument == "--role-params") {
      if (request->role == lestang::sandbox::WorkerRole::kRead) {
        ReadJobParams parsed_read_params;
        if (value[0] != '\0' &&
            !ParseReadJobParams(value, &parsed_read_params)) {
          *result = JobResult{kExitInvalidRequest, "invalid_request",
                              "role params must be a compact JSON object of kind"};
          return kExitInvalidRequest;
        }
      } else if (request->role == lestang::sandbox::WorkerRole::kImage) {
        ImageJobParams parsed_image_params;
        if (value[0] != '\0' &&
            !ParseImageJobParams(value, &parsed_image_params)) {
          *result = JobResult{kExitInvalidRequest, "invalid_request",
                              "role params must be a compact JSON object of format, quality and maxSide"};
          return kExitInvalidRequest;
        }
      } else {
        RenderJobParams parsed_params;
        if (value[0] != '\0' &&
            !ParseRenderJobParams(value, &parsed_params)) {
          *result = JobResult{kExitInvalidRequest, "invalid_request",
                              "role params must be a compact JSON object of page, dpi and crop"};
          return kExitInvalidRequest;
        }
      }
      request->role_params = value;
    } else if (argument == "--result-json") {
      if (result_json_path != nullptr) {
        *result_json_path = value;
      }
    } else {
      *result = JobResult{kExitInvalidRequest, "invalid_request",
                          "unknown command-line option"};
      return kExitInvalidRequest;
    }
  }

  if (!have_role) {
    *result = JobResult{kExitInvalidRequest, "invalid_request", "role is required"};
    return kExitInvalidRequest;
  }

  return 0;
}

}  // namespace worker
}  // namespace lestang
