/* Lot 512: the codec registry, empty on purpose. The first table
   lands with libjpeg-turbo ( a later lot ): registerCodec fills the
   table at the startup of the worker, findDecoder and findEncoder
   answer null until then and the exports turn the null into the
   honest IMGC_ERR_NO_CODEC.
   SPDX-License-Identifier: MIT. */
#include "imgc_codec.h"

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
  return nullptr;
}

const Codec* findEncoder(int format) {
  for (int i = 0; i < g_codecCount; ++i) {
    const Codec* c = g_codecs[i];
    if (c->format == format && c->encode) return c;
  }
  return nullptr;
}

}  // namespace imgc
