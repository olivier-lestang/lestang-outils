/* Versioned byte contract for a reusable PDF tile shared memory slot.
   SPDX-License-Identifier: MIT.

   The header has explicit little-endian offsets, so MSVC struct padding never
   becomes an IPC contract. State transitions use the OS interlocked primitives
   at kStateOffset; the remaining fields are published before the ready state
   and read only after an acquire of that state. */
#ifndef LESTANG_NATIVE_COMMON_PDF_SHARED_TILE_H
#define LESTANG_NATIVE_COMMON_PDF_SHARED_TILE_H

#include <cstddef>
#include <cstdint>
#include <cstring>

namespace lestang::pdf_render::shared_tile {

// Lot 645 targets 64-bit application platforms only. The explicit header
// fields below remain fixed-width and independent of the compiler ABI.
static_assert(sizeof(void*) == 8, "shared PDF tiles require 64-bit pointers");
static_assert(sizeof(std::size_t) == 8,
              "shared PDF tiles require 64-bit sizes");

constexpr std::size_t kHeaderBytes = 128u;
constexpr std::size_t kStateOffset = 16u;
constexpr std::size_t kGenerationOffset = 20u;
constexpr std::size_t kRequestOffset = 24u;
constexpr std::size_t kOffsetOffset = 32u;
constexpr std::size_t kCapacityOffset = 40u;
constexpr std::size_t kWidthOffset = 48u;
constexpr std::size_t kHeightOffset = 52u;
constexpr std::size_t kStrideOffset = 56u;
constexpr std::size_t kBytesOffset = 60u;
constexpr std::size_t kFormatOffset = 64u;
constexpr std::size_t kOrientationOffset = 68u;

constexpr std::uint32_t kVersion = 1u;
constexpr std::uint32_t kStateEmpty = 0u;
constexpr std::uint32_t kStateReserved = 1u;
constexpr std::uint32_t kStateRendering = 2u;
constexpr std::uint32_t kStateReady = 3u;
constexpr std::uint32_t kStateFailed = 4u;
constexpr std::uint32_t kStateConsumed = 5u;
constexpr std::uint32_t kFormatBgra8888 = 4u;
constexpr std::uint32_t kOrientationTopDown = 1u;

struct Header {
  std::uint32_t state = 0;
  std::uint32_t generation = 0;
  std::uint32_t request = 0;
  std::uint64_t offset = 0;
  std::uint64_t capacity = 0;
  std::int32_t width = 0;
  std::int32_t height = 0;
  std::int32_t stride = 0;
  std::int32_t bytes = 0;
  std::uint32_t format = 0;
  std::uint32_t orientation = 0;
};

inline void Write32(unsigned char* view, std::size_t offset,
                    std::uint32_t value) {
  for (unsigned int i = 0; i < 4; ++i) {
    view[offset + i] = static_cast<unsigned char>(value >> (8u * i));
  }
}

inline void Write64(unsigned char* view, std::size_t offset,
                    std::uint64_t value) {
  for (unsigned int i = 0; i < 8; ++i) {
    view[offset + i] = static_cast<unsigned char>(value >> (8u * i));
  }
}

inline std::uint32_t Read32(const unsigned char* view, std::size_t offset) {
  std::uint32_t value = 0;
  for (unsigned int i = 0; i < 4; ++i) {
    value |= static_cast<std::uint32_t>(view[offset + i]) << (8u * i);
  }
  return value;
}

inline std::uint64_t Read64(const unsigned char* view, std::size_t offset) {
  std::uint64_t value = 0;
  for (unsigned int i = 0; i < 8; ++i) {
    value |= static_cast<std::uint64_t>(view[offset + i]) << (8u * i);
  }
  return value;
}

inline void Reserve(unsigned char* view, std::size_t view_bytes,
                    std::uint32_t generation, std::uint32_t request,
                    std::uint64_t capacity) {
  std::memset(view, 0, kHeaderBytes);
  std::memcpy(view, "LSPDFTL1", 8);
  Write32(view, 8, kVersion);
  Write32(view, 12, static_cast<std::uint32_t>(kHeaderBytes));
  Write32(view, kStateOffset, kStateReserved);
  Write32(view, kGenerationOffset, generation);
  Write32(view, kRequestOffset, request);
  Write64(view, kOffsetOffset, kHeaderBytes);
  Write64(view, kCapacityOffset, capacity);
  (void)view_bytes;
}

inline bool Decode(const unsigned char* view, std::size_t view_bytes,
                   Header* out) {
  if (view == nullptr || out == nullptr || view_bytes < kHeaderBytes ||
      std::memcmp(view, "LSPDFTL1", 8) != 0 ||
      Read32(view, 8) != kVersion ||
      Read32(view, 12) != kHeaderBytes) {
    return false;
  }
  Header header;
  header.state = Read32(view, kStateOffset);
  header.generation = Read32(view, kGenerationOffset);
  header.request = Read32(view, kRequestOffset);
  header.offset = Read64(view, kOffsetOffset);
  header.capacity = Read64(view, kCapacityOffset);
  header.width = static_cast<std::int32_t>(Read32(view, kWidthOffset));
  header.height = static_cast<std::int32_t>(Read32(view, kHeightOffset));
  header.stride = static_cast<std::int32_t>(Read32(view, kStrideOffset));
  header.bytes = static_cast<std::int32_t>(Read32(view, kBytesOffset));
  header.format = Read32(view, kFormatOffset);
  header.orientation = Read32(view, kOrientationOffset);
  if (header.offset < kHeaderBytes || header.offset > view_bytes ||
      header.capacity > view_bytes - static_cast<std::size_t>(header.offset)) {
    return false;
  }
  *out = header;
  return true;
}

inline bool MetadataIsEmpty(const Header& header) {
  return header.width == 0 && header.height == 0 && header.stride == 0 &&
         header.bytes == 0 && header.format == 0 && header.orientation == 0;
}

inline void PublishMetadata(unsigned char* view, std::int32_t width,
                            std::int32_t height, std::int32_t stride,
                            std::int32_t bytes) {
  Write32(view, kWidthOffset, static_cast<std::uint32_t>(width));
  Write32(view, kHeightOffset, static_cast<std::uint32_t>(height));
  Write32(view, kStrideOffset, static_cast<std::uint32_t>(stride));
  Write32(view, kBytesOffset, static_cast<std::uint32_t>(bytes));
  Write32(view, kFormatOffset, kFormatBgra8888);
  Write32(view, kOrientationOffset, kOrientationTopDown);
}

}  // namespace lestang::pdf_render::shared_tile

#endif  // LESTANG_NATIVE_COMMON_PDF_SHARED_TILE_H
