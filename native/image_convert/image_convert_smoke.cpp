/* Lot 512: deterministic native smoke for the image conversion core.
   Every fixture is synthetic: no binary rides the repository, the
   JPEG skeletons, the PNG with its CRC, the GIF, the BMP, the WebP,
   the ftyp brands, the ICO and the TGA footer answer their bytes
   here. The codecs land in a later lot, so the smoke pins the
   refusals of the empty registry too: the bomb guard, the HEIC
   royalty refusal and the NO_CODEC contract.
   SPDX-License-Identifier: MIT. */
#include "image_convert.h"

#include <cstdio>
#include <cstring>
#include <vector>

#include "internal/imgc_guards.h"
#include "internal/imgc_plan.h"

static int g_fails = 0;

#define IMGC_CHECK(condition)                                             \
  do {                                                                    \
    if (!(condition)) {                                                   \
      std::printf("NOT OK %d: %s\n", __LINE__, #condition);               \
      ++g_fails;                                                          \
    }                                                                     \
  } while (0)

static void put8(std::vector<unsigned char>& v, unsigned int x) {
  v.push_back((unsigned char)(x & 0xFFu));
}

static void put16be(std::vector<unsigned char>& v, unsigned int x) {
  put8(v, (x >> 8) & 0xFFu);
  put8(v, x & 0xFFu);
}

static void put16le(std::vector<unsigned char>& v, unsigned int x) {
  put8(v, x & 0xFFu);
  put8(v, (x >> 8) & 0xFFu);
}

static void put32be(std::vector<unsigned char>& v, unsigned int x) {
  put16be(v, (x >> 16) & 0xFFFFu);
  put16be(v, x & 0xFFFFu);
}

static void put32le(std::vector<unsigned char>& v, unsigned int x) {
  put16le(v, (x >> 16) & 0xFFFFu);
  put16le(v, x & 0xFFFFu);
}

static void putStr(std::vector<unsigned char>& v, const char* s) {
  for (int i = 0; s[i] != '\0'; ++i) v.push_back((unsigned char)s[i]);
}

/* A JPEG skeleton: SOI, one SOF0 of a single component, EOI, then
   the trailing bytes the probe must measure. */
static std::vector<unsigned char> jpegSkeleton(int w, int h,
                                               const char* trailing) {
  std::vector<unsigned char> v;
  put16be(v, 0xFFD8);  /* SOI */
  put16be(v, 0xFFC0);  /* SOF0 */
  put16be(v, 11);      /* length: 8 + 3 * 1 component */
  put8(v, 8);          /* precision */
  put16be(v, (unsigned int)h);
  put16be(v, (unsigned int)w);
  put8(v, 1);  /* one component */
  put8(v, 0x01);
  put8(v, 0x11);
  put8(v, 0x00);
  put16be(v, 0xFFD9);  /* EOI */
  putStr(v, trailing);
  return v;
}

static unsigned int crc32Update(unsigned int crc, const unsigned char* p,
                                int n) {
  for (int i = 0; i < n; ++i) {
    crc ^= (unsigned int)p[i];
    for (int k = 0; k < 8; ++k) {
      const unsigned int mask = (crc & 1u) != 0u ? 0xEDB88320u : 0u;
      crc = (crc >> 1) ^ mask;
    }
  }
  return crc;
}

static void pngChunk(std::vector<unsigned char>& v, const char* type,
                     const std::vector<unsigned char>& data) {
  put32be(v, (unsigned int)data.size());
  std::vector<unsigned char> body;
  putStr(body, type);
  for (int i = 0; i < (int)data.size(); ++i) body.push_back(data[i]);
  for (int i = 0; i < (int)body.size(); ++i) v.push_back(body[i]);
  unsigned int crc = crc32Update(0xFFFFFFFFu, body.data(), (int)body.size());
  crc ^= 0xFFFFFFFFu;
  put32be(v, crc);
}

static std::vector<unsigned char> pngFixture(int w, int h) {
  static const unsigned char kSig[8] = {0x89, 'P', 'N', 'G', '\r', '\n',
                                        0x1A, '\n'};
  std::vector<unsigned char> v(kSig, kSig + 8);
  std::vector<unsigned char> ihdr;
  put32be(ihdr, (unsigned int)w);
  put32be(ihdr, (unsigned int)h);
  put8(ihdr, 8);  /* depth */
  put8(ihdr, 2);  /* truecolor RGB */
  put8(ihdr, 0);
  put8(ihdr, 0);
  put8(ihdr, 0);
  pngChunk(v, "IHDR", ihdr);
  pngChunk(v, "IEND", std::vector<unsigned char>());
  return v;
}

static std::vector<unsigned char> gifFixture(int w, int h, int descriptors) {
  std::vector<unsigned char> v;
  putStr(v, "GIF89a");
  put16le(v, (unsigned int)w);
  put16le(v, (unsigned int)h);
  put8(v, 0);
  put8(v, 0);
  put8(v, 0);
  for (int i = 0; i < descriptors; ++i) {
    put8(v, 0x2C);  /* image descriptor */
    put16le(v, 0);
    put16le(v, 0);
    put16le(v, 8);
    put16le(v, 8);
    put8(v, 0);
  }
  put8(v, 0x3B);  /* trailer */
  return v;
}

static std::vector<unsigned char> bmpFixture(int w, int h) {
  std::vector<unsigned char> v;
  putStr(v, "BM");
  put32le(v, 54);
  put32le(v, 0);
  put32le(v, 54);
  put32le(v, 40);  /* BITMAPINFOHEADER */
  put32le(v, (unsigned int)w);
  put32le(v, (unsigned int)h);
  put16le(v, 1);
  put16le(v, 24);
  put32le(v, 0);
  put32le(v, 0);
  put32le(v, 0);
  put32le(v, 0);
  put32le(v, 0);
  put32le(v, 0);
  return v;
}

static std::vector<unsigned char> webpLosslessFixture(int w, int h) {
  std::vector<unsigned char> payload;
  put8(payload, 0x2E);  /* the lossless signature byte */
  put32le(payload, (unsigned int)(((h - 1) << 14) | (w - 1)));
  std::vector<unsigned char> v;
  putStr(v, "RIFF");
  put32le(v, 4 + 8 + (unsigned int)payload.size());
  putStr(v, "WEBP");
  putStr(v, "VP8L");
  put32le(v, (unsigned int)payload.size());
  for (int i = 0; i < (int)payload.size(); ++i) v.push_back(payload[i]);
  return v;
}

static std::vector<unsigned char> ftypFixture(const char* brand) {
  std::vector<unsigned char> v;
  put32be(v, 16);
  putStr(v, "ftyp");
  putStr(v, brand);
  putStr(v, brand);
  return v;
}

static void testProbeJpeg() {
  const std::vector<unsigned char> jpg = jpegSkeleton(600, 800, "MALWARE");
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(jpg.data(), (int)jpg.size(), &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_JPEG);
  IMGC_CHECK(r.width == 600);
  IMGC_CHECK(r.height == 800);
  IMGC_CHECK(r.orientation == IMGC_ORIENT_PORTRAIT);
  IMGC_CHECK(r.trailingBytes == 7);
  IMGC_CHECK(r.trailingAllZero == 0);
  IMGC_CHECK(r.flags == 0);

  std::vector<unsigned char> padded = jpegSkeleton(800, 600, "");
  for (int i = 0; i < 4; ++i) padded.push_back(0x00);
  ImgcProbeResult p = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(padded.data(), (int)padded.size(), &p) == IMGC_OK);
  IMGC_CHECK(p.orientation == IMGC_ORIENT_LANDSCAPE);
  IMGC_CHECK(p.trailingBytes == 4);
  IMGC_CHECK(p.trailingAllZero == 1);

  const std::vector<unsigned char> square = jpegSkeleton(64, 64, "");
  ImgcProbeResult s = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(square.data(), (int)square.size(), &s) == IMGC_OK);
  IMGC_CHECK(s.orientation == IMGC_ORIENT_SQUARE);
  IMGC_CHECK(s.trailingBytes == 0);
  IMGC_CHECK(s.trailingAllZero == 1);

  std::vector<unsigned char> cut = jpegSkeleton(10, 10, "");
  cut.resize(cut.size() - 2);  /* the EOI is gone */
  ImgcProbeResult c = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(cut.data(), (int)cut.size(), &c) == IMGC_OK);
  IMGC_CHECK((c.flags & IMGC_PROBE_FLAG_NO_EOI) != 0);
  IMGC_CHECK(c.width == 10 && c.height == 10);
}

static void testProbeContainers() {
  const std::vector<unsigned char> png = pngFixture(400, 300);
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(png.data(), (int)png.size(), &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_PNG);
  IMGC_CHECK(r.width == 400);
  IMGC_CHECK(r.height == 300);
  IMGC_CHECK(r.orientation == IMGC_ORIENT_LANDSCAPE);
  IMGC_CHECK(r.trailingBytes == -1);
  IMGC_CHECK(r.flags == 0);

  const std::vector<unsigned char> gif = gifFixture(100, 50, 1);
  ImgcProbeResult g = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(gif.data(), (int)gif.size(), &g) == IMGC_OK);
  IMGC_CHECK(g.format == IMGC_FMT_GIF);
  IMGC_CHECK(g.width == 100);
  IMGC_CHECK(g.height == 50);
  IMGC_CHECK((g.flags & IMGC_PROBE_FLAG_ANIMATED) == 0);

  const std::vector<unsigned char> gifAnim = gifFixture(100, 50, 2);
  ImgcProbeResult a = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(gifAnim.data(), (int)gifAnim.size(), &a) ==
             IMGC_OK);
  IMGC_CHECK((a.flags & IMGC_PROBE_FLAG_ANIMATED) != 0);

  const std::vector<unsigned char> bmp = bmpFixture(320, 240);
  ImgcProbeResult b = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(bmp.data(), (int)bmp.size(), &b) == IMGC_OK);
  IMGC_CHECK(b.format == IMGC_FMT_BMP);
  IMGC_CHECK(b.width == 320);
  IMGC_CHECK(b.height == 240);
  IMGC_CHECK(b.orientation == IMGC_ORIENT_LANDSCAPE);

  const std::vector<unsigned char> webp = webpLosslessFixture(64, 32);
  ImgcProbeResult w = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(webp.data(), (int)webp.size(), &w) == IMGC_OK);
  IMGC_CHECK(w.format == IMGC_FMT_WEBP);
  IMGC_CHECK(w.width == 64);
  IMGC_CHECK(w.height == 32);

  std::vector<unsigned char> ico;
  put16le(ico, 0);
  put16le(ico, 1);
  put16le(ico, 1);
  put8(ico, 32);
  put8(ico, 48);
  for (int i = 0; i < 12; ++i) put8(ico, 0);
  ImgcProbeResult i = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(ico.data(), (int)ico.size(), &i) == IMGC_OK);
  IMGC_CHECK(i.format == IMGC_FMT_ICO);
  IMGC_CHECK(i.width == 32);
  IMGC_CHECK(i.height == 48);
  IMGC_CHECK(i.orientation == IMGC_ORIENT_PORTRAIT);

  const std::vector<unsigned char> avif = ftypFixture("avif");
  ImgcProbeResult av = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(avif.data(), (int)avif.size(), &av) == IMGC_OK);
  IMGC_CHECK(av.format == IMGC_FMT_AVIF);
  IMGC_CHECK((av.flags & IMGC_PROBE_FLAG_DIMENSIONS_PENDING) != 0);
  IMGC_CHECK(av.width == 0);

  const std::vector<unsigned char> heic = ftypFixture("heic");
  ImgcProbeResult hc = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(heic.data(), (int)heic.size(), &hc) == IMGC_OK);
  IMGC_CHECK(hc.format == IMGC_FMT_HEIC);

  std::vector<unsigned char> jxl;
  put8(jxl, 0xFF);
  put8(jxl, 0x0A);
  for (int k = 0; k < 10; ++k) put8(jxl, 0x00);
  ImgcProbeResult j = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(jxl.data(), (int)jxl.size(), &j) == IMGC_OK);
  IMGC_CHECK(j.format == IMGC_FMT_JXL);
  IMGC_CHECK((j.flags & IMGC_PROBE_FLAG_DIMENSIONS_PENDING) != 0);

  std::vector<unsigned char> tga;
  for (int k = 0; k < 8; ++k) put8(tga, 0x00);
  putStr(tga, "TRUEVISION-XFILE.");
  put8(tga, 0x00);
  ImgcProbeResult t = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(tga.data(), (int)tga.size(), &t) == IMGC_OK);
  IMGC_CHECK(t.format == IMGC_FMT_TGA);
  IMGC_CHECK((t.flags & IMGC_PROBE_FLAG_DIMENSIONS_PENDING) != 0);
}

static void testRefusals() {
  ImgcProbeResult r = ImgcProbeResult();
  unsigned char scratch[16];
  int w = 0;
  int h = 0;
  int stride = 0;

  const std::vector<unsigned char> heic = ftypFixture("heic");
  IMGC_CHECK(imgc_decode_rgb(heic.data(), (int)heic.size(), scratch,
                             (int)sizeof(scratch), &w, &h,
                             &stride) == IMGC_ERR_UNSUPPORTED);
  const char* msg = imgc_last_error();
  IMGC_CHECK(msg != nullptr && std::strstr(msg, "HEVC") != nullptr);

  const std::vector<unsigned char> bomb = jpegSkeleton(30000, 30000, "");
  IMGC_CHECK(imgc_probe(bomb.data(), (int)bomb.size(), &r) == IMGC_OK);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_OVERSIZE) != 0);
  IMGC_CHECK(r.width == 30000 && r.height == 30000);
  IMGC_CHECK(imgc_decode_rgb(bomb.data(), (int)bomb.size(), scratch,
                             (int)sizeof(scratch), &w, &h,
                             &stride) == IMGC_ERR_BOMB);

  const std::vector<unsigned char> avif = ftypFixture("avif");
  IMGC_CHECK(imgc_decode_rgb(avif.data(), (int)avif.size(), scratch,
                             (int)sizeof(scratch), &w, &h,
                             &stride) == IMGC_ERR_NO_CODEC);

  const std::vector<unsigned char> jpg = jpegSkeleton(64, 64, "");
  IMGC_CHECK(imgc_decode_rgb(jpg.data(), (int)jpg.size(), scratch,
                             (int)sizeof(scratch), &w, &h,
                             &stride) == IMGC_ERR_NO_CODEC);
  msg = imgc_last_error();
  IMGC_CHECK(msg != nullptr && std::strstr(msg, "later lot") != nullptr);

  const unsigned char* notAnImage = (const unsigned char*)"hello world";
  ImgcProbeResult u = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(notAnImage, 11, &u) == IMGC_ERR_UNSUPPORTED);
  IMGC_CHECK(imgc_probe(nullptr, 10, &u) == IMGC_ERR_BAD_ARGS);
}

static void testConvertAndPlan() {
  const std::vector<unsigned char> page = jpegSkeleton(600, 800, "");
  ImgcProbeResult info = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(page.data(), (int)page.size(), &info) == IMGC_OK);

  imgc::Plan plan;
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_JPEG;
  params.quality = 90;
  params.maxSide = 0;
  params.keepIcc = 1;
  IMGC_CHECK(imgc::buildPlan(info, params, &plan) == IMGC_OK);
  IMGC_CHECK(plan.targetW == 600);
  IMGC_CHECK(plan.targetH == 800);
  IMGC_CHECK(plan.scale == 1.0);
  IMGC_CHECK(plan.orientation == IMGC_ORIENT_PORTRAIT);

  params.maxSide = 1000;  /* the ceiling never upscales */
  IMGC_CHECK(imgc::buildPlan(info, params, &plan) == IMGC_OK);
  IMGC_CHECK(plan.targetW == 600);
  IMGC_CHECK(plan.targetH == 800);

  params.maxSide = 400;
  IMGC_CHECK(imgc::buildPlan(info, params, &plan) == IMGC_OK);
  IMGC_CHECK(plan.targetW == 300);
  IMGC_CHECK(plan.targetH == 400);
  IMGC_CHECK(plan.scale > 0.4999 && plan.scale < 0.5001);
  IMGC_CHECK(plan.orientation == IMGC_ORIENT_PORTRAIT);

  params.maxSide = 0;
  params.quality = 0;
  IMGC_CHECK(imgc::buildPlan(info, params, &plan) == IMGC_ERR_BAD_ARGS);
  params.quality = 101;
  IMGC_CHECK(imgc::buildPlan(info, params, &plan) == IMGC_ERR_BAD_ARGS);
  params.quality = 90;
  params.targetFormat = IMGC_FMT_TIFF;
  IMGC_CHECK(imgc::buildPlan(info, params, &plan) == IMGC_ERR_BAD_ARGS);
  params.targetFormat = IMGC_FMT_JPEG;
  params.maxSide = -1;
  IMGC_CHECK(imgc::buildPlan(info, params, &plan) == IMGC_ERR_BAD_ARGS);
  params.maxSide = 0;

  unsigned char scratch[16];
  int outLen = 0;
  IMGC_CHECK(imgc_convert(page.data(), (int)page.size(), &params, scratch,
                          (int)sizeof(scratch), &outLen) ==
             IMGC_ERR_NO_CODEC);
  params.quality = 0;
  IMGC_CHECK(imgc_convert(page.data(), (int)page.size(), &params, scratch,
                          (int)sizeof(scratch), &outLen) ==
             IMGC_ERR_BAD_ARGS);
  params.quality = 90;
  params.targetFormat = IMGC_FMT_GIF;
  IMGC_CHECK(imgc_convert(page.data(), (int)page.size(), &params, scratch,
                          (int)sizeof(scratch), &outLen) ==
             IMGC_ERR_BAD_ARGS);
  params.targetFormat = IMGC_FMT_JPEG;
  IMGC_CHECK(imgc_convert(nullptr, 10, &params, scratch, (int)sizeof(scratch),
                          &outLen) == IMGC_ERR_BAD_ARGS);
}

static void testGuards() {
  IMGC_CHECK(imgc::guardsPass(2480, 3507));  /* an A4 at 300 dpi */
  IMGC_CHECK(imgc::guardsPass(12000, 9000)); /* a 108 Mpx sensor */
  IMGC_CHECK(!imgc::guardsPass(30000, 30000));
  IMGC_CHECK(!imgc::guardsPass(0, 100));
  IMGC_CHECK(!imgc::guardsPass(40000, 10)); /* the side ceiling */
  IMGC_CHECK(!imgc::guardsPass(1000, 300000));
}

static void testLastError() {
  ImgcProbeResult r = ImgcProbeResult();
  const unsigned char* bytes = (const unsigned char*)"not an image";
  IMGC_CHECK(imgc_probe(bytes, 12, &r) == IMGC_ERR_UNSUPPORTED);
  const char* msg = imgc_last_error();
  IMGC_CHECK(msg != nullptr && std::strstr(msg, "signature") != nullptr);

  IMGC_CHECK(imgc_probe(nullptr, 12, &r) == IMGC_ERR_BAD_ARGS);
  msg = imgc_last_error();
  IMGC_CHECK(msg != nullptr && std::strstr(msg, "null") != nullptr);

  const std::vector<unsigned char> jpg = jpegSkeleton(64, 64, "");
  IMGC_CHECK(imgc_probe(jpg.data(), (int)jpg.size(), &r) == IMGC_OK);
  IMGC_CHECK(std::strlen(imgc_last_error()) == 0);
}

int main() {
  testProbeJpeg();
  testProbeContainers();
  testRefusals();
  testConvertAndPlan();
  testGuards();
  testLastError();
  if (g_fails == 0) {
    std::printf("imgc smoke: OK\n");
    return 0;
  }
  std::printf("imgc smoke: %d failed check(s)\n", g_fails);
  return 1;
}
