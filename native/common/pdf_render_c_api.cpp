#include "pdf_render_c_api.h"

#include "pdf_render_core.h"

#include <cstdio>
#include <cstring>
#include <exception>
#include <filesystem>
#include <fstream>
#include <map>
#include <new>
#include <string>

struct LestangPdfRenderContext {
  lestang::pdf_render::PdfiumCore core;
  std::map<std::string, void*> documents;

  ~LestangPdfRenderContext() {
    for (const auto& entry : documents) core.CloseDocument(entry.second);
    documents.clear();
    core.Close();
  }
};

namespace {

void CopyError(const std::string& message, char* error, int error_capacity) {
  if (error == nullptr || error_capacity <= 0) return;
  std::snprintf(error, static_cast<std::size_t>(error_capacity), "%s",
                message.c_str());
}

std::string DocumentKey(const std::string& path, const std::string& password) {
  std::string key = path;
  key.push_back('\0');
  key += password;
  return key;
}

bool WritePackedTile(const std::string& path,
                     const lestang::pdf_render::RenderResult& result,
                     std::string* error) {
  if (path.empty()) {
    if (error != nullptr) *error = "empty tile output path";
    return false;
  }
  const std::filesystem::path output = std::filesystem::u8path(path);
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

int LestangPdfRenderTile(LestangPdfRenderContext* context,
                         const LestangPdfRenderRequestC* request,
                         LestangPdfTileInfo* out_info, char* error,
                         int error_capacity) {
  using lestang::pdf_render::RenderError;
  try {
  if (out_info != nullptr) *out_info = LestangPdfTileInfo{};
  if (context == nullptr || request == nullptr || out_info == nullptr ||
      request->input_path == nullptr || request->output_path == nullptr) {
    CopyError("invalid portable render request", error, error_capacity);
    return static_cast<int>(RenderError::kInvalidArgument);
  }

  const std::string path = request->input_path;
  const std::string password =
      request->password == nullptr ? "" : request->password;
  const std::string key = DocumentKey(path, password);
  auto found = context->documents.find(key);
  if (found == context->documents.end()) {
    void* document = nullptr;
    const RenderError opened =
        context->core.OpenDocument(path, password, &document);
    if (opened != RenderError::kNone) {
      CopyError(context->core.last_error(), error, error_capacity);
      return static_cast<int>(opened);
    }
    found = context->documents.emplace(key, document).first;
  }

  lestang::pdf_render::RenderRequest portable;
  portable.page_index = request->page_index;
  portable.scale = request->scale;
  portable.rotation_quarter_turns = request->rotation_quarter_turns;
  portable.crop = lestang::pdf_render::CropRectPoints{
      request->crop_x, request->crop_y, request->crop_width,
      request->crop_height};
  portable.annotations = request->annotations != 0;
  lestang::pdf_render::RenderResult result;
  const RenderError rendered =
      context->core.RenderTile(found->second, portable, &result);
  if (rendered != RenderError::kNone) {
    CopyError(context->core.last_error(), error, error_capacity);
    return static_cast<int>(rendered);
  }

  std::string write_error;
  if (!WritePackedTile(request->output_path, result, &write_error)) {
    CopyError(write_error, error, error_capacity);
    return static_cast<int>(RenderError::kOutputWrite);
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

const char* LestangPdfRenderPortableVersion() {
  return lestang::pdf_render::kPortablePdfiumVersion;
}
