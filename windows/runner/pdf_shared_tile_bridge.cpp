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
#include <vector>

namespace {

void CopyError(const std::string& message, char* error, int error_capacity) {
  if (error == nullptr || error_capacity <= 0) return;
  const std::size_t capacity = static_cast<std::size_t>(error_capacity);
  const std::size_t count = std::min(message.size(), capacity - 1u);
  if (count != 0) std::memcpy(error, message.data(), count);
  error[count] = '\0';
}

struct PdfSharedSlot {
  HANDLE mapping = nullptr;
  unsigned char* view = nullptr;
  std::size_t view_bytes = 0;
  std::size_t section_capacity = 0;
  std::size_t reserved_capacity = 0;
  std::uint32_t generation = 0;
  std::uint32_t request = 0;
  bool leased = false;
};

void UnmapSlot(PdfSharedSlot* slot) {
  if (slot == nullptr) return;
  if (slot->view != nullptr) UnmapViewOfFile(slot->view);
  if (slot->mapping != nullptr) CloseHandle(slot->mapping);
  slot->mapping = nullptr;
  slot->view = nullptr;
  slot->view_bytes = 0;
  slot->section_capacity = 0;
  slot->reserved_capacity = 0;
}

bool MapSlot(PdfSharedSlot* slot, std::size_t capacity) {
  namespace tile = lestang::pdf_render::shared_tile;
  if (slot == nullptr || capacity == 0 ||
      capacity > lestang::pdf_render::kMaxTileTransportBytes) {
    return false;
  }
  const std::uint64_t view_bytes =
      static_cast<std::uint64_t>(capacity) + tile::kHeaderBytes;
  HANDLE mapping = CreateFileMappingW(
      INVALID_HANDLE_VALUE, nullptr, PAGE_READWRITE,
      static_cast<DWORD>(view_bytes >> 32),
      static_cast<DWORD>(view_bytes & 0xffffffffu), nullptr);
  if (mapping == nullptr) return false;
  unsigned char* view = static_cast<unsigned char*>(MapViewOfFile(
      mapping, FILE_MAP_ALL_ACCESS, 0, 0, static_cast<SIZE_T>(view_bytes)));
  if (view == nullptr) {
    CloseHandle(mapping);
    return false;
  }
  slot->mapping = mapping;
  slot->view = view;
  slot->view_bytes = static_cast<std::size_t>(view_bytes);
  slot->section_capacity = capacity;
  slot->reserved_capacity = 0;
  std::memset(view, 0, tile::kHeaderBytes);
  return true;
}

struct PdfSharedPoolState {
  PdfSharedPoolState(std::size_t slots, std::size_t bytes)
      : max_slots(slots), byte_budget(bytes) {}
  ~PdfSharedPoolState() {
    for (PdfSharedSlot* slot : slots) {
      UnmapSlot(slot);
      delete slot;
    }
  }

  std::vector<PdfSharedSlot*> slots;
  std::size_t max_slots;
  std::size_t byte_budget;
  std::size_t allocated_bytes = 0;
  std::size_t lease_count = 0;
  bool disposed = false;
};

PdfSharedSlot* BestFit(PdfSharedPoolState* state, std::size_t capacity) {
  PdfSharedSlot* best = nullptr;
  for (PdfSharedSlot* slot : state->slots) {
    if (slot->leased || slot->section_capacity < capacity) continue;
    if (best == nullptr || slot->section_capacity < best->section_capacity) {
      best = slot;
    }
  }
  return best;
}

PdfSharedSlot* SmallestFree(PdfSharedPoolState* state) {
  PdfSharedSlot* best = nullptr;
  for (PdfSharedSlot* slot : state->slots) {
    if (slot->leased) continue;
    if (best == nullptr || slot->section_capacity < best->section_capacity) {
      best = slot;
    }
  }
  return best;
}

bool BudgetFits(const PdfSharedPoolState* state, std::size_t old_bytes,
                std::size_t new_bytes) {
  if (new_bytes > state->byte_budget ||
      state->allocated_bytes < old_bytes) {
    return false;
  }
  return state->allocated_bytes - old_bytes + new_bytes <= state->byte_budget;
}

void DeleteStateIfUnused(PdfSharedPoolState* state) {
  if (state != nullptr && state->disposed && state->lease_count == 0) {
    delete state;
  }
}

}  // namespace

struct LestangPdfSharedTilePool {
  PdfSharedPoolState* state = nullptr;
};

struct LestangPdfSharedTile {
  PdfSharedPoolState* pool = nullptr;
  PdfSharedSlot* slot = nullptr;
  LestangPdfSharedTilePool* owned_pool = nullptr;
  bool released = false;
};

namespace {

void ReleaseTile(LestangPdfSharedTile* tile) {
  if (tile == nullptr || tile->released || tile->slot == nullptr) return;
  tile->released = true;
  tile->slot->leased = false;
  tile->slot->reserved_capacity = 0;
}

}  // namespace

LestangPdfSharedTilePool* LestangPdfSharedTilePoolCreate(
    unsigned int max_slots, unsigned long long byte_budget, char* error,
    int error_capacity) {
  namespace tile = lestang::pdf_render::shared_tile;
  if (error != nullptr && error_capacity > 0) error[0] = '\0';
  if (max_slots == 0 || byte_budget <= tile::kHeaderBytes) {
    CopyError("the shared tile pool budget is invalid", error, error_capacity);
    return nullptr;
  }
  std::unique_ptr<LestangPdfSharedTilePool> owner(
      new (std::nothrow) LestangPdfSharedTilePool());
  if (!owner) {
    CopyError("the shared tile pool cannot be allocated", error,
              error_capacity);
    return nullptr;
  }
  owner->state = new (std::nothrow)
      PdfSharedPoolState(static_cast<std::size_t>(max_slots),
                         static_cast<std::size_t>(byte_budget));
  if (owner->state == nullptr) {
    CopyError("the shared tile pool state cannot be allocated", error,
              error_capacity);
    return nullptr;
  }
  return owner.release();
}

void LestangPdfSharedTilePoolDispose(LestangPdfSharedTilePool* pool) {
  if (pool == nullptr) return;
  PdfSharedPoolState* state = pool->state;
  if (state != nullptr) {
    state->disposed = true;
    delete pool;
    DeleteStateIfUnused(state);
    return;
  }
  delete pool;
}

LestangPdfSharedTile* LestangPdfSharedTilePoolAcquire(
    LestangPdfSharedTilePool* pool, unsigned long long pixel_capacity,
    int* out_status, char* error, int error_capacity) {
  namespace tile = lestang::pdf_render::shared_tile;
  if (error != nullptr && error_capacity > 0) error[0] = '\0';
  if (out_status != nullptr) *out_status = 2;
  if (pool == nullptr || pool->state == nullptr || out_status == nullptr ||
      pool->state->disposed || pixel_capacity == 0 ||
      pixel_capacity > lestang::pdf_render::kMaxTileTransportBytes) {
    CopyError("the shared tile acquisition is invalid", error, error_capacity);
    return nullptr;
  }
  PdfSharedPoolState* state = pool->state;
  const std::size_t capacity = static_cast<std::size_t>(pixel_capacity);
  const std::size_t view_bytes = capacity + tile::kHeaderBytes;
  PdfSharedSlot* slot = BestFit(state, capacity);

  // Grow a free slot before allocating another one. The generation survives
  // the resize, so a stale worker can never validate an older request.
  if (slot == nullptr) {
    PdfSharedSlot* free_slot = SmallestFree(state);
    if (free_slot != nullptr &&
        BudgetFits(state, free_slot->view_bytes, view_bytes)) {
      PdfSharedSlot replacement;
      if (MapSlot(&replacement, capacity)) {
        const std::uint32_t generation = free_slot->generation;
        const std::size_t old_bytes = free_slot->view_bytes;
        UnmapSlot(free_slot);
        free_slot->mapping = replacement.mapping;
        free_slot->view = replacement.view;
        free_slot->view_bytes = replacement.view_bytes;
        free_slot->section_capacity = replacement.section_capacity;
        free_slot->generation = generation;
        state->allocated_bytes = state->allocated_bytes - old_bytes + view_bytes;
        slot = free_slot;
      }
    }
  }

  if (slot == nullptr && state->slots.size() < state->max_slots &&
      BudgetFits(state, 0, view_bytes)) {
    std::unique_ptr<PdfSharedSlot> candidate(new (std::nothrow) PdfSharedSlot());
    if (candidate && MapSlot(candidate.get(), capacity)) {
      try {
        state->slots.push_back(candidate.get());
        state->allocated_bytes += view_bytes;
        slot = candidate.release();
      } catch (...) {
        UnmapSlot(candidate.get());
        CopyError("the shared tile slot cannot be retained", error,
                  error_capacity);
        return nullptr;
      }
    }
  }

  if (slot == nullptr) {
    if (SmallestFree(state) != nullptr) {
      CopyError("the shared tile capacity exceeds the pool byte budget", error,
                error_capacity);
      *out_status = 2;
    } else {
      CopyError("every shared tile slot is busy", error, error_capacity);
      *out_status = 1;
    }
    return nullptr;
  }

  std::unique_ptr<LestangPdfSharedTile> lease(
      new (std::nothrow) LestangPdfSharedTile());
  if (!lease) {
    CopyError("the shared tile lease cannot be allocated", error,
              error_capacity);
    return nullptr;
  }
  slot->leased = true;
  ++state->lease_count;
  lease->pool = state;
  lease->slot = slot;
  *out_status = 0;
  return lease.release();
}

LestangPdfSharedTile* LestangPdfSharedTileCreate(
    unsigned long long pixel_capacity, char* error, int error_capacity) {
  namespace tile = lestang::pdf_render::shared_tile;
  if (pixel_capacity == 0 ||
      pixel_capacity > lestang::pdf_render::kMaxTileTransportBytes) {
    CopyError("the shared tile capacity is outside the portable budget",
              error, error_capacity);
    return nullptr;
  }
  LestangPdfSharedTilePool* pool = LestangPdfSharedTilePoolCreate(
      1, pixel_capacity + tile::kHeaderBytes, error, error_capacity);
  if (pool == nullptr) return nullptr;
  int status = 0;
  LestangPdfSharedTile* leased = LestangPdfSharedTilePoolAcquire(
      pool, pixel_capacity, &status, error, error_capacity);
  if (leased == nullptr) {
    LestangPdfSharedTilePoolDispose(pool);
    return nullptr;
  }
  leased->owned_pool = pool;
  return leased;
}

void LestangPdfSharedTileDispose(LestangPdfSharedTile* tile) {
  if (tile == nullptr) return;
  ReleaseTile(tile);
  PdfSharedPoolState* state = tile->pool;
  if (state != nullptr) {
    if (state->lease_count > 0) --state->lease_count;
    if (tile->owned_pool != nullptr) {
      state->disposed = true;
      delete tile->owned_pool;
      tile->owned_pool = nullptr;
    }
    DeleteStateIfUnused(state);
  }
  delete tile;
}

unsigned long long LestangPdfSharedTileHandle(LestangPdfSharedTile* tile) {
  return tile == nullptr || tile->slot == nullptr || tile->slot->mapping == nullptr
             ? 0ull
             : static_cast<unsigned long long>(
                   reinterpret_cast<UINT_PTR>(tile->slot->mapping));
}

void* LestangPdfSharedTileView(LestangPdfSharedTile* tile) {
  return tile == nullptr || tile->slot == nullptr ? nullptr : tile->slot->view;
}

unsigned long long LestangPdfSharedTileViewBytes(LestangPdfSharedTile* tile) {
  return tile == nullptr || tile->slot == nullptr
             ? 0ull
             : static_cast<unsigned long long>(tile->slot->view_bytes);
}

unsigned int LestangPdfSharedTileSlotId(LestangPdfSharedTile* tile) {
  if (tile == nullptr || tile->pool == nullptr || tile->slot == nullptr) return 0;
  std::size_t index = 0;
  for (PdfSharedSlot* slot : tile->pool->slots) {
    ++index;
    if (slot == tile->slot) return static_cast<unsigned int>(index);
  }
  return 0;
}

int LestangPdfSharedTileReserve(LestangPdfSharedTile* tile,
                                unsigned int request,
                                unsigned long long capacity,
                                unsigned int* out_generation, char* error,
                                int error_capacity) {
  namespace shared = lestang::pdf_render::shared_tile;
  if (error != nullptr && error_capacity > 0) error[0] = '\0';
  if (out_generation != nullptr) *out_generation = 0;
  if (tile == nullptr || tile->slot == nullptr || tile->slot->view == nullptr ||
      tile->released || !tile->slot->leased || request == 0 ||
      out_generation == nullptr || capacity == 0 ||
      capacity > tile->slot->section_capacity ||
      capacity > lestang::pdf_render::kMaxTileTransportBytes) {
    CopyError("the shared tile reservation is invalid", error, error_capacity);
    return 1;
  }
  PdfSharedSlot* slot = tile->slot;
  ++slot->generation;
  if (slot->generation == 0) ++slot->generation;
  slot->request = request;
  slot->reserved_capacity = static_cast<std::size_t>(capacity);
  shared::Reserve(slot->view, slot->view_bytes, slot->generation, request,
                  capacity);
  *out_generation = slot->generation;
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
  if (tile == nullptr || tile->slot == nullptr || tile->slot->view == nullptr ||
      tile->released || !tile->slot->leased || out_info == nullptr) {
    CopyError("the ready shared tile lease is invalid", error, error_capacity);
    return 1;
  }
  PdfSharedSlot* slot = tile->slot;
  volatile LONG* state_pointer = reinterpret_cast<volatile LONG*>(
      slot->view + shared::kStateOffset);
  shared::Header header;
  header.state = static_cast<std::uint32_t>(
      InterlockedCompareExchange(state_pointer, 0, 0));
  if (!shared::Decode(slot->view, slot->view_bytes, &header)) {
    CopyError("the ready shared tile header is invalid", error, error_capacity);
    return 1;
  }
  header.state = static_cast<std::uint32_t>(
      InterlockedCompareExchange(state_pointer, 0, 0));
  if (header.state != shared::kStateReady) {
    CopyError("the ready shared tile state is invalid", error, error_capacity);
    return 1;
  }
  if (request == 0 || generation == 0 || header.request != request ||
      header.generation != generation || slot->request != request ||
      slot->generation != generation || header.offset != shared::kHeaderBytes ||
      header.capacity != slot->reserved_capacity) {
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
      static_cast<unsigned long long>(bytes) > slot->reserved_capacity ||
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
  ReleaseTile(tile);
}

#endif  // _WIN32
