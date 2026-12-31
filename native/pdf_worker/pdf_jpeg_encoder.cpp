#include "pdf_jpeg_encoder.h"

#include "../common/pdf_render_contract.h"
#include "../common/pdf_render_platform.h"

#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

#define STB_IMAGE_WRITE_STATIC
// The vendor header recommends static inline for this exact situation: only
// the JPEG callback entry point is used, and the other internal entry points
// must not become unused-function warnings under the worker's /W4 /WX build.
#define STBIWDEF static inline
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "../image_convert/vendor/stb_image_write.h"

namespace lestang::pdf_worker {
namespace {

namespace fs = std::filesystem;
using pdf_render::RenderError;

struct JPEGWriter {
  std::ofstream stream;
  std::size_t limit = 0;
  std::size_t bytes = 0;
  bool ok = true;
};

void WriteJPEGChunk(void* context, void* data, int size) {
  JPEGWriter* writer = static_cast<JPEGWriter*>(context);
  if (writer == nullptr || data == nullptr || size < 0 || !writer->ok) return;
  const std::size_t chunk = static_cast<std::size_t>(size);
  if (chunk > writer->limit - writer->bytes) {
    writer->ok = false;
    return;
  }
  writer->stream.write(static_cast<const char*>(data),
                       static_cast<std::streamsize>(chunk));
  if (!writer->stream) {
    writer->ok = false;
    return;
  }
  writer->bytes += chunk;
}

std::uint64_t Fnv1a(const std::vector<unsigned char>& bytes) {
  std::uint64_t hash = 14695981039346656037ull;
  for (const unsigned char byte : bytes) {
    hash ^= byte;
    hash *= 1099511628211ull;
  }
  return hash;
}

}  // namespace

bool EncodeBgraMemoryToJpeg(const unsigned char* bgra,
                            std::size_t bgra_bytes,
                            const std::string& output_path, int width,
                            int height, int stride, bool invert, int quality,
                            unsigned long long* encoded_bytes,
                            std::string* error) {
  if (encoded_bytes != nullptr) *encoded_bytes = 0;
  if (error != nullptr) error->clear();
  const auto fail = [error](const std::string& message) {
    if (error != nullptr) *error = message;
    return false;
  };
  pdf_render::TileDescriptor descriptor{};
  const RenderError shape = pdf_render::MakeTileDescriptorWithBudget(
      width, height, pdf_render::JpegRenderBudget(), &descriptor);
  if (shape != RenderError::kNone || bgra == nullptr ||
      stride != descriptor.stride || bgra_bytes != descriptor.bytes ||
      quality < 1 || quality > 100 || output_path.empty()) {
    return fail("the native JPEG request or BGRA descriptor is invalid");
  }

  const std::size_t pixel_count =
      static_cast<std::size_t>(width) * static_cast<std::size_t>(height);
  std::vector<unsigned char> rgb(pixel_count * 3u);
  for (std::size_t i = 0; i < pixel_count; ++i) {
    const std::size_t source = i * 4u;
    const std::size_t target = i * 3u;
    const unsigned int blue = bgra[source];
    const unsigned int green = bgra[source + 1];
    const unsigned int red = bgra[source + 2];
    rgb[target] = static_cast<unsigned char>(invert ? 255u - red : red);
    rgb[target + 1] =
        static_cast<unsigned char>(invert ? 255u - green : green);
    rgb[target + 2] =
        static_cast<unsigned char>(invert ? 255u - blue : blue);
  }

  fs::path output = pdf_render::FilesystemPathFromUtf8(output_path);
  fs::path temporary = output;
#if defined(_WIN32)
  temporary += ".tmp-" + std::to_string(GetCurrentProcessId());
#else
  temporary += ".tmp-" + std::to_string(getpid());
#endif
  std::error_code ignored;
  fs::remove(temporary, ignored);
  JPEGWriter writer;
  writer.limit = pdf_render::kMaxJpegEncodedBytes;
  writer.stream.open(temporary, std::ios::binary | std::ios::trunc);
  if (!writer.stream) return fail("the native JPEG output cannot be opened");
  const int written = stbi_write_jpg_to_func(
      WriteJPEGChunk, &writer, width, height, 3, rgb.data(), quality);
  writer.stream.flush();
  writer.stream.close();
  std::fill(rgb.begin(), rgb.end(), static_cast<unsigned char>(0));
  if (written == 0 || !writer.ok || writer.stream.fail() ||
      writer.bytes == 0 || writer.bytes > pdf_render::kMaxJpegEncodedBytes) {
    fs::remove(temporary, ignored);
    return fail("the native JPEG encoder failed or exceeded its byte bound");
  }
  const std::uintmax_t size = fs::file_size(temporary, ignored);
  if (ignored || size != writer.bytes) {
    fs::remove(temporary, ignored);
    return fail("the native JPEG output size cannot be verified");
  }
  fs::remove(output, ignored);
  ignored.clear();
  fs::rename(temporary, output, ignored);
  if (ignored) {
    fs::remove(temporary, ignored);
    return fail("the native JPEG output cannot be published");
  }
  if (encoded_bytes != nullptr) {
    *encoded_bytes = static_cast<unsigned long long>(size);
  }
  return true;
}

int RunPdfJpegEncoderSelfTest() {
  const unsigned char pixels[16] = {
      0, 0, 255, 255, 0, 255, 0, 255,
      255, 0, 0, 255, 255, 255, 255, 128,
  };
  const fs::path root = fs::temp_directory_path();
#if defined(_WIN32)
  const std::string suffix = std::to_string(GetCurrentProcessId());
#else
  const std::string suffix = std::to_string(getpid());
#endif
  const fs::path normal = root / ("lestang-jpeg-normal-" + suffix + ".jpg");
  const fs::path inverted = root / ("lestang-jpeg-invert-" + suffix + ".jpg");
  std::error_code ignored;
  fs::remove(normal, ignored);
  fs::remove(inverted, ignored);
  unsigned long long normal_size = 0;
  unsigned long long invert_size = 0;
  std::string error;
  bool ok = EncodeBgraMemoryToJpeg(
      pixels, sizeof(pixels), pdf_render::FilesystemPathToUtf8(normal), 2, 2,
      8, false, 80, &normal_size, &error);
  ok = EncodeBgraMemoryToJpeg(
           pixels, sizeof(pixels), pdf_render::FilesystemPathToUtf8(inverted),
           2, 2, 8, true, 80, &invert_size, &error) &&
       ok;
  std::vector<unsigned char> normal_bytes;
  std::vector<unsigned char> invert_bytes;
  if (ok) {
    std::ifstream normal_stream(normal, std::ios::binary);
    std::ifstream invert_stream(inverted, std::ios::binary);
    normal_bytes.assign(std::istreambuf_iterator<char>(normal_stream),
                        std::istreambuf_iterator<char>());
    invert_bytes.assign(std::istreambuf_iterator<char>(invert_stream),
                        std::istreambuf_iterator<char>());
    ok = normal_bytes.size() == normal_size &&
         invert_bytes.size() == invert_size && normal_bytes.size() > 4 &&
         invert_bytes.size() > 4 && normal_bytes[0] == 0xFF &&
         normal_bytes[1] == 0xD8 && invert_bytes[0] == 0xFF &&
         invert_bytes[1] == 0xD8 && normal_bytes != invert_bytes;
  }
  std::string refusal;
  unsigned long long refused_size = 1;
  ok = !EncodeBgraMemoryToJpeg(pixels, 15, pdf_render::FilesystemPathToUtf8(
                                             root / "lestang-jpeg-refused.jpg"),
                               2, 2, 8, false, 80, &refused_size, &refusal) &&
       refused_size == 0 && ok;
  fs::remove(normal, ignored);
  fs::remove(inverted, ignored);
  if (!ok) {
    std::fprintf(stderr, "pdf jpeg encoder self-test failed: %s\n",
                 error.c_str());
    return 1;
  }
  std::printf(
      "pdf jpeg encoder self-test: OK normal=%llu:%016llx "
      "invert=%llu:%016llx\n",
      normal_size, static_cast<unsigned long long>(Fnv1a(normal_bytes)),
      invert_size, static_cast<unsigned long long>(Fnv1a(invert_bytes)));
  return 0;
}

}  // namespace lestang::pdf_worker
