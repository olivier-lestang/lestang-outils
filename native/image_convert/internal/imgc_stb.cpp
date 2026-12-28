/* Lot 513: the vendored stb implementations. The pragmas keep the
   warnings of the vendor the vendor's: the core of Lestang Outils
   stays /W4 /WX, the vendored bytes stay public domain and untouched
   ( stb_image v2.34, stb_image_write v1.19, Sean Barrett, public
   domain, no warranty ). The to_func sink of the JPEG writer owns the
   memory: no FILE ever opens, the sandbox worker never touches disk
   for a pixel.
    */
#include "imgc_stb.h"

#include <cstdlib>
#include <cstring>
#include <mutex>

#if defined(_MSC_VER)
#pragma warning(push, 0)
#pragma warning(disable : 4100 4127 4189 4244 4245 4267 4305 4308 4310 4456 4459 4701 4702 4706 4996)
#endif
#if defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wunused-but-set-variable"
#pragma GCC diagnostic ignored "-Wmaybe-uninitialized"
#pragma GCC diagnostic ignored "-Wparentheses"
#pragma GCC diagnostic ignored "-Wclass-memaccess"
#endif

#include "imgc_miniz.h"

#if defined(__GNUC__)
#pragma GCC diagnostic pop
#endif
#if defined(_MSC_VER)
#pragma warning(pop)
#endif

/* Lot 532: miniz answers only the DEFLATE stream. stb_image_write
   keeps its PNG filters and calls this wrapper through
   STBIW_ZLIB_COMPRESS, the writer of miniz 2.0.0 not riding.
    */
static unsigned char* imgcMinizCompress(unsigned char* data, int data_len,
                                        int* out_len, int quality) {
  if (!out_len || data_len < 0 || (data_len > 0 && !data)) return NULL;
  /* mz_compressBound() computes its bound in mz_ulong. On Windows
     that type is 32-bit and its source_len * 110 intermediate wraps
     for a large RGB image. Evaluate the same conservative bound in
     64 bits before narrowing it to the ABI ceiling. */
  const unsigned long long source = (unsigned long long)data_len;
  const unsigned long long scaled =
      128ull + (source * 110ull) / 100ull;
  const unsigned long long wrapped = 128ull + source +
      ((source / (31ull * 1024ull) + 1ull) * 5ull);
  const unsigned long long bound64 = scaled > wrapped ? scaled : wrapped;
  if (bound64 == 0 || bound64 > 0x7fffffffull) return NULL;
  const mz_ulong bound = (mz_ulong)bound64;
  unsigned char* mem = (unsigned char*)malloc((size_t)bound);
  if (!mem) return NULL;
  mz_ulong dest_len = bound;
  int level = quality;
  if (level < 0) level = 6;
  if (level > 9) level = 9;
  const int rc = mz_compress2(mem, &dest_len, data, (mz_ulong)data_len, level);
  if (rc != MZ_OK || dest_len > 0x7ffffffful) {
    free(mem);
    return NULL;
  }
  *out_len = (int)dest_len;
  return mem;
}

#define STBIW_ZLIB_COMPRESS imgcMinizCompress

#if defined(_MSC_VER)
#pragma warning(push, 0)
#pragma warning(disable : 4100 4127 4189 4244 4245 4267 4305 4308 4310 4456 4459 4701 4702 4706 4996)
#endif
#if defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wunused-but-set-variable"
#pragma GCC diagnostic ignored "-Wmaybe-uninitialized"
#pragma GCC diagnostic ignored "-Wparentheses"
#pragma GCC diagnostic ignored "-Wclass-memaccess"
#endif
#define STB_IMAGE_IMPLEMENTATION
#include "../vendor/stb_image.h"
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "../vendor/stb_image_write.h"
#if defined(__GNUC__)
#pragma GCC diagnostic pop
#endif
#if defined(_MSC_VER)
#pragma warning(pop)
#endif

namespace imgc {

bool stbDecodeRgb(const unsigned char* src, int srcLen,
                  std::vector<unsigned char>* out, int* width, int* height) {
  out->clear();
  int w = 0;
  int h = 0;
  int comp = 0;
  unsigned char* px = stbi_load_from_memory(src, srcLen, &w, &h, &comp, 3);
  if (!px) return false;
  const size_t needed = (size_t)w * (size_t)h * 3u;
  out->resize(needed);
  if (needed > 0) std::memcpy(out->data(), px, needed);
  stbi_image_free(px);
  *width = w;
  *height = h;
  return true;
}

namespace {

struct Sink {
  std::vector<unsigned char>* out;
};

std::mutex pngEncodeMutex;

struct PngCompressionLevel {
  int previous;
  PngCompressionLevel() : previous(stbi_write_png_compression_level) {
    stbi_write_png_compression_level = 9;
  }
  ~PngCompressionLevel() { stbi_write_png_compression_level = previous; }
};

void sinkWrite(void* context, void* data, int size) {
  Sink* sink = (Sink*)context;
  const unsigned char* p = (const unsigned char*)data;
  sink->out->insert(sink->out->end(), p, p + size);
}

}  // namespace

bool stbEncodeJpeg(const unsigned char* rgb, int width, int height,
                   int stride, int quality, std::vector<unsigned char>* out) {
  out->clear();
  Sink sink;
  sink.out = out;
  int q = quality;
  if (q < 1) q = 1;
  if (q > 100) q = 100;
  const int ok = stbi_write_jpg_strided_to_func(sinkWrite, &sink, width,
                                                height, 3, rgb, stride, q);
  return ok != 0;
}

bool stbEncodePng(const unsigned char* rgb, int width, int height,
                  int stride, std::vector<unsigned char>* out) {
  out->clear();
  std::lock_guard<std::mutex> lock(pngEncodeMutex);
  PngCompressionLevel compressionLevel;
  int len = 0;
  unsigned char* mem =
      stbi_write_png_to_mem(rgb, (ptrdiff_t)stride, width, height, 3, &len);
  if (!mem) return false;
  out->assign(mem, mem + len);
  free(mem);
  return true;
}

bool stbCompressZlib(const unsigned char* data, int dataLen,
                     std::vector<unsigned char>* out) {
  out->clear();
  if (dataLen < 0 || (dataLen > 0 && !data)) return false;
  int len = 0;
  unsigned char* mem = imgcMinizCompress(
      const_cast<unsigned char*>(data), dataLen, &len, 9);
  if (!mem) return false;
  out->assign(mem, mem + len);
  free(mem);
  return true;
}

}  // namespace imgc
