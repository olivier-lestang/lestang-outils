/* Inherited Windows section viewer for the confined persistent PDF worker. */
#ifndef LESTANG_NATIVE_PDF_WORKER_SHARED_TILE_VIEW_H
#define LESTANG_NATIVE_PDF_WORKER_SHARED_TILE_VIEW_H

#include "file_protocol_json.h"
#include "../common/pdf_render_c_api.h"
#include "../common/pdf_render_platform.h"
#include "../common/pdf_shared_tile.h"

#include <cstddef>
#include <cstdint>
#include <limits>
#include <string>

#if defined(_WIN32)

namespace lestang::pdf_worker {

class SharedTileView {
 public:
  SharedTileView() = default;
  ~SharedTileView() { Reset(); }

  SharedTileView(const SharedTileView&) = delete;
  SharedTileView& operator=(const SharedTileView&) = delete;

  bool Open(const protocol::Value& root, int request_id, std::string* error) {
    namespace tile = pdf_render::shared_tile;
    Reset();
    std::uint64_t handle_value = 0;
    std::uint64_t view_bytes = 0;
    std::uint64_t offset = 0;
    std::uint64_t capacity = 0;
    int generation = 0;
    int request = 0;
    if (root.type != protocol::Value::Type::kObject ||
        !ReadU64(root, "handle", &handle_value) || handle_value == 0 ||
        handle_value == static_cast<std::uint64_t>(
                            reinterpret_cast<UINT_PTR>(INVALID_HANDLE_VALUE)) ||
        handle_value > static_cast<std::uint64_t>(
                           std::numeric_limits<UINT_PTR>::max())) {
      return Fail("invalid shared tile handle", error);
    }
    // Own a duplicated handle before validating the remaining fields, so
    // every production refusal closes it. The native probe explicitly keeps
    // its process-inherited handle alive for the next request.
    mapping_ = reinterpret_cast<HANDLE>(static_cast<UINT_PTR>(handle_value));
    owns_handle_ = true;
    const protocol::Value* ownership = root.Find("ownsHandle");
    if (ownership == nullptr ||
        ownership->type != protocol::Value::Type::kBool) {
      return Fail("invalid shared tile handle ownership", error);
    }
    owns_handle_ = ownership->boolean;
    if (!ReadU64(root, "bytes", &view_bytes) ||
        !ReadU64(root, "offset", &offset) ||
        !ReadU64(root, "capacity", &capacity) ||
        !protocol::IntegerValue(root.Find("generation"), &generation) ||
        !protocol::IntegerValue(root.Find("request"), &request) ||
        view_bytes < tile::kHeaderBytes ||
        view_bytes > 256ull * 1024ull * 1024ull + tile::kHeaderBytes ||
        offset != tile::kHeaderBytes || generation <= 0 || request <= 0 ||
        request != request_id || capacity == 0 ||
        capacity > view_bytes - static_cast<std::size_t>(offset)) {
      return Fail("invalid shared tile request", error);
    }

    void* mapped = MapViewOfFile(mapping_, FILE_MAP_ALL_ACCESS, 0, 0,
                                 static_cast<SIZE_T>(view_bytes));
    if (mapped == nullptr) return Fail("the shared tile cannot be mapped", error);
    view_ = static_cast<unsigned char*>(mapped);
    view_bytes_ = static_cast<std::size_t>(view_bytes);

    tile::Header header;
    header.state = AcquireState();
    if (!tile::Decode(view_, view_bytes_, &header)) {
      return Fail("the shared tile header is invalid", error);
    }
    header.state = AcquireState();
    if (header.state != tile::kStateReserved) {
      return Fail("the shared tile state is invalid", error);
    }
    if (header.generation != static_cast<std::uint32_t>(generation) ||
        header.request != static_cast<std::uint32_t>(request)) {
      return Fail("the shared tile generation or request is stale", error);
    }
    if (header.offset != offset || header.capacity != capacity) {
      return Fail("the shared tile capacity or offset is invalid", error);
    }
    if (!tile::MetadataIsEmpty(header)) {
      return Fail("the reserved shared tile metadata is invalid", error);
    }

    offset_ = static_cast<std::size_t>(offset);
    capacity_ = static_cast<std::size_t>(capacity);
    generation_ = static_cast<std::uint32_t>(generation);
    request_ = static_cast<std::uint32_t>(request);
    InterlockedExchange(StatePointer(), static_cast<LONG>(tile::kStateRendering));
    return true;
  }

  unsigned char* pixels() {
    return view_ == nullptr ? nullptr : view_ + offset_;
  }

  std::size_t capacity() const { return capacity_; }

  bool Publish(const LestangPdfTileInfo& info, std::string* error) {
    namespace tile = pdf_render::shared_tile;
    if (view_ == nullptr || AcquireState() != tile::kStateRendering) {
      return Fail("the rendering shared tile state is invalid", error);
    }
    tile::Header header;
    if (!tile::Decode(view_, view_bytes_, &header) ||
        header.generation != generation_ || header.request != request_ ||
        header.offset != offset_ || header.capacity != capacity_) {
      return Fail("the rendering shared tile generation is stale", error);
    }
    if (info.width <= 0 || info.height <= 0 ||
        info.width > 256 * 1024 * 1024 / 4 ||
        info.height > 256 * 1024 * 1024) {
      InterlockedExchange(StatePointer(), static_cast<LONG>(tile::kStateFailed));
      return Fail("the shared tile dimensions are invalid", error);
    }
    const long long stride = static_cast<long long>(info.width) * 4ll;
    const long long bytes = stride * info.height;
    if (info.stride != stride || info.bytes != bytes || bytes <= 0 ||
        static_cast<unsigned long long>(bytes) > capacity_ ||
        info.format != LESTANG_PDF_FORMAT_BGRA8888 ||
        info.orientation != LESTANG_PDF_ORIENTATION_TOP_DOWN) {
      InterlockedExchange(StatePointer(), static_cast<LONG>(tile::kStateFailed));
      return Fail("the shared tile descriptor or capacity is invalid", error);
    }
    tile::PublishMetadata(view_, info.width, info.height, info.stride,
                          info.bytes);
    InterlockedExchange(StatePointer(), static_cast<LONG>(tile::kStateReady));
    return true;
  }

 private:
  static bool ReadU64(const protocol::Value& root, const char* key,
                      std::uint64_t* out) {
    const protocol::Value* value = root.Find(key);
    if (value == nullptr || value->type != protocol::Value::Type::kString ||
        value->string.empty() || out == nullptr) {
      return false;
    }
    std::uint64_t parsed = 0;
    for (const char c : value->string) {
      if (c < '0' || c > '9') return false;
      const unsigned int digit = static_cast<unsigned int>(c - '0');
      if (parsed > (std::numeric_limits<std::uint64_t>::max() - digit) / 10u) {
        return false;
      }
      parsed = parsed * 10u + digit;
    }
    *out = parsed;
    return true;
  }

  volatile LONG* StatePointer() {
    return reinterpret_cast<volatile LONG*>(view_ +
                                            pdf_render::shared_tile::kStateOffset);
  }

  std::uint32_t AcquireState() {
    return view_ == nullptr
               ? 0u
               : static_cast<std::uint32_t>(
                     InterlockedCompareExchange(StatePointer(), 0, 0));
  }

  bool Fail(const std::string& message, std::string* error) {
    if (error != nullptr) *error = message;
    Reset();
    return false;
  }

  void Reset() {
    if (view_ != nullptr) UnmapViewOfFile(view_);
    // Only a handle duplicated for one production request belongs to the
    // child. The probe's inherited handle stays valid until process exit.
    if (owns_handle_ && mapping_ != nullptr &&
        mapping_ != INVALID_HANDLE_VALUE) {
      CloseHandle(mapping_);
    }
    mapping_ = nullptr;
    owns_handle_ = false;
    view_ = nullptr;
    view_bytes_ = 0;
    offset_ = 0;
    capacity_ = 0;
    generation_ = 0;
    request_ = 0;
  }

  HANDLE mapping_ = nullptr;
  bool owns_handle_ = false;
  unsigned char* view_ = nullptr;
  std::size_t view_bytes_ = 0;
  std::size_t offset_ = 0;
  std::size_t capacity_ = 0;
  std::uint32_t generation_ = 0;
  std::uint32_t request_ = 0;
};

}  // namespace lestang::pdf_worker

#endif  // _WIN32
#endif  // LESTANG_NATIVE_PDF_WORKER_SHARED_TILE_VIEW_H
