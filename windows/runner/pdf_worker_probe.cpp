#include "pdf_worker_probe.h"

#include "os_sandbox_native.h"
#include "../../native/common/pdf_render_contract.h"
#include "../../native/common/pdf_render_platform.h"
#include "../../native/common/pdf_shared_tile.h"
#include "../../native/pdf_worker/file_protocol_json.h"

#include <windows.h>
#include <bcrypt.h>

#include <chrono>
#include <cstdint>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <limits>
#include <locale>
#include <memory>
#include <sstream>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace {

namespace fs = std::filesystem;
using lestang::pdf_worker::protocol::Value;

constexpr std::size_t kMaxResponseBytes = 4u * 1024u * 1024u;

fs::path PathFromUtf8(const std::string& value) {
  return lestang::pdf_render::FilesystemPathFromUtf8(value);
}

std::string PathToUtf8(const fs::path& value) {
  return lestang::pdf_render::FilesystemPathToUtf8(value);
}

std::string EnvironmentUtf8(const wchar_t* name) {
  const DWORD size = GetEnvironmentVariableW(name, nullptr, 0);
  if (size == 0) return std::string();
  std::wstring buffer(size, L'\0');
  const DWORD written = GetEnvironmentVariableW(name, buffer.data(), size);
  if (written == 0 || written >= size) return std::string();
  buffer.resize(written);
  return lestang::pdf_render::WideToUtf8(buffer);
}

std::string RandomToken() {
  unsigned char bytes[16] = {};
  if (BCryptGenRandom(nullptr, bytes, static_cast<ULONG>(sizeof(bytes)),
                      BCRYPT_USE_SYSTEM_PREFERRED_RNG) != 0) {
    return std::string();
  }
  constexpr char kHex[] = "0123456789abcdef";
  std::string token(32, '0');
  for (std::size_t i = 0; i < sizeof(bytes); ++i) {
    token[2 * i] = kHex[bytes[i] >> 4];
    token[2 * i + 1] = kHex[bytes[i] & 0x0f];
  }
  return token;
}

std::string FormatDouble(double value) {
  std::ostringstream out;
  out.imbue(std::locale::classic());
  out << std::setprecision(17) << value;
  return out.str();
}

std::string JsonBool(bool value) {
  return value ? "true" : "false";
}

std::string RequestName(const std::string& token, int id) {
  return "req-" + token + "-" + std::to_string(id) + ".json";
}

std::string ResponseName(const std::string& token, int id) {
  return "res-" + token + "-" + std::to_string(id) + ".json";
}

std::string PayloadName(const std::string& token, int id) {
  return "res-" + token + "-" + std::to_string(id) + ".bin";
}

bool ReadBytes(const fs::path& path, std::size_t maximum,
               std::vector<unsigned char>* out, std::string* error) {
  if (out == nullptr) return false;
  out->clear();
  std::ifstream stream(path, std::ios::binary);
  if (!stream) {
    if (error != nullptr) *error = "the file cannot be opened";
    return false;
  }
  stream.seekg(0, std::ios::end);
  const std::streamoff end = stream.tellg();
  if (end < 0 || static_cast<std::uint64_t>(end) >
                     static_cast<std::uint64_t>(maximum)) {
    if (error != nullptr) *error = "the file exceeds its byte bound";
    return false;
  }
  stream.seekg(0, std::ios::beg);
  const std::size_t size = static_cast<std::size_t>(end);
  out->resize(size);
  if (size != 0) {
    stream.read(reinterpret_cast<char*>(out->data()),
                static_cast<std::streamsize>(size));
  }
  if (!stream) {
    out->clear();
    if (error != nullptr) *error = "the file cannot be read exactly";
    return false;
  }
  return true;
}

bool ReadText(const fs::path& path, std::size_t maximum, std::string* out,
              std::string* error) {
  std::vector<unsigned char> bytes;
  if (!ReadBytes(path, maximum, &bytes, error)) return false;
  out->assign(bytes.begin(), bytes.end());
  return true;
}

bool WriteAtomic(const fs::path& path, const std::string& content,
                 std::string* error) {
  fs::path temporary = path;
  temporary += ".tmp-" + std::to_string(GetCurrentProcessId());
  {
    std::ofstream stream(temporary, std::ios::binary | std::ios::trunc);
    if (!stream) {
      if (error != nullptr) *error = "the temporary file cannot be opened";
      return false;
    }
    stream.write(content.data(), static_cast<std::streamsize>(content.size()));
    stream.flush();
    stream.close();
    if (stream.fail()) {
      std::error_code ignored;
      fs::remove(temporary, ignored);
      if (error != nullptr) *error = "the temporary file cannot be written";
      return false;
    }
  }
  std::error_code rename_error;
  fs::rename(temporary, path, rename_error);
  if (rename_error) {
    std::error_code ignored;
    fs::remove(path, ignored);
    rename_error.clear();
    fs::rename(temporary, path, rename_error);
  }
  if (rename_error) {
    std::error_code ignored;
    fs::remove(temporary, ignored);
    if (error != nullptr) *error = "the file cannot be published atomically";
    return false;
  }
  return true;
}

void WriteHandle(HANDLE handle, const std::string& text) {
  if (handle == nullptr || handle == INVALID_HANDLE_VALUE) return;
  DWORD written = 0;
  WriteFile(handle, text.data(), static_cast<DWORD>(text.size()), &written,
            nullptr);
}

void ProbeLog(const std::string& text, bool error = false) {
  WriteHandle(GetStdHandle(error ? STD_ERROR_HANDLE : STD_OUTPUT_HANDLE), text);
}

bool ReadBool(const Value& root, const char* key, bool* out) {
  const Value* value = root.Find(key);
  if (value == nullptr || value->type != Value::Type::kBool || out == nullptr) {
    return false;
  }
  *out = value->boolean;
  return true;
}

bool ReadString(const Value& root, const char* key, std::string* out) {
  const Value* value = root.Find(key);
  if (value == nullptr || value->type != Value::Type::kString || out == nullptr) {
    return false;
  }
  *out = value->string;
  return true;
}

bool ReadInt(const Value& root, const char* key, int* out) {
  return lestang::pdf_worker::protocol::IntegerValue(root.Find(key), out);
}

std::string ResponseError(const Value& root) {
  std::string message;
  if (!ReadString(root, "error", &message) || message.empty()) {
    return "the worker refused the request";
  }
  return message;
}

bool ResponseSucceeded(const Value& root, std::string* error) {
  bool ok = false;
  if (!ReadBool(root, "ok", &ok) || !ok) {
    if (error != nullptr) *error = ResponseError(root);
    return false;
  }
  return true;
}

enum class SharedCorruption { kNone, kGeneration, kState, kCapacity, kMetadata };

class SharedTile {
 public:
  SharedTile() = default;
  ~SharedTile() {
    if (view_ != nullptr) UnmapViewOfFile(view_);
    if (mapping_ != nullptr) CloseHandle(mapping_);
  }

  SharedTile(const SharedTile&) = delete;
  SharedTile& operator=(const SharedTile&) = delete;

  bool Create(std::size_t pixel_capacity, std::string* error) {
    namespace tile = lestang::pdf_render::shared_tile;
    view_bytes_ = tile::kHeaderBytes + pixel_capacity;
    const std::uint64_t size = view_bytes_;
    mapping_ = CreateFileMappingW(
        INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE,
        static_cast<DWORD>(size >> 32), static_cast<DWORD>(size & 0xffffffffu),
        nullptr);
    if (mapping_ == nullptr) {
      *error = "the shared tile section cannot be created";
      return false;
    }
    if (!SetHandleInformation(mapping_, HANDLE_FLAG_INHERIT,
                              HANDLE_FLAG_INHERIT)) {
      *error = "the shared tile section cannot be made inheritable";
      return false;
    }
    view_ = static_cast<unsigned char*>(
        MapViewOfFile(mapping_, FILE_MAP_ALL_ACCESS, 0, 0, view_bytes_));
    if (view_ == nullptr) {
      *error = "the shared tile section cannot be mapped by the parent";
      return false;
    }
    std::memset(view_, 0, tile::kHeaderBytes);
    return true;
  }

  HANDLE handle() const { return mapping_; }

  bool ProtectParentHandle(std::string* error) {
    if (!SetHandleInformation(mapping_, HANDLE_FLAG_INHERIT, 0)) {
      *error = "the parent shared tile handle cannot be made non-inheritable";
      return false;
    }
    return true;
  }

  bool Reserve(int request, std::size_t capacity, SharedCorruption corruption,
               std::string* error) {
    namespace tile = lestang::pdf_render::shared_tile;
    if (view_ == nullptr || request <= 0 || capacity == 0 ||
        capacity > view_bytes_ - tile::kHeaderBytes) {
      *error = "the shared tile reservation is invalid";
      return false;
    }
    ++generation_;
    if (generation_ == 0) ++generation_;
    request_ = static_cast<std::uint32_t>(request);
    capacity_ = capacity;
    tile::Reserve(view_, view_bytes_, generation_, request_, capacity_);
    switch (corruption) {
      case SharedCorruption::kGeneration:
        tile::Write32(view_, tile::kGenerationOffset, generation_ + 1u);
        break;
      case SharedCorruption::kState:
        InterlockedExchange(StatePointer(), 99);
        break;
      case SharedCorruption::kCapacity:
        tile::Write64(view_, tile::kCapacityOffset, capacity_ - 1u);
        break;
      case SharedCorruption::kMetadata:
        tile::Write32(view_, tile::kWidthOffset, 1u);
        break;
      case SharedCorruption::kNone:
        break;
    }
    return true;
  }

  std::string RequestFields() const {
    namespace tile = lestang::pdf_render::shared_tile;
    return ",\"shm\":{\"handle\":\"" +
           std::to_string(reinterpret_cast<UINT_PTR>(mapping_)) +
           "\",\"bytes\":\"" + std::to_string(view_bytes_) +
           "\",\"generation\":" + std::to_string(generation_) +
           ",\"request\":" + std::to_string(request_) +
           ",\"ownsHandle\":false" +
           ",\"offset\":\"" + std::to_string(tile::kHeaderBytes) +
           "\",\"capacity\":\"" + std::to_string(capacity_) + "\"}";
  }

  bool ReadReady(std::vector<unsigned char>* pixels, std::string* error) {
    namespace tile = lestang::pdf_render::shared_tile;
    tile::Header header;
    if (view_ == nullptr) {
      *error = "the ready shared tile is not mapped";
      return false;
    }
    header.state = AcquireState();
    if (!tile::Decode(view_, view_bytes_, &header)) {
      *error = "the ready shared tile header is invalid";
      return false;
    }
    header.state = AcquireState();
    if (header.width <= 0 || header.height <= 0 ||
        header.width > lestang::pdf_render::kMaxTileSidePx ||
        header.height > lestang::pdf_render::kMaxTileSidePx) {
      *error = "the ready shared tile dimensions are invalid";
      return false;
    }
    const long long stride = static_cast<long long>(header.width) * 4ll;
    const long long bytes = stride * header.height;
    const long long pixel_count =
        static_cast<long long>(header.width) * header.height;
    if (header.state != tile::kStateReady) {
      *error = "the ready shared tile state is invalid";
      return false;
    }
    if (header.generation != generation_ || header.request != request_ ||
        header.offset != tile::kHeaderBytes || header.capacity != capacity_) {
      *error = "the ready shared tile generation or request is stale";
      return false;
    }
    if (header.width <= 0 || header.height <= 0 || header.stride != stride ||
        header.bytes != bytes || bytes <= 0 ||
        pixel_count > lestang::pdf_render::kMaxTilePixels ||
        static_cast<unsigned long long>(bytes) > capacity_ ||
        static_cast<unsigned long long>(bytes) >
            lestang::pdf_render::kMaxTileTransportBytes ||
        header.format != tile::kFormatBgra8888 ||
        header.orientation != tile::kOrientationTopDown) {
      *error = "the ready shared tile metadata is invalid";
      return false;
    }
    pixels->resize(static_cast<std::size_t>(bytes));
    std::memcpy(pixels->data(), view_ + tile::kHeaderBytes, pixels->size());
    return true;
  }

  void Release() {
    if (view_ != nullptr) {
      InterlockedExchange(
          StatePointer(),
          static_cast<LONG>(lestang::pdf_render::shared_tile::kStateConsumed));
    }
  }

 private:
  volatile LONG* StatePointer() {
    return reinterpret_cast<volatile LONG*>(
        view_ + lestang::pdf_render::shared_tile::kStateOffset);
  }

  std::uint32_t AcquireState() {
    return static_cast<std::uint32_t>(
        InterlockedCompareExchange(StatePointer(), 0, 0));
  }

  HANDLE mapping_ = nullptr;
  unsigned char* view_ = nullptr;
  std::size_t view_bytes_ = 0;
  std::size_t capacity_ = 0;
  std::uint32_t generation_ = 0;
  std::uint32_t request_ = 0;
};

class ChildClient {
 public:
  ChildClient(fs::path work_dir, std::string token, DWORD pid,
              ConfinedChildStatus& last_status, bool& has_last_status)
      : work_dir_(std::move(work_dir)),
        token_(std::move(token)),
        pid_(pid),
        last_status_(last_status),
        has_last_status_(has_last_status) {}

  bool Call(const std::string& fields, Value* response, std::string* error,
            int timeout_ms = 45000, SharedTile* shared = nullptr,
            std::size_t shared_capacity = 0,
            SharedCorruption corruption = SharedCorruption::kNone) {
    if (response == nullptr || error == nullptr) return false;
    error->clear();
    const int id = next_id_++;
    last_id_ = id;
    std::string transport_fields = fields;
    if (shared != nullptr) {
      if (!shared->Reserve(id, shared_capacity, corruption, error)) return false;
      transport_fields += shared->RequestFields();
    }
    const fs::path in_dir = work_dir_ / "in";
    const fs::path out_dir = work_dir_ / "out";
    const fs::path request = in_dir / PathFromUtf8(RequestName(token_, id));
    const fs::path answer = out_dir / PathFromUtf8(ResponseName(token_, id));
    const fs::path payload = out_dir / PathFromUtf8(PayloadName(token_, id));
    std::error_code ignored;
    fs::remove(answer, ignored);
    fs::remove(payload, ignored);
    const std::string body = "{\"v\":2,\"id\":" + std::to_string(id) +
                             ",\"token\":" +
                             lestang::pdf_worker::protocol::JsonString(token_) +
                             ",\"pri\":0," + transport_fields + "}";
    if (!WriteAtomic(request, body, error)) return false;

    const auto deadline = std::chrono::steady_clock::now() +
                          std::chrono::milliseconds(timeout_ms);
    for (;;) {
      std::string text;
      std::string read_error;
      if (ReadText(answer, kMaxResponseBytes, &text, &read_error)) {
        Value parsed;
        std::string parse_error;
        if (!lestang::pdf_worker::protocol::ParseJson(text, &parsed,
                                                      &parse_error)) {
          *error = "the worker response is invalid JSON: " + parse_error;
          return false;
        }
        int answer_id = 0;
        std::string answer_token;
        if (!ReadInt(parsed, "id", &answer_id) || answer_id != id ||
            !ReadString(parsed, "token", &answer_token) ||
            answer_token != token_) {
          *error = "the response id or session token does not match";
          return false;
        }
        *response = std::move(parsed);
        return true;
      }
      const ConfinedChildStatus status = CheckConfinedChild(pid_);
      last_status_ = status;
      has_last_status_ = true;
      if (!status.alive) {
        *error = status.has_exit_code
                     ? "the worker exited with code " +
                           std::to_string(status.exit_code)
                     : "the worker is no longer alive";
        return false;
      }
      if (std::chrono::steady_clock::now() >= deadline) {
        *error = "the worker response timed out";
        return false;
      }
      std::this_thread::sleep_for(std::chrono::milliseconds(50));
    }
  }

  fs::path payload_path() const {
    return work_dir_ / "out" / PathFromUtf8(PayloadName(token_, last_id_));
  }

 private:
  fs::path work_dir_;
  std::string token_;
  DWORD pid_;
  ConfinedChildStatus& last_status_;
  bool& has_last_status_;
  int next_id_ = 1;
  int last_id_ = 0;
};

std::string RenderFields(const std::string& path, double scale, int rotation,
                         const double* crop) {
  std::string crop_json = "null";
  if (crop != nullptr) {
    crop_json = "[" + FormatDouble(crop[0]) + "," + FormatDouble(crop[1]) +
                "," + FormatDouble(crop[2]) + "," + FormatDouble(crop[3]) +
                "]";
  }
  return "\"cmd\":\"render\",\"path\":" +
         lestang::pdf_worker::protocol::JsonString(path) +
         ",\"page\":1,\"scale\":" + FormatDouble(scale) +
         ",\"rot\":" + std::to_string(rotation) +
         ",\"invert\":false,\"crop\":" + crop_json +
         ",\"raw\":true,\"annots\":false";
}

std::uint64_t Fnv1a(const std::vector<unsigned char>& bytes) {
  std::uint64_t hash = 14695981039346656037ull;
  for (const unsigned char byte : bytes) {
    hash ^= static_cast<std::uint64_t>(byte);
    hash *= 1099511628211ull;
  }
  return hash;
}

std::string Hex64(std::uint64_t value) {
  std::ostringstream out;
  out << std::hex << std::setfill('0') << std::setw(16) << value;
  return out.str();
}

struct ProbeCase {
  const char* name;
  double scale;
  int rotation;
  double crop[4];
  int width;
  int height;
  const char* fnv1a;
};

constexpr ProbeCase kCases[] = {
    {"rotation-0", 1.0, 0, {0.0, 0.0, 200.0, 100.0}, 200, 100,
     "7e351d79983043c5"},
    {"rotation-1", 1.0, 1, {0.0, 0.0, 100.0, 200.0}, 100, 200,
     "06c0b7a4a3ab09c5"},
    {"rotation-2", 1.0, 2, {0.0, 0.0, 200.0, 100.0}, 200, 100,
     "5f02340c7f572bc5"},
    {"rotation-3", 1.0, 3, {0.0, 0.0, 100.0, 200.0}, 100, 200,
     "f5dd166d604db7c5"},
    {"fractional", 1.25, 1, {10.25, 20.25, 30.5, 20.5}, 38, 26,
     "4ee71b2c9a1b7b6d"},
    {"scaled-file", 1.25, 0, {0.0, 0.0, 200.0, 100.0}, 250, 125,
     "36c26e3e1426b76c"},
    {"large-18mb", 15.0, 0, {0.0, 0.0, 200.0, 100.0}, 3000, 1500,
     "1b62eec7fd2f07c5"},
};

struct CaseResult {
  const ProbeCase* expected = nullptr;
  bool ok = false;
  int width = 0;
  int height = 0;
  int stride = 0;
  long long declared_bytes = 0;
  std::size_t payload_bytes = 0;
  std::string fnv1a;
  std::string error;
};

struct ProbeReport {
  bool ok = false;
  std::string route = "native C++ LestangPdfWorker file protocol";
  bool shared_transport = false;
  bool shared_generation_refused = false;
  bool shared_state_refused = false;
  bool shared_capacity_refused = false;
  bool shared_metadata_refused = false;
  bool oversized_tile_refused = false;
  std::string doc;
  std::string error;
  std::string loader_debug = "none";
  bool startup_only = false;
  bool startup_ready = false;
  bool has_startup_exit = false;
  std::uint32_t startup_exit_code = 0;
  bool startup_exit_ok = false;
  std::vector<std::string> runtime_libraries;
  std::string bundle_sddl;
  std::string worker_sddl;
  std::string work_sddl;
  DWORD pid = 0;
  bool has_sandbox = false;
  ConfinedChildStatus sandbox;
  bool has_last_sandbox = false;
  ConfinedChildStatus last_sandbox;
  bool open_ok = false;
  int pages = 0;
  std::vector<double> page_size;
  std::vector<CaseResult> cases;
  bool whole_page_refused = false;
  bool close_ok = false;
  bool dispose_ok = false;
  bool cleanup_ok = false;
};

std::string NullableUint64(bool present, std::uint64_t value) {
  return present ? std::to_string(value) : "null";
}

std::string SandboxJson(const ConfinedChildStatus& status) {
  return "{\"alive\":" + JsonBool(status.alive) +
         ",\"inJob\":" + JsonBool(status.in_job) +
         ",\"appContainer\":" + JsonBool(status.app_container) +
         ",\"privateDesktop\":" + JsonBool(status.has_private_desktop) +
         ",\"desktopName\":" +
         lestang::pdf_worker::protocol::JsonString(status.desktop_name) +
         ",\"desktopSddl\":" +
         lestang::pdf_worker::protocol::JsonString(status.desktop_sddl) +
         ",\"stationSddl\":" +
         lestang::pdf_worker::protocol::JsonString(status.station_sddl) +
         ",\"integrity\":" +
         NullableUint64(status.has_integrity, status.integrity) +
         ",\"exitCode\":" +
         NullableUint64(status.has_exit_code, status.exit_code) +
         ",\"jobMemoryLimitMb\":" +
         NullableUint64(status.has_job_counters, status.job_memory_limit_mb) +
         ",\"jobPeakMemoryMb\":" +
         NullableUint64(status.has_job_counters, status.job_peak_memory_mb) +
         ",\"systemCommitMb\":" +
         NullableUint64(status.has_system_counters, status.system_commit_mb) +
         ",\"systemCommitLimitMb\":" +
         NullableUint64(status.has_system_counters,
                        status.system_commit_limit_mb) +
         ",\"systemCommitPeakMb\":" +
         NullableUint64(status.has_system_counters,
                        status.system_commit_peak_mb) +
         "}";
}

std::string StringArrayJson(const std::vector<std::string>& values) {
  std::string json = "[";
  for (std::size_t i = 0; i < values.size(); ++i) {
    if (i != 0) json += ',';
    json += lestang::pdf_worker::protocol::JsonString(values[i]);
  }
  json += "]";
  return json;
}

bool CopyRuntimeLibraries(const fs::path& source_dir, const fs::path& bundle,
                          std::vector<std::string>* copied,
                          std::string* error) {
  const std::vector<std::string> debug = {
      "MSVCP140D.dll", "VCRUNTIME140D.dll", "VCRUNTIME140_1D.dll",
      "ucrtbased.dll"};
  const std::vector<std::string> release = {
      "MSVCP140.dll", "VCRUNTIME140.dll", "VCRUNTIME140_1.dll",
      "ucrtbase.dll"};
  bool debug_present = false;
  bool release_present = false;
  for (const std::string& name : debug) {
    std::error_code ec;
    debug_present = debug_present || fs::exists(source_dir / name, ec);
    if (ec) {
      *error = "the Debug CRT bundle cannot be inspected";
      return false;
    }
  }
  for (const std::string& name : release) {
    std::error_code ec;
    release_present = release_present || fs::exists(source_dir / name, ec);
    if (ec) {
      *error = "the Release CRT bundle cannot be inspected";
      return false;
    }
  }
  if (!debug_present && !release_present) {
    *error = "the worker CRT runtime libraries are absent from the app bundle";
    return false;
  }
  const std::vector<std::string>& names = debug_present ? debug : release;
  for (const std::string& name : names) {
    const fs::path source = source_dir / name;
    std::error_code ec;
    if (!fs::is_regular_file(source, ec) || ec) {
      *error = "the worker CRT runtime library is missing: " + name;
      return false;
    }
    fs::copy_file(source, bundle / name, fs::copy_options::none, ec);
    if (ec) {
      *error = "the worker CRT runtime library cannot be copied: " + name;
      return false;
    }
    copied->push_back(name);
  }
  return true;
}

bool SddlReadable(const std::string& value) {
  return !value.empty() && value.rfind("read failed", 0) != 0 &&
         value.rfind("sddl failed", 0) != 0;
}

std::string ReportJson(const ProbeReport& report) {
  std::string json = "{\"ok\":" + JsonBool(report.ok) +
                     ",\"route\":" +
                     lestang::pdf_worker::protocol::JsonString(report.route) +
                     ",\"sharedTransport\":" +
                     JsonBool(report.shared_transport) +
                     ",\"sharedGenerationRefused\":" +
                     JsonBool(report.shared_generation_refused) +
                     ",\"sharedStateRefused\":" +
                     JsonBool(report.shared_state_refused) +
                     ",\"sharedCapacityRefused\":" +
                     JsonBool(report.shared_capacity_refused) +
                     ",\"sharedMetadataRefused\":" +
                     JsonBool(report.shared_metadata_refused) +
                     ",\"oversizedTileRefused\":" +
                     JsonBool(report.oversized_tile_refused) +
                     ",\"doc\":" +
                     lestang::pdf_worker::protocol::JsonString(report.doc) +
                     ",\"loaderDebug\":" +
                     lestang::pdf_worker::protocol::JsonString(
                         report.loader_debug) +
                     ",\"startupOnly\":" + JsonBool(report.startup_only) +
                     ",\"startupReady\":" + JsonBool(report.startup_ready) +
                     ",\"startupExit\":" +
                     NullableUint64(report.has_startup_exit,
                                    report.startup_exit_code) +
                     ",\"startupExitOk\":" + JsonBool(report.startup_exit_ok) +
                     ",\"runtimeLibraries\":" +
                     StringArrayJson(report.runtime_libraries) +
                     ",\"bundleSddl\":" +
                     lestang::pdf_worker::protocol::JsonString(
                         report.bundle_sddl) +
                     ",\"workerSddl\":" +
                     lestang::pdf_worker::protocol::JsonString(
                         report.worker_sddl) +
                     ",\"workSddl\":" +
                     lestang::pdf_worker::protocol::JsonString(
                         report.work_sddl) +
                     ",\"pid\":" + std::to_string(report.pid) +
                     ",\"error\":" +
                     lestang::pdf_worker::protocol::JsonString(report.error) +
                     ",\"sandbox\":" +
                     (report.has_sandbox ? SandboxJson(report.sandbox) : "null") +
                     ",\"lastSandbox\":" +
                     (report.has_last_sandbox
                          ? SandboxJson(report.last_sandbox)
                          : "null");
  json += ",\"open\":" + JsonBool(report.open_ok) +
          ",\"pages\":" + std::to_string(report.pages) + ",\"pageSize\":[";
  for (std::size_t i = 0; i < report.page_size.size(); ++i) {
    if (i != 0) json += ',';
    json += FormatDouble(report.page_size[i]);
  }
  json += "],\"cases\":[";
  for (std::size_t i = 0; i < report.cases.size(); ++i) {
    const CaseResult& result = report.cases[i];
    if (i != 0) json += ',';
    json += "{\"name\":" +
            lestang::pdf_worker::protocol::JsonString(result.expected->name) +
            ",\"ok\":" + JsonBool(result.ok) + ",\"expected\":{\"w\":" +
            std::to_string(result.expected->width) + ",\"h\":" +
            std::to_string(result.expected->height) + ",\"fnv1a\":" +
            lestang::pdf_worker::protocol::JsonString(result.expected->fnv1a) +
            "},\"actual\":{\"w\":" + std::to_string(result.width) +
            ",\"h\":" + std::to_string(result.height) +
            ",\"stride\":" + std::to_string(result.stride) +
            ",\"declaredBytes\":" + std::to_string(result.declared_bytes) +
            ",\"payloadBytes\":" + std::to_string(result.payload_bytes) +
            ",\"fnv1a\":" +
            lestang::pdf_worker::protocol::JsonString(result.fnv1a) +
            "},\"error\":" +
            lestang::pdf_worker::protocol::JsonString(result.error) + "}";
  }
  json += "],\"wholePageRawRefused\":" + JsonBool(report.whole_page_refused) +
          ",\"close\":" + JsonBool(report.close_ok) +
          ",\"dispose\":" + JsonBool(report.dispose_ok) +
          ",\"cleanup\":" + JsonBool(report.cleanup_ok) + "}";
  return json;
}

}  // namespace

int RunPortablePdfWorkerProbe() {
  ProbeReport report;
  report.doc = EnvironmentUtf8(L"PDF_RENDER_PROBE_DOC");
  std::string output = EnvironmentUtf8(L"PDF_RENDER_PROBE_OUT");
  const std::string exe_dir = lestang::pdf_render::PortableExecutableDirectory();
  if (output.empty() && !exe_dir.empty()) {
    output = exe_dir + "pdf-render-worker-probe.json";
  }

  fs::path base;
  DWORD pid = 0;
  std::unique_ptr<SharedTile> shared;
  std::uint32_t loader_debug_mode = 0;
  bool succeeded = false;
  auto fail = [&report](const std::string& message) {
    if (report.error.empty()) report.error = message;
  };

  do {
    const std::string startup_only =
        EnvironmentUtf8(L"PDF_RENDER_PROBE_STARTUP_ONLY");
    if (startup_only.empty() || startup_only == "0") {
      report.startup_only = false;
    } else if (startup_only == "1") {
      report.startup_only = true;
    } else {
      fail("PDF_RENDER_PROBE_STARTUP_ONLY must be 0 or 1");
      break;
    }
    const std::string loader_debug =
        EnvironmentUtf8(L"PDF_RENDER_PROBE_LOADER_DEBUG");
    if (!loader_debug.empty()) report.loader_debug = loader_debug;
    if (report.loader_debug.empty() || report.loader_debug == "none") {
      loader_debug_mode = 0;
      report.loader_debug = "none";
    } else if (report.loader_debug == "attach") {
      loader_debug_mode = 1;
    } else if (report.loader_debug == "snaps") {
      loader_debug_mode = 2;
    } else {
      fail("PDF_RENDER_PROBE_LOADER_DEBUG must be none, attach or snaps");
      break;
    }
    if (!report.startup_only && report.doc.empty()) {
      fail("PDF_RENDER_PROBE_DOC is required for the render probe");
      break;
    }
    if (exe_dir.empty()) {
      fail("the parent executable directory cannot be read");
      break;
    }
    const std::string token = RandomToken();
    if (token.empty()) {
      fail("the session token cannot be generated");
      break;
    }
    const std::string container = ConfinedContainerPath();
    if (container.empty()) {
      fail("the AppContainer profile is unavailable: " +
           LastConfinedSpawnFailure());
      break;
    }

    base = PathFromUtf8(container) / PathFromUtf8("lot645-" + token);
    const fs::path bundle = base / "bundle";
    const fs::path work = base / "work";
    std::error_code error;
    fs::create_directories(bundle, error);
    if (error) {
      fail("the native worker bundle directory cannot be created");
      break;
    }
    error.clear();
    fs::create_directories(work / "in", error);
    if (error) {
      fail("the native request folder cannot be created");
      break;
    }
    error.clear();
    fs::create_directories(work / "out", error);
    if (error) {
      fail("the native response folder cannot be created");
      break;
    }
    error.clear();
    fs::create_directories(work / "files", error);
    if (error) {
      fail("the native document folder cannot be created");
      break;
    }

    const fs::path source_worker =
        PathFromUtf8(exe_dir) / PathFromUtf8("LestangPdfWorker.exe");
    const fs::path source_pdfium =
        PathFromUtf8(exe_dir) / PathFromUtf8("pdfium.dll");
    const fs::path worker = bundle / PathFromUtf8("LestangPdfWorker.exe");
    const fs::path pdfium = bundle / PathFromUtf8("pdfium.dll");
    const fs::path document = work / "files" / PathFromUtf8("doc-0.pdf");
    fs::copy_file(source_worker, worker, fs::copy_options::none, error);
    if (error) {
      fail("LestangPdfWorker.exe cannot be copied into the container");
      break;
    }
    std::string bundle_error;
    if (!CopyRuntimeLibraries(PathFromUtf8(exe_dir), bundle,
                              &report.runtime_libraries, &bundle_error)) {
      fail(bundle_error);
      break;
    }
    if (!report.startup_only) {
      error.clear();
      fs::copy_file(source_pdfium, pdfium, fs::copy_options::none, error);
      if (error) {
        fail("pdfium.dll cannot be copied into the container");
        break;
      }
      error.clear();
      fs::copy_file(PathFromUtf8(report.doc), document,
                    fs::copy_options::none, error);
      if (error) {
        fail("the PDF fixture cannot be copied into the working directory");
        break;
      }
    }

    const std::string worker_utf8 = PathToUtf8(worker);
    const std::string pdfium_utf8 = PathToUtf8(pdfium);
    const std::string work_utf8 = PathToUtf8(work);
    const std::string document_utf8 = PathToUtf8(document);
    if (!HardenConfinedDirectory(work_utf8)) {
      fail("the working directory cannot be hardened");
      break;
    }
    report.bundle_sddl = ConfinedPathSddl(PathToUtf8(bundle));
    report.worker_sddl = ConfinedPathSddl(worker_utf8);
    report.work_sddl = ConfinedPathSddl(work_utf8);
    if (!SddlReadable(report.bundle_sddl) ||
        !SddlReadable(report.worker_sddl) ||
        !SddlReadable(report.work_sddl)) {
      fail("the confined bundle or work directory ACL cannot be read");
      break;
    }
    if (!report.startup_only) {
      shared = std::make_unique<SharedTile>();
      std::string shared_error;
      if (!shared->Create(lestang::pdf_render::kMaxTileTransportBytes,
                          &shared_error)) {
        fail(shared_error);
        break;
      }
      report.shared_transport = true;
      report.route = "native C++ LestangPdfWorker file protocol + inherited Windows section";
    }
    std::vector<std::string> worker_args;
    if (report.startup_only) {
      worker_args = {"--pdf-worker-startup-smoke", work_utf8, token};
    } else {
      worker_args = {"--pdf-worker", work_utf8, token, pdfium_utf8};
    }
    const std::vector<HANDLE> inherited_handles =
        shared == nullptr ? std::vector<HANDLE>{}
                          : std::vector<HANDLE>{shared->handle()};
    pid = SpawnConfinedChild(worker_utf8, worker_args, work_utf8, false, 2048,
                             loader_debug_mode, inherited_handles);
    report.pid = pid;
    if (pid == 0) {
      fail("the confined spawn refused: " + LastConfinedSpawnFailure());
      break;
    }
    if (shared != nullptr) {
      std::string protect_error;
      if (!shared->ProtectParentHandle(&protect_error)) {
        fail(protect_error);
        break;
      }
    }

    const auto confinement_deadline =
        std::chrono::steady_clock::now() + std::chrono::seconds(15);
    for (;;) {
      const ConfinedChildStatus status = CheckConfinedChild(pid);
      report.last_sandbox = status;
      report.has_last_sandbox = true;
      const bool low_integrity =
          status.has_integrity && status.integrity <= 0x1000;
      if (status.alive && status.in_job && status.app_container &&
          low_integrity) {
        report.has_sandbox = true;
        report.sandbox = status;
        break;
      }
      if (!status.alive) {
        fail(status.has_exit_code
                 ? "the worker exited before confinement was proven, code " +
                       std::to_string(status.exit_code)
                 : "the worker exited before confinement was proven");
        break;
      }
      if (std::chrono::steady_clock::now() >= confinement_deadline) {
        fail("the worker confinement was not proven within 15 seconds");
        break;
      }
      std::this_thread::sleep_for(std::chrono::milliseconds(250));
    }
    if (!report.error.empty()) break;

    if (report.startup_only) {
      const fs::path ready = work / "startup-smoke.ready";
      const fs::path release = work / "startup-smoke.release";
      const std::string expected_ready = "ready " + token + "\n";
      const auto ready_deadline =
          std::chrono::steady_clock::now() + std::chrono::seconds(15);
      for (;;) {
        std::string content;
        std::string read_error;
        if (ReadText(ready, 128, &content, &read_error)) {
          if (content != expected_ready) {
            fail("the startup ready marker token is invalid");
          } else {
            report.startup_ready = true;
          }
          break;
        }
        const ConfinedChildStatus status = CheckConfinedChild(pid);
        report.last_sandbox = status;
        report.has_last_sandbox = true;
        if (!status.alive) {
          fail(status.has_exit_code
                   ? "the startup smoke exited before its ready marker, code " +
                         std::to_string(status.exit_code)
                   : "the startup smoke exited before its ready marker");
          break;
        }
        if (std::chrono::steady_clock::now() >= ready_deadline) {
          fail("the startup smoke ready marker timed out");
          break;
        }
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
      }
      if (!report.error.empty() || !report.startup_ready) break;

      std::string release_error;
      if (!WriteAtomic(release, "release " + token + "\n", &release_error)) {
        fail("the startup release marker cannot be written: " + release_error);
        break;
      }
      const auto exit_deadline =
          std::chrono::steady_clock::now() + std::chrono::seconds(15);
      for (;;) {
        const ConfinedChildStatus status = CheckConfinedChild(pid);
        report.last_sandbox = status;
        report.has_last_sandbox = true;
        if (!status.alive) {
          report.has_startup_exit = status.has_exit_code;
          if (status.has_exit_code) {
            report.startup_exit_code = status.exit_code;
          }
          report.startup_exit_ok =
              status.has_exit_code && status.exit_code == 0;
          succeeded = report.startup_exit_ok;
          if (!report.startup_exit_ok) {
            fail(status.has_exit_code
                     ? "the startup smoke returned a nonzero exit code " +
                           std::to_string(status.exit_code)
                     : "the startup smoke exit code is unavailable");
          }
          break;
        }
        if (std::chrono::steady_clock::now() >= exit_deadline) {
          fail("the startup smoke did not exit after its release");
          break;
        }
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
      }
      break;
    }

    ChildClient client(work, token, pid, report.last_sandbox,
                       report.has_last_sandbox);
    Value response;
    std::string call_error;
    if (!client.Call("\"cmd\":\"ping\"", &response, &call_error, 10000) ||
        !ResponseSucceeded(response, &call_error)) {
      fail("ping failed: " + call_error);
      break;
    }
    bool pong = false;
    if (!ReadBool(response, "pong", &pong) || !pong) {
      fail("ping returned no pong");
      break;
    }

    const std::string open_fields =
        "\"cmd\":\"open\",\"path\":" +
        lestang::pdf_worker::protocol::JsonString(document_utf8) +
        ",\"pass\":null";
    if (!client.Call(open_fields, &response, &call_error) ||
        !ResponseSucceeded(response, &call_error)) {
      fail("open failed: " + call_error);
      break;
    }
    const Value* doc = response.Find("doc");
    int pages = 0;
    if (doc == nullptr || doc->type != Value::Type::kObject ||
        !ReadInt(*doc, "pages", &pages)) {
      fail("open returned no document page count");
      break;
    }
    report.pages = pages;
    const Value* sizes = doc->Find("sizes");
    bool shape_ok = pages == 1 && sizes != nullptr &&
                    sizes->type == Value::Type::kArray &&
                    sizes->array.size() == 1 &&
                    sizes->array[0].type == Value::Type::kArray &&
                    sizes->array[0].array.size() == 2;
    if (shape_ok) {
      const Value& width = sizes->array[0].array[0];
      const Value& height = sizes->array[0].array[1];
      shape_ok = width.type == Value::Type::kNumber &&
                 height.type == Value::Type::kNumber &&
                 width.number == 200.0 && height.number == 100.0;
      if (shape_ok) {
        report.page_size = {width.number, height.number};
      }
    }
    if (!shape_ok) {
      fail("the quadrant fixture did not open with its exact shape");
      break;
    }
    report.open_ok = true;

    for (const ProbeCase& probe_case : kCases) {
      report.cases.push_back(CaseResult{});
      CaseResult& result = report.cases.back();
      result.expected = &probe_case;
      const long long expected_bytes =
          static_cast<long long>(probe_case.width) * probe_case.height * 4ll;
      const bool called = client.Call(
          RenderFields(document_utf8, probe_case.scale, probe_case.rotation,
                       probe_case.crop),
          &response, &call_error, 45000, shared.get(),
          static_cast<std::size_t>(expected_bytes));
      if (!called) {
        shared->Release();
        result.error = call_error;
        fail(std::string(probe_case.name) + ": " + call_error);
        break;
      }

      bool ok = false;
      int declared_bytes = 0;
      std::string bin;
      std::string format;
      std::string orientation;
      const bool descriptor_ok =
          ReadBool(response, "ok", &ok) && ok &&
          ReadString(response, "bin", &bin) && bin == "shared" &&
          ReadInt(response, "w", &result.width) &&
          ReadInt(response, "h", &result.height) &&
          ReadInt(response, "stride", &result.stride) &&
          ReadInt(response, "bytes", &declared_bytes) &&
          ReadString(response, "format", &format) && format == "bgra8888" &&
          ReadString(response, "orientation", &orientation) &&
          orientation == "top-down";
      result.declared_bytes = declared_bytes;
      std::vector<unsigned char> pixels;
      const bool payload_ok =
          descriptor_ok && shared->ReadReady(&pixels, &result.error);
      std::error_code sidecar_error;
      const bool sidecar_absent =
          !fs::exists(client.payload_path(), sidecar_error) && !sidecar_error;
      shared->Release();
      result.payload_bytes = pixels.size();
      if (payload_ok) result.fnv1a = Hex64(Fnv1a(pixels));
      result.ok = payload_ok && sidecar_absent &&
                  result.width == probe_case.width &&
                  result.height == probe_case.height &&
                  result.stride == probe_case.width * 4 &&
                  result.declared_bytes == expected_bytes &&
                  pixels.size() == static_cast<std::size_t>(expected_bytes) &&
                  result.fnv1a == probe_case.fnv1a;
      if (!result.ok) {
        if (result.error.empty()) {
          result.error = !sidecar_absent
                             ? "the shared render wrote a sidecar payload"
                             : descriptor_ok ? "the pixel golden does not match"
                                             : ResponseError(response);
        }
        fail(std::string(probe_case.name) + ": " + result.error);
        break;
      }
    }
    if (!report.error.empty()) break;

    auto expect_shared_refusal = [&](SharedCorruption corruption,
                                     const std::string& expected_error,
                                     bool* refused) {
      const std::size_t capacity = 200u * 100u * 4u;
      call_error.clear();
      const bool called = client.Call(
          RenderFields(document_utf8, 1.0, 0, kCases[0].crop), &response,
          &call_error, 45000, shared.get(), capacity, corruption);
      *refused = false;
      if (called) {
        bool response_ok = true;
        std::string message;
        *refused = ReadBool(response, "ok", &response_ok) && !response_ok &&
                   ReadString(response, "error", &message) &&
                   message.find(expected_error) != std::string::npos;
        if (!*refused && call_error.empty()) {
          call_error = "the worker did not refuse the corrupted shared tile";
        }
      }
      shared->Release();
      std::error_code sidecar_error;
      *refused = *refused &&
                 !fs::exists(client.payload_path(), sidecar_error) &&
                 !sidecar_error;
      return *refused;
    };
    if (!expect_shared_refusal(SharedCorruption::kGeneration, "generation",
                               &report.shared_generation_refused)) {
      fail("the stale shared generation was not refused: " + call_error);
      break;
    }
    if (!expect_shared_refusal(SharedCorruption::kState, "state",
                               &report.shared_state_refused)) {
      fail("the invalid shared state was not refused: " + call_error);
      break;
    }
    if (!expect_shared_refusal(SharedCorruption::kCapacity, "capacity",
                               &report.shared_capacity_refused)) {
      fail("the invalid shared capacity was not refused: " + call_error);
      break;
    }
    if (!expect_shared_refusal(SharedCorruption::kMetadata, "metadata",
                               &report.shared_metadata_refused)) {
      fail("the invalid shared metadata was not refused: " + call_error);
      break;
    }

    // 4000 x 2000 exceeds only the five-million-pixel budget. A successful
    // answer would prove that the worker silently lowered the exact scale.
    call_error.clear();
    const bool oversized_called = client.Call(
        RenderFields(document_utf8, 20.0, 0, kCases[0].crop), &response,
        &call_error, 45000, shared.get(),
        lestang::pdf_render::kMaxTileTransportBytes);
    bool oversized_ok = true;
    std::string oversized_error;
    std::error_code oversized_sidecar_error;
    const bool oversized_sidecar_absent =
        !fs::exists(client.payload_path(), oversized_sidecar_error) &&
        !oversized_sidecar_error;
    shared->Release();
    report.oversized_tile_refused =
        oversized_called && ReadBool(response, "ok", &oversized_ok) &&
        !oversized_ok && ReadString(response, "error", &oversized_error) &&
        oversized_error.find("refused") != std::string::npos &&
        oversized_sidecar_absent;
    if (!report.oversized_tile_refused) {
      fail("the oversized tile was not refused at its exact scale: " +
           call_error);
      break;
    }

    if (!client.Call(RenderFields(document_utf8, 1.0, 0, nullptr), &response,
                     &call_error)) {
      fail("whole-page raw refusal failed: " + call_error);
      break;
    }
    bool whole_ok = true;
    std::string whole_error;
    report.whole_page_refused =
        ReadBool(response, "ok", &whole_ok) && !whole_ok &&
        ReadString(response, "error", &whole_error) &&
        whole_error.find("requires a crop") != std::string::npos;
    if (!report.whole_page_refused) {
      fail("the whole-page raw request was not explicitly refused");
      break;
    }

    const std::string close_fields =
        "\"cmd\":\"close\",\"path\":" +
        lestang::pdf_worker::protocol::JsonString(document_utf8);
    report.close_ok =
        client.Call(close_fields, &response, &call_error, 10000) &&
        ResponseSucceeded(response, &call_error);
    if (!report.close_ok) {
      fail("close failed: " + call_error);
      break;
    }
    succeeded = true;
  } while (false);

  if (pid != 0 &&
      (!report.has_last_sandbox || report.last_sandbox.alive)) {
    const ConfinedChildStatus status = CheckConfinedChild(pid);
    report.last_sandbox = status;
    report.has_last_sandbox = true;
  }
  if (pid != 0 && report.startup_only && report.startup_exit_ok) {
    report.dispose_ok = true;
  } else if (pid != 0) {
    report.dispose_ok = TerminateConfinedChild(pid);
  }
  if (!base.empty()) {
    std::error_code cleanup_error;
    fs::remove_all(base, cleanup_error);
    const bool remove_ok = !cleanup_error;
    cleanup_error.clear();
    const bool remains = fs::exists(base, cleanup_error);
    report.cleanup_ok = remove_ok && !cleanup_error && !remains;
  }
  bool cases_ok =
      report.cases.size() == sizeof(kCases) / sizeof(kCases[0]);
  for (const CaseResult& result : report.cases) {
    cases_ok = cases_ok && result.ok;
  }
  const bool low_integrity = report.sandbox.has_integrity &&
                             report.sandbox.integrity <= 0x1000;
  const bool shared_ok =
      report.startup_only ||
      (report.shared_transport && report.shared_generation_refused &&
       report.shared_state_refused && report.shared_capacity_refused &&
       report.shared_metadata_refused);
  const bool render_ok = report.open_ok && cases_ok && shared_ok &&
                         report.oversized_tile_refused &&
                         report.whole_page_refused && report.close_ok;
  const bool desktop_ok =
      report.startup_only
          ? !report.sandbox.has_private_desktop
          : report.sandbox.has_private_desktop &&
                report.sandbox.desktop_name.find("LestangPdfWorker-") !=
                    std::string::npos &&
                SddlReadable(report.sandbox.desktop_sddl) &&
                SddlReadable(report.sandbox.station_sddl);
  const bool route_ok = desktop_ok &&
                        (report.startup_only
                             ? report.startup_ready && report.startup_exit_ok
                             : render_ok);
  report.ok = succeeded && report.error.empty() && report.has_sandbox &&
              report.sandbox.alive && report.sandbox.in_job &&
              report.sandbox.app_container && low_integrity && route_ok &&
              report.dispose_ok && report.cleanup_ok;
  if (report.ok && report.error.empty()) {
    report.route = report.startup_only
                       ? "native C++ confined startup smoke, no PDFium or PDF"
                       : "native C++ confined LestangPdfWorker shared tiles, no Flutter child or sidecar";
  }

  if (output.empty()) {
    ProbeLog("portable C++ PDF worker probe has no report path\n", true);
    return 2;
  }
  const fs::path output_path = PathFromUtf8(output);
  std::error_code output_error;
  if (output_path.has_parent_path()) {
    fs::create_directories(output_path.parent_path(), output_error);
  }
  std::string write_error;
  if (output_error ||
      !WriteAtomic(output_path, ReportJson(report), &write_error)) {
    ProbeLog("portable C++ PDF worker probe report failed: " + write_error +
                 "\n",
             true);
    return 2;
  }
  ProbeLog("portable C++ PDF worker probe: " + output + "\n");
  return report.ok ? 0 : 1;
}

