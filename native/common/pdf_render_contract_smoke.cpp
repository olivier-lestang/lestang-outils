/* Cross-platform parity smoke for the portable PDF render contract.
   SPDX-License-Identifier: MIT. */
#include "pdf_render_contract.h"

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstdio>
#include <cstring>
#include <vector>

namespace {

using lestang::pdf_render::CopyBgraToPackedTopDown;
using lestang::pdf_render::CropRectPoints;
using lestang::pdf_render::MakeCropMatrix;
using lestang::pdf_render::MakeTileDescriptor;
using lestang::pdf_render::PageSizePoints;
using lestang::pdf_render::PixelCrop;
using lestang::pdf_render::RenderError;
using lestang::pdf_render::TileDescriptor;
using lestang::pdf_render::ValidateTileBuffer;
using lestang::pdf_render::ValidateTransportBytes;

bool Pin(const char* name, bool condition) {
  std::printf("%s %s\n", condition ? "OK" : "NOT OK", name);
  return condition;
}

bool TestDescriptorAndBuffer() {
  TileDescriptor tile{};
  bool ok = Pin("packed 2x2 descriptor",
                MakeTileDescriptor(2, 2, &tile) == RenderError::kNone &&
                    tile.width == 2 && tile.height == 2 && tile.stride == 8 &&
                    tile.bytes == 16);
  const unsigned char pixels[16] = {0};
  ok = Pin("exact buffer accepted",
           ValidateTileBuffer(tile, pixels, sizeof(pixels)) ==
               RenderError::kNone) &&
       ok;
  ok = Pin("truncated buffer refused",
           ValidateTileBuffer(tile, pixels, sizeof(pixels) - 1) ==
               RenderError::kBufferSizeMismatch) &&
       ok;
  ok = Pin("trailing buffer refused",
           ValidateTileBuffer(tile, pixels, sizeof(pixels) + 1) ==
               RenderError::kBufferSizeMismatch) &&
       ok;
  TileDescriptor padded = tile;
  padded.stride = 12;
  padded.bytes = 24;
  ok = Pin("padded transport stride refused",
           ValidateTileBuffer(padded, pixels, sizeof(pixels)) ==
               RenderError::kStrideMismatch) &&
       ok;
  ok = Pin("null buffer refused",
           ValidateTileBuffer(tile, nullptr, sizeof(pixels)) ==
               RenderError::kInvalidArgument) &&
       ok;
  ok = Pin("zero width refused",
           MakeTileDescriptor(0, 2, &tile) ==
               RenderError::kInvalidArgument) &&
       ok;
  ok = Pin("side ceiling refused",
           MakeTileDescriptor(4097, 1, &tile) == RenderError::kTileBudget) &&
       ok;
  ok = Pin("pixel ceiling refused",
           MakeTileDescriptor(4096, 1221, &tile) ==
               RenderError::kTileBudget) &&
       ok;
  ok = Pin("transport ceiling accepted",
           ValidateTransportBytes(32u * 1024u * 1024u) ==
               RenderError::kNone) &&
       ok;
  ok = Pin("transport overflow refused",
           ValidateTransportBytes(32u * 1024u * 1024u + 1u) ==
               RenderError::kTransportBudget) &&
       ok;
  return ok;
}

bool TestFractionalCropsAndScale() {
  const PageSizePoints page{100.0, 80.0};
  PixelCrop crop{};
  bool ok = Pin("fractional crop grid",
                lestang::pdf_render::ComputePixelCrop(
                    page, 1.5, CropRectPoints{10.25, 20.25, 30.5, 20.5},
                    &crop) == RenderError::kNone &&
                    crop.x == 15 && crop.y == 30 && crop.width == 46 &&
                    crop.height == 31);
  ok = Pin("right and bottom remainders clamp",
           lestang::pdf_render::ComputePixelCrop(
               page, 1.5, CropRectPoints{90.0, 70.0, 20.0, 20.0}, &crop) ==
                   RenderError::kNone &&
               crop.x == 135 && crop.y == 105 && crop.width == 15 &&
               crop.height == 15) &&
       ok;
  ok = Pin("subpixel crop refused",
           lestang::pdf_render::ComputePixelCrop(
               page, 1.0, CropRectPoints{1.0, 1.0, 0.1, 0.1}, &crop) ==
               RenderError::kCropAbsent) &&
       ok;
  ok = Pin("zero scale refused",
           lestang::pdf_render::ComputePixelCrop(
               page, 0.0, CropRectPoints{0.0, 0.0, 10.0, 10.0}, &crop) ==
               RenderError::kInvalidScale) &&
       ok;
  ok = Pin("NaN scale refused",
           lestang::pdf_render::ComputePixelCrop(
               page, std::nan(""), CropRectPoints{0.0, 0.0, 10.0, 10.0},
               &crop) == RenderError::kInvalidScale) &&
       ok;
  ok = Pin("oversized scale is not reduced",
           lestang::pdf_render::ComputePixelCrop(
               PageSizePoints{10000.0, 10000.0}, 100.0,
               CropRectPoints{0.0, 0.0, 10000.0, 10000.0}, &crop) ==
               RenderError::kTileBudget) &&
       ok;
  const auto matrix = MakeCropMatrix(1.25, PixelCrop{7, 11, 20, 30});
  ok = Pin("matrix keeps scale and integer origin",
           matrix.a == 1.25f && matrix.d == 1.25f && matrix.b == 0.0f &&
               matrix.c == 0.0f && matrix.e == -7.0f && matrix.f == -11.0f) &&
       ok;
  return ok;
}

bool TestByteOrderOrientationAndVersions() {
  // Two pixels per row, four bytes each, plus four padding bytes per
  // source row. The source is bottom-up: row zero is the visual bottom.
  const unsigned char source[24] = {
      30, 31, 32, 33, 40, 41, 42, 43, 99, 99, 99, 99,
      10, 11, 12, 13, 20, 21, 22, 23, 88, 88, 88, 88,
  };
  const unsigned char expected[16] = {
      10, 11, 12, 13, 20, 21, 22, 23,
      30, 31, 32, 33, 40, 41, 42, 43,
  };
  std::vector<unsigned char> destination(16, 0);
  TileDescriptor tile{};
  bool ok = Pin("bottom-up padded BGRA becomes packed top-down",
                CopyBgraToPackedTopDown(source, 12, 2, 2, false,
                                        destination.data(), destination.size(),
                                        &tile) == RenderError::kNone &&
                    tile.stride == 8 && tile.bytes == 16 &&
                    std::memcmp(destination.data(), expected, 16) == 0);
  std::fill(destination.begin(), destination.end(),
            static_cast<unsigned char>(0));
  ok = Pin("top-down source keeps row order",
           CopyBgraToPackedTopDown(source + 12, 12, 2, 1, true,
                                   destination.data(), 8, &tile) ==
                   RenderError::kNone &&
               std::memcmp(destination.data(), expected, 8) == 0) &&
       ok;
  ok = Pin("source padding cannot truncate a row",
           CopyBgraToPackedTopDown(source, 7, 2, 2, false,
                                   destination.data(), destination.size(),
                                   &tile) == RenderError::kStrideMismatch) &&
       ok;
  ok = Pin("identical PDFium versions align",
           lestang::pdf_render::PdfiumVersionsAlign("chromium/8244",
                                                     "chromium/8244")) &&
       ok;
  ok = Pin("different PDFium versions refuse parity",
           !lestang::pdf_render::PdfiumVersionsAlign("chromium/8244",
                                                      "chromium/9999")) &&
       ok;
  ok = Pin("missing PDFium version refuses parity",
           !lestang::pdf_render::PdfiumVersionsAlign(nullptr,
                                                      "chromium/8244")) &&
       ok;
  return ok;
}

}  // namespace

int main() {
  // Run every group even after a failure: one red pin must not hide the
  // diagnostics of the other portable contracts.
  const bool descriptors = TestDescriptorAndBuffer();
  const bool crops = TestFractionalCropsAndScale();
  const bool bytes = TestByteOrderOrientationAndVersions();
  const bool ok = descriptors && crops && bytes;
  std::printf("%s pdf_render_contract_smoke\n", ok ? "OK" : "NOT OK");
  return ok ? 0 : 1;
}
