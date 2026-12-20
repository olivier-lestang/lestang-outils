/* Lot 512: the codec registry. Lot 513: the built-in stb table answers
   behind the registered tables, the finders never change shape.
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
  for (int i = 0; i < builtinCount(); ++i) {
    const Codec* c = builtinTable() + i;
    if (c->format == format && c->encode) return c;
  }
  return nullptr;
}

}  // namespace imgc
