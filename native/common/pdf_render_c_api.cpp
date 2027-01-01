#include "pdf_render_c_api_internal.h"

#include "pdf_render_core.h"
#include "pdf_render_platform.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <exception>
#include <filesystem>
#include <fstream>
#include <limits>
#include <new>
#include <string>
#include <vector>

namespace {

class ScopedSecret {
 public:
  explicit ScopedSecret(const char* password)
      : value_(password == nullptr ? "" : password) {}
  ~ScopedSecret() { LestangPdfRenderContext::VolatileZero(value_); }

  const std::string& value() const { return value_; }

 private:
  std::string value_;
};

void CopyError(const std::string& message, char* error, int error_capacity) {
  if (error == nullptr || error_capacity <= 0) return;
  std::snprintf(error, static_cast<std::size_t>(error_capacity), "%s",
                message.c_str());
}

bool OwnsDocument(const LestangPdfRenderContext* context,
                  const LestangPdfDocument* document) {
  return context != nullptr && document != nullptr &&
         document->context == context &&
         context->documents.find(const_cast<LestangPdfDocument*>(document)) !=
             context->documents.end();
}

bool WritePackedTile(const std::string& path,
                     const lestang::pdf_render::RenderResult& result,
                     std::string* error) {
  if (path.empty()) {
    if (error != nullptr) *error = "empty tile output path";
    return false;
  }
  const std::filesystem::path output =
      lestang::pdf_render::FilesystemPathFromUtf8(path);
  std::ofstream stream(output, std::ios::binary | std::ios::trunc);
  if (!stream.is_open()) {
    if (error != nullptr) *error = "the tile output cannot be opened";
    return false;
  }
  const std::size_t bytes = result.pixels.size();
  stream.write(reinterpret_cast<const char*>(result.pixels.data()),
               static_cast<std::streamsize>(bytes));
  stream.flush();
  const bool ok = stream.good() && bytes == result.descriptor.bytes;
  stream.close();
  if (!ok || stream.fail()) {
    std::error_code ignored;
    std::filesystem::remove(output, ignored);
    if (error != nullptr) *error = "the tile output could not be written exactly";
    return false;
  }
  return true;
}

LestangPdfDocument* OpenFailure(LestangPdfDocument* document,
                                const std::string& message, char* error,
                                int error_capacity) {
  if (document != nullptr) {
    if (document->context != nullptr && document->handle != nullptr) {
      document->context->core.CloseDocument(document->handle);
    }
    LestangPdfRenderContext::ReleaseDocumentExtras(document);
    LestangPdfRenderContext::VolatileZero(document->memory);
    delete document;
  }
  CopyError(message, error, error_capacity);
  return nullptr;
}

}  // namespace

LestangPdfRenderContext* LestangPdfRenderContextCreate(
    const char* library_path, char* error, int error_capacity) {
  LestangPdfRenderContext* context = nullptr;
  try {
    context = new (std::nothrow) LestangPdfRenderContext();
    if (context == nullptr) {
      CopyError("the portable render context cannot be allocated", error,
                error_capacity);
      return nullptr;
    }
    const std::string path = library_path == nullptr ? "" : library_path;
    std::string open_error;
    if (!context->core.Open(path, &open_error)) {
      CopyError(open_error, error, error_capacity);
      delete context;
      return nullptr;
    }
    return context;
  } catch (const std::exception& exception) {
    CopyError(exception.what(), error, error_capacity);
  } catch (...) {
    CopyError("unknown portable context failure", error, error_capacity);
  }
  delete context;
  return nullptr;
}

void LestangPdfRenderContextDispose(LestangPdfRenderContext* context) {
  delete context;
}

LestangPdfDocument* LestangPdfDocumentOpenFile(
    LestangPdfRenderContext* context, const char* input_path,
    const char* password, char* error, int error_capacity) {
  using lestang::pdf_render::RenderError;
  LestangPdfDocument* document = nullptr;
  try {
    if (context == nullptr || input_path == nullptr || input_path[0] == '\0') {
      return OpenFailure(nullptr, "invalid portable file open", error,
                         error_capacity);
    }
    document = new (std::nothrow) LestangPdfDocument();
    if (document == nullptr) {
      return OpenFailure(nullptr, "the portable document cannot be allocated",
                         error, error_capacity);
    }
    document->context = context;
    ScopedSecret secret(password);
    const RenderError opened = context->core.OpenDocument(
        input_path, secret.value(), &document->handle);
    if (opened != RenderError::kNone) {
      return OpenFailure(document, context->core.last_error(), error,
                         error_capacity);
    }
    context->documents.insert(document);
    return document;
  } catch (const std::exception& exception) {
    return OpenFailure(document, exception.what(), error, error_capacity);
  } catch (...) {
    return OpenFailure(document, "unknown portable file open failure", error,
                       error_capacity);
  }
}

LestangPdfDocument* LestangPdfDocumentOpenMemory(
    LestangPdfRenderContext* context, const void* input_bytes,
    unsigned long long input_size, const char* password, char* error,
    int error_capacity) {
  using lestang::pdf_render::RenderError;
  LestangPdfDocument* document = nullptr;
  try {
    if (context == nullptr || input_bytes == nullptr || input_size == 0 ||
        input_size > lestang::pdf_render::kMaxPortableDocumentBytes ||
        input_size > static_cast<unsigned long long>(
                         std::numeric_limits<std::size_t>::max())) {
      return OpenFailure(nullptr, "invalid portable memory open", error,
                         error_capacity);
    }
    document = new (std::nothrow) LestangPdfDocument();
    if (document == nullptr) {
      return OpenFailure(nullptr, "the portable document cannot be allocated",
                         error, error_capacity);
    }
    document->context = context;
    document->memory.resize(static_cast<std::size_t>(input_size));
    std::memcpy(document->memory.data(), input_bytes,
                static_cast<std::size_t>(input_size));
    ScopedSecret secret(password);
    const RenderError opened = context->core.OpenDocumentMemory(
        document->memory.data(), document->memory.size(), secret.value(),
        &document->handle);
    if (opened != RenderError::kNone) {
      return OpenFailure(document, context->core.last_error(), error,
                         error_capacity);
    }
    context->documents.insert(document);
    return document;
  } catch (const std::exception& exception) {
    return OpenFailure(document, exception.what(), error, error_capacity);
  } catch (...) {
    return OpenFailure(document, "unknown portable memory open failure", error,
                       error_capacity);
  }
}

int LestangPdfDocumentClose(LestangPdfDocument* document, char* error,
                            int error_capacity) {
  using lestang::pdf_render::RenderError;
  if (document == nullptr || document->context == nullptr) {
    CopyError("invalid portable document close", error, error_capacity);
    return static_cast<int>(RenderError::kInvalidArgument);
  }
  LestangPdfRenderContext* context = document->context;
  const auto found = context->documents.find(document);
  if (found == context->documents.end()) {
    CopyError("the portable document is not owned by this context", error,
              error_capacity);
    return static_cast<int>(RenderError::kContextInvalid);
  }
  context->documents.erase(found);
  const RenderError closed = context->core.CloseDocument(document->handle);
  LestangPdfRenderContext::ReleaseDocumentExtras(document);
  LestangPdfRenderContext::VolatileZero(document->memory);
  delete document;
  if (closed != RenderError::kNone) {
    CopyError(context->core.last_error(), error, error_capacity);
    return static_cast<int>(closed);
  }
  return 0;
}

int LestangPdfDocumentGetPageCount(LestangPdfDocument* document,
                                   int* out_count, char* error,
                                   int error_capacity) {
  using lestang::pdf_render::RenderError;
  try {
    if (out_count != nullptr) *out_count = 0;
    if (out_count == nullptr || document == nullptr ||
        document->context == nullptr ||
        !OwnsDocument(document->context, document)) {
      CopyError("invalid portable page count request", error, error_capacity);
      return static_cast<int>(RenderError::kInvalidArgument);
    }
    LestangPdfRenderContext* context = document->context;
    const RenderError counted =
        context->core.GetPageCount(document->handle, out_count);
    if (counted != RenderError::kNone) {
      CopyError(context->core.last_error(), error, error_capacity);
    }
    return static_cast<int>(counted);
  } catch (const std::exception& exception) {
    CopyError(exception.what(), error, error_capacity);
    return static_cast<int>(RenderError::kDocumentLoad);
  } catch (...) {
    CopyError("unknown portable page count failure", error, error_capacity);
    return static_cast<int>(RenderError::kDocumentLoad);
  }
}

int LestangPdfDocumentGetPageSize(LestangPdfDocument* document,
                                  int page_index, double* out_width,
                                  double* out_height, char* error,
                                  int error_capacity) {
  using lestang::pdf_render::RenderError;
  try {
    if (out_width != nullptr) *out_width = 0.0;
    if (out_height != nullptr) *out_height = 0.0;
    if (out_width == nullptr || out_height == nullptr || document == nullptr ||
        document->context == nullptr ||
        !OwnsDocument(document->context, document)) {
      CopyError("invalid portable page size request", error, error_capacity);
      return static_cast<int>(RenderError::kInvalidArgument);
    }
    LestangPdfRenderContext* context = document->context;
    lestang::pdf_render::PageSizePoints size{};
    const RenderError measured = context->core.GetPageSize(
        document->handle, page_index, &size);
    if (measured != RenderError::kNone) {
      CopyError(context->core.last_error(), error, error_capacity);
      return static_cast<int>(measured);
    }
    *out_width = size.width;
    *out_height = size.height;
    return 0;
  } catch (const std::exception& exception) {
    CopyError(exception.what(), error, error_capacity);
    return static_cast<int>(RenderError::kPageLoad);
  } catch (...) {
    CopyError("unknown portable page size failure", error, error_capacity);
    return static_cast<int>(RenderError::kPageLoad);
  }
}

namespace {

int RenderTileInternal(LestangPdfRenderContext* context,
                       LestangPdfDocument* document,
                       const LestangPdfRenderRequestC* request,
                       const LestangPdfRenderBudgetC* budget,
                       void* output_buffer,
                       unsigned long long output_capacity,
                       LestangPdfTileInfo* out_info, char* error,
                       int error_capacity) {
  using lestang::pdf_render::RenderError;
  try {
    if (out_info != nullptr) *out_info = LestangPdfTileInfo{};
    const bool buffer_output = output_buffer != nullptr;
    const bool invalid_route =
        request == nullptr ||
        (buffer_output
             ? request->output_path != nullptr || output_capacity == 0
             : request->output_path == nullptr);
    if (context == nullptr || request == nullptr || out_info == nullptr ||
        invalid_route || !OwnsDocument(context, document)) {
      CopyError("invalid portable render request or output route", error,
                error_capacity);
      return static_cast<int>(RenderError::kInvalidArgument);
    }

    lestang::pdf_render::RenderRequest portable;
    portable.page_index = request->page_index;
    portable.scale = request->scale;
    portable.rotation_quarter_turns = request->rotation_quarter_turns;
    portable.crop = lestang::pdf_render::CropRectPoints{
        request->crop_x, request->crop_y, request->crop_width,
        request->crop_height};
    portable.annotations = request->annotations != 0;
    if (budget != nullptr) {
      if (budget->max_side_px == 0 || budget->max_pixels == 0 ||
          budget->max_transport_bytes == 0 ||
          budget->max_side_px >
              static_cast<unsigned long long>(
                  lestang::pdf_render::kMaxJpegSidePx) ||
          budget->max_pixels >
              static_cast<unsigned long long>(
                  lestang::pdf_render::kMaxJpegPixels) ||
          budget->max_transport_bytes >
              static_cast<unsigned long long>(
                  lestang::pdf_render::kMaxJpegPixelBytes)) {
        CopyError("invalid portable render budget", error, error_capacity);
        return static_cast<int>(RenderError::kTileBudget);
      }
      portable.budget = lestang::pdf_render::RenderBudget{
          static_cast<int>(budget->max_side_px),
          static_cast<std::int64_t>(budget->max_pixels),
          static_cast<std::size_t>(budget->max_transport_bytes)};
    }
    const std::size_t capacity =
        output_capacity >=
                static_cast<unsigned long long>(
                    std::numeric_limits<std::size_t>::max())
            ? std::numeric_limits<std::size_t>::max()
            : static_cast<std::size_t>(output_capacity);
    lestang::pdf_render::RenderResult result;
    const RenderError rendered = context->core.RenderTile(
        document->handle, portable, &result,
        static_cast<unsigned char*>(output_buffer), capacity);
    if (rendered != RenderError::kNone) {
      CopyError(context->core.last_error(), error, error_capacity);
      return static_cast<int>(rendered);
    }

    if (!buffer_output) {
      std::string write_error;
      if (!WritePackedTile(request->output_path, result, &write_error)) {
        CopyError(write_error, error, error_capacity);
        return static_cast<int>(RenderError::kOutputWrite);
      }
    }
    *out_info = LestangPdfTileInfo{
        result.descriptor.width, result.descriptor.height,
        result.descriptor.stride, static_cast<int>(result.descriptor.bytes),
        LESTANG_PDF_FORMAT_BGRA8888, LESTANG_PDF_ORIENTATION_TOP_DOWN};
    return 0;
  } catch (const std::exception& exception) {
    CopyError(exception.what(), error, error_capacity);
    return static_cast<int>(RenderError::kRenderFailed);
  } catch (...) {
    CopyError("unknown portable render failure", error, error_capacity);
    return static_cast<int>(RenderError::kRenderFailed);
  }
}

}  // namespace

int LestangPdfRenderTile(LestangPdfRenderContext* context,
                         LestangPdfDocument* document,
                         const LestangPdfRenderRequestC* request,
                         LestangPdfTileInfo* out_info, char* error,
                         int error_capacity) {
  return RenderTileInternal(context, document, request, nullptr, nullptr, 0,
                            out_info, error, error_capacity);
}

int LestangPdfRenderTileToBuffer(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const LestangPdfRenderRequestC* request, void* output_buffer,
    unsigned long long output_capacity, LestangPdfTileInfo* out_info,
    char* error, int error_capacity) {
  return RenderTileInternal(context, document, request, nullptr, output_buffer,
                            output_capacity, out_info, error, error_capacity);
}

int LestangPdfRenderTileToBufferWithBudget(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const LestangPdfRenderRequestC* request,
    const LestangPdfRenderBudgetC* budget, void* output_buffer,
    unsigned long long output_capacity, LestangPdfTileInfo* out_info,
    char* error, int error_capacity) {
  return RenderTileInternal(context, document, request, budget, output_buffer,
                            output_capacity, out_info, error, error_capacity);
}

const char* LestangPdfRenderPortableVersion() {
  return lestang::pdf_render::kPortablePdfiumVersion;
}

