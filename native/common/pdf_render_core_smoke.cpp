/* Portable geometry, rotation and C ABI smoke. No PDFium binary is needed. */
#include "pdf_render_c_api.h"
#include "pdf_render_core.h"

#include <cmath>
#include <cstddef>
#include <cstdio>
#include <cstring>
#include <string>

namespace {

using lestang::pdf_render::DisplayPageSize;
using lestang::pdf_render::MakeRenderMatrix;
using lestang::pdf_render::NormalizeQuarterTurns;
using lestang::pdf_render::PageSizePoints;
using lestang::pdf_render::PixelCrop;
using lestang::pdf_render::RenderError;
using lestang::pdf_render::RenderMatrix;

bool Pin(const char* name, bool condition) {
  std::printf("%s %s\n", condition ? "OK" : "NOT OK", name);
  return condition;
}

bool Near(float actual, float expected) {
  return std::fabs(actual - expected) < 0.0001f;
}

bool MatrixIs(const RenderMatrix& matrix, float a, float b, float c, float d,
              float e, float f) {
  return Near(matrix.a, a) && Near(matrix.b, b) && Near(matrix.c, c) &&
         Near(matrix.d, d) && Near(matrix.e, e) && Near(matrix.f, f);
}

bool MapsTo(const RenderMatrix& matrix, float x, float y,
            float expected_x, float expected_y) {
  return Near(matrix.a * x + matrix.c * y + matrix.e, expected_x) &&
         Near(matrix.b * x + matrix.d * y + matrix.f, expected_y);
}

bool TestRotationGeometry() {
  bool ok = Pin("quarter turns normalize in both directions",
                NormalizeQuarterTurns(0) == 0 &&
                    NormalizeQuarterTurns(5) == 1 &&
                    NormalizeQuarterTurns(-1) == 3 &&
                    NormalizeQuarterTurns(-8) == 0);
  const PageSizePoints page{200.0, 100.0};
  const PageSizePoints odd = DisplayPageSize(page, 1);
  const PageSizePoints even = DisplayPageSize(page, -2);
  ok = Pin("odd turns swap the display axes",
           odd.width == 100.0 && odd.height == 200.0 &&
               even.width == 200.0 && even.height == 100.0) &&
       ok;
  const PixelCrop crop{7, 11, 20, 30};
  ok = Pin("rotation zero keeps the exact crop matrix",
           MatrixIs(MakeRenderMatrix(page, 1.25, 0, crop), 1.25f, 0.0f,
                    0.0f, 1.25f, -7.0f, -11.0f)) &&
       ok;
  ok = Pin("rotation one maps clockwise display coordinates",
           MatrixIs(MakeRenderMatrix(page, 1.25, 1, crop), 0.0f, 1.25f,
                    -1.25f, 0.0f, 118.0f, -11.0f)) &&
       ok;
  const RenderMatrix clockwise = MakeRenderMatrix(page, 1.0, 1, PixelCrop{});
  ok = Pin("rotation one maps quadrant centers clockwise",
           MapsTo(clockwise, 50.0f, 75.0f, 25.0f, 50.0f) &&
               MapsTo(clockwise, 50.0f, 25.0f, 75.0f, 50.0f) &&
               MapsTo(clockwise, 150.0f, 75.0f, 25.0f, 150.0f) &&
               MapsTo(clockwise, 150.0f, 25.0f, 75.0f, 150.0f)) &&
       ok;
  ok = Pin("rotation two maps opposite display coordinates",
           MatrixIs(MakeRenderMatrix(page, 1.25, 2, crop), -1.25f, 0.0f,
                    0.0f, -1.25f, 243.0f, 114.0f)) &&
       ok;
  ok = Pin("rotation three maps counter-clockwise coordinates",
           MatrixIs(MakeRenderMatrix(page, 1.25, 3, crop), 0.0f, -1.25f,
                    1.25f, 0.0f, -7.0f, 239.0f)) &&
       ok;
  const RenderMatrix counter_clockwise =
      MakeRenderMatrix(page, 1.0, 3, PixelCrop{});
  ok = Pin("rotation three maps quadrant centers counter-clockwise",
           MapsTo(counter_clockwise, 150.0f, 25.0f, 25.0f, 50.0f) &&
               MapsTo(counter_clockwise, 150.0f, 75.0f, 75.0f, 50.0f) &&
               MapsTo(counter_clockwise, 50.0f, 25.0f, 25.0f, 150.0f) &&
               MapsTo(counter_clockwise, 50.0f, 75.0f, 75.0f, 150.0f)) &&
       ok;
  ok = Pin("normalization also applies to the matrix",
           MatrixIs(MakeRenderMatrix(page, 1.25, 5, crop),
                    MakeRenderMatrix(page, 1.25, 1, crop).a,
                    MakeRenderMatrix(page, 1.25, 1, crop).b,
                    MakeRenderMatrix(page, 1.25, 1, crop).c,
                    MakeRenderMatrix(page, 1.25, 1, crop).d,
                    MakeRenderMatrix(page, 1.25, 1, crop).e,
                    MakeRenderMatrix(page, 1.25, 1, crop).f)) &&
       ok;
  return ok;
}

bool TestErrorAndAbiContracts() {
  bool ok = Pin("every render error has a stable name",
                std::strcmp(lestang::pdf_render::RenderErrorName(
                                RenderError::kPasswordRefused),
                            "password_refused") == 0 &&
                    std::strcmp(lestang::pdf_render::RenderErrorName(
                                    RenderError::kBitmapLayout),
                                "bitmap_layout") == 0);
  ok = Pin("the C tile descriptor has six packed 32-bit fields",
           sizeof(LestangPdfTileInfo) == 24) &&
       ok;
  ok = Pin("the 64-bit C request layout matches the Dart ABI",
           sizeof(void*) != 8 ||
               (sizeof(LestangPdfRenderRequestC) == 64 &&
                offsetof(LestangPdfRenderRequestC, output_path) == 40 &&
                offsetof(LestangPdfRenderRequestC, page_index) == 48 &&
                offsetof(LestangPdfRenderRequestC,
                         rotation_quarter_turns) == 52 &&
                offsetof(LestangPdfRenderRequestC, annotations) == 56)) &&
       ok;
  ok = Pin("the C ABI reports the pinned portable version",
           std::strcmp(LestangPdfRenderPortableVersion(),
                       lestang::pdf_render::kPortablePdfiumVersion) == 0) &&
       ok;
  char error[256] = {0};
  const int refused = LestangPdfRenderTile(nullptr, nullptr, nullptr, nullptr,
                                           error,
                                           static_cast<int>(sizeof(error)));
  ok = Pin("a null C context is an honest refusal",
           refused == static_cast<int>(RenderError::kInvalidArgument) &&
               error[0] != '\0') &&
       ok;
  std::memset(error, 0, sizeof(error));
  const unsigned char byte = 0;
  ok = Pin("file and memory opens refuse a null context explicitly",
           LestangPdfDocumentOpenFile(nullptr, "missing.pdf", nullptr, error,
                                      static_cast<int>(sizeof(error))) ==
                   nullptr &&
               error[0] != '\0' &&
               LestangPdfDocumentOpenMemory(nullptr, &byte, 1, nullptr, error,
                                            static_cast<int>(sizeof(error))) ==
                   nullptr) &&
       ok;
#if defined(_WIN32)
  const char* missing = "lestang-definitely-missing-pdfium.dll";
#else
  const char* missing = "/lestang-definitely-missing-pdfium/library.so";
#endif
  std::memset(error, 0, sizeof(error));
  LestangPdfRenderContext* context =
      LestangPdfRenderContextCreate(missing, error,
                                    static_cast<int>(sizeof(error)));
  ok = Pin("a missing PDFium library never falls back silently",
           context == nullptr && error[0] != '\0') &&
       ok;
  LestangPdfRenderContextDispose(context);
  return ok;
}

}  // namespace

int main() {
  const bool geometry = TestRotationGeometry();
  const bool abi = TestErrorAndAbiContracts();
  const bool ok = geometry && abi;
  std::printf("%s pdf_render_core_smoke\n", ok ? "OK" : "NOT OK");
  return ok ? 0 : 1;
}

