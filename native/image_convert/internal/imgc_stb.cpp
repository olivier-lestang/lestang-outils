/* Lot 513: the vendored stb implementations. The pragmas keep the
   warnings of the vendor the vendor's: the core of Lestang Outils
   stays /W4 /WX, the vendored bytes stay public domain and untouched
   ( stb_image v2.34, stb_image_write v1.19, Sean Barrett, public
   domain, no warranty ). The to_func sink of the JPEG writer owns the
   memory: no FILE ever opens, the sandbox worker never touches disk
   for a pixel.
   SPDX-License-Identifier: MIT. */
#include "imgc_stb.h"

#include <cstdlib>
#include <cstring>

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
  int len = 0;
  unsigned char* mem =
      stbi_write_png_to_mem(rgb, (ptrdiff_t)stride, width, height, 3, &len);
  if (!mem) return false;
  out->assign(mem, mem + len);
  free(mem);
  return true;
}

}  // namespace imgc
