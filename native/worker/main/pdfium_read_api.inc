using lestang::pdf_render::ResolvePlatformSymbol;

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
    *entry.target = ResolvePlatformSymbol(handle, entry.name);
    if (*entry.target == nullptr) {
      *missing = entry.name;
      return false;
    }
  }
  return true;
}

