/* Lot 512: the codec registry. Lot 513: the built-in stb table answers
   behind the registered tables, the finders never change shape.
   Lot 527: the vendored libwebp WebP table answers between the two.
   Lot 528: the vendored libavif AVIF table answers behind the webp
   one, the vendored libjxl JPEG XL table answers behind the avif
   one, only the TIFF decoder keeps its honest later lot.
    */
#include "imgc_codec.h"

/* Lot 606: the capability macros of the build. Every platform keeps the
   codecs it already owns ( the vendored webp, avif and jxl tables of the
   lots 527 and 528 ); a build without a vendored codec pins its macro to
   zero, the include dies and the finders answer the honest
   IMGC_ERR_NO_CODEC for the format, the same refusal the TIFF read
   already answers. The defaults keep one: an untouched build loses
   nothing. The sandboxed macOS helper of lot 606 pins all three to
   zero and rides the built-in stb table alone. */
#ifndef IMGC_WITH_WEBP
#define IMGC_WITH_WEBP 1
#endif
#ifndef IMGC_WITH_AVIF
#define IMGC_WITH_AVIF 1
#endif
#ifndef IMGC_WITH_JXL
#define IMGC_WITH_JXL 1
#endif

#if IMGC_WITH_WEBP
#include "imgc_codec_webp.h"
#endif
#if IMGC_WITH_AVIF
#include "imgc_codec_avif.h"
#endif
#if IMGC_WITH_JXL
#include "imgc_codec_jxl.h"
#endif

namespace imgc {

namespace {

const int kImgcCodecCapacity = 16;
const Codec* g_codecs[kImgcCodecCapacity];
int g_codecCount = 0;

}  // namespace

void registerCodec(const Codec* codec) {
  if (!codec || g_codecCount >= kImgcCodecCapacity) return;
  g_codecs[g_codecCount] = codec;
  ++g_codecCount;
}

const Codec* findDecoder(int format) {
  for (int i = 0; i < g_codecCount; ++i) {
    const Codec* c = g_codecs[i];
    if (c->format == format && c->decode) return c;
  }
#if IMGC_WITH_WEBP
  /* Lot 527: the vendored libwebp answers WebP behind the registered
     tables and before the built-in stb of the lot 513. */
  for (int i = 0; i < webpCount(); ++i) {
    const Codec* c = webpTable() + i;
    if (c->format == format && c->decode) return c;
  }
#endif
#if IMGC_WITH_AVIF
  /* Lot 528: the vendored libavif answers AVIF behind the webp
     table. */
  for (int i = 0; i < avifCount(); ++i) {
    const Codec* c = avifTable() + i;
    if (c->format == format && c->decode) return c;
  }
#endif
#if IMGC_WITH_JXL
  /* Lot 528: the vendored libjxl answers JPEG XL behind the avif
     table. */
  for (int i = 0; i < jxlCount(); ++i) {
    const Codec* c = jxlTable() + i;
    if (c->format == format && c->decode) return c;
  }
#endif
  for (int i = 0; i < builtinCount(); ++i) {
    const Codec* c = builtinTable() + i;
    if (c->format == format && c->decode) return c;
  }
  return nullptr;
}

const Codec* findEncoder(int format) {
  for (int i = 0; i < g_codecCount; ++i) {
    const Codec* c = g_codecs[i];
    if (c->format == format && c->encode) return c;
  }
#if IMGC_WITH_WEBP
  /* Lot 527: the vendored libwebp answers WebP behind the registered
     tables and before the built-in stb of the lot 513. */
  for (int i = 0; i < webpCount(); ++i) {
    const Codec* c = webpTable() + i;
    if (c->format == format && c->encode) return c;
  }
#endif
#if IMGC_WITH_AVIF
  /* Lot 528: the vendored libavif answers AVIF behind the webp
     table. */
  for (int i = 0; i < avifCount(); ++i) {
    const Codec* c = avifTable() + i;
    if (c->format == format && c->encode) return c;
  }
#endif
#if IMGC_WITH_JXL
  /* Lot 528: the vendored libjxl answers JPEG XL behind the avif
     table. */
  for (int i = 0; i < jxlCount(); ++i) {
    const Codec* c = jxlTable() + i;
    if (c->format == format && c->encode) return c;
  }
#endif
  for (int i = 0; i < builtinCount(); ++i) {
    const Codec* c = builtinTable() + i;
    if (c->format == format && c->encode) return c;
  }
  return nullptr;
}

}  // namespace imgc
