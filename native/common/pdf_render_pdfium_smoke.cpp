/* Real PDFium parity smoke for the portable C ABI and the quadrant fixture.
   Usage: pdf_render_pdfium_smoke <library|--default> <quadrant.pdf> <output-dir>
   --default passes a null library path to the C ABI and therefore proves the
   default bundle lookup from the smoke executable's own location.

   The fixture has a 200 x 100 point MediaBox and four solid quadrants:
   red TL, green TR, blue BL, yellow BR in the native display frame. The same
   binary runs on Linux, Windows and macOS with the pinned chromium/8244
   archives. It prints full-buffer FNV-1a hashes for cross-OS comparison and
   proves that an owned memory document renders exactly the file document. */
#include "pdf_render_c_api.h"
#include "pdf_render_core.h"
#include "pdf_render_platform.h"

#include <algorithm>
#include <array>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

namespace {

struct ContextGuard {
  LestangPdfRenderContext* context;
  ~ContextGuard() { LestangPdfRenderContextDispose(context); }
};

bool Pin(const char* name, bool condition) {
  std::printf("%s %s\n", condition ? "OK" : "NOT OK", name);
  return condition;
}

std::uint64_t HashBytes(const std::vector<unsigned char>& bytes) {
  std::uint64_t hash = 14695981039346656037ull;
  for (const unsigned char byte : bytes) {
    hash ^= byte;
    hash *= 1099511628211ull;
  }
  return hash;
}

bool ReadFile(const std::filesystem::path& path,
              std::vector<unsigned char>* bytes) {
  std::ifstream stream(path, std::ios::binary | std::ios::ate);
  if (!stream.is_open()) return false;
  const std::streampos end = stream.tellg();
  if (end <= 0) return false;
  bytes->resize(static_cast<std::size_t>(end));
  stream.seekg(0, std::ios::beg);
  stream.read(reinterpret_cast<char*>(bytes->data()),
              static_cast<std::streamsize>(bytes->size()));
  return stream.good() && static_cast<std::size_t>(end) == bytes->size();
}

int Render(LestangPdfRenderContext* context, LestangPdfDocument* document,
           const std::filesystem::path& output, int page_index, double scale,
           int rotation, const lestang::pdf_render::CropRectPoints& crop,
           LestangPdfTileInfo* info, std::vector<unsigned char>* bytes,
           std::string* error) {
  char error_buffer[512] = {0};
  *info = LestangPdfTileInfo{};
  bytes->clear();
  error->clear();
  LestangPdfRenderRequestC request{};
  const std::string output_path =
      lestang::pdf_render::FilesystemPathToUtf8(output);
  request.output_path = output_path.c_str();
  request.page_index = page_index;
  request.scale = scale;
  request.rotation_quarter_turns = rotation;
  request.crop_x = crop.x;
  request.crop_y = crop.y;
  request.crop_width = crop.width;
  request.crop_height = crop.height;
  request.annotations = 0;
  const int code = LestangPdfRenderTile(context, document, &request, info,
                                        error_buffer,
                                        static_cast<int>(sizeof(error_buffer)));
  *error = error_buffer;
  if (code != 0) return code;
  if (!ReadFile(output, bytes)) {
    *error = "the rendered sidecar cannot be read back";
    return static_cast<int>(lestang::pdf_render::RenderError::kOutputWrite);
  }
  return 0;
}

std::array<unsigned char, 4> PixelAt(
    const std::vector<unsigned char>& bytes, const LestangPdfTileInfo& info,
    int x, int y) {
  const std::size_t offset =
      static_cast<std::size_t>(y) * static_cast<std::size_t>(info.stride) +
      static_cast<std::size_t>(x) * 4u;
  return {bytes[offset], bytes[offset + 1], bytes[offset + 2],
          bytes[offset + 3]};
}

bool TestRotations(LestangPdfRenderContext* context,
                   LestangPdfDocument* document,
                   const std::filesystem::path& output_dir) {
  // BGRA bytes of the four native display quadrants.
  const std::array<std::array<unsigned char, 4>, 4> colors = {{
      {0, 0, 255, 255},      // red TL
      {0, 255, 0, 255},      // green TR
      {255, 0, 0, 255},      // blue BL
      {0, 255, 255, 255},    // yellow BR
  }};
  // Quadrant indices after each additional clockwise viewer rotation.
  const int expected[4][4] = {
      {0, 1, 2, 3},
      {2, 0, 3, 1},
      {3, 2, 1, 0},
      {1, 3, 0, 2},
  };
  // Golden full-buffer hashes recorded independently by the pinned
  // chromium/8244 Linux, Windows and macOS CI jobs. Equality is checked here,
  // not inferred from the shared archive version.
  const std::array<std::uint64_t, 4> golden = {{
      0x7e351d79983043c5ull,
      0x06c0b7a4a3ab09c5ull,
      0x5f02340c7f572bc5ull,
      0xf5dd166d604db7c5ull,
  }};
  bool ok = true;
  for (int rotation = 0; rotation < 4; ++rotation) {
    const bool odd = (rotation & 1) != 0;
    const lestang::pdf_render::CropRectPoints crop{
        0.0, 0.0, odd ? 100.0 : 200.0, odd ? 200.0 : 100.0};
    const std::filesystem::path output =
        output_dir / ("rotation-" + std::to_string(rotation) + ".bgra");
    LestangPdfTileInfo info{};
    std::vector<unsigned char> bytes;
    std::string error;
    const int code = Render(context, document, output, 0, 1.0, rotation, crop,
                            &info, &bytes, &error);
    char name[128];
    std::snprintf(name, sizeof(name), "rotation %d renders packed BGRA: %s",
                  rotation, error.c_str());
    ok = Pin(name, code == 0) && ok;
    if (code != 0) continue;
    const int expected_width = odd ? 100 : 200;
    const int expected_height = odd ? 200 : 100;
    std::snprintf(name, sizeof(name), "rotation %d descriptor and byte count",
                  rotation);
    ok = Pin(name, info.width == expected_width &&
                       info.height == expected_height &&
                       info.stride == expected_width * 4 &&
                       info.bytes == expected_width * expected_height * 4 &&
                       info.format == LESTANG_PDF_FORMAT_BGRA8888 &&
                       info.orientation == LESTANG_PDF_ORIENTATION_TOP_DOWN &&
                       bytes.size() == static_cast<std::size_t>(info.bytes)) &&
         ok;
    const int xs[4] = {info.width / 4, (info.width * 3) / 4,
                       info.width / 4, (info.width * 3) / 4};
    const int ys[4] = {info.height / 4, info.height / 4,
                       (info.height * 3) / 4, (info.height * 3) / 4};
    for (int quadrant = 0; quadrant < 4; ++quadrant) {
      const auto actual = PixelAt(bytes, info, xs[quadrant], ys[quadrant]);
      const auto expected_color = colors[expected[rotation][quadrant]];
      std::printf(
          "PIXEL rotation=%d quadrant=%d bgra=%u,%u,%u,%u expected=%u,%u,%u,%u\n",
          rotation, quadrant, actual[0], actual[1], actual[2], actual[3],
          expected_color[0], expected_color[1], expected_color[2],
          expected_color[3]);
      std::snprintf(name, sizeof(name), "rotation %d quadrant %d and BGRA order",
                    rotation, quadrant);
      ok = Pin(name, actual == expected_color) && ok;
    }
    const std::uint64_t hash = HashBytes(bytes);
    std::printf("HASH rotation=%d width=%d height=%d fnv1a=%016llx\n",
                rotation, info.width, info.height,
                static_cast<unsigned long long>(hash));
    std::snprintf(name, sizeof(name),
                  "rotation %d matches the cross-OS golden hash", rotation);
    ok = Pin(name, hash == golden[rotation]) && ok;
  }
  return ok;
}

bool TestFractionalCropAndRefusals(
    LestangPdfRenderContext* context, LestangPdfDocument* document,
    const std::filesystem::path& output_dir) {
  bool ok = true;
  const lestang::pdf_render::CropRectPoints fractional{
      10.25, 20.25, 30.5, 20.5};
  lestang::pdf_render::PixelCrop expected_crop{};
  const lestang::pdf_render::RenderError geometry =
      lestang::pdf_render::ComputePixelCrop(
          lestang::pdf_render::PageSizePoints{100.0, 200.0}, 1.25,
          fractional, &expected_crop);
  LestangPdfTileInfo info{};
  std::vector<unsigned char> bytes;
  std::string error;
  int code = Render(context, document, output_dir / "fractional.bgra", 0, 1.25,
                    1, fractional, &info, &bytes, &error);
  ok = Pin("fractional double scale and rotated crop render",
           code == 0 && geometry == lestang::pdf_render::RenderError::kNone &&
               info.width == expected_crop.width &&
               info.height == expected_crop.height &&
               bytes.size() == static_cast<std::size_t>(info.bytes)) &&
       ok;
  if (code == 0) {
    const std::uint64_t hash = HashBytes(bytes);
    std::printf("HASH fractional width=%d height=%d fnv1a=%016llx\n",
                info.width, info.height,
                static_cast<unsigned long long>(hash));
    ok = Pin("the fractional crop matches the cross-OS golden hash",
             hash == 0x4ee71b2c9a1b7b6dull) &&
         ok;
  } else {
    std::printf("fractional error: %s\n", error.c_str());
  }

  const lestang::pdf_render::CropRectPoints full{0.0, 0.0, 200.0, 100.0};
  code = Render(context, document, output_dir / "refused-scale.bgra", 0, 0.0, 0,
                full, &info, &bytes, &error);
  ok = Pin("zero scale is refused without reduction",
           code == static_cast<int>(
                       lestang::pdf_render::RenderError::kInvalidScale)) &&
       ok;
  code = Render(context, document, output_dir / "refused-crop.bgra", 0, 1.0, 0,
                {1.0, 1.0, 0.1, 0.1}, &info, &bytes, &error);
  ok = Pin("a subpixel crop is refused without resampling",
           code == static_cast<int>(
                       lestang::pdf_render::RenderError::kCropAbsent)) &&
       ok;
  code = Render(context, document, output_dir / "refused-budget.bgra", 0, 100.0,
                0, full, &info, &bytes, &error);
  ok = Pin("an oversized tile is refused without lowering scale",
           code == static_cast<int>(
                       lestang::pdf_render::RenderError::kTileBudget)) &&
       ok;
  code = Render(context, document, output_dir / "refused-page.bgra", 99, 1.0, 0,
                full, &info, &bytes, &error);
  ok = Pin("an absent page is refused",
           code == static_cast<int>(
                       lestang::pdf_render::RenderError::kPageAbsent)) &&
       ok;
  code = Render(context, document, output_dir / "absent" / "refused-io.bgra", 0,
                0.1, 0, full, &info, &bytes, &error);
  ok = Pin("an output failure is refused after the exact render",
           code == static_cast<int>(
                       lestang::pdf_render::RenderError::kOutputWrite)) &&
       ok;
  return ok;
}

bool TestLargeTile(LestangPdfRenderContext* context,
                   LestangPdfDocument* document,
                   const std::filesystem::path& output_dir) {
  const lestang::pdf_render::CropRectPoints full{0.0, 0.0, 200.0, 100.0};
  LestangPdfTileInfo info{};
  std::vector<unsigned char> bytes;
  std::string error;
  const int code = Render(context, document, output_dir / "large-18mb.bgra",
                          0, 15.0, 0, full, &info, &bytes, &error);
  bool ok = Pin("the exact 15x scale renders an 18 MB tile", code == 0);
  if (code != 0) {
    std::printf("large tile error: %s\n", error.c_str());
    return false;
  }
  ok = Pin("the large tile keeps its exact descriptor and every byte",
           info.width == 3000 && info.height == 1500 &&
               info.stride == 12000 && info.bytes == 18000000 &&
               info.format == LESTANG_PDF_FORMAT_BGRA8888 &&
               info.orientation == LESTANG_PDF_ORIENTATION_TOP_DOWN &&
               bytes.size() == 18000000u) &&
       ok;
  const std::array<std::array<unsigned char, 4>, 4> colors = {{
      {0, 0, 255, 255},
      {0, 255, 0, 255},
      {255, 0, 0, 255},
      {0, 255, 255, 255},
  }};
  const int xs[4] = {750, 2250, 750, 2250};
  const int ys[4] = {375, 375, 1125, 1125};
  for (int quadrant = 0; quadrant < 4; ++quadrant) {
    const auto actual = PixelAt(bytes, info, xs[quadrant], ys[quadrant]);
    char name[128];
    std::snprintf(name, sizeof(name),
                  "large tile quadrant %d keeps its exact BGRA color",
                  quadrant);
    ok = Pin(name, actual == colors[quadrant]) && ok;
  }
  const std::uint64_t hash = HashBytes(bytes);
  std::printf("HASH large width=%d height=%d bytes=%llu fnv1a=%016llx\n",
              info.width, info.height,
              static_cast<unsigned long long>(bytes.size()),
              static_cast<unsigned long long>(hash));
  ok = Pin("the large tile matches the cross-OS golden hash",
           hash == 0x1b62eec7fd2f07c5ull) &&
       ok;
  return ok;
}

bool TestMemoryParity(LestangPdfRenderContext* context,
                      LestangPdfDocument* file_document,
                      const std::string& input,
                      const std::filesystem::path& output_dir) {
  bool ok = true;
  std::vector<unsigned char> source;
  ok = Pin("the memory parity fixture can be read",
           ReadFile(std::filesystem::path(input), &source)) &&
       ok;
  if (source.empty()) return false;

  char error_buffer[512] = {0};
  LestangPdfDocument* opened = LestangPdfDocumentOpenMemory(
      context, source.data(),
      static_cast<unsigned long long>(source.size()), nullptr, error_buffer,
      static_cast<int>(sizeof(error_buffer)));
  ok = Pin("the same PDF opens from an owned memory buffer",
           opened != nullptr) &&
       ok;
  if (opened == nullptr) {
    std::printf("memory open error: %s\n", error_buffer);
    return false;
  }
  struct MemoryGuard {
    LestangPdfDocument* document;
    ~MemoryGuard() {
      if (document != nullptr) LestangPdfDocumentClose(document, nullptr, 0);
    }
  } guard{opened};
  // Overwrite and release the caller's copy before rendering. Parity now
  // proves that the C ABI document owns its own bytes until close.
  std::fill(source.begin(), source.end(),
            static_cast<unsigned char>(0xA5));
  source.clear();
  source.shrink_to_fit();

  const lestang::pdf_render::CropRectPoints full{0.0, 0.0, 200.0, 100.0};
  LestangPdfTileInfo file_info{};
  LestangPdfTileInfo memory_info{};
  std::vector<unsigned char> file_bytes;
  std::vector<unsigned char> memory_bytes;
  std::string file_error;
  std::string memory_error;
  const int file_code = Render(context, file_document,
                               output_dir / "memory-file.bgra", 0, 1.25, 0,
                               full, &file_info, &file_bytes, &file_error);
  const int memory_code = Render(context, opened,
                                 output_dir / "memory-owned.bgra", 0, 1.25, 0,
                                 full, &memory_info, &memory_bytes,
                                 &memory_error);
  ok = Pin("file and memory renders return the same descriptor and every BGRA byte",
           file_code == 0 && memory_code == 0 &&
               file_info.width == memory_info.width &&
               file_info.height == memory_info.height &&
               file_info.stride == memory_info.stride &&
               file_info.bytes == memory_info.bytes &&
               file_info.format == memory_info.format &&
               file_info.orientation == memory_info.orientation &&
               file_bytes == memory_bytes) &&
       ok;
  if (file_code != 0 || memory_code != 0) {
    std::printf("memory parity errors: file=%s memory=%s\n",
                file_error.c_str(), memory_error.c_str());
  } else {
    const std::uint64_t hash = HashBytes(memory_bytes);
    std::printf("HASH memory width=%d height=%d fnv1a=%016llx\n",
                memory_info.width, memory_info.height,
                static_cast<unsigned long long>(hash));
    ok = Pin("the memory render matches the cross-OS golden hash",
             memory_info.width == 250 && memory_info.height == 125 &&
                 hash == 0x36c26e3e1426b76cull) &&
         ok;
  }

  std::memset(error_buffer, 0, sizeof(error_buffer));
  const int closed = LestangPdfDocumentClose(
      opened, error_buffer, static_cast<int>(sizeof(error_buffer)));
  guard.document = nullptr;
  ok = Pin("an explicit memory document close succeeds", closed == 0) && ok;

  const unsigned char invalid[] = {'n', 'o', 't', ' ', 'a', ' ', 'p', 'd', 'f'};
  std::memset(error_buffer, 0, sizeof(error_buffer));
  LestangPdfDocument* refused = LestangPdfDocumentOpenMemory(
      context, invalid, sizeof(invalid), nullptr, error_buffer,
      static_cast<int>(sizeof(error_buffer)));
  ok = Pin("an invalid memory document is refused without a fallback",
           refused == nullptr && error_buffer[0] != '\0') &&
       ok;
  LestangPdfDocumentClose(refused, nullptr, 0);

  const unsigned char byte = 0;
  std::memset(error_buffer, 0, sizeof(error_buffer));
  refused = LestangPdfDocumentOpenMemory(
      context, &byte, lestang::pdf_render::kMaxPortableDocumentBytes + 1ull,
      nullptr, error_buffer, static_cast<int>(sizeof(error_buffer)));
  ok = Pin("the portable memory ceiling is refused before reading the buffer",
           refused == nullptr && error_buffer[0] != '\0') &&
       ok;
  LestangPdfDocumentClose(refused, nullptr, 0);
  return ok;
}

}  // namespace

int main(int argc, char** argv) {
  if (argc != 4) {
    std::fprintf(stderr,
                 "usage: pdf_render_pdfium_smoke <library|--default> "
                 "<quadrant.pdf> <output-dir>\n");
    return 2;
  }
  std::printf("PDFIUM portable version: %s\n",
              LestangPdfRenderPortableVersion());
  const bool default_library = std::strcmp(argv[1], "--default") == 0;
  if (default_library) {
    const std::string path =
        lestang::pdf_render::DefaultPdfiumLibraryPath();
    std::printf("PDFIUM bundle default: %s\n", path.c_str());
    if (path.empty()) {
      std::fprintf(stderr, "PDFium bundle default path is empty\n");
      return 1;
    }
  }
  char error[512] = {0};
  LestangPdfRenderContext* context = LestangPdfRenderContextCreate(
      default_library ? nullptr : argv[1], error,
      static_cast<int>(sizeof(error)));
  if (context == nullptr) {
    std::fprintf(stderr, "PDFium open refused: %s\n", error);
    return 1;
  }
  ContextGuard guard{context};
  std::error_code filesystem_error;
  std::filesystem::create_directories(argv[3], filesystem_error);
  if (filesystem_error) {
    std::fprintf(stderr, "output directory refusal: %s\n",
                 filesystem_error.message().c_str());
    return 1;
  }
  const std::string input = argv[2];
  const std::filesystem::path output_dir = argv[3];
  std::memset(error, 0, sizeof(error));
  LestangPdfDocument* document = LestangPdfDocumentOpenFile(
      context, input.c_str(), nullptr, error,
      static_cast<int>(sizeof(error)));
  if (document == nullptr) {
    std::fprintf(stderr, "PDFium document open refused: %s\n", error);
    return 1;
  }
  // The file document stays owned by the context: its disposal exercises the
  // remaining-document cleanup after the explicit memory close above.
  const bool rotations = TestRotations(context, document, output_dir);
  const bool fractional =
      TestFractionalCropAndRefusals(context, document, output_dir);
  const bool large = TestLargeTile(context, document, output_dir);
  const bool memory =
      TestMemoryParity(context, document, input, output_dir);
  const bool ok = rotations && fractional && large && memory;
  std::printf("%s pdf_render_pdfium_smoke\n", ok ? "OK" : "NOT OK");
  return ok ? 0 : 1;
}
