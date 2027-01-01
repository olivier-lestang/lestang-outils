/* Portable PDFium document and tile renderer shared by every desktop OS.
   SPDX-License-Identifier: MIT.

   The core keeps the requested scale as a double through crop geometry. The
   public PDFium matrix itself uses float, as required by FS_MATRIX. PDFium
   renders directly into a packed BGRA8888 top-down external buffer; no OS
   adapter and no Dart code transforms the pixels. */
#ifndef LESTANG_NATIVE_COMMON_PDF_RENDER_CORE_H
#define LESTANG_NATIVE_COMMON_PDF_RENDER_CORE_H

#include "pdf_render_contract.h"
#include "pdf_render_platform.h"

#include <string>
#include <utility>
#include <vector>

#ifndef LESTANG_PDFIUM_CALL
// The public PDFium header defines STDCALL as __stdcall only for a Windows
// build exporting FPDFSDK_EXPORTS. Consumers of the pinned binaries therefore
// use the default cdecl convention on every OS.
#define LESTANG_PDFIUM_CALL
#endif

namespace lestang::pdf_render {

struct PdfiumMatrixF {
  float a;
  float b;
  float c;
  float d;
  float e;
  float f;
};

struct PdfiumRectF {
  float left;
  float top;
  float right;
  float bottom;
};

struct PdfiumApi {
  void (LESTANG_PDFIUM_CALL* init_library)();
  void (LESTANG_PDFIUM_CALL* destroy_library)();
  void* (LESTANG_PDFIUM_CALL* load_document)(const char*, const char*);
  void* (LESTANG_PDFIUM_CALL* load_memory_document)(const void*, unsigned long,
                                                     const char*);
  unsigned long (LESTANG_PDFIUM_CALL* get_last_error)();
  int (LESTANG_PDFIUM_CALL* get_page_count)(void*);
  void* (LESTANG_PDFIUM_CALL* load_page)(void*, int);
  float (LESTANG_PDFIUM_CALL* get_page_width)(void*);
  float (LESTANG_PDFIUM_CALL* get_page_height)(void*);
  void* (LESTANG_PDFIUM_CALL* bitmap_create_ex)(int, int, int, void*, int);
  void (LESTANG_PDFIUM_CALL* bitmap_fill_rect)(void*, int, int, int, int,
                                                unsigned long);
  void* (LESTANG_PDFIUM_CALL* bitmap_buffer)(void*);
  int (LESTANG_PDFIUM_CALL* bitmap_stride)(void*);
  void (LESTANG_PDFIUM_CALL* render_page_bitmap_with_matrix)(
      void*, void*, const PdfiumMatrixF*, const PdfiumRectF*, int);
  void (LESTANG_PDFIUM_CALL* close_page)(void*);
  void (LESTANG_PDFIUM_CALL* close_document)(void*);
  void (LESTANG_PDFIUM_CALL* bitmap_destroy)(void*);
};

struct RenderRequest {
  int page_index = 0;  // Zero-based, like FPDF_LoadPage.
  double scale = 1.0;
  // Additional clockwise quarter turns in the display frame. Any integer is
  // normalized into 0...3; the crop is already expressed in this rotated frame.
  int rotation_quarter_turns = 0;
  CropRectPoints crop{};
  bool annotations = false;
  RenderBudget budget = RawRenderBudget();
};

struct RenderResult {
  TileDescriptor descriptor{};
  std::vector<unsigned char> pixels;
  PageSizePoints page_size{};
  PageSizePoints display_size{};
  PixelCrop pixel_crop{};
  RenderMatrix matrix{};
};

inline int NormalizeQuarterTurns(int rotation) {
  const int normalized = rotation % 4;
  return normalized < 0 ? normalized + 4 : normalized;
}

inline PageSizePoints DisplayPageSize(const PageSizePoints& page,
                                      int rotation_quarter_turns) {
  return (NormalizeQuarterTurns(rotation_quarter_turns) & 1) == 0
             ? page
             : PageSizePoints{page.height, page.width};
}

// PDFium owns the native page rotation and the PDF-to-display y inversion,
// then composes this matrix after its native page/display matrix. This is a
// forward map from unrotated display points to the rotated, scaled bitmap,
// followed by subtraction of the integer physical crop origin:
//   0: ( x,         y)
//   1: ( H-y,       x)  clockwise
//   2: ( W-x,       H-y)
//   3: ( y,         W-x)  counter-clockwise
// W and H are the native display dimensions returned by PDFium.
inline RenderMatrix MakeRenderMatrix(const PageSizePoints& page, double scale,
                                     int rotation_quarter_turns,
                                     const PixelCrop& crop) {
  const double s = scale;
  const double w = page.width;
  const double h = page.height;
  const double x = crop.x;
  const double y = crop.y;
  switch (NormalizeQuarterTurns(rotation_quarter_turns)) {
    case 1:
      return RenderMatrix{0.0f, static_cast<float>(s),
                          static_cast<float>(-s), 0.0f,
                          static_cast<float>(s * h - x),
                          static_cast<float>(-y)};
    case 2:
      return RenderMatrix{static_cast<float>(-s), 0.0f, 0.0f,
                          static_cast<float>(-s),
                          static_cast<float>(s * w - x),
                          static_cast<float>(s * h - y)};
    case 3:
      return RenderMatrix{0.0f, static_cast<float>(-s),
                          static_cast<float>(s), 0.0f,
                          static_cast<float>(-x),
                          static_cast<float>(s * w - y)};
    default:
      return MakeCropMatrix(scale, crop);
  }
}

inline const char* RenderErrorName(RenderError error) {
  switch (error) {
    case RenderError::kNone: return "none";
    case RenderError::kInvalidArgument: return "invalid_argument";
    case RenderError::kInvalidScale: return "invalid_scale";
    case RenderError::kCropAbsent: return "crop_absent";
    case RenderError::kTileBudget: return "tile_budget";
    case RenderError::kTransportBudget: return "transport_budget";
    case RenderError::kStrideMismatch: return "stride_mismatch";
    case RenderError::kBufferSizeMismatch: return "buffer_size_mismatch";
    case RenderError::kPdfiumVersionMismatch: return "pdfium_version_mismatch";
    case RenderError::kLibraryUnavailable: return "library_unavailable";
    case RenderError::kSymbolMissing: return "symbol_missing";
    case RenderError::kDocumentLoad: return "document_load";
    case RenderError::kPasswordRefused: return "password_refused";
    case RenderError::kPageAbsent: return "page_absent";
    case RenderError::kPageLoad: return "page_load";
    case RenderError::kBitmapCreate: return "bitmap_create";
    case RenderError::kBitmapLayout: return "bitmap_layout";
    case RenderError::kRenderFailed: return "render_failed";
    case RenderError::kOutputWrite: return "output_write";
    case RenderError::kContextInvalid: return "context_invalid";
  }
  return "unknown";
}

class PdfiumCore {
 public:
  PdfiumCore() = default;
  ~PdfiumCore() { Close(); }

  PdfiumCore(const PdfiumCore&) = delete;
  PdfiumCore& operator=(const PdfiumCore&) = delete;

  bool Open(const std::string& library_path, std::string* error) {
    Close();
    std::string load_error;
    if (!OpenPlatformLibrary(library_path, &library_, &load_error)) {
      last_error_ = load_error;
      if (error != nullptr) *error = last_error_;
      return false;
    }
    struct Entry {
      const char* name;
      void** target;
    };
    Entry entries[] = {
        {"FPDF_InitLibrary", reinterpret_cast<void**>(&api_.init_library)},
        {"FPDF_DestroyLibrary", reinterpret_cast<void**>(&api_.destroy_library)},
        {"FPDF_LoadDocument", reinterpret_cast<void**>(&api_.load_document)},
        {"FPDF_LoadMemDocument",
         reinterpret_cast<void**>(&api_.load_memory_document)},
        {"FPDF_GetLastError", reinterpret_cast<void**>(&api_.get_last_error)},
        {"FPDF_GetPageCount", reinterpret_cast<void**>(&api_.get_page_count)},
        {"FPDF_LoadPage", reinterpret_cast<void**>(&api_.load_page)},
        {"FPDF_GetPageWidthF", reinterpret_cast<void**>(&api_.get_page_width)},
        {"FPDF_GetPageHeightF", reinterpret_cast<void**>(&api_.get_page_height)},
        {"FPDFBitmap_CreateEx", reinterpret_cast<void**>(&api_.bitmap_create_ex)},
        {"FPDFBitmap_FillRect", reinterpret_cast<void**>(&api_.bitmap_fill_rect)},
        {"FPDFBitmap_GetBuffer", reinterpret_cast<void**>(&api_.bitmap_buffer)},
        {"FPDFBitmap_GetStride", reinterpret_cast<void**>(&api_.bitmap_stride)},
        {"FPDF_RenderPageBitmapWithMatrix",
         reinterpret_cast<void**>(&api_.render_page_bitmap_with_matrix)},
        {"FPDF_ClosePage", reinterpret_cast<void**>(&api_.close_page)},
        {"FPDF_CloseDocument", reinterpret_cast<void**>(&api_.close_document)},
        {"FPDFBitmap_Destroy", reinterpret_cast<void**>(&api_.bitmap_destroy)},
    };
    for (const Entry& entry : entries) {
      *entry.target = ResolvePlatformSymbol(library_, entry.name);
      if (*entry.target == nullptr) {
        last_error_ = std::string("missing PDFium symbol: ") + entry.name;
        if (error != nullptr) *error = last_error_;
        Close();
        return false;
      }
    }
    api_.init_library();
    initialized_ = true;
    last_error_.clear();
    return true;
  }

  void Close() {
    if (initialized_) {
      api_.destroy_library();
      initialized_ = false;
    }
    if (library_ != nullptr) {
      ClosePlatformLibrary(library_);
      library_ = nullptr;
    }
    api_ = PdfiumApi{};
  }

  bool is_open() const { return initialized_ && library_ != nullptr; }
  // The existing-document read adapter resolves its larger PDFium surface from
  // this same owned handle. It never initializes or destroys the library.
  void* library_handle() const { return library_; }
  const std::string& last_error() const { return last_error_; }
  const char* pinned_version() const { return kPortablePdfiumVersion; }

  RenderError OpenDocument(const std::string& path,
                           const std::string& password, void** document) {
    if (document == nullptr) return Fail(RenderError::kInvalidArgument,
                                         "null document output");
    *document = nullptr;
    if (!is_open()) return Fail(RenderError::kContextInvalid,
                                "the PDFium core is not open");
    if (path.empty()) return Fail(RenderError::kInvalidArgument,
                                  "empty document path");
    void* opened = api_.load_document(
        path.c_str(), password.empty() ? nullptr : password.c_str());
    if (opened == nullptr) {
      const unsigned long code = api_.get_last_error();
      if (code == 4) {
        return Fail(RenderError::kPasswordRefused,
                    "PDFium refused the document password");
      }
      return Fail(RenderError::kDocumentLoad,
                  "PDFium could not load the document, error " +
                      std::to_string(code));
    }
    *document = opened;
    return RenderError::kNone;
  }

  // PDFium does not copy this buffer. The C ABI document owns the bytes and
  // keeps them unchanged until after FPDF_CloseDocument.
  RenderError OpenDocumentMemory(const void* bytes, std::size_t size,
                                 const std::string& password,
                                 void** document) {
    if (document == nullptr) return Fail(RenderError::kInvalidArgument,
                                         "null document output");
    *document = nullptr;
    if (!is_open()) return Fail(RenderError::kContextInvalid,
                                "the PDFium core is not open");
    if (bytes == nullptr || size == 0 ||
        size > kMaxPortableDocumentBytes ||
        size > std::numeric_limits<unsigned long>::max()) {
      return Fail(RenderError::kInvalidArgument,
                  "the in-memory document size is refused");
    }
    void* opened = api_.load_memory_document(
        bytes, static_cast<unsigned long>(size),
        password.empty() ? nullptr : password.c_str());
    if (opened == nullptr) {
      const unsigned long code = api_.get_last_error();
      if (code == 4) {
        return Fail(RenderError::kPasswordRefused,
                    "PDFium refused the document password");
      }
      return Fail(RenderError::kDocumentLoad,
                  "PDFium could not load the memory document, error " +
                      std::to_string(code));
    }
    *document = opened;
    return RenderError::kNone;
  }

  RenderError CloseDocument(void* document) {
    if (document == nullptr) return RenderError::kInvalidArgument;
    if (!is_open()) return RenderError::kContextInvalid;
    api_.close_document(document);
    return RenderError::kNone;
  }

  RenderError GetPageCount(void* document, int* page_count) {
    if (page_count == nullptr) {
      return Fail(RenderError::kInvalidArgument, "null page count output");
    }
    *page_count = 0;
    if (!is_open() || document == nullptr) {
      return Fail(RenderError::kContextInvalid, "invalid document context");
    }
    const int count = api_.get_page_count(document);
    if (count < 0) {
      return Fail(RenderError::kDocumentLoad,
                  "PDFium returned a negative page count");
    }
    *page_count = count;
    return RenderError::kNone;
  }

  RenderError GetPageSize(void* document, int page_index,
                          PageSizePoints* page_size) {
    if (page_size == nullptr) {
      return Fail(RenderError::kInvalidArgument, "null page size output");
    }
    *page_size = PageSizePoints{};
    if (!is_open() || document == nullptr) {
      return Fail(RenderError::kContextInvalid, "invalid document context");
    }
    int count = 0;
    const RenderError counted = GetPageCount(document, &count);
    if (counted != RenderError::kNone) return counted;
    if (page_index < 0 || page_index >= count) {
      return Fail(RenderError::kPageAbsent, "the requested page is absent");
    }
    void* page = api_.load_page(document, page_index);
    if (page == nullptr) {
      return Fail(RenderError::kPageLoad, "PDFium could not load the page");
    }
    struct PageGuard {
      const PdfiumApi& api;
      void* page;
      ~PageGuard() { api.close_page(page); }
    } page_guard{api_, page};
    const float width = api_.get_page_width(page);
    const float height = api_.get_page_height(page);
    if (!FinitePositive(width) || !FinitePositive(height)) {
      return Fail(RenderError::kPageLoad, "invalid PDFium page dimensions");
    }
    *page_size = PageSizePoints{width, height};
    return RenderError::kNone;
  }

  // A non-null external buffer removes the owning-vector allocation. PDFium
  // still writes the same packed top-down BGRA descriptor on either route.
  RenderError RenderTile(void* document, const RenderRequest& request,
                         RenderResult* result,
                         unsigned char* external_buffer = nullptr,
                         std::size_t external_capacity = 0) {
    if (result == nullptr) {
      return Fail(RenderError::kInvalidArgument, "null render result");
    }
    *result = RenderResult{};
    if (!is_open() || document == nullptr) {
      return Fail(RenderError::kContextInvalid, "invalid document context");
    }
    if (request.page_index < 0) {
      return Fail(RenderError::kPageAbsent, "negative page index");
    }
    const int pages = api_.get_page_count(document);
    if (pages < 1 || request.page_index >= pages) {
      return Fail(RenderError::kPageAbsent, "the requested page is absent");
    }

    struct PageGuard {
      const PdfiumApi& api;
      void* page;
      ~PageGuard() {
        if (page != nullptr) api.close_page(page);
      }
    };
    struct BitmapGuard {
      const PdfiumApi& api;
      void* bitmap;
      ~BitmapGuard() {
        if (bitmap != nullptr) api.bitmap_destroy(bitmap);
      }
    };

    void* page = api_.load_page(document, request.page_index);
    if (page == nullptr) {
      return Fail(RenderError::kPageLoad, "PDFium could not load the page");
    }
    PageGuard page_guard{api_, page};
    const float width = api_.get_page_width(page);
    const float height = api_.get_page_height(page);
    if (!FinitePositive(width) || !FinitePositive(height)) {
      return Fail(RenderError::kPageLoad, "invalid PDFium page dimensions");
    }
    result->page_size = PageSizePoints{width, height};
    result->display_size = DisplayPageSize(result->page_size,
                                           request.rotation_quarter_turns);
    const RenderError crop_error = ComputePixelCropWithBudget(
        result->display_size, request.scale, request.crop, request.budget,
        &result->pixel_crop);
    if (crop_error != RenderError::kNone) {
      return Fail(crop_error, "the requested crop is refused");
    }
    const RenderError shape = MakeTileDescriptorWithBudget(
        result->pixel_crop.width, result->pixel_crop.height, request.budget,
        &result->descriptor);
    if (shape != RenderError::kNone) {
      return Fail(shape, "the requested tile exceeds the portable budget");
    }
    result->matrix = MakeRenderMatrix(result->page_size, request.scale,
                                      request.rotation_quarter_turns,
                                      result->pixel_crop);
    unsigned char* pixels = external_buffer;
    if (pixels == nullptr) {
      result->pixels.resize(result->descriptor.bytes);
      pixels = result->pixels.data();
    } else if (external_capacity < result->descriptor.bytes) {
      return Fail(RenderError::kBufferSizeMismatch,
                  "the external tile buffer is too small");
    }

    // PDFium stores the topmost scan line first. A positive packed stride thus
    // makes the external buffer exactly the portable top-down transport.
    void* bitmap = api_.bitmap_create_ex(
        result->descriptor.width, result->descriptor.height,
        kPdfiumBitmapBgra, pixels, result->descriptor.stride);
    if (bitmap == nullptr) {
      return Fail(RenderError::kBitmapCreate,
                  "PDFium could not create the external BGRA bitmap");
    }
    BitmapGuard bitmap_guard{api_, bitmap};
    api_.bitmap_fill_rect(bitmap, 0, 0, result->descriptor.width,
                          result->descriptor.height, 0xFFFFFFFFul);
    const PdfiumMatrixF matrix{
        result->matrix.a, result->matrix.b, result->matrix.c,
        result->matrix.d, result->matrix.e, result->matrix.f};
    // PDFium clips in device coordinates. Its own matrix-rendering tests
    // pass the destination rectangle explicitly; the matrix keeps the crop
    // origin and this rectangle keeps the exact tile extent.
    const PdfiumRectF clipping{
        0.0f, 0.0f, static_cast<float>(result->descriptor.width),
        static_cast<float>(result->descriptor.height)};
    api_.render_page_bitmap_with_matrix(bitmap, page, &matrix, &clipping,
                                        request.annotations ? 1 : 0);
    const void* buffer = api_.bitmap_buffer(bitmap);
    const int stride = api_.bitmap_stride(bitmap);
    if (buffer != pixels || stride != result->descriptor.stride) {
      return Fail(RenderError::kBitmapLayout,
                  "PDFium changed the packed BGRA buffer layout");
    }
    const RenderError valid = ValidateTileBufferWithBudget(
        result->descriptor, pixels, result->descriptor.bytes, request.budget);
    if (valid != RenderError::kNone) {
      return Fail(valid, "the rendered tile violates the transport contract");
    }
    return RenderError::kNone;
  }

 private:
  RenderError Fail(RenderError error, const std::string& detail) {
    last_error_ = detail;
    return error;
  }

  PdfiumApi api_{};
  void* library_ = nullptr;
  bool initialized_ = false;
  std::string last_error_;
};

}  // namespace lestang::pdf_render

#endif  // LESTANG_NATIVE_COMMON_PDF_RENDER_CORE_H


