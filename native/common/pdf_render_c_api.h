/* C ABI for confined PDF workers. PDFium writes either to the synchronous
   sidecar file or to a caller-owned external buffer inside C++. The caller
   receives only validated metadata, never an unowned pixel pointer. */
#ifndef LESTANG_NATIVE_COMMON_PDF_RENDER_C_API_H
#define LESTANG_NATIVE_COMMON_PDF_RENDER_C_API_H

#if defined(_WIN32)
#define LESTANG_PDF_RENDER_C_EXPORT extern "C" __declspec(dllexport)
#else
#define LESTANG_PDF_RENDER_C_EXPORT extern "C" __attribute__((visibility("default")))
#endif

#define LESTANG_PDF_FORMAT_BGRA8888 4
#define LESTANG_PDF_ORIENTATION_TOP_DOWN 1

typedef struct LestangPdfRenderContext LestangPdfRenderContext;
typedef struct LestangPdfDocument LestangPdfDocument;

typedef struct LestangPdfTileInfo {
  int width;
  int height;
  int stride;
  int bytes;
  int format;
  int orientation;
} LestangPdfTileInfo;

typedef struct LestangPdfRenderBudgetC {
  unsigned long long max_side_px;
  unsigned long long max_pixels;
  unsigned long long max_transport_bytes;
} LestangPdfRenderBudgetC;

typedef struct LestangPdfRenderRequestC {
  double scale;
  double crop_x;            // Display points in the rotated frame.
  double crop_y;
  double crop_width;
  double crop_height;
  const char* output_path;  // UTF-8, written synchronously before success.
  int page_index;           // Zero-based.
  int rotation_quarter_turns;
  int annotations;
} LestangPdfRenderRequestC;

// The context owns one PDFium library initialization. Every open returns an
// explicit document handle; no path, password or pixel buffer is cached in a
// hidden lazy map. Disposing the context closes every remaining document
// before destroying the library.
LESTANG_PDF_RENDER_C_EXPORT LestangPdfRenderContext*
LestangPdfRenderContextCreate(const char* library_path, char* error,
                              int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT void LestangPdfRenderContextDispose(
    LestangPdfRenderContext* context);

LESTANG_PDF_RENDER_C_EXPORT LestangPdfDocument* LestangPdfDocumentOpenFile(
    LestangPdfRenderContext* context, const char* input_path,
    const char* password, char* error, int error_capacity);

// The document copies and owns these bytes. PDFium keeps using the buffer
// until close, so the caller may release its own copy as soon as open returns.
// The size ceiling is identical on every OS, including Windows x64 where
// FPDF_LoadMemDocument still takes a 32-bit unsigned long.
LESTANG_PDF_RENDER_C_EXPORT LestangPdfDocument* LestangPdfDocumentOpenMemory(
    LestangPdfRenderContext* context, const void* input_bytes,
    unsigned long long input_size, const char* password, char* error,
    int error_capacity);

// Close erases an owned memory buffer after PDFium releases it. The handle is
// invalid afterwards, including during context disposal.
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfDocumentClose(
    LestangPdfDocument* document, char* error, int error_capacity);

// Page inspection uses the same explicit document handle as rendering. Page
// indices are zero-based here; the file protocol converts its one-based page.
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfDocumentGetPageCount(
    LestangPdfDocument* document, int* out_count, char* error,
    int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfDocumentGetPageSize(
    LestangPdfDocument* document, int page_index, double* out_width,
    double* out_height, char* error, int error_capacity);

// Reads through the already open document and its existing PDFium library.
// The output is one direct worker response object, including ok=true. The
// trusted fingerprints are optional for signatures and ignored by other kinds.
// No read closes the document or destroys the shared library.
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfDocumentReadJson(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const char* input_path, const char* kind, int page, const char* query,
    const char* password, const char* const* trusted, int trusted_count,
    char* output_json,
    unsigned long long output_capacity, char* error, int error_capacity);

LESTANG_PDF_RENDER_C_EXPORT int LestangPdfRenderTile(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const LestangPdfRenderRequestC* request, LestangPdfTileInfo* out_info,
    char* error, int error_capacity);

// Shared-memory route. request->output_path must be null. PDFium writes
// directly into output_buffer; capacity may exceed, but never underrun, the
// validated tile descriptor. The caller retains ownership of the buffer.
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfRenderTileToBuffer(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const LestangPdfRenderRequestC* request, void* output_buffer,
    unsigned long long output_capacity, LestangPdfTileInfo* out_info,
    char* error, int error_capacity);

// Bounded in-memory route used by the native JPEG encoder. A null budget keeps
// the raw defaults. A custom budget must be complete and may only lower the
// hard JPEG ceilings; it can never raise them or reduce the requested scale.
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfRenderTileToBufferWithBudget(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const LestangPdfRenderRequestC* request,
    const LestangPdfRenderBudgetC* budget, void* output_buffer,
    unsigned long long output_capacity, LestangPdfTileInfo* out_info,
    char* error, int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT const char* LestangPdfRenderPortableVersion();

#endif  // LESTANG_NATIVE_COMMON_PDF_RENDER_C_API_H

