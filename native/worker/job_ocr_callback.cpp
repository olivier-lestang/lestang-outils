/* Lot 613: the native OCR role handler of the macOS helper, behind the
   supervised XPC backend adapter of main.cpp. This translation unit is
   compiled ONLY into the Helper Xcode target: the portable self-test of
   the CI links main.cpp without it, so the standalone binaries keep
   answering role_handler_unavailable for the ocr role and the
   hostile_handlers_absent pins of the self-test stay honest. The helper
   target links the native OCR core ( native/pdf_ocr ) and this file
   registers the ocr handler during static initialization.

   The handler renders the requested page of the input PDF through the
   pinned precompiled pdfium resolved with dlopen beside the helper in
   Contents/Frameworks of the XPC service bundle, walks the RGB raster
   through pdfo_recognize_rgb_ex, and the two ONNX inferences ride the
   onnxruntime C API resolved the same way from libonnxruntime.dylib.
   The model and dictionary bytes are read from the Frameworks directory
   of the bundle and the sessions are built FromArray, so the sandboxed
   helper never needs a writable model path. No Dart in-process fallback
   exists: a missing library, model or symbol is an honest refusal and
   the role stays fail-closed. Models are the pinned PP-OCRv6 small
   FP32 pair; the FP16 and INT8 variants stay a later lot. */
#include "job_callback.h"
#include "ocr_job_params.h"

#include "../pdf_ocr/pdf_ocr_native.h"

#include "onnxruntime_c_api.h"

#if defined(__APPLE__)

#include <dlfcn.h>
#include <mach-o/dyld.h>

#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

namespace lestang::worker {
namespace {

// The helper lives in Contents/MacOS of its XPC service bundle; the
// pinned pdfium, the onnxruntime and the OCR models ride in the
// Contents/Frameworks of the same bundle.
std::string OcrFrameworksDir() {
  char executable[4096] = {0};
  uint32_t size = sizeof(executable) - 1;
  if (_NSGetExecutablePath(executable, &size) != 0) return {};
  const std::string path(executable);
  const std::string::size_type slash = path.find_last_of('/');
  if (slash == std::string::npos) return {};
  return path.substr(0, slash) + "/../Frameworks";
}

std::string OcrBundlePath(const char* leaf) {
  const std::string dir = OcrFrameworksDir();
  if (dir.empty()) return {};
  return dir + "/" + leaf;
}

// ---------------------------------------------------------------------------
// Minimal pdfium surface of the OCR render. The plain C types of the public
// pdfium headers ride here as pointers and local structs; no pdfium header
// is needed to build the worker, exactly like the render role of main.cpp.
// ---------------------------------------------------------------------------
struct OcrPdfiumApi {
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
};

bool ResolveOcrPdfium(void* handle, OcrPdfiumApi* api, std::string* missing) {
  struct OcrPdfiumSym {
    const char* name;
    void** out;
  };
  OcrPdfiumSym syms[] = {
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
      {"FPDF_RenderPageBitmap",
       reinterpret_cast<void**>(&api->render_page_bitmap)},
      {"FPDF_ClosePage", reinterpret_cast<void**>(&api->close_page)},
      {"FPDF_CloseDocument", reinterpret_cast<void**>(&api->close_document)},
      {"FPDFBitmap_Destroy", reinterpret_cast<void**>(&api->bitmap_destroy)},
      {"FPDF_DestroyLibrary", reinterpret_cast<void**>(&api->destroy_library)},
  };
  for (auto& sym : syms) {
    *sym.out = dlsym(handle, sym.name);
    if (*sym.out == nullptr) {
      if (missing != nullptr) *missing = sym.name;
      return false;
    }
  }
  return true;
}

// Renders one page of the PDF at the requested DPI into a packed RGB
// buffer ( 3 bytes per pixel, row major, top row first ). The pdfium
// bitmap is BGRA; the conversion drops the alpha byte and swaps the
// blue and red channels so the native OCR core reads its RGB contract.
// The whole-page road keeps the 4000 pixel cap of the widest raster of
// the application and the five million pixel raster budget of the
// render role; a page beyond these answers the honest refusal.
int OcrRenderPageRgb(const std::string& pdf_path, const std::string& password,
                     int page_number, int dpi, std::vector<unsigned char>* rgb,
                     int* out_w, int* out_h, JobResult* outcome) {
  const auto fail = [outcome](const char* code, const char* message,
                              int exit_code) {
    if (outcome != nullptr) {
      *outcome = JobResult{kExitJobCallbackFailed, code, message};
    }
    return exit_code;
  };
  const std::string library_path = OcrBundlePath("libpdfium.dylib");
  void* library = dlopen(library_path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (library == nullptr) {
    return fail("pdfium_unavailable",
                "the pinned pdfium library cannot be opened", 3);
  }
  OcrPdfiumApi api{};
  std::string missing;
  if (!ResolveOcrPdfium(library, &api, &missing)) {
    dlclose(library);
    return fail("pdfium_unavailable", "a pdfium symbol is absent", 3);
  }
  api.init_library();
  void* document = api.load_document(
      pdf_path.c_str(), password.empty() ? nullptr : password.c_str());
  if (document == nullptr) {
    const unsigned long load_error = api.get_last_error();
    api.destroy_library();
    dlclose(library);
    if (load_error == 4) {
      return fail("password_refused",
                  "the document refuses the supplied password or asks for one",
                  4);
    }
    return fail("ocr_render_failed", "the document is not a loadable PDF", 4);
  }
  const int pages = api.get_page_count(document);
  if (pages < 1 || page_number > pages) {
    api.close_document(document);
    api.destroy_library();
    dlclose(library);
    return fail("ocr_render_failed",
                "the requested page is absent from the document", 4);
  }
  void* page = api.load_page(document, page_number - 1);
  if (page == nullptr) {
    api.close_document(document);
    api.destroy_library();
    dlclose(library);
    return fail("ocr_render_failed", "the requested page cannot be loaded", 4);
  }
  const float width_pt = api.get_page_width(page);
  const float height_pt = api.get_page_height(page);
  const double scale = dpi / 72.0;
  int width_px = static_cast<int>(width_pt * scale + 0.5);
  int height_px = static_cast<int>(height_pt * scale + 0.5);
  if (width_px < 1) width_px = 1;
  if (height_px < 1) height_px = 1;
  if (width_px > 4000) width_px = 4000;
  if (height_px > 4000) height_px = 4000;
  if (static_cast<long long>(width_px) * height_px > 5000000) {
    api.close_page(page);
    api.close_document(document);
    api.destroy_library();
    dlclose(library);
    return fail("ocr_render_failed", "the page exceeds the raster budget", 4);
  }
  void* bitmap = api.bitmap_create(width_px, height_px, 0);
  if (bitmap == nullptr) {
    api.close_page(page);
    api.close_document(document);
    api.destroy_library();
    dlclose(library);
    return fail("ocr_render_failed", "the render bitmap cannot be created", 5);
  }
  api.bitmap_fill_rect(bitmap, 0, 0, width_px, height_px, 0xFFFFFFFFu);
  // FPDF_ANNOT stays off: the OCR reads the bare page of the document.
  api.render_page_bitmap(bitmap, page, 0, 0, width_px, height_px, 0, 0);
  api.close_page(page);
  api.close_document(document);
  unsigned char* buffer = api.bitmap_buffer(bitmap);
  const int stride = api.bitmap_stride(bitmap);
  if (buffer == nullptr || stride < width_px * 4) {
    api.bitmap_destroy(bitmap);
    api.destroy_library();
    dlclose(library);
    return fail("ocr_render_failed", "the render bitmap layout is not readable",
                5);
  }
  rgb->assign(static_cast<size_t>(width_px) * height_px * 3, 0);
  for (int y = 0; y < height_px; ++y) {
    const unsigned char* row = buffer + static_cast<size_t>(y) * stride;
    unsigned char* out = rgb->data() + static_cast<size_t>(y) * width_px * 3;
    for (int x = 0; x < width_px; ++x) {
      // The pdfium bitmap of this build is BGRA little endian.
      out[x * 3 + 0] = row[x * 4 + 2];
      out[x * 3 + 1] = row[x * 4 + 1];
      out[x * 3 + 2] = row[x * 4 + 0];
    }
  }
  api.bitmap_destroy(bitmap);
  api.destroy_library();
  dlclose(library);
  *out_w = width_px;
  *out_h = height_px;
  return 0;
}

// ---------------------------------------------------------------------------
// The onnxruntime bridge. The library is resolved with dlopen from the
// Frameworks directory of the bundle and the API table through
// OrtGetApiBase/GetApi(ORT_API_VERSION); the worker binary links no
// onnxruntime import. The two sessions are built FromArray over the
// model bytes read from the bundle, and the output tensors of the
// runtime are borrowed by the callbacks until the next inference.
// ---------------------------------------------------------------------------
struct OcrOrtSession {
  OrtSession* session = nullptr;
  // Index of the head output: the sigmoid map of the detector, the ctc
  // logits of the recognition. The graph names pick it, the first output
  // answers when no name says so, exactly like the Dart runner.
  int head = 0;
  std::string input_name;
  std::string output_name;
};

struct OcrOrtRuntime {
  void* library = nullptr;
  const OrtApi* api = nullptr;
  OrtEnv* env = nullptr;
  OrtMemoryInfo* memory_info = nullptr;
  OrtAllocator* allocator = nullptr;
  OcrOrtSession det;
  OcrOrtSession rec;
  int rec_classes = 0;
  std::string rec_yml;
  // The borrowed outputs of the last inference of each session. They stay
  // valid until the next inference of the same session or the unload.
  OrtValue* det_output = nullptr;
  OrtValue* rec_output = nullptr;
};

OcrOrtRuntime g_ocr_ort;

void OcrOrtReleaseSession(OcrOrtSession* session) {
  if (g_ocr_ort.api != nullptr && session->session != nullptr) {
    g_ocr_ort.api->ReleaseSession(session->session);
    session->session = nullptr;
  }
}

void OcrOrtUnload() {
  if (g_ocr_ort.api != nullptr) {
    if (g_ocr_ort.det_output != nullptr) {
      g_ocr_ort.api->ReleaseValue(g_ocr_ort.det_output);
      g_ocr_ort.det_output = nullptr;
    }
    if (g_ocr_ort.rec_output != nullptr) {
      g_ocr_ort.api->ReleaseValue(g_ocr_ort.rec_output);
      g_ocr_ort.rec_output = nullptr;
    }
    OcrOrtReleaseSession(&g_ocr_ort.det);
    OcrOrtReleaseSession(&g_ocr_ort.rec);
    if (g_ocr_ort.memory_info != nullptr) {
      g_ocr_ort.api->ReleaseMemoryInfo(g_ocr_ort.memory_info);
      g_ocr_ort.memory_info = nullptr;
    }
    if (g_ocr_ort.env != nullptr) {
      g_ocr_ort.api->ReleaseEnv(g_ocr_ort.env);
      g_ocr_ort.env = nullptr;
    }
  }
  if (g_ocr_ort.library != nullptr) {
    dlclose(g_ocr_ort.library);
    g_ocr_ort.library = nullptr;
  }
  g_ocr_ort.api = nullptr;
  g_ocr_ort.allocator = nullptr;
  g_ocr_ort.rec_classes = 0;
  g_ocr_ort.rec_yml.clear();
}

bool OcrOrtReadFile(const std::string& path, std::vector<char>* out) {
  FILE* file = std::fopen(path.c_str(), "rb");
  if (file == nullptr) return false;
  std::fseek(file, 0, SEEK_END);
  const long size = std::ftell(file);
  std::fseek(file, 0, SEEK_SET);
  if (size <= 0) {
    std::fclose(file);
    return false;
  }
  out->resize(static_cast<size_t>(size));
  const size_t read = std::fread(out->data(), 1, out->size(), file);
  std::fclose(file);
  return read == out->size();
}

// Picks the head output index of a session by graph name and reads the
// input and output names of its first ports. Mirrors the Dart runner:
// the sigmoid of the detector, the ctc of the recognition, the first
// output when no name says so.
bool OcrOrtResolveSessionNames(OcrOrtSession* session, bool detection,
                               std::string* error) {
  const OrtApi* api = g_ocr_ort.api;
  size_t input_count = 0;
  size_t output_count = 0;
  if (api->SessionGetInputCount(session->session, &input_count) != nullptr ||
      api->SessionGetOutputCount(session->session, &output_count) != nullptr ||
      input_count < 1 || output_count < 1) {
    *error = "the session ports cannot be read";
    return false;
  }
  char* raw_name = nullptr;
  if (api->SessionGetInputName(session->session, 0, g_ocr_ort.allocator,
                               &raw_name) != nullptr ||
      raw_name == nullptr) {
    *error = "the session input name cannot be read";
    return false;
  }
  session->input_name = raw_name;
  api->AllocatorFree(g_ocr_ort.allocator, raw_name);
  raw_name = nullptr;
  int head = 0;
  for (size_t index = 0; index < output_count; ++index) {
    if (api->SessionGetOutputName(session->session, index,
                                  g_ocr_ort.allocator, &raw_name) != nullptr ||
        raw_name == nullptr) {
      *error = "the session output name cannot be read";
      return false;
    }
    const std::string name(raw_name);
    api->AllocatorFree(g_ocr_ort.allocator, raw_name);
    raw_name = nullptr;
    const bool match = detection
                           ? name.find("sigmoid") != std::string::npos
                           : name.find("ctc") != std::string::npos;
    if (match) {
      head = static_cast<int>(index);
      session->output_name = name;
      break;
    }
    if (index == 0) session->output_name = name;
  }
  session->head = head;
  return true;
}

bool OcrOrtLoadModel(OcrOrtSession* session, const std::vector<char>& model,
                     bool detection, std::string* error) {
  const OrtApi* api = g_ocr_ort.api;
  OrtSessionOptions* options = nullptr;
  OrtStatus* status = api->CreateSessionOptions(&options);
  if (status != nullptr || options == nullptr) {
    if (status != nullptr) api->ReleaseStatus(status);
    *error = "CreateSessionOptions refused";
    return false;
  }
  // One intra op thread: the supervised job already owns its process and
  // thread bounds, the recognition models stay single threaded like the
  // Dart worker of the earlier lots.
  api->SetIntraOpNumThreads(options, 1);
  OrtSession* session_handle = nullptr;
  status = api->CreateSessionFromArray(g_ocr_ort.env, model.data(),
                                       model.size(), options, &session_handle);
  api->ReleaseSessionOptions(options);
  if (status != nullptr || session_handle == nullptr) {
    if (status != nullptr) {
      *error = api->GetErrorMessage(status);
      api->ReleaseStatus(status);
    } else {
      *error = "CreateSessionFromArray refused";
    }
    return false;
  }
  session->session = session_handle;
  return OcrOrtResolveSessionNames(session, detection, error);
}

// Loads the runtime, the pinned models and the dictionary on the first
// OCR job of the process. Every failure leaves the role fail-closed with
// an honest error string; a later job retries the whole load.
bool OcrOrtEnsureLoaded(std::string* error) {
  if (g_ocr_ort.det.session != nullptr && g_ocr_ort.rec.session != nullptr) {
    return true;
  }
  OcrOrtUnload();
  const std::string library_path = OcrBundlePath("libonnxruntime.dylib");
  g_ocr_ort.library = dlopen(library_path.c_str(), RTLD_NOW | RTLD_LOCAL);
  if (g_ocr_ort.library == nullptr) {
    *error = "libonnxruntime.dylib cannot be opened";
    OcrOrtUnload();
    return false;
  }
  using OrtGetApiBaseFn = const OrtApiBase* (*)(void);
  const OrtGetApiBaseFn get_api_base =
      reinterpret_cast<OrtGetApiBaseFn>(
          dlsym(g_ocr_ort.library, "OrtGetApiBase"));
  if (get_api_base == nullptr) {
    *error = "OrtGetApiBase is absent";
    OcrOrtUnload();
    return false;
  }
  const OrtApiBase* base = get_api_base();
  if (base == nullptr || base->GetApi == nullptr) {
    *error = "the ORT api base is absent";
    OcrOrtUnload();
    return false;
  }
  g_ocr_ort.api = base->GetApi(ORT_API_VERSION);
  if (g_ocr_ort.api == nullptr) {
    *error = "the ORT API version is unsupported";
    OcrOrtUnload();
    return false;
  }
  const OrtApi* api = g_ocr_ort.api;
  OrtStatus* status = api->CreateEnv(ORT_LOGGING_LEVEL_WARNING, "lestang-ocr",
                                     &g_ocr_ort.env);
  if (status != nullptr || g_ocr_ort.env == nullptr) {
    if (status != nullptr) api->ReleaseStatus(status);
    *error = "CreateEnv refused";
    OcrOrtUnload();
    return false;
  }
  status = api->CreateCpuMemoryInfo(OrtArenaAllocator, OrtMemTypeDefault,
                                    &g_ocr_ort.memory_info);
  if (status != nullptr || g_ocr_ort.memory_info == nullptr) {
    if (status != nullptr) api->ReleaseStatus(status);
    *error = "CreateCpuMemoryInfo refused";
    OcrOrtUnload();
    return false;
  }
  status = api->GetAllocatorWithDefaultOptions(&g_ocr_ort.allocator);
  if (status != nullptr || g_ocr_ort.allocator == nullptr) {
    if (status != nullptr) api->ReleaseStatus(status);
    *error = "GetAllocatorWithDefaultOptions refused";
    OcrOrtUnload();
    return false;
  }
  std::vector<char> det_model;
  std::vector<char> rec_model;
  std::vector<char> rec_yml;
  if (!OcrOrtReadFile(OcrBundlePath("ppocrv6_small_det.onnx"), &det_model) ||
      !OcrOrtReadFile(OcrBundlePath("ppocrv6_small_rec.onnx"), &rec_model) ||
      !OcrOrtReadFile(OcrBundlePath("ppocrv6_small_rec.yml"), &rec_yml)) {
    *error = "the pinned OCR models cannot be read from the bundle";
    OcrOrtUnload();
    return false;
  }
  g_ocr_ort.rec_yml.assign(rec_yml.data(), rec_yml.size());
  while (!g_ocr_ort.rec_yml.empty() &&
         g_ocr_ort.rec_yml.back() == '\0') {
    g_ocr_ort.rec_yml.pop_back();
  }
  if (!OcrOrtLoadModel(&g_ocr_ort.det, det_model, true, error) ||
      !OcrOrtLoadModel(&g_ocr_ort.rec, rec_model, false, error)) {
    OcrOrtUnload();
    return false;
  }
  // The recognition head classes are the dictionary characters plus the
  // blank and the trailing space, exactly like the Dart runner pins.
  const int dict_size = pdfo_dict_size(g_ocr_ort.rec_yml.c_str());
  if (dict_size <= 0) {
    *error = "the recognition dictionary cannot be read";
    OcrOrtUnload();
    return false;
  }
  g_ocr_ort.rec_classes = dict_size + 2;
  return true;
}

// Runs one session over the CHW input the core prepared and lends the
// head output tensor of the runtime. The previous borrowed output of the
// session is released first; the caller reads the tensor before the next
// inference, exactly like the Dart releaseOutputs contract.
bool OcrOrtRun(OcrOrtSession* session, OrtValue** borrowed_output,
               const float* chw, int w, int h, std::string* error) {
  const OrtApi* api = g_ocr_ort.api;
  if (*borrowed_output != nullptr) {
    api->ReleaseValue(*borrowed_output);
    *borrowed_output = nullptr;
  }
  const int64_t shape[4] = {1, 3, h, w};
  const size_t floats = static_cast<size_t>(3) * w * h;
  OrtValue* input = nullptr;
  OrtStatus* status = api->CreateTensorWithDataAsOrtValue(
      g_ocr_ort.memory_info, const_cast<float*>(chw), floats * sizeof(float),
      shape, 4, ONNX_TENSOR_ELEMENT_DATA_TYPE_FLOAT, &input);
  if (status != nullptr || input == nullptr) {
    if (status != nullptr) {
      *error = api->GetErrorMessage(status);
      api->ReleaseStatus(status);
    } else {
      *error = "the input tensor cannot be created";
    }
    return false;
  }
  const char* input_names[1] = {session->input_name.c_str()};
  const OrtValue* inputs[1] = {input};
  const char* output_names[1] = {session->output_name.c_str()};
  OrtValue* output = nullptr;
  status = api->Run(session->session, nullptr, input_names, inputs, 1,
                    output_names, 1, &output);
  api->ReleaseValue(input);
  if (status != nullptr || output == nullptr) {
    if (status != nullptr) {
      *error = api->GetErrorMessage(status);
      api->ReleaseStatus(status);
    } else {
      *error = "the inference refused";
    }
    return false;
  }
  *borrowed_output = output;
  return true;
}

bool OcrOrtTensorShape(OrtValue* value, std::vector<int64_t>* dims,
                       size_t* elements, std::string* error) {
  const OrtApi* api = g_ocr_ort.api;
  OrtTensorTypeAndShapeInfo* info = nullptr;
  OrtStatus* status = api->GetTensorTypeAndShape(value, &info);
  if (status != nullptr || info == nullptr) {
    if (status != nullptr) {
      *error = api->GetErrorMessage(status);
      api->ReleaseStatus(status);
    } else {
      *error = "the output shape cannot be read";
    }
    return false;
  }
  size_t dims_count = 0;
  status = api->GetDimensionsCount(info, &dims_count);
  if (status != nullptr || dims_count > 8) {
    if (status != nullptr) api->ReleaseStatus(status);
    api->ReleaseTensorTypeAndShapeInfo(info);
    *error = "the output rank is not readable";
    return false;
  }
  dims->assign(static_cast<size_t>(dims_count), 0);
  if (dims_count > 0) {
    status = api->GetDimensions(info, dims->data(), dims_count);
    if (status != nullptr) {
      api->ReleaseStatus(status);
      api->ReleaseTensorTypeAndShapeInfo(info);
      *error = "the output dimensions cannot be read";
      return false;
    }
  }
  status = api->GetTensorShapeElementCount(info, elements);
  api->ReleaseTensorTypeAndShapeInfo(info);
  if (status != nullptr) {
    api->ReleaseStatus(status);
    *error = "the output element count cannot be read";
    return false;
  }
  return true;
}

// The two callbacks of the native OCR core. A callback never throws and
// never lets an exception cross the C boundary: any failure answers a
// negative code and the core fails the page instead of answering a
// partial text.
int OcrOrtDetectCallback(void* ctx, const float* chw, int w, int h,
                         const float** out, int* out_length, int* out_w,
                         int* out_h) {
  (void)ctx;
  if (out == nullptr || out_length == nullptr || out_w == nullptr ||
      out_h == nullptr || chw == nullptr || w <= 0 || h <= 0) {
    return -2;
  }
  std::string error;
  if (!OcrOrtEnsureLoaded(&error)) return -3;
  if (!OcrOrtRun(&g_ocr_ort.det, &g_ocr_ort.det_output, chw, w, h, &error)) {
    return -3;
  }
  std::vector<int64_t> dims;
  size_t elements = 0;
  if (!OcrOrtTensorShape(g_ocr_ort.det_output, &dims, &elements, &error)) {
    return -3;
  }
  // The detection map answers the SAME h and w as its input, row major
  // [h][w], the sigmoid head of the graph: 1 x 1 x h x w.
  if (dims.size() != 4 || dims[0] != 1 || dims[1] != 1 || dims[2] != h ||
      dims[3] != w || elements != static_cast<size_t>(w) * h) {
    return -3;
  }
  void* data = nullptr;
  if (g_ocr_ort.api->GetTensorMutableData(g_ocr_ort.det_output, &data) !=
          nullptr ||
      data == nullptr) {
    return -3;
  }
  *out = reinterpret_cast<const float*>(data);
  *out_length = w * h;
  *out_w = w;
  *out_h = h;
  return 0;
}

int OcrOrtRecognizeCallback(void* ctx, const float* chw, int w, int h,
                            const float** out, int* out_length, int* steps,
                            int* classes, const PdfoRecTrace* trace) {
  (void)ctx;
  (void)trace;
  if (out == nullptr || out_length == nullptr || steps == nullptr ||
      classes == nullptr || chw == nullptr || w <= 0 || h <= 0) {
    return -2;
  }
  std::string error;
  if (!OcrOrtEnsureLoaded(&error)) return -3;
  if (!OcrOrtRun(&g_ocr_ort.rec, &g_ocr_ort.rec_output, chw, w, h, &error)) {
    return -3;
  }
  std::vector<int64_t> dims;
  size_t elements = 0;
  if (!OcrOrtTensorShape(g_ocr_ort.rec_output, &dims, &elements, &error)) {
    return -3;
  }
  int64_t rec_steps = 0;
  int64_t rec_classes = 0;
  if (dims.size() == 3 && dims[0] == 1) {
    rec_steps = dims[1];
    rec_classes = dims[2];
  } else if (dims.size() == 2) {
    rec_steps = dims[0];
    rec_classes = dims[1];
  } else {
    return -3;
  }
  if (rec_steps <= 0 || rec_classes != g_ocr_ort.rec_classes ||
      elements != static_cast<size_t>(rec_steps) * rec_classes) {
    return -3;
  }
  void* data = nullptr;
  if (g_ocr_ort.api->GetTensorMutableData(g_ocr_ort.rec_output, &data) !=
          nullptr ||
      data == nullptr) {
    return -3;
  }
  *out = reinterpret_cast<const float*>(data);
  *out_length = static_cast<int>(elements);
  *steps = static_cast<int>(rec_steps);
  *classes = static_cast<int>(rec_classes);
  return 0;
}

// ---------------------------------------------------------------------------
// The OCR role handler. The page is rendered to RGB, the native core walks
// the whole pipeline with the onnxruntime callbacks and the answer rides
// the plain output file as JSON: the recognized text and one entry per
// word with its box in page raster coordinates, its mean confidence and
// its text. The buffers stay generous like the Dart worker and a short
// buffer answers -1 with the counts that size the single retry; a
// malformed count beyond the ceilings answers the refusal instead of an
// unbounded allocation.
// ---------------------------------------------------------------------------
constexpr int kOcrWordsCap = 8192;
constexpr int kOcrTextCap = 1 << 20;
constexpr int kOcrWordsMaxCap = 1 << 20;
constexpr int kOcrTextMaxCap = 64 << 20;

std::string OcrJsonEscape(const char* data, int length) {
  std::string escaped;
  for (int i = 0; i < length; ++i) {
    const unsigned char c = static_cast<unsigned char>(data[i]);
    switch (c) {
      case '"':
        escaped += "\\\"";
        break;
      case '\\':
        escaped += "\\\\";
        break;
      case '\n':
        escaped += "\\n";
        break;
      case '\r':
        escaped += "\\r";
        break;
      case '\t':
        escaped += "\\t";
        break;
      default:
        if (c < 0x20) {
          char unicode[8];
          std::snprintf(unicode, sizeof(unicode), "\\u%04x", c);
          escaped += unicode;
        } else {
          escaped += static_cast<char>(c);
        }
    }
  }
  return escaped;
}

JobResult RunOcrJobCallback(const JobRequest& request) {
  OcrJobParams ocr_params;
  if (!request.role_params.empty() &&
      !ParseOcrJobParams(request.role_params, &ocr_params)) {
    return JobResult{kExitInvalidRequest, "invalid_params",
                     "the role params are not an accepted OCR request"};
  }
  std::string error;
  if (!OcrOrtEnsureLoaded(&error)) {
    return JobResult{kExitJobCallbackFailed, "ocr_runtime_unavailable",
                     "the native OCR runtime is unavailable: " + error};
  }
  std::vector<unsigned char> rgb;
  int width_px = 0;
  int height_px = 0;
  JobResult outcome;
  const int render_exit = OcrRenderPageRgb(
      request.input_path, request.password, ocr_params.page, ocr_params.dpi,
      &rgb, &width_px, &height_px, &outcome);
  if (render_exit != 0) {
    if (outcome.error_code.empty()) {
      return JobResult{kExitJobCallbackFailed, "ocr_render_failed",
                       "the OCR render handler refused the job"};
    }
    return outcome;
  }
  const long long rgb_length =
      static_cast<long long>(width_px) * height_px * 3;
  if (rgb_length <= 0 || rgb_length > 0x7fffffff ||
      rgb_length != static_cast<long long>(rgb.size())) {
    return JobResult{kExitJobCallbackFailed, "ocr_failed",
                     "the rendered raster is outside the capacity contract"};
  }
  const int rgb_capacity = static_cast<int>(rgb_length);
  const long long yml_length =
      static_cast<long long>(g_ocr_ort.rec_yml.size()) + 1;
  if (yml_length <= 0 || yml_length > 0x7fffffff) {
    return JobResult{kExitJobCallbackFailed, "ocr_failed",
                     "the recognition dictionary is too large"};
  }
  const int yml_capacity = static_cast<int>(yml_length);
  // The generous first buffers of the Dart worker: the core answers -1
  // with the counts of the refusal when they fall short, and the single
  // retry sizes them exactly. The pipeline never walks twice on an
  // ordinary page.
  int words_cap = kOcrWordsCap;
  int text_cap = kOcrTextCap;
  std::vector<PdfoWord> words;
  std::vector<char> text;
  int words_needed = 0;
  int text_needed = 0;
  int rc = -1;
  for (int attempt = 0; attempt < 2; ++attempt) {
    words.assign(static_cast<size_t>(words_cap), PdfoWord{});
    text.assign(static_cast<size_t>(text_cap), 0);
    words_needed = 0;
    text_needed = 0;
    rc = pdfo_recognize_rgb_ex(
        rgb.data(), width_px, height_px, rgb_capacity,
        g_ocr_ort.rec_yml.c_str(), yml_capacity, &OcrOrtDetectCallback,
        nullptr, &OcrOrtRecognizeCallback, nullptr, words.data(), words_cap,
        text.data(), text_cap, &words_needed, &text_needed);
    if (rc != -1) break;
    if (attempt == 1 || words_needed < 0 || text_needed < 0 ||
        words_needed > kOcrWordsMaxCap || text_needed > kOcrTextMaxCap) {
      const char* detail = pdfo_last_error();
      return JobResult{kExitJobCallbackFailed, "ocr_failed",
                       std::string("the OCR core refused the page: ") +
                           (detail == nullptr ? "" : detail)};
    }
    words_cap = words_needed;
    text_cap = text_needed;
  }
  if (rc < 0) {
    const char* detail = pdfo_last_error();
    return JobResult{kExitJobCallbackFailed, "ocr_failed",
                     std::string("the OCR core refused the page: ") +
                         (detail == nullptr ? "" : detail)};
  }
  if (words_needed < 0 || text_needed < 0 || words_needed > rc ||
      words_needed > kOcrWordsMaxCap || text_needed > kOcrTextMaxCap) {
    return JobResult{kExitJobCallbackFailed, "ocr_failed",
                     "the OCR core answered malformed counts"};
  }
  words.resize(static_cast<size_t>(words_needed));
  text.resize(static_cast<size_t>(text_needed));
  std::string json = "{\"page\":";
  json += std::to_string(ocr_params.page);
  json += ",\"width\":";
  json += std::to_string(width_px);
  json += ",\"height\":";
  json += std::to_string(height_px);
  json += ",\"text\":\"";
  json += OcrJsonEscape(text.data(), text_needed);
  json += "\",\"words\":[";
  for (int i = 0; i < words_needed; ++i) {
    const PdfoWord& word = words[static_cast<size_t>(i)];
    if (i > 0) json += ",";
    json += "{\"x\":";
    json += std::to_string(word.x);
    json += ",\"y\":";
    json += std::to_string(word.y);
    json += ",\"w\":";
    json += std::to_string(word.w);
    json += ",\"h\":";
    json += std::to_string(word.h);
    json += ",\"score\":";
    json += std::to_string(word.score);
    json += ",\"text\":\"";
    json += OcrJsonEscape(text.data() + word.textOff, word.textLen);
    json += "\"}";
  }
  json += "]}";
  return WriteJobOutput(request, json, JobOutputLimitBytes(request));
}

// The OCR role handler registers beside the backend adapter during static
// initialization of the helper target only. The standalone self-test
// binaries of the CI do not link this translation unit, so they keep
// answering role_handler_unavailable for the ocr role.
[[maybe_unused]] const bool g_ocr_handler_registered =
    RegisterJobCallbackHandler(lestang::sandbox::WorkerRole::kOcr,
                               RunOcrJobCallback);

}  // namespace
}  // namespace lestang::worker

#endif  // defined(__APPLE__)
