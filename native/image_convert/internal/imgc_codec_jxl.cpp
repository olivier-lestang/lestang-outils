/* Lot 528: the vendored libjxl JPEG XL codec. The entries follow the
   exact contract of the webp and avif ones: the decode answers the
   packed RGB and the dims, the SHORT_BUFFER probe answers them too,
   the encode answers the size through outLen and never writes past
   the cap. The jxl buffers of the vendor never cross the boundary:
   the decoder and the encoder own their destroys, the output of the
   encoder grows by doubling until the codestream fits.
    */
#include "imgc_codec_jxl.h"

#include <cstddef>
#include <cstdint>
#include <cstring>
#include <vector>

#include "jxl/decode.h"
#include "jxl/encode.h"
#include "jxl/types.h"

namespace imgc {

bool jxlDecodeRgb(const unsigned char* src, int srcLen,
                  std::vector<unsigned char>* rgb, int* width, int* height) {
  JxlDecoder* decoder = JxlDecoderCreate(nullptr);
  if (decoder == nullptr) return false;
  bool ok = false;
  int w = 0;
  int h = 0;
  std::vector<unsigned char> pixels;
  JxlPixelFormat format = {3, JXL_TYPE_UINT8, JXL_NATIVE_ENDIAN, 0};
  if (JxlDecoderSubscribeEvents(decoder,
                                JXL_DEC_BASIC_INFO | JXL_DEC_COLOR_ENCODING |
                                    JXL_DEC_FULL_IMAGE) ==
          JXL_DEC_SUCCESS &&
      JxlDecoderSetInput(decoder, src, (size_t)srcLen) == JXL_DEC_SUCCESS) {
    /* the whole file rides the one call, the decoder never waits */
    JxlDecoderCloseInput(decoder);
    for (;;) {
      const JxlDecoderStatus status = JxlDecoderProcessInput(decoder);
      if (status == JXL_DEC_ERROR || status == JXL_DEC_NEED_MORE_INPUT) {
        break;  /* the bytes violate the codestream, or it walks nowhere */
      }
      if (status == JXL_DEC_BASIC_INFO) {
        JxlBasicInfo info;
        if (JxlDecoderGetBasicInfo(decoder, &info) != JXL_DEC_SUCCESS) {
          break;
        }
        w = (int)info.xsize;
        h = (int)info.ysize;
        if (w <= 0 || h <= 0) {
          break;  /* a codestream without honest dims never answers */
        }
        const size_t count = (size_t)info.xsize * (size_t)info.ysize * 3u;
        pixels.assign(count, 0);
        if (JxlDecoderSetImageOutBuffer(decoder, &format, pixels.data(),
                                        pixels.size()) != JXL_DEC_SUCCESS) {
          pixels.clear();
          break;
        }
      } else if (status == JXL_DEC_FULL_IMAGE) {
        ok = true;
        break;
      } else if (status == JXL_DEC_SUCCESS) {
        break;  /* a codestream without its full image never answers */
      }
    }
  }
  JxlDecoderDestroy(decoder);
  if (ok && !pixels.empty()) {
    rgb->assign(pixels.begin(), pixels.end());
    *width = w;
    *height = h;
  }
  return ok;
}

bool jxlEncodeRgb(const unsigned char* rgb, int width, int height,
                  int stride, int quality,
                  std::vector<unsigned char>* out) {
  if (width <= 0 || height <= 0 || stride < width * 3) return false;
  if (quality < 1) quality = 1;
  if (quality > 100) quality = 100;
  const bool lossless = quality >= 100;
  JxlEncoder* encoder = JxlEncoderCreate(nullptr);
  if (encoder == nullptr) return false;
  bool ok = false;
  {
    JxlBasicInfo info;
    JxlEncoderInitBasicInfo(&info);
    info.xsize = (uint32_t)width;
    info.ysize = (uint32_t)height;
    info.num_color_channels = 3;
    info.bits_per_sample = 8;
    /* the lossless keeps the original profile, the lossy answers the
       sRGB of the tool */
    info.uses_original_profile = lossless ? JXL_TRUE : JXL_FALSE;
    if (JxlEncoderSetBasicInfo(encoder, &info) == JXL_ENC_SUCCESS) {
      JxlColorEncoding color;
      JxlColorEncodingSetToSRGB(&color, JXL_FALSE);
      if (JxlEncoderSetColorEncoding(encoder, &color) == JXL_ENC_SUCCESS) {
        JxlEncoderFrameSettings* settings =
            JxlEncoderFrameSettingsCreate(encoder, nullptr);
        if (settings != nullptr) {
          /* the rapid preset of the tool: effort 3 ( falcon ) instead
             of the default 7 ( squirrel ), a scan outlived the client
             timeout at the default. The lossless stays byte exact at
             any effort. */
          bool setup = JxlEncoderFrameSettingsSetOption(
                           settings, JXL_ENC_FRAME_SETTING_EFFORT, 3) ==
                       JXL_ENC_SUCCESS;
          if (setup) {
            if (lossless) {
              /* the distance 0.0 of the JPEG XL spec: byte exact */
              setup = JxlEncoderSetFrameLossless(settings, JXL_TRUE) ==
                      JXL_ENC_SUCCESS;
            } else {
              /* the distance of the spec: a tenth per step under the
                 quality 100, the quality 90 of the plan answers 1.0 */
              const float distance = (float)(100 - quality) / 10.0f;
              setup = JxlEncoderSetFrameDistance(settings, distance) ==
                      JXL_ENC_SUCCESS;
            }
          }
          if (setup) {
            JxlPixelFormat format = {3, JXL_TYPE_UINT8, JXL_NATIVE_ENDIAN, 0};
            const size_t size = (size_t)width * (size_t)height * 3u;
            if (JxlEncoderAddImageFrame(settings, &format, rgb, size) ==
                JXL_ENC_SUCCESS) {
              JxlEncoderCloseInput(encoder);
              /* the codestream writes into a buffer that doubles until
                 it fits, the vendor never reads past the cap */
              std::vector<unsigned char> buf(size + 4096u);
              uint8_t* nextOut = buf.data();
              size_t availOut = buf.size();
              JxlEncoderStatus status =
                  JxlEncoderProcessOutput(encoder, &nextOut, &availOut);
              while (status == JXL_ENC_NEED_MORE_OUTPUT) {
                const size_t used = (size_t)(nextOut - buf.data());
                buf.resize(buf.size() * 2u);
                nextOut = buf.data() + used;
                availOut = buf.size() - used;
                status = JxlEncoderProcessOutput(encoder, &nextOut,
                                                 &availOut);
              }
              if (status == JXL_ENC_SUCCESS) {
                const size_t used = (size_t)(nextOut - buf.data());
                out->assign(buf.data(), buf.data() + used);
                ok = true;
              }
            }
          }
        }
      }
    }
  }
  JxlEncoderDestroy(encoder);
  return ok;
}

}  // namespace imgc

namespace {

int decodeEntry(const unsigned char* src, int srcLen, unsigned char* dst,
                int dstCap, int* width, int* height, int* stride) {
  std::vector<unsigned char> pixels;
  int w = 0;
  int h = 0;
  if (!imgc::jxlDecodeRgb(src, srcLen, &pixels, &w, &h)) {
    return IMGC_ERR_DECODE;
  }
  const long long needed = (long long)w * (long long)h * 3;
  *width = w;
  *height = h;
  *stride = w * 3;
  if (!dst || (long long)dstCap < needed) {
    return IMGC_ERR_SHORT_BUFFER;  /* the dims answer the retry */
  }
  if (needed > 0) std::memcpy(dst, pixels.data(), (size_t)needed);
  return (int)needed;
}

int encodeEntry(const unsigned char* rgb, int width, int height,
                int stride, const ImgcConvertParams* params,
                unsigned char* dst, int dstCap, int* outLen) {
  std::vector<unsigned char> encoded;
  if (!imgc::jxlEncodeRgb(rgb, width, height, stride, params->quality,
                          &encoded)) {
    *outLen = 0;
    return IMGC_ERR_ENCODE;
  }
  *outLen = (int)encoded.size();
  if (!dst || (long long)dstCap < (long long)encoded.size()) {
    return IMGC_ERR_SHORT_BUFFER;
  }
  std::memcpy(dst, encoded.data(), encoded.size());
  return IMGC_OK;
}

const imgc::Codec kJxlCodecs[] = {
    {IMGC_FMT_JXL, "libjxl JPEG XL ( vendored )", &decodeEntry, &encodeEntry},
};

}  // namespace

namespace imgc {

const Codec* jxlTable() { return kJxlCodecs; }

int jxlCount() {
  return (int)(sizeof(kJxlCodecs) / sizeof(kJxlCodecs[0]));
}

}  // namespace imgc
