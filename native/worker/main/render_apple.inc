// Fragment of native/worker/main.cpp: the Apple pdfium document-render route.
//
// Textually included inside the anonymous namespace and its Apple platform conditional; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
// Lot 594: the documents role gains its real render handler. The pinned
// precompiled pdfium rides beside the helper in Contents/Frameworks of the
// XPC service bundle and is resolved at run time with dlopen, so the worker
// binary carries no pdfium build. Whole-page probes keep their 24-bit BMP;
// a visible-area crop renders directly into the packed top-down BGRA buffer
// of the portable contract, with no BMP intermediate. The per-user process
// rlimit of POSIX stays out of this path.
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

// The six floats of FS_MATRIX. PDFium composes this matrix AFTER its
// own display matrix, so rotation and the y-axis inversion remain its job.
struct PdfiumMatrixF {
  float a;
  float b;
  float c;
  float d;
  float e;
  float f;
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
  void* (*bitmap_create_ex)(int, int, int, void*, int);
  void (*bitmap_fill_rect)(void*, int, int, int, int, unsigned int);
  unsigned char* (*bitmap_buffer)(void*);
  int (*bitmap_stride)(void*);
  void (*render_page_bitmap)(void*, void*, int, int, int, int, int, int);
  void (*render_page_bitmap_with_matrix)(void*, void*,
      const PdfiumMatrixF*, const PdfiumRectF*, int);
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
      {"FPDF_RenderPageBitmapWithMatrix", reinterpret_cast<void**>(&api->render_page_bitmap_with_matrix)},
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

// Writes the descriptor beside a raw crop. The service reads it before
// the per-job directory disappears and refuses any shape mismatch.
bool WriteBgraSidecar(
    const std::string& output_path,
    const lestang::pdf_render::TileDescriptor& descriptor) {
  char json[256];
  const int length = std::snprintf(
      json, sizeof(json),
      "{\"format\":\"bgra8888\",\"width\":%d,\"height\":%d,"
      "\"stride\":%d,\"bytes\":%lld,\"orientation\":\"top-down\"}",
      descriptor.width, descriptor.height, descriptor.stride,
      static_cast<long long>(descriptor.bytes));
  if (length <= 0 || static_cast<size_t>(length) >= sizeof(json)) return false;
  const std::string path = output_path + ".json";
  FILE* output = std::fopen(path.c_str(), "wb");
  if (output == nullptr) return false;
  bool ok = std::fwrite(json, 1, static_cast<size_t>(length), output) ==
            static_cast<size_t>(length);
  if (std::fclose(output) != 0) ok = false;
  if (!ok) std::remove(path.c_str());
  return ok;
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
  // The whole-page BMP road keeps working with older pinned libraries.
  // A raw crop refuses honestly when CreateEx is absent: it never falls
  // back to a BMP and never resamples the answer in Dart.
  *reinterpret_cast<void**>(&api.bitmap_create_ex) =
      dlsym(library, "FPDFBitmap_CreateEx");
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
  const double scale = render_params.has_scale
      ? render_params.scale
      : render_params.dpi / 72.0;
  int width_px = static_cast<int>(width_pt * scale + 0.5);
  int height_px = static_cast<int>(height_pt * scale + 0.5);
  if (width_px < 1) width_px = 1;
  if (height_px < 1) height_px = 1;
  // Lot 609: the crop of the visible area ( ADR 0017 ). The rect is
  // display points, the pixels read the same scale as the page, the
  // crop clamps to the page box and the caps keep the raster inside
  // the byte bound of the channel: 4096 pixels a side and five
  // million pixels a raster. A raw crop rides the 32 MiB portable
  // transport bound; the whole-page BMP road keeps its older bound. A crop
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
    // The virtual page keeps its exact fractional physical extent. The
    // crop origin and bitmap dimensions all round onto that same grid;
    // the fractional right and bottom remainder stays at the page edge.
    const int full_w_px = static_cast<int>(width_pt * scale);
    const int full_h_px = static_cast<int>(height_pt * scale);
    int crop_w_px = 0;
    int crop_h_px = 0;
    if (full_w_px > 0 && full_h_px > 0) {
      start_x = static_cast<int>(crop_x * scale + 0.5);
      start_y = static_cast<int>(crop_y * scale + 0.5);
      if (start_x < 0) start_x = 0;
      if (start_y < 0) start_y = 0;
      if (start_x > full_w_px - 1) start_x = full_w_px - 1;
      if (start_y > full_h_px - 1) start_y = full_h_px - 1;
      crop_w_px = static_cast<int>(crop_w * scale + 0.5);
      crop_h_px = static_cast<int>(crop_h * scale + 0.5);
      if (crop_w_px > full_w_px - start_x) {
        crop_w_px = full_w_px - start_x;
      }
      if (crop_h_px > full_h_px - start_y) {
        crop_h_px = full_h_px - start_y;
      }
    }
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
  } else {
    if (width_px > 1600) width_px = 1600;
    if (height_px > 1600) height_px = 1600;
  }
  lestang::pdf_render::TileDescriptor bgra_descriptor{};
  std::vector<unsigned char> bgra_pixels;
  if (render_params.has_crop) {
    const lestang::pdf_render::RenderError shape =
        lestang::pdf_render::MakeTileDescriptor(
            width_px, height_px, &bgra_descriptor);
    if (shape != lestang::pdf_render::RenderError::kNone) {
      WriteRenderEvent("{\"event\":\"pdfium_render\",\"ok\":false,"
                       "\"error\":\"crop_budget\"}\n");
      api.close_page(page);
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "render_failed",
                             "the crop exceeds the portable tile contract"};
      }
      return 4;
    }
    if (api.bitmap_create_ex == nullptr) {
      WriteRenderEvent("{\"event\":\"pdfium_dlopen\",\"ok\":false,"
                       "\"error\":\"symbol_missing\","
                       "\"name\":\"FPDFBitmap_CreateEx\"}\n");
      api.close_page(page);
      api.close_document(document);
      api.destroy_library();
      if (outcome != nullptr) {
        *outcome = JobResult{lestang::worker::kExitJobCallbackFailed,
                             "pdfium_unavailable",
                             "FPDFBitmap_CreateEx is absent; no BMP fallback"};
      }
      return 3;
    }
    bgra_pixels.resize(bgra_descriptor.bytes);
  }
  void* bitmap = nullptr;
  if (render_params.has_crop) {
    // PDFium scan lines start at the visual top. A positive packed stride
    // therefore makes row zero of this external buffer the top-down row.
    bitmap = api.bitmap_create_ex(
        width_px, height_px, lestang::pdf_render::kPdfiumBitmapBgra,
        bgra_pixels.data(), bgra_descriptor.stride);
  } else {
    bitmap = api.bitmap_create(width_px, height_px, 0);
  }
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
  // Lot 598: the last argument is the flag set, FPDF_ANNOT ( 0x01 )
  // draws the baked annotations of the page. A crop uses the matrix
  // road: PDFium owns its display matrix ( rotation and y inversion ),
  // our matrix only scales that display space and moves its origin by
  // the INTEGER physical crop offset. The bitmap clips the tile; size_x
  // and size_y are never mistaken for the size of the whole page.
  const int render_flags = render_params.annotations ? 1 : 0;
  if (render_params.has_crop) {
    const PdfiumMatrixF matrix = {
        static_cast<float>(scale), 0.0f, 0.0f, static_cast<float>(scale),
        static_cast<float>(-start_x), static_cast<float>(-start_y)};
    api.render_page_bitmap_with_matrix(bitmap, page, &matrix, nullptr,
                                       render_flags);
  } else {
    api.render_page_bitmap(bitmap, page, 0, 0, width_px, height_px, 0,
                           render_flags);
  }
  api.close_page(page);
  api.close_document(document);
  unsigned char* buffer = api.bitmap_buffer(bitmap);
  const int stride = api.bitmap_stride(bitmap);
  const int bytes_per_pixel = width_px > 0 ? stride / width_px : 0;
  const bool bgra_layout_ok = !render_params.has_crop ||
      (bytes_per_pixel == lestang::pdf_render::kBytesPerPixel &&
       stride == bgra_descriptor.stride && buffer == bgra_pixels.data());
  if (buffer == nullptr || bytes_per_pixel < 3 || !bgra_layout_ok) {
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
  long long non_white = 0;
  long long file_size = 0;
  bool write_ok = false;
  if (render_params.has_crop) {
    file_size = static_cast<long long>(bgra_descriptor.bytes);
    for (int y = 0; y < height_px; ++y) {
      const unsigned char* source =
          buffer + static_cast<size_t>(y) * static_cast<size_t>(stride);
      for (int x = 0; x < width_px; ++x) {
        const unsigned char* pixel =
            source + static_cast<size_t>(x) * lestang::pdf_render::kBytesPerPixel;
        if (pixel[0] < 250 || pixel[1] < 250 || pixel[2] < 250) {
          ++non_white;
        }
      }
    }
    FILE* output = std::fopen(output_path.c_str(), "wb");
    if (output != nullptr) {
      write_ok = std::fwrite(buffer, 1, bgra_descriptor.bytes, output) ==
                 bgra_descriptor.bytes;
      if (std::fclose(output) != 0) write_ok = false;
    }
    if (write_ok) write_ok = WriteBgraSidecar(output_path, bgra_descriptor);
    api.bitmap_destroy(bitmap);
    api.destroy_library();
  } else {
    // Whole-page probes, vignettes and OCR keep the established BMP road.
    const int row_bytes = ((width_px * 3 + 3) / 4) * 4;
    const long long data_size =
        static_cast<long long>(row_bytes) * height_px;
    file_size = 54 + data_size;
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
    write_ok = std::fwrite(header, 1, 54, output) == 54;
    std::vector<unsigned char> row(static_cast<size_t>(row_bytes));
    for (int y = height_px - 1; write_ok && y >= 0; --y) {
      std::fill(row.begin(), row.end(), 0);
      const unsigned char* source =
          buffer + static_cast<size_t>(y) * stride;
      for (int x = 0; x < width_px; ++x) {
        const unsigned char blue =
            source[static_cast<size_t>(x) * bytes_per_pixel];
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
  }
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

