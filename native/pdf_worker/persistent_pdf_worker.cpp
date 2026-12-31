#include "persistent_pdf_worker.h"

#include "document_open.h"
#include "file_protocol_json.h"
#include "page_type_repair.h"
#include "pdf_jpeg_encoder.h"
#include "../common/pdf_render_c_api.h"
#include "../common/pdf_render_contract.h"
#include "../common/pdf_render_core.h"
#include "../common/pdf_render_platform.h"
#include "../common/pdf_shared_tile.h"
#if defined(_WIN32)
#include "shared_tile_view.h"
#endif

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <exception>
#include <filesystem>
#include <fstream>
#include <iomanip>
#include <limits>
#include <locale>
#include <map>
#include <memory>
#include <set>
#include <sstream>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace lestang::pdf_worker {
namespace {

namespace fs = std::filesystem;
using protocol::Value;

constexpr int kChannelProtocolVersion = 2;
constexpr std::size_t kTokenBytes = 32;
constexpr std::size_t kMaxSecretBytes = 1024;
constexpr std::size_t kMaxOpenResponseBytes = 4u * 1024u * 1024u;
constexpr std::size_t kMaxReadResponseBytes = 64u * 1024u * 1024u;
constexpr int kErrorCapacity = 2048;

bool IsToken(const std::string& token) {
  if (token.size() != kTokenBytes) return false;
  for (const unsigned char c : token) {
    const bool digit = c >= '0' && c <= '9';
    const bool lower_hex = c >= 'a' && c <= 'f';
    if (!digit && !lower_hex) return false;
  }
  return true;
}

bool HasNul(const std::string& value) {
  return value.find('\0') != std::string::npos;
}

void VolatileZero(std::string* value) {
  if (value == nullptr || value->empty()) return;
  volatile char* data = &(*value)[0];
  for (std::size_t i = 0; i < value->size(); ++i) data[i] = 0;
}

fs::path PathFromUtf8(const std::string& value) {
  return pdf_render::FilesystemPathFromUtf8(value);
}

std::string PathToUtf8(const fs::path& value) {
  return pdf_render::FilesystemPathToUtf8(value);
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

std::string SecretName(const std::string& token, int id) {
  return "sec-" + token + "-" + std::to_string(id) + ".bin";
}

std::string ErrorBody(const std::string& message) {
  return "{\"ok\":false,\"error\":" + protocol::JsonString(message) + "}";
}

std::string OpenRefusal(const std::string& message,
                        const std::string& reason) {
  const std::string safe_reason =
      reason == "password" || reason == "certificate" ||
              reason == "unsupported" || reason == "broken"
          ? reason
          : "broken";
  return "{\"ok\":false,\"error\":" + protocol::JsonString(message) +
         ",\"reason\":" + protocol::JsonString(safe_reason) + "}";
}

std::string FormatDouble(double value) {
  std::ostringstream out;
  out.imbue(std::locale::classic());
  out << std::setprecision(17) << value;
  return out.str();
}

unsigned long ProcessId() {
#if defined(_WIN32)
  return static_cast<unsigned long>(GetCurrentProcessId());
#else
  return static_cast<unsigned long>(getpid());
#endif
}

bool ReadBoundedFile(const fs::path& path, std::size_t maximum,
                     std::string* out, std::string* error) {
  if (out == nullptr) return false;
  out->clear();
  std::ifstream stream(path, std::ios::binary);
  if (!stream) {
    if (error != nullptr) *error = "the file cannot be opened";
    return false;
  }
  stream.seekg(0, std::ios::end);
  const std::streamoff end = stream.tellg();
  if (end < 0 || static_cast<unsigned long long>(end) >
                     static_cast<unsigned long long>(maximum)) {
    if (error != nullptr) *error = "the file exceeds its byte bound";
    return false;
  }
  stream.seekg(0, std::ios::beg);
  const std::size_t size = static_cast<std::size_t>(end);
  out->resize(size);
  if (size != 0) {
    stream.read(&(*out)[0], static_cast<std::streamsize>(size));
  }
  if (!stream) {
    VolatileZero(out);
    out->clear();
    if (error != nullptr) *error = "the file cannot be read exactly";
    return false;
  }
  return true;
}

bool WriteAtomic(const fs::path& path, const std::string& content,
                 std::string* error) {
  fs::path temporary = path;
  temporary += ".tmp-" + std::to_string(ProcessId());
  {
    std::ofstream stream(temporary, std::ios::binary | std::ios::trunc);
    if (!stream) {
      if (error != nullptr) *error = "the temporary response cannot be opened";
      return false;
    }
    stream.write(content.data(), static_cast<std::streamsize>(content.size()));
    stream.flush();
    stream.close();
    if (stream.fail()) {
      std::error_code ignored;
      fs::remove(temporary, ignored);
      if (error != nullptr) *error = "the temporary response cannot be written";
      return false;
    }
  }
  std::error_code rename_error;
  fs::rename(temporary, path, rename_error);
  if (rename_error) {
    // Windows does not replace an existing destination with std::filesystem.
    // Ids are unique inside one session; a stale answer is never trusted.
    std::error_code remove_error;
    fs::remove(path, remove_error);
    rename_error.clear();
    fs::rename(temporary, path, rename_error);
  }
  if (rename_error) {
    std::error_code ignored;
    fs::remove(temporary, ignored);
    if (error != nullptr) *error = "the response cannot be published atomically";
    return false;
  }
  return true;
}

struct RequestFile {
  fs::path path;
  Value json;
  int id = 0;
  int priority = 0;
};

class PersistentWorker {
 public:
  PersistentWorker(fs::path work_dir, std::string token)
      : work_dir_(std::move(work_dir)),
        in_dir_(work_dir_ / "in"),
        out_dir_(work_dir_ / "out"),
        token_(std::move(token)) {}

  ~PersistentWorker() {
    for (auto& entry : documents_) {
      char error[kErrorCapacity] = {};
      LestangPdfDocumentClose(entry.second, error, kErrorCapacity);
    }
    documents_.clear();
    LestangPdfRenderContextDispose(context_);
    context_ = nullptr;
  }

  bool Initialize(const std::string& pdfium_library, std::string* error) {
    std::error_code directory_error;
    fs::create_directories(in_dir_, directory_error);
    if (directory_error) {
      if (error != nullptr) *error = "the request directory cannot be created";
      return false;
    }
    fs::create_directories(out_dir_, directory_error);
    if (directory_error) {
      if (error != nullptr) *error = "the response directory cannot be created";
      return false;
    }
    log_.open(work_dir_ / "worker-native.log",
              std::ios::out | std::ios::app | std::ios::binary);
    char native_error[kErrorCapacity] = {};
    context_ = LestangPdfRenderContextCreate(
        pdfium_library.c_str(), native_error, kErrorCapacity);
    if (context_ == nullptr) {
      if (error != nullptr) {
        *error = native_error[0] == '\0' ? "PDFium cannot be initialized"
                                         : native_error;
      }
      return false;
    }
    Log("native worker initialized");
    return true;
  }

  int Run() {
    for (;;) {
      int processed = 0;
      try {
        processed = ScanPass();
      } catch (const std::exception& exception) {
        Log(std::string("scan exception: ") + exception.what());
      } catch (...) {
        Log("scan exception: unknown");
      }
      std::this_thread::sleep_for(std::chrono::milliseconds(
          processed == 0 ? 250 : 20));
    }
  }

 private:
  void Log(const std::string& message) {
    if (log_) {
      log_ << message << '\n';
      log_.flush();
    }
  }

  int ScanPass() {
    std::vector<RequestFile> requests;
    std::set<int> ids;
    std::error_code iterator_error;
    fs::directory_iterator iterator(in_dir_, iterator_error);
    const fs::directory_iterator end;
    if (iterator_error) {
      Log("the request directory cannot be listed");
      return 0;
    }
    const std::string prefix = "req-" + token_ + "-";
    while (iterator != end) {
      const fs::directory_entry entry = *iterator;
      iterator.increment(iterator_error);
      if (iterator_error) {
        Log("the request directory iteration failed");
        break;
      }
      std::error_code type_error;
      const fs::file_status status = entry.symlink_status(type_error);
      if (type_error || !fs::is_regular_file(status)) continue;
      const std::string name = PathToUtf8(entry.path().filename());
      if (name.compare(0, prefix.size(), prefix) != 0 ||
          name.size() < 5 || name.compare(name.size() - 5, 5, ".json") != 0) {
        continue;
      }
      std::string text;
      std::string read_error;
      if (!ReadBoundedFile(entry.path(), protocol::kMaxRequestBytes, &text,
                           &read_error)) {
        // A producer may be between truncate and close. As the Dart worker did,
        // an unread or partial request waits for the next pass.
        continue;
      }
      Value root;
      std::string parse_error;
      if (!protocol::ParseJson(text, &root, &parse_error)) continue;
      VolatileZero(&text);
      const Value* token = root.Find("token");
      int id = 0;
      if (root.type != Value::Type::kObject || token == nullptr ||
          token->type != Value::Type::kString || token->string != token_ ||
          !protocol::IntegerValue(root.Find("id"), &id) || id <= 0 ||
          name != RequestName(token_, id)) {
        std::error_code ignored;
        fs::remove(entry.path(), ignored);
        continue;
      }
      if (!ids.insert(id).second) {
        std::error_code ignored;
        fs::remove(entry.path(), ignored);
        Log("duplicate request id refused");
        continue;
      }
      int priority = 0;
      protocol::IntegerValue(root.Find("pri"), &priority);
      requests.push_back(RequestFile{entry.path(), std::move(root), id, priority});
    }
    std::sort(requests.begin(), requests.end(),
              [](const RequestFile& left, const RequestFile& right) {
                if (left.priority != right.priority) {
                  return left.priority < right.priority;
                }
                return left.id < right.id;
              });
    for (RequestFile& request : requests) {
      std::string body;
      try {
        body = Handle(&request.json, request.id);
      } catch (const std::exception& exception) {
        body = ErrorBody(std::string("native request failure: ") +
                         exception.what());
      } catch (...) {
        body = ErrorBody("unknown native request failure");
      }
      if (body.size() > kMaxReadResponseBytes) {
        body = ErrorBody("the native response exceeds its byte bound");
      }
      std::string response = body;
      if (response.size() >= 2) response.erase(response.size() - 1);
      response += ",\"id\":" + std::to_string(request.id) +
                  ",\"token\":" + protocol::JsonString(token_) + "}";
      std::string write_error;
      if (!WriteAtomic(out_dir_ / ResponseName(token_, request.id), response,
                       &write_error)) {
        Log("response write failed: " + write_error);
      }
      std::error_code ignored;
      fs::remove(request.path, ignored);
    }
    return static_cast<int>(requests.size());
  }

  std::string Handle(Value* root, int id) {
    const Value* version = root->Find("v");
    if (version != nullptr) {
      int parsed_version = 0;
      if (!protocol::IntegerValue(version, &parsed_version) ||
          parsed_version > kChannelProtocolVersion) {
        return ErrorBody("protocol version");
      }
    }
    const Value* priority = root->Find("pri");
    if (priority != nullptr) {
      int parsed_priority = 0;
      if (!protocol::IntegerValue(priority, &parsed_priority)) {
        return ErrorBody("bad priority");
      }
    }
    const Value* command = root->Find("cmd");
    if (command == nullptr || command->type != Value::Type::kString) {
      return ErrorBody("bad args");
    }
    if (command->string == "ping") {
      return "{\"ok\":true,\"pong\":true}";
    }
    if (command->string == "open") return Open(root, id);
    if (command->string == "render") return Render(root, id);
    if (command->string == "search" || command->string == "outline" ||
        command->string == "links" || command->string == "docinfo" ||
        command->string == "text" || command->string == "signatures") {
      return Read(root);
    }
    if (command->string == "close") return Close(root);
    return ErrorBody("unknown cmd");
  }

  bool ReadSecret(Value* root, int id, std::string* secret,
                  std::string* error) {
    Value* legacy = root->Find("pass");
    if (legacy != nullptr && legacy->type == Value::Type::kString) {
      *secret = legacy->string;
      VolatileZero(&legacy->string);
    }
    const Value* sidecar = root->Find("passFile");
    if (sidecar == nullptr) {
      if (legacy != nullptr && legacy->type != Value::Type::kNull &&
          legacy->type != Value::Type::kString) {
        if (error != nullptr) *error = "bad open secret";
        return false;
      }
      return protocol::ValidUtf8(*secret) && !HasNul(*secret);
    }
    if (sidecar->type != Value::Type::kString ||
        sidecar->string != SecretName(token_, id)) {
      if (error != nullptr) *error = "bad open secret sidecar name";
      return false;
    }
    const fs::path path = in_dir_ / PathFromUtf8(sidecar->string);
    std::string read_error;
    const bool read = ReadBoundedFile(path, kMaxSecretBytes, secret, &read_error);
    std::error_code ignored;
    fs::remove(path, ignored);
    if (!read) {
      if (error != nullptr) *error = "the open secret cannot be read: " + read_error;
      return false;
    }
    if (!protocol::ValidUtf8(*secret) || HasNul(*secret)) {
      VolatileZero(secret);
      if (error != nullptr) *error = "the open secret is not valid UTF-8";
      return false;
    }
    return true;
  }

  std::string Open(Value* root, int id) {
    const Value* path_value = root->Find("path");
    if (path_value == nullptr || path_value->type != Value::Type::kString ||
        path_value->string.empty() || HasNul(path_value->string)) {
      return ErrorBody("no path");
    }
    const std::string path = path_value->string;
    std::string secret;
    std::string secret_error;
    if (!ReadSecret(root, id, &secret, &secret_error)) {
      VolatileZero(&secret);
      return ErrorBody(secret_error.empty() ? "bad open secret" : secret_error);
    }
    std::string open_error;
    std::string refusal_reason;
    LestangPdfDocument* opened =
        OpenNativeDocument(context_, path, secret, &open_error, &refusal_reason);
    if (opened == nullptr) {
      VolatileZero(&secret);
      return OpenRefusal(open_error.empty() ? "the document cannot be opened"
                                            : open_error,
                         refusal_reason);
    }

    // The pages read borrows the same open handle and its stored crypt report.
    // The secret is erased immediately after that call and never rides the
    // answer or the log.
    char native_error[kErrorCapacity] = {};
    std::vector<char> json(kMaxOpenResponseBytes + 1u, '\0');
    const int read_status = LestangPdfDocumentReadJson(
        context_, opened, path.c_str(), "pages", 0, "", "", nullptr, 0,
        json.data(), static_cast<unsigned long long>(json.size()),
        native_error, kErrorCapacity);
    VolatileZero(&secret);
    if (read_status != 0) {
      LestangPdfDocumentClose(opened, native_error, kErrorCapacity);
      return ErrorBody(native_error[0] == '\0'
                           ? "the document pages cannot be read"
                           : native_error);
    }
    Value parsed;
    std::string parse_error;
    const std::string direct(json.data());
    if (!protocol::ParseJson(direct, &parsed, &parse_error)) {
      LestangPdfDocumentClose(opened, native_error, kErrorCapacity);
      return ErrorBody("the native open answer is invalid JSON");
    }
    const Value* ok_value = parsed.Find("ok");
    const Value* pages_value = parsed.Find("pages");
    const Value* sizes_value = parsed.Find("sizes");
    if (ok_value == nullptr || ok_value->type != Value::Type::kBool ||
        !ok_value->boolean || pages_value == nullptr ||
        pages_value->type != Value::Type::kNumber || sizes_value == nullptr ||
        sizes_value->type != Value::Type::kArray ||
        parsed.Find("crypt") == nullptr) {
      LestangPdfDocumentClose(opened, native_error, kErrorCapacity);
      return ErrorBody("the native open answer is invalid");
    }
    const std::string prefix = "{\"ok\":true,";
    if (direct.compare(0, prefix.size(), prefix) != 0 || direct.back() != '}') {
      LestangPdfDocumentClose(opened, native_error, kErrorCapacity);
      return ErrorBody("the native open envelope is invalid");
    }
    const std::string body =
        direct.substr(prefix.size(), direct.size() - prefix.size() - 1);

    const auto previous = documents_.find(path);
    if (previous != documents_.end()) {
      if (LestangPdfDocumentClose(previous->second, native_error,
                                  kErrorCapacity) != 0) {
        LestangPdfDocumentClose(opened, native_error, kErrorCapacity);
        documents_.erase(previous);
        return ErrorBody("the previous document cannot be closed");
      }
      documents_.erase(previous);
    }
    try {
      documents_[path] = opened;
    } catch (...) {
      // OpenNativeDocument already registered the handle with the context.
      // Close that exact handle if the worker map cannot take its ownership.
      LestangPdfDocumentClose(opened, native_error, kErrorCapacity);
      throw;
    }
    return "{\"ok\":true,\"doc\":{\"path\":" +
           protocol::JsonString(path) + "," + body + "}}";
  }

  std::string Read(Value* root) {
    const Value* command = root->Find("cmd");
    const Value* path_value = root->Find("path");
    if (command == nullptr || command->type != Value::Type::kString ||
        path_value == nullptr || path_value->type != Value::Type::kString ||
        path_value->string.empty() || HasNul(path_value->string)) {
      return ErrorBody("bad args");
    }
    const auto document = documents_.find(path_value->string);
    if (document == documents_.end()) return ErrorBody("not open");
    const std::string kind = command->string;
    int page = 0;
    if (kind == "text" &&
        !protocol::IntegerValue(root->Find("page"), &page)) {
      return ErrorBody("bad args");
    }
    std::string query;
    if (kind == "search") {
      const Value* query_value = root->Find("query");
      if (query_value == nullptr ||
          query_value->type != Value::Type::kString) {
        return ErrorBody("bad args");
      }
      query = query_value->string;
    }
    std::vector<std::string> trusted;
    if (kind == "signatures") {
      const Value* list = root->Find("trusted");
      if (list != nullptr) {
        if (list->type != Value::Type::kArray || list->array.size() > 64) {
          return ErrorBody("bad trusted fingerprints");
        }
        trusted.reserve(list->array.size());
        for (const Value& entry : list->array) {
          if (entry.type != Value::Type::kString) {
            return ErrorBody("bad trusted fingerprints");
          }
          trusted.push_back(entry.string);
        }
      }
    }
    std::vector<const char*> trusted_pointers;
    trusted_pointers.reserve(trusted.size());
    for (const std::string& fingerprint : trusted) {
      trusted_pointers.push_back(fingerprint.c_str());
    }
    std::vector<char> json(kMaxReadResponseBytes + 1u, '\0');
    char native_error[kErrorCapacity] = {};
    const int status = LestangPdfDocumentReadJson(
        context_, document->second, path_value->string.c_str(), kind.c_str(),
        page, query.c_str(), "", trusted_pointers.empty()
                                 ? nullptr
                                 : trusted_pointers.data(),
        static_cast<int>(trusted_pointers.size()), json.data(),
        static_cast<unsigned long long>(json.size()), native_error,
        kErrorCapacity);
    if (status != 0) {
      return ErrorBody(native_error[0] == '\0' ? "the native read failed"
                                               : native_error);
    }
    Value parsed;
    std::string parse_error;
    if (!protocol::ParseJson(json.data(), &parsed, &parse_error)) {
      return ErrorBody("the native read returned invalid JSON");
    }
    return std::string(json.data());
  }

  std::string Render(Value* root, int id) {
    const Value* shared_value = root->Find("shm");
#if defined(_WIN32)
    std::unique_ptr<SharedTileView> shared;
    if (shared_value != nullptr) {
      shared = std::make_unique<SharedTileView>();
      std::string shared_error;
      if (!shared->Open(*shared_value, id, &shared_error)) {
        return ErrorBody(shared_error);
      }
    }
#endif
    const Value* raw = root->Find("raw");
    if (raw != nullptr && raw->type != Value::Type::kBool) {
      return ErrorBody("bad args");
    }
    const bool raw_render = raw != nullptr && raw->boolean;
    bool invert = false;
    const Value* invert_value = root->Find("invert");
    if (invert_value != nullptr) {
      if (invert_value->type != Value::Type::kBool) return ErrorBody("bad args");
      invert = invert_value->boolean;
    }
    if (raw_render && invert) {
      return ErrorBody("portable raw render refuses invert");
    }
    if (!raw_render && shared_value != nullptr) {
      return ErrorBody("native JPEG render does not use a shared tile");
    }

    const Value* path_value = root->Find("path");
    const Value* scale_value = root->Find("scale");
    const Value* rotation_value = root->Find("rot");
    int page = 0;
    int rotation = 0;
    if (path_value == nullptr || path_value->type != Value::Type::kString ||
        path_value->string.empty() || HasNul(path_value->string) ||
        scale_value == nullptr || scale_value->type != Value::Type::kNumber ||
        !std::isfinite(scale_value->number) ||
        !protocol::IntegerValue(root->Find("page"), &page) ||
        !protocol::IntegerValue(rotation_value, &rotation)) {
      return ErrorBody("bad args");
    }
    const Value* crop = root->Find("crop");
    double points[4] = {};
    bool has_crop = crop != nullptr && crop->type != Value::Type::kNull;
    if (has_crop) {
      if (crop->type != Value::Type::kArray || crop->array.size() != 4) {
        return ErrorBody("bad crop");
      }
      for (std::size_t i = 0; i < 4; ++i) {
        const Value& value = crop->array[i];
        if (value.type != Value::Type::kNumber ||
            !std::isfinite(value.number) || value.number < 0.0) {
          return ErrorBody("bad crop");
        }
        points[i] = value.number;
      }
    } else if (raw_render) {
      return ErrorBody("portable raw render requires a crop");
    }
    bool annotations = true;
    const Value* annots = root->Find("annots");
    if (annots != nullptr) {
      if (annots->type != Value::Type::kBool) return ErrorBody("bad args");
      annotations = annots->boolean;
    }
    const auto document = documents_.find(path_value->string);
    if (document == documents_.end()) return ErrorBody("not open");
    if (page < 1) return ErrorBody("page out of range");

#if !defined(_WIN32)
    if (shared_value != nullptr) {
      return ErrorBody("shared tiles require the Windows section transport");
    }
#endif
    pdf_render::PageSizePoints page_size{};
    pdf_render::PageSizePoints display_size{};
    if (!raw_render || !has_crop) {
      double width = 0.0;
      double height = 0.0;
      char size_error[kErrorCapacity] = {};
      if (LestangPdfDocumentGetPageSize(document->second, page - 1, &width,
                                        &height, size_error,
                                        kErrorCapacity) != 0) {
        return ErrorBody(size_error[0] == '\0' ? "the page size cannot be read"
                                               : size_error);
      }
      page_size = pdf_render::PageSizePoints{width, height};
      display_size =
          pdf_render::DisplayPageSize(page_size, rotation);
      if (!has_crop) {
        points[0] = 0.0;
        points[1] = 0.0;
        points[2] = display_size.width;
        points[3] = display_size.height;
      }
    }

    fs::path output;
    std::string output_utf8;
    std::error_code ignored;
    if (shared_value == nullptr) {
      const std::string payload_name = PayloadName(token_, id);
      output = out_dir_ / PathFromUtf8(payload_name);
      fs::remove(output, ignored);
      output_utf8 = PathToUtf8(output);
    }
    LestangPdfRenderRequestC request{};
    request.scale = scale_value->number;
    request.crop_x = points[0];
    request.crop_y = points[1];
    request.crop_width = points[2];
    request.crop_height = points[3];
    request.page_index = page - 1;
    request.rotation_quarter_turns = rotation;
    request.annotations = annotations ? 1 : 0;
    LestangPdfTileInfo tile{};
    char native_error[kErrorCapacity] = {};

    if (!raw_render) {
      const pdf_render::RenderBudget budget = pdf_render::JpegRenderBudget();
      pdf_render::PixelCrop pixel_crop{};
      const pdf_render::RenderError crop_status =
          pdf_render::ComputePixelCropWithBudget(
              display_size, request.scale,
              pdf_render::CropRectPoints{points[0], points[1], points[2],
                                         points[3]},
              budget, &pixel_crop);
      pdf_render::TileDescriptor expected{};
      const pdf_render::RenderError shape_status =
          crop_status == pdf_render::RenderError::kNone
              ? pdf_render::MakeTileDescriptorWithBudget(
                    pixel_crop.width, pixel_crop.height, budget, &expected)
              : crop_status;
      if (shape_status != pdf_render::RenderError::kNone) {
        return ErrorBody("the requested JPEG tile exceeds its exact budget");
      }
      std::vector<unsigned char> pixels(expected.bytes, 0);
      const LestangPdfRenderBudgetC budget_c{
          static_cast<unsigned long long>(budget.max_side_px),
          static_cast<unsigned long long>(budget.max_pixels),
          static_cast<unsigned long long>(budget.max_transport_bytes)};
      const int render_status = LestangPdfRenderTileToBufferWithBudget(
          context_, document->second, &request, &budget_c, pixels.data(),
          static_cast<unsigned long long>(pixels.size()), &tile, native_error,
          kErrorCapacity);
      if (render_status != 0) {
        std::fill(pixels.begin(), pixels.end(), static_cast<unsigned char>(0));
        return ErrorBody(native_error[0] == '\0' ? "render failed"
                                                 : native_error);
      }
      const bool descriptor_ok =
          tile.width == expected.width && tile.height == expected.height &&
          tile.stride == expected.stride &&
          static_cast<std::size_t>(tile.bytes) == expected.bytes &&
          tile.format == LESTANG_PDF_FORMAT_BGRA8888 &&
          tile.orientation == LESTANG_PDF_ORIENTATION_TOP_DOWN;
      unsigned long long encoded_bytes = 0;
      std::string encode_error;
      const bool encoded =
          descriptor_ok &&
          EncodeBgraMemoryToJpeg(pixels.data(), pixels.size(), output_utf8,
                                 tile.width, tile.height, tile.stride, invert,
                                 80, &encoded_bytes, &encode_error);
      std::fill(pixels.begin(), pixels.end(), static_cast<unsigned char>(0));
      if (!encoded) {
        fs::remove(output, ignored);
        return ErrorBody(encode_error.empty()
                             ? "the native tile descriptor is invalid"
                             : encode_error);
      }
      return "{\"ok\":true,\"bin\":\"jpeg\",\"w\":" +
             std::to_string(tile.width) + ",\"h\":" +
             std::to_string(tile.height) + ",\"bytes\":" +
             std::to_string(encoded_bytes) + "}";
    }

#if defined(_WIN32)
    if (shared == nullptr) request.output_path = output_utf8.c_str();
#else
    request.output_path = output_utf8.c_str();
#endif
    int render_status = 0;
#if defined(_WIN32)
    if (shared != nullptr) {
      render_status = LestangPdfRenderTileToBuffer(
          context_, document->second, &request, shared->pixels(),
          shared->capacity(), &tile, native_error, kErrorCapacity);
    } else {
      render_status = LestangPdfRenderTile(
          context_, document->second, &request, &tile, native_error,
          kErrorCapacity);
    }
#else
    render_status = LestangPdfRenderTile(
        context_, document->second, &request, &tile, native_error,
        kErrorCapacity);
#endif
    if (render_status != 0) {
      if (shared_value == nullptr) fs::remove(output, ignored);
      return ErrorBody(native_error[0] == '\0' ? "render failed" : native_error);
    }
    const long long expected_stride = static_cast<long long>(tile.width) * 4ll;
    const long long expected_bytes = expected_stride * tile.height;
    if (tile.width <= 0 || tile.height <= 0 ||
        tile.stride != expected_stride || tile.bytes != expected_bytes ||
        tile.format != LESTANG_PDF_FORMAT_BGRA8888 ||
        tile.orientation != LESTANG_PDF_ORIENTATION_TOP_DOWN) {
      if (shared_value == nullptr) fs::remove(output, ignored);
      return ErrorBody("the native tile descriptor violates the transport contract");
    }
#if defined(_WIN32)
    if (shared != nullptr) {
      std::string shared_error;
      if (!shared->Publish(tile, &shared_error)) return ErrorBody(shared_error);
    }
#endif
    return std::string("{\"ok\":true,\"bin\":") +
           (shared_value == nullptr ? "\"raw\"" : "\"shared\"") +
           ",\"w\":" + std::to_string(tile.width) + ",\"h\":" +
           std::to_string(tile.height) + ",\"stride\":" +
           std::to_string(tile.stride) + ",\"bytes\":" +
           std::to_string(tile.bytes) +
           ",\"format\":\"bgra8888\",\"orientation\":\"top-down\"}";
  }

  std::string Close(Value* root) {
    const Value* path = root->Find("path");
    if (path == nullptr || path->type != Value::Type::kString ||
        HasNul(path->string)) {
      return ErrorBody("bad args");
    }
    const auto document = documents_.find(path->string);
    if (document == documents_.end()) return "{\"ok\":true}";
    char native_error[kErrorCapacity] = {};
    const int closed = LestangPdfDocumentClose(document->second, native_error,
                                                kErrorCapacity);
    documents_.erase(document);
    if (closed != 0) {
      return ErrorBody(native_error[0] == '\0' ? "the document cannot be closed"
                                               : native_error);
    }
    return "{\"ok\":true}";
  }

  fs::path work_dir_;
  fs::path in_dir_;
  fs::path out_dir_;
  std::string token_;
  LestangPdfRenderContext* context_ = nullptr;
  std::map<std::string, LestangPdfDocument*> documents_;
  std::ofstream log_;
};

bool Expect(bool condition, const char* name, int* failures) {
  if (!condition) {
    ++*failures;
    std::fprintf(stderr, "persistent worker self-test failed: %s\n", name);
  }
  return condition;
}

}  // namespace

int RunPersistentPdfWorkerSelfTest() {
  int failures = 0;
  Value value;
  std::string error;
  Expect(protocol::ParseJson(
             "{\"cmd\":\"render\",\"id\":7,\"scale\":1.25,"
             "\"crop\":[0,1.5,20,30],\"text\":\"\\uD83D\\uDE00\"}",
             &value, &error),
         "valid request", &failures);
  int id = 0;
  Expect(protocol::IntegerValue(value.Find("id"), &id) && id == 7,
         "integer id", &failures);
  Expect(value.Find("scale") != nullptr &&
             value.Find("scale")->type == Value::Type::kNumber &&
             std::fabs(value.Find("scale")->number - 1.25) < 0.000001,
         "double scale", &failures);
  Expect(value.Find("text") != nullptr &&
             value.Find("text")->string == "\xF0\x9F\x98\x80",
         "Unicode surrogate pair", &failures);
  Expect(!protocol::IntegerValue(value.Find("scale"), &id),
         "double is not an integer id", &failures);
  Expect(!protocol::ParseJson("{\"id\":1,\"id\":2}", &value, &error),
         "duplicate key refused", &failures);
  Expect(!protocol::ParseJson("{\"id\":01}", &value, &error),
         "leading zero refused", &failures);
  Expect(!protocol::ParseJson("{\"scale\":1e999}", &value, &error),
         "non-finite number refused", &failures);
  Expect(!protocol::ParseJson("{\"id\":1} trailing", &value, &error),
         "trailing content refused", &failures);
  Expect(!protocol::ParseJson("\"\\uD800\"", &value, &error),
         "lone surrogate refused", &failures);
  std::string invalid_utf8 = "{\"path\":\"";
  invalid_utf8.push_back(static_cast<char>(0xc0));
  invalid_utf8 += "\"}";
  Expect(!protocol::ParseJson(invalid_utf8, &value, &error),
         "invalid UTF-8 refused", &failures);
  std::string deep;
  for (std::size_t i = 0; i < protocol::kMaxJsonDepth + 2; ++i) {
    deep.push_back('[');
  }
  deep.push_back('0');
  for (std::size_t i = 0; i < protocol::kMaxJsonDepth + 2; ++i) {
    deep.push_back(']');
  }
  Expect(!protocol::ParseJson(deep, &value, &error), "deep JSON refused",
         &failures);
  Expect(protocol::JsonString("a\n\"b") == "\"a\\n\\\"b\"",
         "response escaping", &failures);
  Expect(RunPdfJpegEncoderSelfTest() == 0, "native JPEG encoder", &failures);
  Expect(page_repair::RunSelfTest() == 0, "native page type repair",
         &failures);
  Expect(RunOpenNativeDocumentSelfTest() == 0,
         "native persistent open password bytes", &failures);
  Expect(IsToken("0123456789abcdef0123456789abcdef"),
         "session token accepted", &failures);
  Expect(!IsToken("../0123456789abcdef0123456789abc"),
         "unsafe session token refused", &failures);
  unsigned char shared_bytes[256] = {};
  pdf_render::shared_tile::Reserve(shared_bytes, sizeof(shared_bytes), 7u, 9u,
                                   64u);
  pdf_render::shared_tile::Header shared_header;
  Expect(pdf_render::shared_tile::Decode(shared_bytes, sizeof(shared_bytes),
                                         &shared_header) &&
             shared_header.state == pdf_render::shared_tile::kStateReserved &&
             shared_header.generation == 7u && shared_header.request == 9u &&
             shared_header.offset == pdf_render::shared_tile::kHeaderBytes &&
             shared_header.capacity == 64u &&
             pdf_render::shared_tile::MetadataIsEmpty(shared_header),
         "shared tile reserve contract", &failures);
  pdf_render::shared_tile::PublishMetadata(shared_bytes, 2, 3, 8, 24);
  Expect(pdf_render::shared_tile::Decode(shared_bytes, sizeof(shared_bytes),
                                         &shared_header) &&
             shared_header.width == 2 && shared_header.height == 3 &&
             shared_header.stride == 8 && shared_header.bytes == 24 &&
             shared_header.format == pdf_render::shared_tile::kFormatBgra8888 &&
             shared_header.orientation ==
                 pdf_render::shared_tile::kOrientationTopDown,
         "shared tile metadata contract", &failures);
  if (failures != 0) {
    std::fprintf(stderr, "persistent pdf worker self-test: %d failure(s)\n",
                 failures);
    return 1;
  }
  std::printf("persistent pdf worker self-test: OK\n");
  return 0;
}

int RunPersistentPdfWorkerStartupSmoke(int argc, char** argv) {
  if (argc != 4 ||
      std::string(argv[1]) != "--pdf-worker-startup-smoke") {
    std::fprintf(
        stderr,
        "usage: --pdf-worker-startup-smoke <workDir> <token>\n");
    return 64;
  }
  const std::string work_dir = argv[2];
  const std::string token = argv[3];
  if (work_dir.empty() || HasNul(work_dir) || !protocol::ValidUtf8(work_dir) ||
      !IsToken(token)) {
    std::fprintf(stderr, "the startup smoke arguments are invalid\n");
    return 64;
  }
  const fs::path root = PathFromUtf8(work_dir);
  std::error_code error;
  if (!fs::is_directory(root, error) || error) {
    std::fprintf(stderr, "the startup smoke work directory is unavailable\n");
    return 2;
  }
  const fs::path ready = root / "startup-smoke.ready";
  const fs::path release = root / "startup-smoke.release";
  if (fs::exists(ready, error) || fs::exists(release, error) || error) {
    std::fprintf(stderr, "the startup smoke markers must be absent\n");
    return 2;
  }
  std::string write_error;
  if (!WriteAtomic(ready, "ready " + token + "\n", &write_error)) {
    std::fprintf(stderr, "the startup smoke ready marker failed: %s\n",
                 write_error.c_str());
    return 2;
  }
  std::fprintf(stderr, "native pdf worker startup smoke: ready\n");
  const auto deadline = std::chrono::steady_clock::now() +
                        std::chrono::seconds(15);
  for (;;) {
    const bool released = fs::exists(release, error);
    if (error) {
      std::fprintf(stderr, "the startup smoke release cannot be inspected\n");
      return 2;
    }
    if (released) {
      std::string content;
      std::string read_error;
      if (!ReadBoundedFile(release, 128, &content, &read_error) ||
          content != "release " + token + "\n") {
        std::fprintf(stderr, "the startup smoke release token is invalid\n");
        return 2;
      }
      std::fprintf(stderr, "native pdf worker startup smoke: released\n");
      return 0;
    }
    if (std::chrono::steady_clock::now() >= deadline) {
      std::fprintf(stderr, "the startup smoke release timed out\n");
      return 3;
    }
    std::this_thread::sleep_for(std::chrono::milliseconds(50));
  }
}

int RunPersistentPdfWorker(int argc, char** argv) {
  if (argc < 4 || argc > 5 || std::string(argv[1]) != "--pdf-worker") {
    std::fprintf(stderr,
                 "usage: --pdf-worker <workDir> <token> [pdfiumLibrary]\n");
    return 64;
  }
  const std::string token = argv[3];
  if (!IsToken(token)) {
    std::fprintf(stderr, "the session token must be 32 lowercase hex characters\n");
    return 64;
  }
  const std::string work_dir = argv[2];
  if (work_dir.empty() || HasNul(work_dir) || !protocol::ValidUtf8(work_dir)) {
    std::fprintf(stderr, "the working directory is not valid UTF-8\n");
    return 64;
  }
  const std::string pdfium = argc == 5 ? argv[4] : "";
  if (HasNul(pdfium) || !protocol::ValidUtf8(pdfium)) {
    std::fprintf(stderr, "the PDFium path is not valid UTF-8\n");
    return 64;
  }
  PersistentWorker worker(PathFromUtf8(work_dir), token);
  std::string error;
  if (!worker.Initialize(pdfium, &error)) {
    std::fprintf(stderr, "native pdf worker initialization failed: %s\n",
                 error.c_str());
    return 2;
  }
  return worker.Run();
}

}  // namespace lestang::pdf_worker

