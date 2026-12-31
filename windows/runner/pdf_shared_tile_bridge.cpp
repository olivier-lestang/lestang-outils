#include "pdf_shared_tile_bridge.h"

#if defined(_WIN32)

#include "../../native/common/pdf_render_contract.h"
#include "../../native/common/pdf_shared_tile.h"

#include <windows.h>

#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <new>
#include <memory>
#include <string>

namespace {

void CopyError(const std::string& message, char* error, int error_capacity) {
  if (error == nullptr || error_capacity <= 0) return;
  const std::size_t capacity = static_cast<std::size_t>(error_capacity);
  const std::size_t count = std::min(message.size(), capacity - 1u);
  if (count != 0) std::memcpy(error, message.data(), count);
  error[count] = '\0';
}

}  // namespace

struct LestangPdfSharedTile {
  ~LestangPdfSharedTile() {
    Release();
    if (view != nullptr) UnmapViewOfFile(view);
    if (mapping != nullptr) CloseHandle(mapping);
    view = nullptr;
    mapping = nullptr;
  }

  volatile LONG* StatePointer() const {
    return reinterpret_cast<volatile LONG*>(
        view + lestang::pdf_render::shared_tile::kStateOffset);
  }

  std::uint32_t AcquireState() const {
    if (view == nullptr) return 0;
    return static_cast<std::uint32_t>(
        InterlockedCompareExchange(StatePointer(), 0, 0));
  }

  void Release() {
    if (view == nullptr) return;
    InterlockedExchange(
        StatePointer(),
        static_cast<LONG>(lestang::pdf_render::shared_tile::kStateConsumed));
  }

  HANDLE mapping = nullptr;
  unsigned char* view = nullptr;
  std::size_t view_bytes = 0;
  std::size_t section_capacity = 0;
  std::size_t reserved_capacity = 0;
  std::uint32_t generation = 0;
  std::uint32_t request = 0;
};

LestangPdfSharedTile* LestangPdfSharedTileCreate(
    unsigned long long pixel_capacity, char* error, int error_capacity) {
  namespace tile = lestang::pdf_render::shared_tile;
  if (error != nullptr && error_capacity > 0) error[0] = '\0';
  if (pixel_capacity == 0 ||
      pixel_capacity > lestang::pdf_render::kMaxTileTransportBytes) {
    CopyError("the shared tile capacity is outside the portable budget",
              error, error_capacity);
    return nullptr;
  }
  std::unique_ptr<LestangPdfSharedTile> owner(
      new (std::nothrow) LestangPdfSharedTile());
  if (!owner) {
    CopyError("the shared tile lease cannot be allocated", error,
              error_capacity);
    return nullptr;
  }
  const std::uint64_t view_bytes =
      static_cast<std::uint64_t>(pixel_capacity) + tile::kHeaderBytes;
  owner->mapping = CreateFileMappingW(
      INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE,
      static_cast<DWORD>(view_bytes >> 32),
      static_cast<DWORD>(view_bytes & 0xffffffffu), nullptr);
  if (owner->mapping == nullptr) {
    CopyError("the shared tile section cannot be created", error,
              error_capacity);
    return nullptr;
  }
  owner->view = static_cast<unsigned char*>(MapViewOfFile(
      owner->mapping, FILE_MAP_ALL_ACCESS, 0, 0,
      static_cast<SIZE_T>(view_bytes)));
  if (owner->view == nullptr) {
    CopyError("the shared tile section cannot be mapped", error,
              error_capacity);
    return nullptr;
  }
  owner->view_bytes = static_cast<std::size_t>(view_bytes);
  owner->section_capacity = static_cast<std::size_t>(pixel_capacity);
  std::memset(owner->view, 0, tile::kHeaderBytes);
  return owner.release();
}

void LestangPdfSharedTileDispose(LestangPdfSharedTile* tile) {
  delete tile;
}

unsigned long long LestangPdfSharedTileHandle(LestangPdfSharedTile* tile) {
  return tile == nullptr || tile->mapping == nullptr
             ? 0ull
             : static_cast<unsigned long long>(
                   reinterpret_cast<UINT_PTR>(tile->mapping));
}

void* LestangPdfSharedTileView(LestangPdfSharedTile* tile) {
  return tile == nullptr ? nullptr : tile->view;
}

unsigned long long LestangPdfSharedTileViewBytes(
    LestangPdfSharedTile* tile) {
  return tile == nullptr ? 0ull
                         : static_cast<unsigned long long>(tile->view_bytes);
}

int LestangPdfSharedTileReserve(LestangPdfSharedTile* tile,
                                unsigned int request,
                                unsigned long long capacity,
                                unsigned int* out_generation, char* error,
                                int error_capacity) {
  namespace shared = lestang::pdf_render::shared_tile;
  if (error != nullptr && error_capacity > 0) error[0] = '\0';
  if (out_generation != nullptr) *out_generation = 0;
  if (tile == nullptr || tile->view == nullptr || request == 0 ||
      out_generation == nullptr || capacity == 0 ||
      capacity > tile->section_capacity ||
      capacity > lestang::pdf_render::kMaxTileTransportBytes) {
    CopyError("the shared tile reservation is invalid", error,
              error_capacity);
    return 1;
  }
  ++tile->generation;
  if (tile->generation == 0) ++tile->generation;
  tile->request = request;
  tile->reserved_capacity = static_cast<std::size_t>(capacity);
  shared::Reserve(tile->view, tile->view_bytes, tile->generation, request,
                  capacity);
  *out_generation = tile->generation;
  return 0;
}

int LestangPdfSharedTileReadReady(LestangPdfSharedTile* tile,
                                  unsigned int request,
                                  unsigned int generation,
                                  LestangPdfTileInfo* out_info, char* error,
                                  int error_capacity) {
  namespace shared = lestang::pdf_render::shared_tile;
  if (error != nullptr && error_capacity > 0) error[0] = '\0';
  if (out_info != nullptr) *out_info = LestangPdfTileInfo{};
  if (tile == nullptr || tile->view == nullptr || out_info == nullptr) {
    CopyError("the ready shared tile lease is invalid", error,
              error_capacity);
    return 1;
  }
  shared::Header header;
  header.state = tile->AcquireState();
  if (!shared::Decode(tile->view, tile->view_bytes, &header)) {
    CopyError("the ready shared tile header is invalid", error,
              error_capacity);
    return 1;
  }
  header.state = tile->AcquireState();
  if (header.state != shared::kStateReady) {
    CopyError("the ready shared tile state is invalid", error,
              error_capacity);
    return 1;
  }
  if (request == 0 || generation == 0 || header.request != request ||
      header.generation != generation || tile->request != request ||
      tile->generation != generation ||
      header.offset != shared::kHeaderBytes ||
      header.capacity != tile->reserved_capacity) {
    CopyError("the ready shared tile generation or request is stale", error,
              error_capacity);
    return 1;
  }
  if (header.width <= 0 || header.height <= 0 ||
      header.width > lestang::pdf_render::kMaxTileSidePx ||
      header.height > lestang::pdf_render::kMaxTileSidePx) {
    CopyError("the ready shared tile dimensions are invalid", error,
              error_capacity);
    return 1;
  }
  const long long stride = static_cast<long long>(header.width) * 4ll;
  const long long bytes = stride * header.height;
  const long long pixels = static_cast<long long>(header.width) * header.height;
  if (pixels > lestang::pdf_render::kMaxTilePixels ||
      header.stride != stride || header.bytes != bytes || bytes <= 0 ||
      static_cast<unsigned long long>(bytes) > tile->reserved_capacity ||
      static_cast<unsigned long long>(bytes) >
          lestang::pdf_render::kMaxTileTransportBytes ||
      header.format != shared::kFormatBgra8888 ||
      header.orientation != shared::kOrientationTopDown) {
    CopyError("the ready shared tile metadata is invalid", error,
              error_capacity);
    return 1;
  }
  *out_info = LestangPdfTileInfo{
      header.width, header.height, header.stride, header.bytes,
      LESTANG_PDF_FORMAT_BGRA8888, LESTANG_PDF_ORIENTATION_TOP_DOWN};
  return 0;
}

void LestangPdfSharedTileRelease(LestangPdfSharedTile* tile) {
  if (tile != nullptr) tile->Release();
}

#endif  // _WIN32
