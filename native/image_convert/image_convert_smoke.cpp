/* Lot 512: deterministic native smoke for the image conversion core.
   Every fixture is synthetic: no binary rides the repository, the
   JPEG skeletons, the PNG with its CRC, the GIF, the BMP, the WebP,
   the ftyp brands, the ICO and the TGA footer answer their bytes
   here. The codecs land in a later lot, so the smoke pins the
   refusals of the empty registry too: the bomb guard, the HEIC
   royalty refusal and the NO_CODEC contract.
   Lot 513: the vendored codecs answer real pixels. The roundtrips
   run through the registry ( never the stb symbols directly ): the
   PNG lossless roundtrip, the JPEG tolerance, the EXIF orientation
   bake, the trailing payload after the EOI that never survives a
   re-encode, the ICC flags and the honest refusals of the formats
   without a library yet. The APP fixtures ride their FF marker ( a
   lone E1 desynchronized the segment walk of the first CI run ), a
   native refusal never sizes an allocation ( allocBuf ) and the test
   names answer on stderr, so no failure of the smoke stays mute.
   Lot 518: the encode of packed RGB rides its own smoke: the PNG
   roundtrip answers the exact pixels through the registry, the
   JPEG answers its signature and dims, and the refusals mirror
   the ones imgc_convert answers.
   Lot 519: the resize answers its smoke: the pure plan pins every
   mode ( the percent, one side, the fit box, the paper with its
   automatic orientation ), the box halves answer exact averages,
   the lanczos identity answers the pixels back and the honest
   refusals mirror the contracts of the exports.
   Lot 527: the vendored libwebp answers WebP: the lossless roundtrip
   answers the exact pixels through the registry, the lossy encode
   answers the RIFF/VP8 signature, the convert rides the WebP route of
   the pipeline and a header without a payload keeps the honest
   refusal of the real decoder.
   Lot 528: the vendored libavif answers AVIF: the lossless roundtrip
   answers the exact pixels through the registry ( the quality 100
   of the ABI is the lossless of the AVIF spec, the identity matrix
   carries the RGB through the YUV planes ), the lossy encode answers
   the ftyp/avif signature, the real decoder refuses the header
   without a payload and JPEG XL keeps the honest NO_CODEC.
   Lot 528: the vendored libjxl answers JPEG XL the same way: the
   lossless roundtrip answers the exact pixels through the registry
   ( the quality 100 of the ABI answers the distance 0.0 of the
   spec ), the lossy encode answers the 0xFF 0x0A codestream
   signature, the real decoder refuses a codestream that walks
   nowhere and every encodable format answers its encoder.
   Lot 530: the plan twins answer the capacity before the pixels: the
   convert and the raw encode ask their bound first, the facade
   allocates once, the double walk of the capacity probe retires.
   SPDX-License-Identifier: MIT. */
#include "image_convert.h"

#include <cstdio>
#include <cstring>
#include <vector>

#include "internal/imgc_codec_webp.h"
#include "internal/imgc_guards.h"
#include "internal/imgc_plan.h"
#include "internal/imgc_stb.h"

static int g_fails = 0;

#define IMGC_CHECK(condition)                                             \
  do {                                                                    \
    if (!(condition)) {                                                   \
      std::printf("NOT OK %d: %s\n", __LINE__, #condition);               \
      std::fflush(stdout);                                                \
      ++g_fails;                                                          \
    }                                                                     \
  } while (0)

/* A native answer never sizes an allocation unchecked: a refusal
   answers a negative, and a silent (size_t) cast of it terminates
   the smoke with std::length_error before any buffered NOT OK ever
   flushes. The guard reports and answers an empty buffer instead:
   a failed smoke speaks, it never dies mute. */
static std::vector<unsigned char> allocBuf(int need, int line) {
  if (need <= 0) {
    std::printf("NOT OK %d: a native answer of %d never sizes a buffer\n",
                line, need);
    std::fflush(stdout);
    ++g_fails;
    return std::vector<unsigned char>();
  }
  return std::vector<unsigned char>((size_t)need);
}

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
  put16le(v, x & 0xFFFFu);
  put16le(v, (x >> 16) & 0xFFFFu);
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

/* Lot 513: the segment helpers of the metadata tests. */
static std::vector<unsigned char> jpegWithApp(
    const std::vector<unsigned char>& jpg, int marker,
    const std::vector<unsigned char>& payload) {
  std::vector<unsigned char> v;
  put16be(v, 0xFFD8);
  /* a JPEG APP segment rides its FF: a lone E1 desynchronizes every
     segment walk, the probe would answer no EXIF and the decoders
     would refuse the bytes ( the bug of the first CI run ) */
  put8(v, 0xFF);
  put8(v, (unsigned int)marker);
  put16be(v, (unsigned int)(payload.size() + 2));
  for (int i = 0; i < (int)payload.size(); ++i) {
    v.push_back(payload[i]);
  }
  for (int i = 2; i < (int)jpg.size(); ++i) {
    v.push_back(jpg[i]);
  }
  return v;
}

static std::vector<unsigned char> exifOrientationPayload(int orientation) {
  std::vector<unsigned char> p;
  putStr(p, "Exif");
  put8(p, 0);
  put8(p, 0);
  putStr(p, "II");
  put16le(p, 0x2A);
  put32le(p, 8);
  put16le(p, 1);  /* one entry */
  put16le(p, 0x0112);  /* the orientation tag */
  put16le(p, 3);       /* SHORT */
  put32le(p, 1);       /* one value */
  put16le(p, (unsigned int)orientation);
  put16le(p, 0);  /* the pad of the value field */
  put32le(p, 0);  /* the next IFD walks nowhere */
  return p;
}

static std::vector<unsigned char> iccPayload() {
  std::vector<unsigned char> p;
  putStr(p, "ICC_PROFILE");
  put8(p, 0);
  for (int i = 0; i < 12; ++i) put8(p, 0x42);
  return p;
}

/* The gradient the pixel tests encode: every channel walks, the
   roundtrips answer measurable bytes. */
static std::vector<unsigned char> gradient(int w, int h) {
  std::vector<unsigned char> px((size_t)w * (size_t)h * 3u);
  for (int y = 0; y < h; ++y) {
    for (int x = 0; x < w; ++x) {
      unsigned char* p = &px[((size_t)y * (size_t)w + (size_t)x) * 3u];
      p[0] = (unsigned char)((x * 5) & 0xFF);
      p[1] = (unsigned char)((y * 8) & 0xFF);
      p[2] = (unsigned char)((x + y) & 0xFF);
    }
  }
  return px;
}

/* The worst channel delta of two same-size RGB buffers. */
static int pixelDeltaMax(const std::vector<unsigned char>& a,
                         const std::vector<unsigned char>& b) {
  if (a.size() != b.size()) return 1 << 24;
  int worst = 0;
  for (int i = 0; i < (int)a.size(); ++i) {
    const int d = (int)a[i] - (int)b[i];
    const int ad = d < 0 ? -d : d;
    if (ad > worst) worst = ad;
  }
  return worst;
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

/* A real one-pixel GIF: a global color table of two entries, one
   image descriptor and a three-code LZW stream ( clear, the pixel,
   the end ), packed LSB first. */
static std::vector<unsigned char> gifOnePixel() {
  std::vector<unsigned char> v;
  putStr(v, "GIF89a");
  put16le(v, 1);  /* the logical screen */
  put16le(v, 1);
  put8(v, 0x80);  /* a global color table of two entries */
  put8(v, 0);
  put8(v, 0);
  for (int i = 0; i < 6; ++i) put8(v, 0);  /* black, white */
  put8(v, 0x2C);  /* the image descriptor */
  put16le(v, 0);
  put16le(v, 0);
  put16le(v, 1);
  put16le(v, 1);
  put8(v, 0);
  put8(v, 2);      /* the LZW minimum code size */
  put8(v, 2);      /* the sub-block: clear, the pixel, the end */
  put8(v, 0x44);
  put8(v, 0x01);
  put8(v, 0);      /* the block terminator */
  put8(v, 0x3B);   /* the trailer */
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
  put8(payload, 0x2F);  /* the lossless signature byte of the spec */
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
  int w = 0;
  int h = 0;
  int stride = 0;

  const std::vector<unsigned char> heic = ftypFixture("heic");
  IMGC_CHECK(imgc_decode_rgb(heic.data(), (int)heic.size(), nullptr, 0, &w,
                             &h, &stride) == IMGC_ERR_UNSUPPORTED);
  const char* msg = imgc_last_error();
  IMGC_CHECK(msg != nullptr && std::strstr(msg, "HEVC") != nullptr);

  const std::vector<unsigned char> bomb = jpegSkeleton(30000, 30000, "");
  IMGC_CHECK(imgc_probe(bomb.data(), (int)bomb.size(), &r) == IMGC_OK);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_OVERSIZE) != 0);
  IMGC_CHECK(r.width == 30000 && r.height == 30000);
  IMGC_CHECK(imgc_decode_rgb(bomb.data(), (int)bomb.size(), nullptr, 0, &w,
                             &h, &stride) == IMGC_ERR_BOMB);

  /* lot 528: libavif answers the decode now, a header without a
     payload is the refusal of the real decoder, the honest
     NO_CODEC belongs to the formats without a library ( TIFF,
     JPEG XL ) */
  const std::vector<unsigned char> avif = ftypFixture("avif");
  IMGC_CHECK(imgc_decode_rgb(avif.data(), (int)avif.size(), nullptr, 0, &w,
                             &h, &stride) == IMGC_ERR_DECODE);
  msg = imgc_last_error();
  IMGC_CHECK(msg != nullptr && std::strstr(msg, "refused") != nullptr);

  /* a JPEG skeleton is no JPEG: the codec refuses it, honestly */
  const std::vector<unsigned char> jpg = jpegSkeleton(64, 64, "");
  const int need =
      imgc_decode_rgb(jpg.data(), (int)jpg.size(), nullptr, 0, &w, &h,
                      &stride);
  IMGC_CHECK(need == 64 * 64 * 3);
  std::vector<unsigned char> buf = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(jpg.data(), (int)jpg.size(), buf.data(),
                             (int)buf.size(), &w, &h,
                             &stride) == IMGC_ERR_DECODE);
  msg = imgc_last_error();
  IMGC_CHECK(msg != nullptr && std::strstr(msg, "decoder refused") != nullptr);
  /* a short buffer answers SHORT_BUFFER before the codec walks */
  IMGC_CHECK(imgc_decode_rgb(jpg.data(), (int)jpg.size(), buf.data(), 16, &w,
                             &h, &stride) == IMGC_ERR_SHORT_BUFFER);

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
  /* the skeleton decodes nowhere: the pipeline answers the honest
     decoder refusal */
  IMGC_CHECK(imgc_convert(page.data(), (int)page.size(), &params, scratch,
                          (int)sizeof(scratch), &outLen) ==
             IMGC_ERR_DECODE);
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

static void testConvertPlan() {
  const std::vector<unsigned char> page = jpegSkeleton(600, 800, "");
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_JPEG;
  params.quality = 90;
  params.maxSide = 0;
  params.keepIcc = 1;
  int outWidth = 0;
  int outHeight = 0;
  int outMaxBytes = 0;
  IMGC_CHECK(imgc_convert_plan(page.data(), (int)page.size(), &params,
                               &outWidth, &outHeight, &outMaxBytes) ==
             IMGC_OK);
  IMGC_CHECK(outWidth == 600);
  IMGC_CHECK(outHeight == 800);
  IMGC_CHECK(outMaxBytes > 600 * 800 * 3);
  IMGC_CHECK(outMaxBytes <= 600 * 800 * 3 + (1 << 20));

  params.maxSide = 400;
  IMGC_CHECK(imgc_convert_plan(page.data(), (int)page.size(), &params,
                               &outWidth, &outHeight, &outMaxBytes) ==
             IMGC_OK);
  IMGC_CHECK(outWidth == 300);
  IMGC_CHECK(outHeight == 400);

  params.quality = 0;
  IMGC_CHECK(imgc_convert_plan(page.data(), (int)page.size(), &params,
                               &outWidth, &outHeight, &outMaxBytes) ==
             IMGC_ERR_BAD_ARGS);
  params.quality = 90;
  params.targetFormat = IMGC_FMT_TIFF;
  IMGC_CHECK(imgc_convert_plan(page.data(), (int)page.size(), &params,
                               &outWidth, &outHeight, &outMaxBytes) ==
             IMGC_ERR_BAD_ARGS);
  params.targetFormat = IMGC_FMT_JPEG;

  IMGC_CHECK(imgc_convert_plan(nullptr, (int)page.size(), &params,
                               &outWidth, &outHeight, &outMaxBytes) ==
             IMGC_ERR_BAD_ARGS);
}

static void testEncodePlan() {
  const int w = 64;
  const int h = 48;
  std::vector<unsigned char> rgb((size_t)w * h * 3, 0x40);
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_PNG;
  params.quality = 90;
  params.maxSide = 0;
  params.keepIcc = 1;
  int outMaxBytes = 0;
  IMGC_CHECK(imgc_encode_rgb_plan(rgb.data(), w, h, w * 3, &params,
                                  &outMaxBytes) == IMGC_OK);
  IMGC_CHECK(outMaxBytes > w * h * 3);
  IMGC_CHECK(outMaxBytes <= w * h * 3 + (1 << 20));

  params.maxSide = 100;
  IMGC_CHECK(imgc_encode_rgb_plan(rgb.data(), w, h, w * 3, &params,
                                  &outMaxBytes) == IMGC_ERR_BAD_ARGS);
  params.maxSide = 0;

  params.quality = 0;
  IMGC_CHECK(imgc_encode_rgb_plan(rgb.data(), w, h, w * 3, &params,
                                  &outMaxBytes) == IMGC_ERR_BAD_ARGS);
  params.quality = 90;
  params.targetFormat = IMGC_FMT_TIFF;
  IMGC_CHECK(imgc_encode_rgb_plan(rgb.data(), w, h, w * 3, &params,
                                  &outMaxBytes) == IMGC_ERR_BAD_ARGS);
  params.targetFormat = IMGC_FMT_PNG;

  IMGC_CHECK(imgc_encode_rgb_plan(rgb.data(), w, h, w * 3 - 1, &params,
                                  &outMaxBytes) == IMGC_ERR_BAD_ARGS);
  IMGC_CHECK(imgc_encode_rgb_plan(nullptr, w, h, w * 3, &params,
                                  &outMaxBytes) == IMGC_ERR_BAD_ARGS);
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

static void testPngRoundtrip() {
  const std::vector<unsigned char> pixels = gradient(48, 32);
  std::vector<unsigned char> png;
  IMGC_CHECK(imgc::stbEncodePng(pixels.data(), 48, 32, 48 * 3, &png));
  IMGC_CHECK(png.size() > 8);

  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(png.data(), (int)png.size(), &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_PNG);
  IMGC_CHECK(r.width == 48 && r.height == 32);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_HAS_ICC) == 0);

  /* the capacity probe answers before any allocation of the caller */
  int w = 0;
  int h = 0;
  int stride = 0;
  const int need =
      imgc_decode_rgb(png.data(), (int)png.size(), nullptr, 0, &w, &h,
                      &stride);
  IMGC_CHECK(need == 48 * 32 * 3);
  IMGC_CHECK(w == 48 && h == 32 && stride == 48 * 3);

  std::vector<unsigned char> rgb = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(png.data(), (int)png.size(), rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == need);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) == 0);

  /* a short buffer answers SHORT_BUFFER, never a write past the end */
  std::vector<unsigned char> shortBuf(16, 0xAA);
  IMGC_CHECK(imgc_decode_rgb(png.data(), (int)png.size(), shortBuf.data(),
                             (int)shortBuf.size(), &w, &h,
                             &stride) == IMGC_ERR_SHORT_BUFFER);
}

static void testConvertSanitises() {
  const std::vector<unsigned char> pixels = gradient(48, 32);
  std::vector<unsigned char> png;
  IMGC_CHECK(imgc::stbEncodePng(pixels.data(), 48, 32, 48 * 3, &png));

  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_PNG;
  params.quality = 90;
  params.maxSide = 0;
  params.keepIcc = 1;

  /* PNG to PNG: lossless through the whole pipeline */
  int outLen = 0;
  const int pneed = imgc_convert(png.data(), (int)png.size(), &params,
                                nullptr, 0, &outLen);
  IMGC_CHECK(pneed > 8);  /* the capacity probe */
  std::vector<unsigned char> outPng = allocBuf(pneed, __LINE__);
  IMGC_CHECK(imgc_convert(png.data(), (int)png.size(), &params, outPng.data(),
                          (int)outPng.size(), &outLen) == IMGC_OK);
  int w = 0;
  int h = 0;
  int stride = 0;
  const int rgbNeed = imgc_decode_rgb(outPng.data(), outLen, nullptr, 0, &w,
                                      &h, &stride);
  IMGC_CHECK(rgbNeed == 48 * 32 * 3);
  std::vector<unsigned char> rgb = allocBuf(rgbNeed, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(outPng.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == rgbNeed);
  IMGC_CHECK(w == 48 && h == 32);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) == 0);

  /* PNG to JPEG: the dims survive, the pixels stay close */
  params.targetFormat = IMGC_FMT_JPEG;
  outLen = 0;
  const int jneed = imgc_convert(png.data(), (int)png.size(), &params,
                                nullptr, 0, &outLen);
  IMGC_CHECK(jneed > 100);
  std::vector<unsigned char> outJpg = allocBuf(jneed, __LINE__);
  IMGC_CHECK(imgc_convert(png.data(), (int)png.size(), &params, outJpg.data(),
                          (int)outJpg.size(), &outLen) == IMGC_OK);
  ImgcProbeResult jr = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(outJpg.data(), outLen, &jr) == IMGC_OK);
  IMGC_CHECK(jr.format == IMGC_FMT_JPEG);
  IMGC_CHECK(jr.width == 48 && jr.height == 32);
  IMGC_CHECK(jr.trailingBytes == 0);
  const int jpgNeed = imgc_decode_rgb(outJpg.data(), outLen, nullptr, 0, &w,
                                      &h, &stride);
  IMGC_CHECK(jpgNeed == 48 * 32 * 3);
  rgb = allocBuf(jpgNeed, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(outJpg.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == jpgNeed);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) <= 24);

  /* a payload after the EOI never survives a re-encode */
  std::vector<unsigned char> dirty(outJpg);
  const char* hidden = "HIDDEN-PAYLOAD";
  for (int i = 0; i < 13; ++i) dirty.push_back((unsigned char)hidden[i]);
  ImgcProbeResult dr = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(dirty.data(), (int)dirty.size(), &dr) == IMGC_OK);
  IMGC_CHECK(dr.trailingBytes == 13);
  IMGC_CHECK(dr.trailingAllZero == 0);
  outLen = 0;
  const int cneed = imgc_convert(dirty.data(), (int)dirty.size(), &params,
                                nullptr, 0, &outLen);
  IMGC_CHECK(cneed > 100);
  std::vector<unsigned char> clean = allocBuf(cneed, __LINE__);
  IMGC_CHECK(imgc_convert(dirty.data(), (int)dirty.size(), &params,
                          clean.data(), (int)clean.size(),
                          &outLen) == IMGC_OK);
  ImgcProbeResult cr = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(clean.data(), outLen, &cr) == IMGC_OK);
  IMGC_CHECK(cr.format == IMGC_FMT_JPEG);
  IMGC_CHECK(cr.trailingBytes == 0);

  /* Lot 527: the vendored libwebp answers the WebP route of the
     convert, the probe of the answer reads the dims back */
  params.targetFormat = IMGC_FMT_WEBP;
  outLen = 0;
  const int wneed = imgc_convert(png.data(), (int)png.size(), &params, nullptr,
                                 0, &outLen);
  IMGC_CHECK(wneed > 30);  /* RIFF....WEBP, the capacity probe */
  std::vector<unsigned char> outWebp = allocBuf(wneed, __LINE__);
  IMGC_CHECK(imgc_convert(png.data(), (int)png.size(), &params,
                          outWebp.data(), (int)outWebp.size(),
                          &outLen) == IMGC_OK);
  IMGC_CHECK(outLen > 30 && outLen <= wneed);
  ImgcProbeResult wr = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(outWebp.data(), outLen, &wr) == IMGC_OK);
  IMGC_CHECK(wr.format == IMGC_FMT_WEBP);
  IMGC_CHECK(wr.width == 48 && wr.height == 32);
  /* a header without a payload stays a refusal: the real decoder of
     the vendor answers IMGC_ERR_DECODE, the honest NO_CODEC belongs
     to the formats without a library ( TIFF, JPEG XL ) */
  const std::vector<unsigned char> webp = webpLosslessFixture(64, 32);
  std::vector<unsigned char> webpBuf(64 * 32 * 3, 0);
  IMGC_CHECK(imgc_decode_rgb(webp.data(), (int)webp.size(), webpBuf.data(),
                             (int)webpBuf.size(), &w, &h,
                             &stride) == IMGC_ERR_DECODE);
}

static void testExifBake() {
  const std::vector<unsigned char> pixels = gradient(20, 10);
  std::vector<unsigned char> jpg;
  IMGC_CHECK(imgc::stbEncodeJpeg(pixels.data(), 20, 10, 20 * 3, 95, &jpg));

  /* the EXIF tag says a 90 degree rotation: the probe answers the
     EFFECTIVE dims and the flag says the bake happened */
  const std::vector<unsigned char> exif =
      jpegWithApp(jpg, 0xE1, exifOrientationPayload(6));
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(exif.data(), (int)exif.size(), &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_JPEG);
  IMGC_CHECK(r.width == 10 && r.height == 20);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_EXIF_ROTATED) != 0);
  IMGC_CHECK(r.orientation == IMGC_ORIENT_PORTRAIT);

  int w = 0;
  int h = 0;
  int stride = 0;
  const int need = imgc_decode_rgb(exif.data(), (int)exif.size(), nullptr, 0,
                                   &w, &h, &stride);
  IMGC_CHECK(need == 10 * 20 * 3);
  IMGC_CHECK(w == 10 && h == 20);
  std::vector<unsigned char> upright = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(exif.data(), (int)exif.size(), upright.data(),
                             (int)upright.size(), &w, &h,
                             &stride) == need);
  /* the case 6 bake: out( x, y ) answers in( y, h - 1 - x ), so the
     top-left of the answer walks from in( 19, 9 ) = ( 95, 72, 28 ) */
  IMGC_CHECK(w == 10 && h == 20 && stride == 30);
  const unsigned char* o = upright.data() + (size_t)19 * 30;
  const int dr = (int)o[0] - 95;
  const int dg = (int)o[1] - 72;
  const int db = (int)o[2] - 28;
  IMGC_CHECK(dr <= 8 && dr >= -8);
  IMGC_CHECK(dg <= 8 && dg >= -8);
  IMGC_CHECK(db <= 8 && db >= -8);

  /* the convert drops the tag: a PNG answer carries upright pixels
     and no EXIF of its own */
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_PNG;
  params.quality = 90;
  params.maxSide = 0;
  params.keepIcc = 1;
  int outLen = 0;
  const int pneed = imgc_convert(exif.data(), (int)exif.size(), &params,
                                 nullptr, 0, &outLen);
  IMGC_CHECK(pneed > 8);
  std::vector<unsigned char> outPng = allocBuf(pneed, __LINE__);
  IMGC_CHECK(imgc_convert(exif.data(), (int)exif.size(), &params, outPng.data(),
                          (int)outPng.size(), &outLen) == IMGC_OK);
  ImgcProbeResult pr = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(outPng.data(), outLen, &pr) == IMGC_OK);
  IMGC_CHECK(pr.format == IMGC_FMT_PNG);
  IMGC_CHECK(pr.width == 10 && pr.height == 20);
  IMGC_CHECK((pr.flags & IMGC_PROBE_FLAG_EXIF_ROTATED) == 0);
  const int pngNeed = imgc_decode_rgb(outPng.data(), outLen, nullptr, 0, &w,
                                      &h, &stride);
  IMGC_CHECK(pngNeed == 10 * 20 * 3);
  std::vector<unsigned char> fromPng = allocBuf(pngNeed, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(outPng.data(), outLen, fromPng.data(),
                             (int)fromPng.size(), &w, &h,
                             &stride) == pngNeed);
  /* the PNG answers EXACTLY the pixels of the JPEG decode */
  IMGC_CHECK(pixelDeltaMax(fromPng, upright) == 0);
}

static void testIccFlags() {
  const std::vector<unsigned char> pixels = gradient(16, 16);
  std::vector<unsigned char> jpg;
  IMGC_CHECK(imgc::stbEncodeJpeg(pixels.data(), 16, 16, 16 * 3, 90, &jpg));
  const std::vector<unsigned char> withIcc =
      jpegWithApp(jpg, 0xE2, iccPayload());
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(withIcc.data(), (int)withIcc.size(), &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_JPEG);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_HAS_ICC) != 0);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_EXIF_ROTATED) == 0);

  /* a PNG with an iCCP chunk answers the same flag */
  std::vector<unsigned char> pngIcc;
  static const unsigned char kPngSig[8] = {0x89, 'P', 'N', 'G', '\r', '\n',
                                            0x1A, '\n'};
  for (int i = 0; i < 8; ++i) pngIcc.push_back(kPngSig[i]);
  std::vector<unsigned char> ihdr;
  put32be(ihdr, 16);
  put32be(ihdr, 16);
  put8(ihdr, 8);
  put8(ihdr, 2);
  put8(ihdr, 0);
  put8(ihdr, 0);
  put8(ihdr, 0);
  pngChunk(pngIcc, "IHDR", ihdr);
  pngChunk(pngIcc, "iCCP", iccPayload());
  pngChunk(pngIcc, "IEND", std::vector<unsigned char>());
  IMGC_CHECK(imgc_probe(pngIcc.data(), (int)pngIcc.size(), &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_PNG);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_HAS_ICC) != 0);
}

static void testStbMisc() {
  /* a real one-pixel GIF: the codec answers what the probe promised */
  const std::vector<unsigned char> gif = gifOnePixel();
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(gif.data(), (int)gif.size(), &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_GIF);
  IMGC_CHECK(r.width == 1 && r.height == 1);
  int w = 0;
  int h = 0;
  int stride = 0;
  const int need = imgc_decode_rgb(gif.data(), (int)gif.size(), nullptr, 0, &w,
                                   &h, &stride);
  IMGC_CHECK(need == 3);
  std::vector<unsigned char> rgb = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(gif.data(), (int)gif.size(), rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == need);
  IMGC_CHECK(w == 1 && h == 1);
  IMGC_CHECK(rgb[0] == 0 && rgb[1] == 0 && rgb[2] == 0);

  /* a BMP of an unknown DIB header: the probe answers its dims, the
     codec refuses the bytes, honestly. A truncated BMP would answer
     black pixels instead: the stb reads zero-fill past the end of
     the buffer, a header that walks nowhere is the honest refusal */
  std::vector<unsigned char> bmp = bmpFixture(320, 240);
  bmp[14] = 41;  /* the DIB header size matches no DIB of the spec */
  const int bmpNeed = imgc_decode_rgb(bmp.data(), (int)bmp.size(), nullptr, 0,
                                      &w, &h, &stride);
  IMGC_CHECK(bmpNeed == 320 * 240 * 3);
  std::vector<unsigned char> big = allocBuf(bmpNeed, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(bmp.data(), (int)bmp.size(), big.data(),
                             (int)big.size(), &w, &h,
                             &stride) == IMGC_ERR_DECODE);
}

/* Lot 518: the encode of packed RGB, the output road of the
   realignment. The refusals mirror the convert road, the capacity
   probe answers before any allocation of the caller. */
/* Lot 527: the vendored libwebp answers its own smoke. The lossless
   roundtrip through the internal wrapper answers the exact pixels
   byte for byte, the lossy encode of imgc_encode_rgb answers the
   RIFF/VP8 signature, the dims and close pixels, a short buffer
   answers SHORT_BUFFER through outLen and the truncated fixture keeps
   the honest IMGC_ERR_DECODE of the real decoder. */
static void testWebpCodec() {
  const std::vector<unsigned char> pixels = gradient(48, 32);

  /* the lossless roundtrip: byte exact through the wrapper */
  std::vector<unsigned char> lossless;
  IMGC_CHECK(imgc::webpEncodeLosslessRgb(pixels.data(), 48, 32, 48 * 3,
                                         &lossless));
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(lossless.data(), (int)lossless.size(), &r) ==
             IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_WEBP);
  IMGC_CHECK(r.width == 48 && r.height == 32);
  int w = 0;
  int h = 0;
  int stride = 0;
  const int need = imgc_decode_rgb(lossless.data(), (int)lossless.size(),
                                   nullptr, 0, &w, &h, &stride);
  IMGC_CHECK(need == 48 * 32 * 3);
  std::vector<unsigned char> rgb = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(lossless.data(), (int)lossless.size(),
                             rgb.data(), (int)rgb.size(), &w, &h,
                             &stride) == need);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) == 0);

  /* the lossy encode of the ABI: the signature, the dims, the pixels
     stay close at the quality 90 of the plan */
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_WEBP;
  params.quality = 90;
  params.maxSide = 0;
  params.keepIcc = 1;
  int outLen = 0;
  const int wneed = imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                                    nullptr, 0, &outLen);
  IMGC_CHECK(wneed > 30);
  std::vector<unsigned char> webp = allocBuf(wneed, __LINE__);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             webp.data(), (int)webp.size(), &outLen) ==
             IMGC_OK);
  IMGC_CHECK(outLen == wneed);
  IMGC_CHECK(webp.size() > 16 && webp[0] == 'R' && webp[1] == 'I' &&
             webp[2] == 'F' && webp[3] == 'F');
  ImgcProbeResult pr = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(webp.data(), outLen, &pr) == IMGC_OK);
  IMGC_CHECK(pr.format == IMGC_FMT_WEBP);
  IMGC_CHECK(pr.width == 48 && pr.height == 32);
  const int lneed = imgc_decode_rgb(webp.data(), outLen, nullptr, 0, &w, &h,
                                    &stride);
  IMGC_CHECK(lneed == 48 * 32 * 3);
  rgb = allocBuf(lneed, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(webp.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h, &stride) == lneed);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) <= 32);

  /* a short buffer answers SHORT_BUFFER through outLen, never a
     write past the end */
  std::vector<unsigned char> small(16, 0xAA);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             small.data(), (int)small.size(), &outLen) ==
             IMGC_ERR_SHORT_BUFFER);
  IMGC_CHECK(outLen == wneed);

  /* the truncated fixture keeps its honest refusal */
  const std::vector<unsigned char> fake = webpLosslessFixture(64, 32);
  std::vector<unsigned char> fakeBuf(64 * 32 * 3, 0);
  IMGC_CHECK(imgc_decode_rgb(fake.data(), (int)fake.size(), fakeBuf.data(),
                             (int)fakeBuf.size(), &w, &h,
                             &stride) == IMGC_ERR_DECODE);
}

static void testAvifCodec() {
  const std::vector<unsigned char> pixels = gradient(48, 32);

  /* the lossless roundtrip of the ABI: the quality 100 is the
     lossless of the AVIF spec ( the identity matrix carries the
     RGB through the YUV planes ), byte exact */
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_AVIF;
  params.quality = 100;
  params.maxSide = 0;
  params.keepIcc = 1;
  int outLen = 0;
  const int need = imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                                   nullptr, 0, &outLen);
  IMGC_CHECK(need > 30);
  std::vector<unsigned char> avif = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             avif.data(), (int)avif.size(),
                             &outLen) == IMGC_OK);
  IMGC_CHECK(outLen == need);
  IMGC_CHECK(avif.size() > 12 && avif[4] == 'f' && avif[5] == 't' &&
             avif[6] == 'y' && avif[7] == 'p' && avif[8] == 'a' &&
             avif[9] == 'v' && avif[10] == 'i' && avif[11] == 'f');
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(avif.data(), outLen, &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_AVIF);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_DIMENSIONS_PENDING) != 0);
  int w = 0;
  int h = 0;
  int stride = 0;
  const int dneed = imgc_decode_rgb(avif.data(), outLen, nullptr, 0, &w, &h,
                                    &stride);
  IMGC_CHECK(dneed == 48 * 32 * 3);
  std::vector<unsigned char> rgb = allocBuf(dneed, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(avif.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == dneed);
  IMGC_CHECK(w == 48 && h == 32);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) == 0);

  /* the lossy encode: the dims answer and the pixels stay close at
     the quality 90 of the plan */
  params.quality = 90;
  const int lneed = imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                                    nullptr, 0, &outLen);
  IMGC_CHECK(lneed > 30);
  std::vector<unsigned char> lossy = allocBuf(lneed, __LINE__);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             lossy.data(), (int)lossy.size(),
                             &outLen) == IMGC_OK);
  IMGC_CHECK(outLen == lneed);
  IMGC_CHECK(imgc_decode_rgb(lossy.data(), outLen, nullptr, 0, &w, &h,
                             &stride) == 48 * 32 * 3);
  rgb = allocBuf(48 * 32 * 3, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(lossy.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == 48 * 32 * 3);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) <= 48);

  /* a short buffer answers SHORT_BUFFER through outLen, never a
     write past the end */
  std::vector<unsigned char> small(16, 0xAA);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             small.data(), (int)small.size(),
                             &outLen) == IMGC_ERR_SHORT_BUFFER);
  IMGC_CHECK(outLen == lneed);

  /* a header without a payload keeps the refusal of the real
     decoder */
  const std::vector<unsigned char> fake = ftypFixture("avif");
  std::vector<unsigned char> fakeBuf(48 * 32 * 3, 0);
  IMGC_CHECK(imgc_decode_rgb(fake.data(), (int)fake.size(), fakeBuf.data(),
                             (int)fakeBuf.size(), &w, &h,
                             &stride) == IMGC_ERR_DECODE);
}

static void testJxlCodec() {
  const std::vector<unsigned char> pixels = gradient(48, 32);

  /* the lossless roundtrip of the ABI: the quality 100 answers the
     distance 0.0 of the JPEG XL spec, byte exact */
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_JXL;
  params.quality = 100;
  params.maxSide = 0;
  params.keepIcc = 1;
  int outLen = 0;
  const int need = imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                                   nullptr, 0, &outLen);
  IMGC_CHECK(need > 30);
  std::vector<unsigned char> jxl = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             jxl.data(), (int)jxl.size(),
                             &outLen) == IMGC_OK);
  IMGC_CHECK(outLen == need);
  /* the raw codestream answers the 0xFF 0x0A signature of the spec */
  IMGC_CHECK(jxl.size() > 12 && jxl[0] == 0xFF && jxl[1] == 0x0A);
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(jxl.data(), outLen, &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_JXL);
  IMGC_CHECK((r.flags & IMGC_PROBE_FLAG_DIMENSIONS_PENDING) != 0);
  int w = 0;
  int h = 0;
  int stride = 0;
  const int dneed = imgc_decode_rgb(jxl.data(), outLen, nullptr, 0, &w, &h,
                                    &stride);
  IMGC_CHECK(dneed == 48 * 32 * 3);
  std::vector<unsigned char> rgb = allocBuf(dneed, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(jxl.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == dneed);
  IMGC_CHECK(w == 48 && h == 32);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) == 0);

  /* the lossy encode: the dims answer and the pixels stay close at
     the quality 90 of the plan, the distance 1.0 of the spec */
  params.quality = 90;
  const int lneed = imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                                    nullptr, 0, &outLen);
  IMGC_CHECK(lneed > 30);
  std::vector<unsigned char> lossy = allocBuf(lneed, __LINE__);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             lossy.data(), (int)lossy.size(),
                             &outLen) == IMGC_OK);
  IMGC_CHECK(outLen == lneed);
  IMGC_CHECK(imgc_decode_rgb(lossy.data(), outLen, nullptr, 0, &w, &h,
                             &stride) == 48 * 32 * 3);
  rgb = allocBuf(48 * 32 * 3, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(lossy.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == 48 * 32 * 3);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) <= 48);

  /* a short buffer answers SHORT_BUFFER through outLen, never a
     write past the end */
  std::vector<unsigned char> small(16, 0xAA);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             small.data(), (int)small.size(),
                             &outLen) == IMGC_ERR_SHORT_BUFFER);
  IMGC_CHECK(outLen == lneed);

  /* a codestream that walks nowhere keeps the refusal of the real
     decoder */
  std::vector<unsigned char> fake;
  put8(fake, 0xFF);
  put8(fake, 0x0A);
  for (int k = 0; k < 10; ++k) put8(fake, 0x00);
  std::vector<unsigned char> fakeBuf(48 * 32 * 3, 0);
  IMGC_CHECK(imgc_decode_rgb(fake.data(), (int)fake.size(), fakeBuf.data(),
                             (int)fakeBuf.size(), &w, &h,
                             &stride) == IMGC_ERR_DECODE);
}

static void testEncodeRgb() {
  const std::vector<unsigned char> pixels = gradient(48, 32);
  ImgcConvertParams params = ImgcConvertParams();
  params.targetFormat = IMGC_FMT_PNG;
  params.quality = 90;
  params.maxSide = 0;
  params.keepIcc = 1;

  /* PNG: the lossless roundtrip answers the exact pixels */
  int outLen = 0;
  const int pneed = imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                                    nullptr, 0, &outLen);
  IMGC_CHECK(pneed > 8);  /* the capacity probe */
  std::vector<unsigned char> png = allocBuf(pneed, __LINE__);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             png.data(), (int)png.size(), &outLen) ==
             IMGC_OK);
  IMGC_CHECK(outLen == pneed);
  ImgcProbeResult r = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(png.data(), outLen, &r) == IMGC_OK);
  IMGC_CHECK(r.format == IMGC_FMT_PNG);
  IMGC_CHECK(r.width == 48 && r.height == 32);
  int w = 0;
  int h = 0;
  int stride = 0;
  const int need = imgc_decode_rgb(png.data(), outLen, nullptr, 0, &w, &h,
                                   &stride);
  IMGC_CHECK(need == 48 * 32 * 3);
  std::vector<unsigned char> rgb = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_decode_rgb(png.data(), outLen, rgb.data(),
                             (int)rgb.size(), &w, &h,
                             &stride) == need);
  IMGC_CHECK(pixelDeltaMax(rgb, pixels) == 0);

  /* JPEG: the signature of the realignment output answers */
  params.targetFormat = IMGC_FMT_JPEG;
  outLen = 0;
  const int jneed = imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                                    nullptr, 0, &outLen);
  IMGC_CHECK(jneed > 100);
  std::vector<unsigned char> jpg = allocBuf(jneed, __LINE__);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             jpg.data(), (int)jpg.size(), &outLen) ==
             IMGC_OK);
  IMGC_CHECK(outLen == jneed);
  IMGC_CHECK(jpg.size() > 2 && jpg[0] == 0xFF && jpg[1] == 0xD8);
  ImgcProbeResult jr = ImgcProbeResult();
  IMGC_CHECK(imgc_probe(jpg.data(), outLen, &jr) == IMGC_OK);
  IMGC_CHECK(jr.format == IMGC_FMT_JPEG);
  IMGC_CHECK(jr.width == 48 && jr.height == 32);
  IMGC_CHECK(jr.trailingBytes == 0);

  /* a short buffer answers SHORT_BUFFER through outLen, never a
     write past the end */
  std::vector<unsigned char> small(16, 0xAA);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             small.data(), (int)small.size(), &outLen) ==
             IMGC_ERR_SHORT_BUFFER);
  IMGC_CHECK(outLen == jneed);

  /* the honest refusals */
  unsigned char scratch[16];
  int scratchLen = 0;
  params.targetFormat = IMGC_FMT_GIF;
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             scratch, (int)sizeof(scratch),
                             &scratchLen) == IMGC_ERR_BAD_ARGS);
  /* lot 528: libjxl answers the encode now too, every encodable
     format rides its vendored encoder, the NO_CODEC refusal of the
     encode keeps its guard honest without a format left to prove
     it ( the dedicated testJxlCodec walks the JPEG XL route ) */
  params.targetFormat = IMGC_FMT_JPEG;
  params.maxSide = 400;
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, &params,
                             scratch, (int)sizeof(scratch),
                             &scratchLen) == IMGC_ERR_BAD_ARGS);
  params.maxSide = 0;
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3 + 1, &params,
                             scratch, (int)sizeof(scratch),
                             &scratchLen) == IMGC_ERR_BAD_ARGS);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 0, 32, 0, &params, scratch,
                             (int)sizeof(scratch),
                             &scratchLen) == IMGC_ERR_BAD_ARGS);
  /* the bomb guard refuses the dims BEFORE the encoder reads a pixel */
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 40000, 40000, 40000 * 3,
                             &params, scratch, (int)sizeof(scratch),
                             &scratchLen) == IMGC_ERR_BOMB);
  IMGC_CHECK(imgc_encode_rgb(nullptr, 48, 32, 48 * 3, &params, scratch,
                             (int)sizeof(scratch),
                             &scratchLen) == IMGC_ERR_BAD_ARGS);
  IMGC_CHECK(imgc_encode_rgb(pixels.data(), 48, 32, 48 * 3, nullptr,
                             scratch, (int)sizeof(scratch),
                             &scratchLen) == IMGC_ERR_BAD_ARGS);
}

/* Lot 519: the resize smoke. The plan is pure math, the pixels answer
   synthetic fixtures: the box halves carry exact averages, the
   lanczos identity answers the pixels back, the enlargements keep a
   uniform image uniform and the refusals mirror the exports. */
static void testResizePlan() {
  int w = 0;
  int h = 0;
  ImgcResizeParams p = ImgcResizeParams();
  p.mode = IMGC_RESIZE_PERCENT;
  p.value = 50;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 2000 && h == 1500);
  p.value = 100;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 4000 && h == 3000);
  /* the enlargement answers an honest ask */
  p.value = 200;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 8000 && h == 6000);
  /* one side decides, the other keeps the ratio */
  p.mode = IMGC_RESIZE_TARGET_WIDTH;
  p.value = 1234;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 1234 && h == 926);
  p.mode = IMGC_RESIZE_TARGET_HEIGHT;
  p.value = 600;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 800 && h == 600);
  /* the fit box answers the smaller scale */
  p.mode = IMGC_RESIZE_FIT_BOX;
  p.value = 1000;
  p.value2 = 2000;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 1000 && h == 750);
  p.value = 8000;
  p.value2 = 8000;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 8000 && h == 6000);
  /* the long side reads the larger side of the source */
  p.mode = IMGC_RESIZE_LONG_SIDE;
  p.value = 1200;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 1200 && h == 900);
  /* the paper answers its points and dpi, a landscape scan lands on
     the landscape paper */
  p.mode = IMGC_RESIZE_PAPER;
  p.value = 600;
  p.value2 = 800;
  p.value3 = 72;
  IMGC_CHECK(imgc_resize_plan(3000, 4000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 600 && h == 800);
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 800 && h == 600);
  /* no mode answers the native size */
  p.mode = IMGC_RESIZE_NONE;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) == IMGC_OK);
  IMGC_CHECK(w == 4000 && h == 3000);
  /* the honest refusals */
  p.mode = IMGC_RESIZE_PERCENT;
  p.value = 0;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  p.value = 1001;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  p.mode = IMGC_RESIZE_FIT_BOX;
  p.value = 100;
  p.value2 = 0;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  p.mode = IMGC_RESIZE_PAPER;
  p.value = 595;
  p.value2 = 842;
  p.value3 = 0;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  p.mode = 99;
  IMGC_CHECK(imgc_resize_plan(4000, 3000, &p, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  IMGC_CHECK(imgc_resize_plan(4000, 3000, nullptr, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  IMGC_CHECK(imgc_resize_plan(0, 3000, &p, &w, &h) == IMGC_ERR_BAD_ARGS);
}

static void testResizeRgb() {
  /* a hand-built 4x4 with known bytes: the box halves answer exact */
  std::vector<unsigned char> four(4 * 4 * 3);
  for (int y = 0; y < 4; ++y) {
    for (int x = 0; x < 4; ++x) {
      unsigned char* q = &four[((size_t)y * 4 + (size_t)x) * 3u];
      q[0] = (unsigned char)(x * 40);
      q[1] = (unsigned char)(y * 60);
      q[2] = (unsigned char)(x + y);
    }
  }
  ImgcResizeParams p = ImgcResizeParams();
  p.mode = IMGC_RESIZE_PERCENT;
  p.value = 50;  /* the automatic box answers the frank reduction */
  int outLen = 0;
  int w = 0;
  int h = 0;
  const int need = imgc_resize_rgb(four.data(), 4, 4, 12, &p, nullptr,
                                  0, &outLen, &w, &h);
  IMGC_CHECK(need == 2 * 2 * 3);  /* the capacity probe */
  IMGC_CHECK(w == 2 && h == 2);
  std::vector<unsigned char> half = allocBuf(need, __LINE__);
  IMGC_CHECK(imgc_resize_rgb(four.data(), 4, 4, 12, &p, half.data(),
                             (int)half.size(), &outLen, &w, &h) ==
             IMGC_OK);
  IMGC_CHECK(outLen == need && w == 2 && h == 2);
  /* the exact averages of the 2x2 blocks the box walks */
  const unsigned char expected[12] = {20, 30, 1, 100, 30, 3,
                                      20, 150, 3, 100, 150, 5};
  for (int i = 0; i < 12; ++i) {
    IMGC_CHECK(half[(size_t)i] == expected[(size_t)i]);
  }
  /* the identity answers the pixels back through lanczos */
  const std::vector<unsigned char> pixels = gradient(48, 32);
  p.value = 100;
  const int ineed = imgc_resize_rgb(pixels.data(), 48, 32, 48 * 3, &p,
                                   nullptr, 0, &outLen, &w, &h);
  IMGC_CHECK(ineed == 48 * 32 * 3);
  IMGC_CHECK(w == 48 && h == 32);
  std::vector<unsigned char> same = allocBuf(ineed, __LINE__);
  IMGC_CHECK(imgc_resize_rgb(pixels.data(), 48, 32, 48 * 3, &p,
                             same.data(), (int)same.size(), &outLen,
                             &w, &h) == IMGC_OK);
  IMGC_CHECK(pixelDeltaMax(same, pixels) == 0);
  /* an enlargement keeps a uniform image uniform */
  std::vector<unsigned char> uni(8 * 6 * 3, 137);
  p.value = 200;
  const int uneed = imgc_resize_rgb(uni.data(), 8, 6, 24, &p, nullptr,
                                   0, &outLen, &w, &h);
  IMGC_CHECK(uneed == 16 * 12 * 3);
  IMGC_CHECK(w == 16 && h == 12);
  std::vector<unsigned char> big = allocBuf(uneed, __LINE__);
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, &p, big.data(),
                             (int)big.size(), &outLen, &w, &h) ==
             IMGC_OK);
  bool uniform = true;
  for (int i = 0; i < (int)big.size(); ++i) {
    if (big[(size_t)i] != 137) uniform = false;
  }
  IMGC_CHECK(uniform);
  /* the linear road keeps a uniform image uniform too */
  p.value = 50;
  p.colorSpace = IMGC_RESIZE_COLOR_LINEAR;
  const int lneed = imgc_resize_rgb(uni.data(), 8, 6, 24, &p, nullptr,
                                   0, &outLen, &w, &h);
  IMGC_CHECK(lneed == 4 * 3 * 3);
  std::vector<unsigned char> lin = allocBuf(lneed, __LINE__);
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, &p, lin.data(),
                             (int)lin.size(), &outLen, &w, &h) ==
             IMGC_OK);
  bool linUniform = true;
  for (int i = 0; i < (int)lin.size(); ++i) {
    const int d = (int)lin[(size_t)i] - 137;
    if (d < -1 || d > 1) linUniform = false;
  }
  IMGC_CHECK(linUniform);
  p.colorSpace = IMGC_RESIZE_COLOR_SRGB;
  /* a short buffer answers SHORT_BUFFER, never a write */
  std::vector<unsigned char> small(6, 0xAA);
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, &p, small.data(),
                             (int)small.size(), &outLen, &w, &h) ==
             IMGC_ERR_SHORT_BUFFER);
  IMGC_CHECK(outLen == 4 * 3 * 3);
  /* the honest refusals */
  unsigned char tiny[16];
  IMGC_CHECK(imgc_resize_rgb(nullptr, 8, 6, 24, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 25, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  p.filter = 7;
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  p.filter = IMGC_RESIZE_FILTER_LANCZOS3;
  p.colorSpace = 9;
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  p.colorSpace = IMGC_RESIZE_COLOR_SRGB;
  p.mode = IMGC_RESIZE_PERCENT;
  p.value = 0;
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  /* the bomb guards refuse the target and the input BEFORE any read */
  p.mode = IMGC_RESIZE_TARGET_WIDTH;
  p.value = 40000;
  IMGC_CHECK(imgc_resize_rgb(pixels.data(), 48, 32, 48 * 3, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BOMB);
  IMGC_CHECK(imgc_resize_rgb(tiny, 40000, 40000, 120000, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BOMB);
  /* the intermediate of the pass answers the same ceiling */
  p.value = 30000;
  IMGC_CHECK(imgc_resize_rgb(tiny, 30000, 2240, 90000, &p, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BOMB);
  /* null params and null outs answer BAD_ARGS */
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, nullptr, tiny,
                             (int)sizeof(tiny), &outLen, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
  IMGC_CHECK(imgc_resize_rgb(uni.data(), 8, 6, 24, &p, tiny,
                             (int)sizeof(tiny), nullptr, &w, &h) ==
             IMGC_ERR_BAD_ARGS);
}

/* The test names answer on stderr: it never buffers, so a crash of a
   future lot reports the test it died in instead of a mute
   terminate. */
static void run(const char* name, void (*test)()) {
  std::fprintf(stderr, "imgc smoke: %s\n", name);
  test();
}

int main() {
  run("testProbeJpeg", testProbeJpeg);
  run("testProbeContainers", testProbeContainers);
  run("testRefusals", testRefusals);
  run("testConvertAndPlan", testConvertAndPlan);
  run("testConvertPlan", testConvertPlan);
  run("testEncodePlan", testEncodePlan);
  run("testGuards", testGuards);
  run("testLastError", testLastError);
  run("testPngRoundtrip", testPngRoundtrip);
  run("testConvertSanitises", testConvertSanitises);
  run("testExifBake", testExifBake);
  run("testIccFlags", testIccFlags);
  run("testStbMisc", testStbMisc);
  run("testWebpCodec", testWebpCodec);
  run("testAvifCodec", testAvifCodec);
  run("testJxlCodec", testJxlCodec);
  run("testEncodeRgb", testEncodeRgb);
  run("testResizePlan", testResizePlan);
  run("testResizeRgb", testResizeRgb);
  if (g_fails == 0) {
    std::printf("imgc smoke: OK\n");
    return 0;
  }
  std::printf("imgc smoke: %d failed check(s)\n", g_fails);
  std::fflush(stdout);
  return 1;
}
