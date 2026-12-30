/* C ABI for the confined Dart worker. Pixel bytes go from PDFium to the
   output file inside C++; Dart receives only the validated descriptor. */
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

typedef struct LestangPdfTileInfo {
  int width;
  int height;
  int stride;
  int bytes;
  int format;
  int orientation;
} LestangPdfTileInfo;

typedef struct LestangPdfRenderRequestC {
  const char* input_path;   // UTF-8.
  const char* output_path;  // UTF-8, written synchronously before success.
  int page_index;           // Zero-based.
  double scale;
  int rotation_quarter_turns;
  double crop_x;            // Display points in the rotated frame.
  double crop_y;
  double crop_width;
  double crop_height;
  int annotations;
  const char* password;     // UTF-8, null or empty for no password.
} LestangPdfRenderRequestC;

// The context owns one PDFium library initialization and a document cache.
// The cache keeps the existing worker behavior: repeated tiles of one open
// document do not reopen the file. Disposing the context closes every document
// before destroying the library.
LESTANG_PDF_RENDER_C_EXPORT LestangPdfRenderContext*
LestangPdfRenderContextCreate(const char* library_path, char* error,
                              int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT void LestangPdfRenderContextDispose(
    LestangPdfRenderContext* context);
LESTANG_PDF_RENDER_C_EXPORT int LestangPdfRenderTile(
    LestangPdfRenderContext* context,
    const LestangPdfRenderRequestC* request, LestangPdfTileInfo* out_info,
    char* error, int error_capacity);
LESTANG_PDF_RENDER_C_EXPORT const char* LestangPdfRenderPortableVersion();

#endif  // LESTANG_NATIVE_COMMON_PDF_RENDER_C_API_H
