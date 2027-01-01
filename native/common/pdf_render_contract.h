/* Portable PDF render and tile contract shared by every desktop OS.
   SPDX-License-Identifier: MIT.

   The pixel payload is packed BGRA8888, top-down, with no row padding.
   Width, height, stride and byte count travel beside the payload. A
   transport refuses a mismatch instead of resampling or truncating it. */
#ifndef LESTANG_NATIVE_COMMON_PDF_RENDER_CONTRACT_H
#define LESTANG_NATIVE_COMMON_PDF_RENDER_CONTRACT_H

#include <cmath>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <limits>

namespace lestang::pdf_render {

constexpr int kBytesPerPixel = 4;
constexpr int kMaxTileSidePx = 4096;
constexpr std::int64_t kMaxTilePixels = 5000000;
constexpr std::size_t kMaxTileTransportBytes = 32u * 1024u * 1024u;
constexpr double kMinExactScale = 0.01;
constexpr double kMaxExactScale = 100.0;
constexpr int kPdfiumBitmapBgra = 4;
constexpr int kMaxJpegSidePx = 16384;
constexpr std::int64_t kMaxJpegPixels = 64000000;
constexpr std::size_t kMaxJpegPixelBytes = 256000000u;
constexpr std::size_t kMaxJpegEncodedBytes = 64000000u;

struct RenderBudget {
  int max_side_px;
  std::int64_t max_pixels;
  std::size_t max_transport_bytes;
};

constexpr RenderBudget RawRenderBudget() {
  return RenderBudget{kMaxTileSidePx, kMaxTilePixels, kMaxTileTransportBytes};
}

constexpr RenderBudget JpegRenderBudget() {
  return RenderBudget{kMaxJpegSidePx, kMaxJpegPixels, kMaxJpegPixelBytes};
}

// Every desktop backend pins chromium/8244. The macOS archive is
// content-pinned in tools/ci/test_macos_xpc.sh. Windows and Linux receive
// the same release through pdfium_dart 0.4.6 / pdfium_flutter 0.4.5 in
// pubspec.lock. A parity claim still requires rendered-pixel evidence.
constexpr const char* kPortablePdfiumVersion = "chromium/8244";

// FPDF_LoadMemDocument takes an unsigned long size, which is 32 bit even in
// the Windows x64 ABI. One explicit portable ceiling keeps every OS at the
// same refusal instead of accepting a buffer that Windows cannot name.
constexpr std::uint64_t kMaxPortableDocumentBytes = 0xFFFFFFFFull;

enum class RenderError {
  kNone,
  kInvalidArgument,
  kInvalidScale,
  kCropAbsent,
  kTileBudget,
  kTransportBudget,
  kStrideMismatch,
  kBufferSizeMismatch,
  kPdfiumVersionMismatch,
  kLibraryUnavailable,
  kSymbolMissing,
  kDocumentLoad,
  kPasswordRefused,
  kPageAbsent,
  kPageLoad,
  kBitmapCreate,
  kBitmapLayout,
  kRenderFailed,
  kOutputWrite,
  kContextInvalid,
};

struct TileDescriptor {
  int width = 0;
  int height = 0;
  int stride = 0;
  std::size_t bytes = 0;
};

struct PageSizePoints {
  double width = 0.0;
  double height = 0.0;
};

struct CropRectPoints {
  double x = 0.0;
  double y = 0.0;
  double width = 0.0;
  double height = 0.0;
};

struct PixelCrop {
  int x = 0;
  int y = 0;
  int width = 0;
  int height = 0;
};

struct RenderMatrix {
  float a = 1.0f;
  float b = 0.0f;
  float c = 0.0f;
  float d = 1.0f;
  float e = 0.0f;
  float f = 0.0f;
};

inline bool FinitePositive(double value) {
  return std::isfinite(value) && value > 0.0;
}

inline RenderError MakeTileDescriptorWithBudget(
    int width, int height, const RenderBudget& budget, TileDescriptor* out) {
  if (out == nullptr || width < 1 || height < 1) {
    return RenderError::kInvalidArgument;
  }
  if (budget.max_side_px < 1 || budget.max_side_px > kMaxJpegSidePx ||
      budget.max_pixels < 1 || budget.max_pixels > kMaxJpegPixels ||
      budget.max_transport_bytes == 0 ||
      budget.max_transport_bytes > kMaxJpegPixelBytes ||
      width > budget.max_side_px || height > budget.max_side_px) {
    return RenderError::kTileBudget;
  }
  const std::int64_t pixels =
      static_cast<std::int64_t>(width) * static_cast<std::int64_t>(height);
  if (pixels > budget.max_pixels) return RenderError::kTileBudget;
  const std::int64_t stride =
      static_cast<std::int64_t>(width) * kBytesPerPixel;
  const std::int64_t bytes = stride * static_cast<std::int64_t>(height);
  if (stride > std::numeric_limits<int>::max() || bytes < 0) {
    return RenderError::kInvalidArgument;
  }
  if (static_cast<std::uint64_t>(bytes) > budget.max_transport_bytes) {
    return RenderError::kTransportBudget;
  }
  *out = TileDescriptor{width, height, static_cast<int>(stride),
                        static_cast<std::size_t>(bytes)};
  return RenderError::kNone;
}

inline RenderError MakeTileDescriptor(int width, int height,
                                      TileDescriptor* out) {
  return MakeTileDescriptorWithBudget(width, height, RawRenderBudget(), out);
}

inline RenderError ValidateTransportBytes(std::size_t bytes) {
  return bytes <= kMaxTileTransportBytes ? RenderError::kNone
                                         : RenderError::kTransportBudget;
}

inline RenderError ValidateTileBufferWithBudget(
    const TileDescriptor& descriptor, const void* buffer,
    std::size_t buffer_bytes, const RenderBudget& budget) {
  TileDescriptor expected{};
  const RenderError shape = MakeTileDescriptorWithBudget(
      descriptor.width, descriptor.height, budget, &expected);
  if (shape != RenderError::kNone) return shape;
  if (descriptor.stride != expected.stride) {
    return RenderError::kStrideMismatch;
  }
  if (descriptor.bytes != expected.bytes || buffer_bytes != expected.bytes) {
    return RenderError::kBufferSizeMismatch;
  }
  if (buffer == nullptr) return RenderError::kInvalidArgument;
  return buffer_bytes <= budget.max_transport_bytes
             ? RenderError::kNone
             : RenderError::kTransportBudget;
}

inline RenderError ValidateTileBuffer(const TileDescriptor& descriptor,
                                      const void* buffer,
                                      std::size_t buffer_bytes) {
  return ValidateTileBufferWithBudget(descriptor, buffer, buffer_bytes,
                                      RawRenderBudget());
}

inline bool PdfiumVersionsAlign(const char* actual, const char* expected) {
  return actual != nullptr && expected != nullptr &&
         std::strcmp(actual, expected) == 0;
}

inline int RoundToInt(double value) {
  return static_cast<int>(std::floor(value + 0.5));
}

// This is the exact grid already used by the visible-page crop route:
// the virtual page stays fractional, its allocation extent uses floor,
// and the crop origin and size round onto that same physical grid.
// No branch lowers the requested scale to make a tile fit.
inline RenderError ComputePixelCropWithBudget(
    const PageSizePoints& page, double scale, const CropRectPoints& crop,
    const RenderBudget& budget, PixelCrop* out) {
  if (out == nullptr || !FinitePositive(page.width) ||
      !FinitePositive(page.height) || !std::isfinite(crop.x) ||
      !std::isfinite(crop.y) || !FinitePositive(crop.width) ||
      !FinitePositive(crop.height) || crop.x < 0.0 || crop.y < 0.0) {
    return RenderError::kInvalidArgument;
  }
  if (!std::isfinite(scale) || scale < kMinExactScale ||
      scale > kMaxExactScale) {
    return RenderError::kInvalidScale;
  }

  double x = crop.x > page.width ? page.width : crop.x;
  double y = crop.y > page.height ? page.height : crop.y;
  double width = crop.width;
  double height = crop.height;
  if (x + width > page.width) width = page.width - x;
  if (y + height > page.height) height = page.height - y;
  if (!FinitePositive(width) || !FinitePositive(height)) {
    return RenderError::kCropAbsent;
  }

  const double virtual_width = page.width * scale;
  const double virtual_height = page.height * scale;
  if (!FinitePositive(virtual_width) || !FinitePositive(virtual_height) ||
      virtual_width > static_cast<double>(std::numeric_limits<int>::max()) ||
      virtual_height > static_cast<double>(std::numeric_limits<int>::max())) {
    return RenderError::kInvalidArgument;
  }
  const int full_width = static_cast<int>(std::floor(virtual_width));
  const int full_height = static_cast<int>(std::floor(virtual_height));
  if (full_width < 1 || full_height < 1) return RenderError::kCropAbsent;

  const double scaled_x = x * scale;
  const double scaled_y = y * scale;
  const double scaled_width = width * scale;
  const double scaled_height = height * scale;
  if (!std::isfinite(scaled_x) || !std::isfinite(scaled_y) ||
      !std::isfinite(scaled_width) || !std::isfinite(scaled_height) ||
      scaled_x > static_cast<double>(std::numeric_limits<int>::max()) ||
      scaled_y > static_cast<double>(std::numeric_limits<int>::max()) ||
      scaled_width > static_cast<double>(std::numeric_limits<int>::max()) ||
      scaled_height > static_cast<double>(std::numeric_limits<int>::max())) {
    return RenderError::kInvalidArgument;
  }

  int start_x = RoundToInt(scaled_x);
  int start_y = RoundToInt(scaled_y);
  if (start_x < 0) start_x = 0;
  if (start_y < 0) start_y = 0;
  if (start_x > full_width - 1) start_x = full_width - 1;
  if (start_y > full_height - 1) start_y = full_height - 1;
  int crop_width = RoundToInt(scaled_width);
  int crop_height = RoundToInt(scaled_height);
  if (crop_width > full_width - start_x) {
    crop_width = full_width - start_x;
  }
  if (crop_height > full_height - start_y) {
    crop_height = full_height - start_y;
  }
  if (crop_width < 1 || crop_height < 1) return RenderError::kCropAbsent;

  TileDescriptor descriptor{};
  const RenderError shape = MakeTileDescriptorWithBudget(
      crop_width, crop_height, budget, &descriptor);
  if (shape != RenderError::kNone) return shape;
  *out = PixelCrop{start_x, start_y, crop_width, crop_height};
  return RenderError::kNone;
}

inline RenderError ComputePixelCrop(const PageSizePoints& page,
                                    double scale,
                                    const CropRectPoints& crop,
                                    PixelCrop* out) {
  return ComputePixelCropWithBudget(page, scale, crop, RawRenderBudget(), out);
}

inline RenderMatrix MakeCropMatrix(double scale, const PixelCrop& crop) {
  return RenderMatrix{static_cast<float>(scale), 0.0f, 0.0f,
                      static_cast<float>(scale), static_cast<float>(-crop.x),
                      static_cast<float>(-crop.y)};
}

// Copies a PDFium BGRA surface into the packed transport contract. The
// source may have row padding and may be bottom-up; the destination never
// does. Four bytes per pixel keep B, G, R and A in that exact order.
inline RenderError CopyBgraToPackedTopDown(
    const unsigned char* source, int source_stride, int width, int height,
    bool source_top_down, unsigned char* destination,
    std::size_t destination_bytes, TileDescriptor* descriptor) {
  TileDescriptor expected{};
  const RenderError shape = MakeTileDescriptor(width, height, &expected);
  if (shape != RenderError::kNone) return shape;
  if (source == nullptr || destination == nullptr ||
      source_stride < expected.stride) {
    return RenderError::kStrideMismatch;
  }
  const RenderError valid = ValidateTileBuffer(
      expected, destination, destination_bytes);
  if (valid != RenderError::kNone) return valid;
  for (int y = 0; y < height; ++y) {
    const int source_y = source_top_down ? y : height - 1 - y;
    const unsigned char* source_row =
        source + static_cast<std::size_t>(source_y) *
                     static_cast<std::size_t>(source_stride);
    unsigned char* destination_row =
        destination + static_cast<std::size_t>(y) *
                          static_cast<std::size_t>(expected.stride);
    std::memcpy(destination_row, source_row,
                static_cast<std::size_t>(expected.stride));
  }
  if (descriptor != nullptr) *descriptor = expected;
  return RenderError::kNone;
}

}  // namespace lestang::pdf_render

#endif  // LESTANG_NATIVE_COMMON_PDF_RENDER_CONTRACT_H

