/* Render handler implementation for PDF page rendering.
   SPDX-License-Identifier: MIT. */
#include "render_handler.h"

#include <cstring>
#include <string>
#include <vector>

#if defined(__APPLE__)
#include <dlfcn.h>
#include "../image_convert/image_convert.h"
#endif

#include "../pdf_crypt/pdf_crypt_native.h"
#include "../common/worker_measurement.h"

namespace lestang {
namespace worker {

int RenderPdfPageToBitmap(const std::string& input_path,
                          const std::string& output_path,
                          const RenderJobParams& render_params,
                          JobResult* outcome);

std::string EscapeProbeJson(const std::string& value) {
  std::string escaped;
  for (char c : value) {
    if (c == '"' || c == '\\') {
      escaped += '\\';
      escaped += c;
    } else if (static_cast<unsigned char>(c) < 0x20) {
      escaped += ' ';
    } else {
      escaped += c;
    }
  }
  return escaped;
}

void WriteRenderEvent(const std::string& line) {
  // The supervised run swallows stderr, so every event also rides the
  // probe JSON file the service reads back.
  WriteProbeFd(line.data(), line.size());
  std::fprintf(stderr, "%s", line.c_str());
}

std::string PdfiumLibraryPath() {
  char executable[4096] = {0};
  uint32_t size = sizeof(executable) - 1;
  if (_NSGetExecutablePath(executable, &size) != 0) {
    return {};
  }
  const std::string path(executable);
  const std::string::size_type slash = path.find_last_of('/');
  if (slash == std::string::npos) {
    return {};
  }
  // The helper lives in Contents/MacOS of its XPC service bundle; the
  // pinned library lives in Contents/Frameworks of the same bundle.
  return path.substr(0, slash) + "/../Frameworks/libpdfium.dylib";
}

// The rectangle of the pdfium public headers: left, top, right, bottom
// in PDF page coordinates, y up.
struct PdfiumRectF {
  float left;
  float top;
  float right;
  float bottom;
};

// The quadrilateral points of one link annotation: four corner points
// in PDF page coordinates.
struct PdfiumQuadPointsF {
  float x1;
  float y1;
  float x2;
  float y2;
  float x3;
  float y3;
  float x4;
  float y4;
};

// The action types of the pdfium public headers.
constexpr unsigned long kPdfActionGoto = 1;
constexpr unsigned long kPdfActionUri = 3;

struct PdfiumApi {
  void (*init_library)();
  void* (*load_document)(const char*, const char*);
  int (*get_page_count)(void*);
  unsigned long (*get_last_error)();
  void* (*load_page)(void*, int);
  float (*get_page_width)(void*);
  float (*get_page_height)(void*);
  void* (*bitmap_create)(int, int, int);
  void (*bitmap_fill_rect)(void*, int, int, int, int, unsigned int);
  unsigned char* (*bitmap_buffer)(void*);
  int (*bitmap_stride)(void*);
  void (*render_page_bitmap)(void*, void*, int, int, int, int, int, int);
  void (*close_page)(void*);
  void (*close_document)(void*);
  void (*bitmap_destroy)(void*);
  void (*destroy_library)();
  // Lot 600: the document structure reads walk the bookmark, link and
  // destination surfaces of the same pinned library. The plain C types
  // of the public pdfium headers ride here as pointers and local
  // structs; no pdfium header is needed to build the worker.
  void* (*bookmark_get_first_child)(void*, void*);
  void* (*bookmark_get_next_sibling)(void*, void*);
  unsigned long (*bookmark_get_title)(void*, void*, unsigned long);
  void* (*bookmark_get_dest)(void*, void*);
  void* (*bookmark_get_action)(void*);
  unsigned long (*action_get_type)(void*);
  void* (*action_get_dest)(void*, void*);
  unsigned long (*action_get_uri_path)(void*, void*, void*, unsigned long);
  int (*dest_get_page_index)(void*, void*);
  int (*link_enumerate)(void*, int*, void**);
  int (*link_get_annot_rect)(void*, PdfiumRectF*);
  int (*link_count_quad_points)(void*);
  int (*link_get_quad_points)(void*, int, PdfiumQuadPointsF*);
  void* (*link_get_dest)(void*, void*);
  void* (*link_get_action)(void*);
  // Lot 601: the page text reads walk the text surfaces of the same
  // pinned library, one char box per character, the plain C types of
  // the public pdfium headers ride here as pointers.
  void* (*text_load_page)(void*);
  void (*text_close_page)(void*);
  int (*text_count_chars)(void*);
  unsigned int (*text_get_unicode)(void*, int);
  int (*text_get_char_box)(void*, int, double*, double*, double*,
                           double*);
};

bool ResolvePdfium(void* handle, PdfiumApi* api, std::string* missing) {
  struct Entry {
    const char* name;
    void** target;
  };
  Entry entries[] = {
      {"FPDF_InitLibrary", reinterpret_cast<void**>(&api->init_library)},
      {"FPDF_LoadDocument", reinterpret_cast<void**>(&api->load_document)},
      {"FPDF_GetPageCount", reinterpret_cast<void**>(&api->get_page_count)},
      {"FPDF_GetLastError", reinterpret_cast<void**>(&api->get_last_error)},
      {"FPDF_LoadPage", reinterpret_cast<void**>(&api->load_page)},
      {"FPDF_GetPageWidthF", reinterpret_cast<void**>(&api->get_page_width)},
      {"FPDF_GetPageHeightF", reinterpret_cast<void**>(&api->get_page_height)},
      {"FPDFBitmap_Create", reinterpret_cast<void**>(&api->bitmap_create)},
      {"FPDFBitmap_FillRect", reinterpret_cast<void**>(&api->bitmap_fill_rect)},
      {"FPDFBitmap_GetBuffer", reinterpret_cast<void**>(&api->bitmap_buffer)},
      {"FPDFBitmap_GetStride", reinterpret_cast<void**>(&api->bitmap_stride)},
      {"FPDF_RenderPageBitmap", reinterpret_cast<void**>(&api->render_page_bitmap)},
      {"FPDF_ClosePage", reinterpret_cast<void**>(&api->close_page)},
      {"FPDF_CloseDocument", reinterpret_cast<void**>(&api->close_document)},
      {"FPDFBitmap_Destroy", reinterpret_cast<void**>(&api->bitmap_destroy)},
      {"FPDF_DestroyLibrary", reinterpret_cast<void**>(&api->destroy_library)},
      // Lot 600: the document structure reads resolve their symbols from
      // the same pinned library, so one resolution pins the whole surface.
      {"FPDFBookmark_GetFirstChild",
       reinterpret_cast<void**>(&api->bookmark_get_first_child)},
      {"FPDFBookmark_GetNextSibling",
       reinterpret_cast<void**>(&api->bookmark_get_next_sibling)},
      {"FPDFBookmark_GetTitle",
       reinterpret_cast<void**>(&api->bookmark_get_title)},
      {"FPDFBookmark_GetDest",
       reinterpret_cast<void**>(&api->bookmark_get_dest)},
      {"FPDFBookmark_GetAction",
       reinterpret_cast<void**>(&api->bookmark_get_action)},
      {"FPDFAction_GetType", reinterpret_cast<void**>(&api->action_get_type)},
      {"FPDFAction_GetDest",
       reinterpret_cast<void**>(&api->action_get_dest)},
      {"FPDFAction_GetURIPath",
       reinterpret_cast<void**>(&api->action_get_uri_path)},
      {"FPDFDest_GetDestPageIndex",
       reinterpret_cast<void**>(&api->dest_get_page_index)},
      {"FPDFLink_Enumerate",
       reinterpret_cast<void**>(&api->link_enumerate)},
      {"FPDFLink_GetAnnotRect",
       reinterpret_cast<void**>(&api->link_get_annot_rect)},
      {"FPDFLink_CountQuadPoints",
       reinterpret_cast<void**>(&api->link_count_quad_points)},
      {"FPDFLink_GetQuadPoints",
       reinterpret_cast<void**>(&api->link_get_quad_points)},
      {"FPDFLink_GetDest", reinterpret_cast<void**>(&api->link_get_dest)},
      {"FPDFLink_GetAction",
       reinterpret_cast<void**>(&api->link_get_action)},
      // Lot 601: the page text reads resolve their symbols from the
      // same pinned library, one resolution pins the whole surface.
      {"FPDFText_LoadPage",
       reinterpret_cast<void**>(&api->text_load_page)},
      {"FPDFText_ClosePage",
       reinterpret_cast<void**>(&api->text_close_page)},
      {"FPDFText_CountChars",
       reinterpret_cast<void**>(&api->text_count_chars)},
      {"FPDFText_GetUnicode",
       reinterpret_cast<void**>(&api->text_get_unicode)},
      {"FPDFText_GetCharBox",
       reinterpret_cast<void**>(&api->text_get_char_box)},
  };
  for (const Entry& entry : entries) {
    *entry.target = dlsym(handle, entry.name);
    if (*entry.target == nullptr) {
      *missing = entry.name;
      return false;
    }
  }
  return true;
}

void PutBmp16(unsigned char* target, unsigned int value) {
  target[0] = static_cast<unsigned char>(value & 0xFF);
  target[1] = static_cast<unsigned char>((value >> 8) & 0xFF);
}

void PutBmp32(unsigned char* target, unsigned int value) {
  target[0] = static_cast<unsigned char>(value & 0xFF);
  target[1] = static_cast<unsigned char>((value >> 8) & 0xFF);
  target[2] = static_cast<unsigned char>((value >> 16) & 0xFF);
  target[3] = static_cast<unsigned char>((value >> 24) & 0xFF);
}

int RunXPCPdfRender(int argc, char** argv) {
  std::string input_path;
  std::string output_path;
  std::string probe_json;
  for (int i = 2; i + 1 < argc; i += 2) {
    const std::string argument = argv[i];
    const std::string value = argv[i + 1];
    if (argument == "--input") {
      input_path = value;
    } else if (argument == "--output") {
      output_path = value;
    } else if (argument == "--probe-json") {
      probe_json = value;
    } else {
      std::fprintf(stderr,
                   "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                   "\"error\":\"unknown_argument\"}\n");
      return 2;
    }
  }
  if (input_path.empty() || output_path.empty() || probe_json.empty()) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                 "\"error\":\"missing_argument\"}\n");
    return 2;
  }
  // The trampoline opened the probe file before exec; the append re-open
  // keeps the trampoline events and adds the render events to the file.
  g_probe_fd = open(probe_json.c_str(), O_CREAT | O_APPEND | O_WRONLY, 0644);
  if (g_probe_fd < 0) {
    std::fprintf(stderr,
                 "{\"event\":\"xpc_pdf_render\",\"ok\":false,"
                 "\"error\":\"probe_open_failed\"}\n");
    return 2;
  }
  JobResult render_outcome;
  RenderJobParams render_params;
  return RenderPdfPageToBitmap(input_path, output_path, render_params,
                               &render_outcome);
}

// Lot 596: the render core shared by the lot 594 CLI probe and the
// activated production role handler. The probe exit codes stay the ones
// the lot 594 script already pins; the outcome carries the honest error
// codes of each refusal for the production job result. The per-user
// process rlimit of POSIX stays out of this path. Lot 597 adds the
// validated render parameters of the channel route: the requested page
// and DPI keep the lot 596 defaults when the params stay empty, and the
// 1600 pixel cap of the bitmap stays.
int RenderPdfPageToBitmap(const std::string& input_path,
                          const std::string& output_path,
                          const RenderJobParams& render_params,
                          JobResult* outcome) {
  const std::string library_path = PdfiumLibraryPath();
  void* library = dlopen(library_path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (library == nullptr) {
    const char* detail = dlerror();
    WriteRenderEvent("{\"event\":\"pdfium_dlopen\",\"ok\":false,"
                     "\"error\":\"dlopen_failed\",\"detail\":\"" +
                     EscapeProbeJson(detail == nullptr ? "" : detail) +
                     "\"}\n");
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pinned pdfium library cannot be opened"};
    }
    return 3;
  }
  PdfiumApi api{};
  std::string missing;
  if (!ResolvePdfium(library, &api, &missing)) {
    WriteRenderEvent("{\"event\":\"pdfium_dlopen\",\"ok\":false,"
                     "\"error\":\"symbol_missing\",\"name\":\"" + missing +
                     "\"}\n");
    dlclose(library);
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "pdfium_unavailable",
                           "the pdfium symbol " + missing + " is absent"};
    }
    return 3;
  }
  WriteRenderEvent("{\"event\":\"pdfium_dlopen\",\"ok\":true,\"library\":\"" +
                   EscapeProbeJson(library_path) + "\"}\n");
  api.init_library();
  // Lot 599: the opening secret of the document walks the pdfium load
  // call alone, an empty password keeps the passwordless open of the
  // earlier lots.
  void* document = api.load_document(
      input_path.c_str(),
      render_params.password.empty() ? nullptr : render_params.password.c_str());
  if (document == nullptr) {
    const unsigned long load_error = api.get_last_error();
    // Lot 599: 4 is the pdfium password error, the document asks for a
    // password or refuses the one it got; the honest refusal names it so
    // the door above can tell a locked document from a broken one.
    if (load_error == 4) {
      WriteRenderEvent("{\"event\":\"pdfium_load\",\"ok\":false,"
                       "\"error\":\"password\"}\n");
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "password_refused",
                             "the document refuses the supplied password "
                             "or asks for one"};
      }
      return 4;
    }
    char line[256];
    const int written = std::snprintf(
        line, sizeof(line),
        "{\"event\":\"pdfium_load\",\"ok\":false,"
        "\"error\":\"load_failed\",\"pdfium_error\":%lu}\n",
        load_error);
    WriteRenderEvent(std::string(line, static_cast<size_t>(written)));
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the document is not a loadable PDF"};
    }
    return 4;
  }
  const int pages = api.get_page_count(document);
  if (pages < 1) {
    char page_line[128];
    const int page_written = std::snprintf(
        page_line, sizeof(page_line),
        "{\"event\":\"pdfium_load\",\"ok\":false,"
        "\"error\":\"no_pages\",\"pages\":%d}\n",
        pages);
    WriteRenderEvent(std::string(page_line, static_cast<size_t>(page_written)));
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed", "the PDF has no pages"};
    }
    return 4;
  }
  // Lot 597: a page beyond the document answers the honest refusal before
  // pdfium is asked for it.
  if (render_params.page > pages) {
    WriteRenderEvent("{\"event\":\"pdfium_load\",\"ok\":false,"
                     "\"error\":\"page_absent\"}\n");
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the requested page is absent from the document"};
    }
    return 4;
  }
  char load_line[256];
  int written = std::snprintf(load_line, sizeof(load_line),
                              "{\"event\":\"pdfium_load\",\"ok\":true,"
                              "\"pages\":%d}\n",
                              pages);
  WriteRenderEvent(std::string(load_line, static_cast<size_t>(written)));
  void* page = api.load_page(document, render_params.page - 1);
  if (page == nullptr) {
    WriteRenderEvent("{\"event\":\"pdfium_load\",\"ok\":false,"
                     "\"error\":\"page_failed\"}\n");
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the requested page cannot be loaded"};
    }
    return 4;
  }
  const float width_pt = api.get_page_width(page);
  const float height_pt = api.get_page_height(page);
  const double scale = render_params.dpi / 72.0;
  int width_px = static_cast<int>(width_pt * scale + 0.5);
  int height_px = static_cast<int>(height_pt * scale + 0.5);
  if (width_px < 1) width_px = 1;
  if (height_px < 1) height_px = 1;
  // Lot 609: the crop of the visible area ( ADR 0017 ). The rect is
  // display points, the pixels read the same scale as the page, the
  // crop clamps to the page box and the caps keep the raster inside
  // the byte bound of the channel: 4096 pixels a side and five
  // million pixels a raster ( the 24-bit bitmap of five million
  // pixels rides under the 16 MiB output bound of the door ). A crop
  // smaller than one pixel answers the honest refusal: a clamp that
  // shrinks the raster would stretch it on the stage, the exact blur
  // this lot kills. The whole-page road keeps the 1600 pixel cap of
  // the lots 596 to 598 untouched.
  int start_x = 0;
  int start_y = 0;
  if (render_params.has_crop) {
    double crop_x = render_params.crop[0];
    double crop_y = render_params.crop[1];
    double crop_w = render_params.crop[2];
    double crop_h = render_params.crop[3];
    if (crop_x > width_pt) crop_x = width_pt;
    if (crop_y > height_pt) crop_y = height_pt;
    if (crop_x + crop_w > width_pt) crop_w = width_pt - crop_x;
    if (crop_y + crop_h > height_pt) crop_h = height_pt - crop_y;
    const int crop_w_px = static_cast<int>(crop_w * scale + 0.5);
    const int crop_h_px = static_cast<int>(crop_h * scale + 0.5);
    if (crop_w_px < 1 || crop_h_px < 1) {
      WriteRenderEvent("{\"event\":\"pdfium_render\",\"ok\":false,"
                       "\"error\":\"crop_absent\"}\n");
      api.close_page(page);
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "render_failed",
                             "the crop is smaller than one pixel"};
      }
      return 4;
    }
    if (crop_w_px > 4096 || crop_h_px > 4096 ||
        static_cast<long long>(crop_w_px) * crop_h_px > 5000000) {
      WriteRenderEvent("{\"event\":\"pdfium_render\",\"ok\":false,"
                       "\"error\":\"crop_budget\"}\n");
      api.close_page(page);
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "render_failed",
                             "the crop exceeds the bitmap budget"};
      }
      return 4;
    }
    width_px = crop_w_px;
    height_px = crop_h_px;
    start_x = static_cast<int>(crop_x * scale);
    start_y = static_cast<int>(crop_y * scale);
  } else {
    if (width_px > 1600) width_px = 1600;
    if (height_px > 1600) height_px = 1600;
  }
  void* bitmap = api.bitmap_create(width_px, height_px, 0);
  if (bitmap == nullptr) {
    WriteRenderEvent("{\"event\":\"pdfium_render\",\"ok\":false,"
                     "\"error\":\"bitmap_failed\"}\n");
    api.close_page(page);
    api.close_document(document);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the render bitmap cannot be created"};
    }
    return 5;
  }
  api.bitmap_fill_rect(bitmap, 0, 0, width_px, height_px, 0xFFFFFFFFu);
  // Lot 598: the last argument of FPDF_RenderPageBitmap is the flag set,
  // FPDF_ANNOT ( 0x01 ) draws the baked annotations of the page. The bare
  // page of the lots 594 to 597 stays the default of the params.
  // Lot 609: the start coordinates answer the crop of the visible area (
  // ADR 0017 ), the whole-page road keeps its 0, 0 origin.
  api.render_page_bitmap(bitmap, page, start_x, start_y, width_px,
                         height_px, 0, render_params.annotations ? 1 : 0);
  api.close_page(page);
  api.close_document(document);
  unsigned char* buffer = api.bitmap_buffer(bitmap);
  const int stride = api.bitmap_stride(bitmap);
  const int bytes_per_pixel = width_px > 0 ? stride / width_px : 0;
  if (buffer == nullptr || bytes_per_pixel < 3) {
    char layout_line[128];
    const int layout_written = std::snprintf(
        layout_line, sizeof(layout_line),
        "{\"event\":\"pdfium_render\",\"ok\":false,"
        "\"error\":\"bitmap_layout\",\"stride\":%d}\n",
        stride);
    WriteRenderEvent(std::string(layout_line, static_cast<size_t>(layout_written)));
    api.bitmap_destroy(bitmap);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the render bitmap layout is not readable"};
    }
    return 5;
  }
  // Write a plain 24-bit bottom-up bitmap and count the rendered pixels.
  const int row_bytes = ((width_px * 3 + 3) / 4) * 4;
  const long long data_size =
      static_cast<long long>(row_bytes) * height_px;
  const long long file_size = 54 + data_size;
  FILE* output = std::fopen(output_path.c_str(), "wb");
  if (output == nullptr) {
    WriteRenderEvent("{\"event\":\"pdfium_output_written\",\"ok\":false,"
                     "\"error\":\"output_open_failed\"}\n");
    api.bitmap_destroy(bitmap);
    api.destroy_library();
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the output bitmap cannot be opened"};
    }
    return 5;
  }
  unsigned char header[54] = {0};
  header[0] = 'B';
  header[1] = 'M';
  PutBmp32(header + 2, static_cast<unsigned int>(file_size));
  PutBmp32(header + 10, 54);
  PutBmp32(header + 14, 40);
  PutBmp32(header + 18, static_cast<unsigned int>(width_px));
  PutBmp32(header + 22, static_cast<unsigned int>(height_px));
  PutBmp16(header + 26, 1);
  PutBmp16(header + 28, 24);
  PutBmp32(header + 34, static_cast<unsigned int>(data_size));
  long long non_white = 0;
  bool write_ok = std::fwrite(header, 1, 54, output) == 54;
  std::vector<unsigned char> row(static_cast<size_t>(row_bytes));
  for (int y = height_px - 1; write_ok && y >= 0; --y) {
    std::fill(row.begin(), row.end(), 0);
    const unsigned char* source =
        buffer + static_cast<size_t>(y) * stride;
    for (int x = 0; x < width_px; ++x) {
      const unsigned char blue = source[static_cast<size_t>(x) * bytes_per_pixel];
      const unsigned char green =
          source[static_cast<size_t>(x) * bytes_per_pixel + 1];
      const unsigned char red =
          source[static_cast<size_t>(x) * bytes_per_pixel + 2];
      row[static_cast<size_t>(x) * 3] = blue;
      row[static_cast<size_t>(x) * 3 + 1] = green;
      row[static_cast<size_t>(x) * 3 + 2] = red;
      if (blue < 250 || green < 250 || red < 250) {
        ++non_white;
      }
    }
    write_ok = std::fwrite(row.data(), 1, static_cast<size_t>(row_bytes),
                           output) == static_cast<size_t>(row_bytes);
  }
  std::fclose(output);
  api.bitmap_destroy(bitmap);
  api.destroy_library();
  if (!write_ok) {
    WriteRenderEvent("{\"event\":\"pdfium_output_written\",\"ok\":false,"
                     "\"error\":\"output_write_failed\"}\n");
    if (outcome != nullptr) {
      *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                           "render_failed",
                           "the output bitmap cannot be written"};
    }
    return 5;
  }
  written = std::snprintf(
      load_line, sizeof(load_line),
      "{\"event\":\"pdfium_render\",\"ok\":true,\"width_px\":%d,"
      "\"height_px\":%d,\"non_white_pixels\":%lld}\n",
      width_px, height_px, non_white);
  WriteRenderEvent(std::string(load_line, static_cast<size_t>(written)));
  written = std::snprintf(
      load_line, sizeof(load_line),
      "{\"event\":\"pdfium_output_written\",\"ok\":true,\"bytes\":%lld,"
      "\"path\":\"%s\"}\n",
      file_size, EscapeProbeJson(output_path).c_str());
  WriteRenderEvent(std::string(load_line, static_cast<size_t>(written)));
  if (outcome != nullptr) {
    char message_line[160];
    const int message_written = std::snprintf(
        message_line, sizeof(message_line),
        "rendered page %d at %dx%d pixels, %lld non-white pixels, %lld bytes",
        render_params.page, width_px, height_px, non_white, file_size);
    *outcome =
        JobResult{0, "",
                  std::string(message_line,
                              static_cast<size_t>(message_written))};
  }
  return 0;
}

// Lot 600: the document structure read core, the read sibling of the
// render core above. The same pinned pdfium answers the outline ( the
// bookmarks of the document ) or the links of every page, the JSON of
// the answer rides the plain output file of the job, and every refusal
// stays honest: a locked document answers password_refused, a broken
// one read_failed, never a silent empty structure. The per-user
// process rlimit of POSIX stays out of this path.
std::string JsonEscapeTitle(const std::string& value) {
  std::string escaped;
  for (char c : value) {
    if (c == '"' || c == '\\') {
      escaped += '\\';
      escaped += c;
    } else if (static_cast<unsigned char>(c) < 0x20) {
      escaped += ' ';
    } else {
      escaped += c;
    }
  }
  return escaped;
}

// The titles of the bookmarks arrive as UTF-16LE, the answer JSON is
// UTF-8: the conversion keeps the surrogate pairs, a truncated pair
// answers the replacement character instead of running past the buffer.
std::string Utf16LeToUtf8(const unsigned char* bytes, size_t byte_count) {
  std::string out;
  size_t i = 0;
  while (i + 1 < byte_count) {
    const unsigned int unit =
        static_cast<unsigned int>(bytes[i]) |
        (static_cast<unsigned int>(bytes[i + 1]) << 8);
    i += 2;
    unsigned int code = unit;
    if (unit >= 0xD800 && unit <= 0xDBFF && i + 1 < byte_count) {
      const unsigned int low =
          static_cast<unsigned int>(bytes[i]) |
          (static_cast<unsigned int>(bytes[i + 1]) << 8);
      if (low >= 0xDC00 && low <= 0xDFFF) {
        code = 0x10000 + ((unit - 0xD800) << 10) + (low - 0xDC00);
        i += 2;
      }
    }
    if (code < 0x80) {
      out += static_cast<char>(code);
    } else if (code < 0x800) {
      out += static_cast<char>(0xC0 | (code >> 6));
      out += static_cast<char>(0x80 | (code & 0x3F));
    } else if (code < 0x10000) {
      out += static_cast<char>(0xE0 | (code >> 12));
      out += static_cast<char>(0x80 | ((code >> 6) & 0x3F));
      out += static_cast<char>(0x80 | (code & 0x3F));
    } else {
      out += static_cast<char>(0xF0 | (code >> 18));
      out += static_cast<char>(0x80 | ((code >> 12) & 0x3F));
      out += static_cast<char>(0x80 | ((code >> 6) & 0x3F));
      out += static_cast<char>(0x80 | (code & 0x3F));
    }
  }
  return out;
}

// The page a bookmark or a link points at: the destination resolves
// through the document, the GoTo action answers the same question, an
// unresolvable destination keeps the page one of the domain contract
// ( never a jump into the void ).
int ReadDestPage(const PdfiumApi& api, void* document, void* dest,
                void* action) {
  void* resolved = dest;
  if (resolved == nullptr && action != nullptr &&
      api.action_get_type(action) == kPdfActionGoto) {
    resolved = api.action_get_dest(document, action);
  }
  if (resolved == nullptr) return 1;
  const int page_index = api.dest_get_page_index(document, resolved);
  if (page_index < 0) return 1;
  return page_index + 1;
}

// The URI of a link action, UTF-8 straight from the library. An empty
// string answers an action without a readable URI.
std::string ReadActionUri(const PdfiumApi& api, void* document, void* action) {
  if (action == nullptr || api.action_get_type(action) != kPdfActionUri) {
    return {};
  }
  const unsigned long needed =
      api.action_get_uri_path(document, action, nullptr, 0);
  if (needed == 0) return {};
  std::vector<unsigned char> buffer(needed + 2, 0);
  const unsigned long written_bytes =
      api.action_get_uri_path(document, action, buffer.data(),
                              static_cast<unsigned long>(buffer.size()));
  if (written_bytes == 0) return {};
  // The library answer keeps a trailing NUL, the JSON never carries it.
  size_t length = written_bytes;
  while (length > 0 && buffer[length - 1] == 0) --length;
  return std::string(reinterpret_cast<const char*>(buffer.data()), length);
}

struct OutlineWalkBudget {
  int nodes = 0;
  int depth = 0;
  static constexpr int kMaxNodes = 4096;
  static constexpr int kMaxDepth = 64;
};

// Lot 601: the budget of a page text read, the honest bound of the
// walk ( one rect per code unit of the answer ): a page over the
// bound answers the read_failed refusal, never a truncated guess.
constexpr int kMaxReadTextChars = 65536;

// Lot 602: the budget of a search walk, the honest bound of the hit
// count: a document over the bound answers the read_failed refusal,
// never a truncated guess.
constexpr int kMaxSearchHits = 4096;

// Lot 611: the open ask of the pages kind walks every page of the
// document for its size; a hostile file with a page bomb answers the
// honest read budget refusal, never a walk without end.
constexpr int kMaxOpenPages = 10000;

// One bookmark of the tree: the title, the destination page and the
// children. A hostile tree ( circular references, a bomb of nodes )
// answers the budget refusals instead of running forever.
bool ReadOutlineNode(const PdfiumApi& api, void* document, void* bookmark,
                     OutlineWalkBudget* budget, std::string* json) {
  if (budget->nodes >= OutlineWalkBudget::kMaxNodes ||
      budget->depth >= OutlineWalkBudget::kMaxDepth) {
    return false;
  }
  ++budget->nodes;
  const unsigned long needed =
      api.bookmark_get_title(bookmark, nullptr, 0);
  std::string title;
  if (needed > 2) {
    std::vector<unsigned char> buffer(needed + 2, 0);
    const unsigned long written_bytes =
        api.bookmark_get_title(bookmark, buffer.data(),
                               static_cast<unsigned long>(buffer.size()));
    if (written_bytes >= 2) {
      title = Utf16LeToUtf8(buffer.data(),
                           static_cast<size_t>(written_bytes - 2));
    }
  }
  const int page = ReadDestPage(api, document,
                                api.bookmark_get_dest(document, bookmark),
                                api.bookmark_get_action(bookmark));
  *json += "{\"title\":\"" + JsonEscapeTitle(title) + "\",\"page\":" +
           std::to_string(page) + ",\"children\":[";
  void* child = api.bookmark_get_first_child(document, bookmark);
  bool budget_refused = false;
  bool first = true;
  while (child != nullptr) {
    if (!first) *json += ",";
    first = false;
    std::string child_json;
    ++budget->depth;
    if (!ReadOutlineNode(api, document, child, budget, &child_json)) {
      --budget->depth;
      budget_refused = true;
      break;
    }
    --budget->depth;
    *json += child_json;
    child = api.bookmark_get_next_sibling(document, child);
  }
  *json += "]}";
  return !budget_refused;
}

// One enumerated link of a page: the rects ( the quad points when the
// annotation carries them, its rectangle otherwise ), the URI of a
// remote action, the destination page of an internal one. The rects
// stay in PDF page coordinates ( y up ), the contract of the reader.
void ReadOneLink(const PdfiumApi& api, void* document, void* link,
                 int page_number, std::string* json) {
  *json += "{\"page\":" + std::to_string(page_number) + ",\"rects\":[";
  const int quads = api.link_count_quad_points(link);
  bool first_rect = true;
  const auto push_rect = [&](float left, float top, float right,
                             float bottom) {
    if (!first_rect) *json += ",";
    first_rect = false;
    char rect_line[128];
    const int written = std::snprintf(
        rect_line, sizeof(rect_line), "[%.2f,%.2f,%.2f,%.2f]",
        static_cast<double>(left), static_cast<double>(top),
        static_cast<double>(right), static_cast<double>(bottom));
    // A refused formatting never reads past the line buffer.
    size_t used = 0;
    if (written > 0) {
      used = static_cast<size_t>(written) < sizeof(rect_line) - 1
                 ? static_cast<size_t>(written)
                 : sizeof(rect_line) - 1;
    }
    *json += std::string(rect_line, used);
  };
  bool have_rect = false;
  for (int q = 0; q < quads; ++q) {
    PdfiumQuadPointsF points {};
    if (api.link_get_quad_points(link, q, &points) == 0) {
      continue;
    }
    const float left = std::min(std::min(std::min(points.x1, points.x2),
                                         points.x3), points.x4);
    const float right = std::max(std::max(std::max(points.x1, points.x2),
                                          points.x3), points.x4);
    const float top = std::max(std::max(std::max(points.y1, points.y2),
                                        points.y3), points.y4);
    const float bottom = std::min(std::min(std::min(points.y1, points.y2),
                                           points.y3), points.y4);
    push_rect(left, top, right, bottom);
    have_rect = true;
  }
  if (!have_rect) {
    PdfiumRectF rect {};
    if (api.link_get_annot_rect(link, &rect) != 0) {
      push_rect(rect.left, rect.top, rect.right, rect.bottom);
    }
  }
  *json += "]";
  void* action = api.link_get_action(link);
  const std::string uri = ReadActionUri(api, document, action);
  *json += ",\"url\":\"" + JsonEscapeTitle(uri) + "\"";
  const int dest_page =
      ReadDestPage(api, document, api.link_get_dest(document, link), action);
  if (dest_page >= 1) {
    *json += ",\"dest\":" + std::to_string(dest_page);
  } else {
    *json += ",\"dest\":null";
  }
  *json += "}";
}

/* Lot 602: the code units and the rects of one page text, the shared
   walk of the text read and the search read. The answer carries one
   UTF-16 code unit per rect ( a surrogate pair carries its rect twice
   ), so the rects align with the code units of the domain parser
   exactly like the pool answer. */
enum class PageTextWalk {
  kOk,
  kNoTextPage,
  kOverBudget,
};

struct PageTextData {
  std::vector<unsigned int> units;
  std::vector<SearchRect> rects;
};

// Walks the text page of the pinned pdfium: the unicode code point of
// every character becomes its UTF-16 code units, the char box of the
// character rides every unit. The page stays owned by the caller.
PageTextWalk ReadPageTextData(const PdfiumApi& api, void* page,
                              PageTextData* data) {
  void* text_page = api.text_load_page(page);
  if (text_page == nullptr) {
    return PageTextWalk::kNoTextPage;
  }
  const int chars = api.text_count_chars(text_page);
  if (chars < 0 || chars > kMaxReadTextChars) {
    api.text_close_page(text_page);
    return PageTextWalk::kOverBudget;
  }
  data->units.clear();
  data->rects.clear();
  for (int ci = 0; ci < chars; ++ci) {
    const unsigned int code = api.text_get_unicode(text_page, ci);
    double left = 0.0, right = 0.0, bottom = 0.0, top = 0.0;
    api.text_get_char_box(text_page, ci, &left, &right, &bottom, &top);
    unsigned int units[2] = {code, 0};
    int unit_count = 1;
    if (code >= 0x10000) {
      units[0] = 0xD800 + ((code - 0x10000) >> 10);
      units[1] = 0xDC00 + ((code - 0x10000) & 0x3FF);
      unit_count = 2;
    }
    for (int u = 0; u < unit_count; ++u) {
      data->units.push_back(units[u]);
      data->rects.push_back(SearchRect{left, top, right, bottom});
    }
  }
  api.text_close_page(text_page);
  return PageTextWalk::kOk;
}


}  // namespace worker
}  // namespace lestang
