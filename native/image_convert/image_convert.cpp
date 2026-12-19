/* Lot 512: the exported surface of the image conversion core. Every
   export answers through a try/catch: an exception never crosses the
   FFI, it answers IMGC_ERR_INTERNAL and a message. The refusals are
   the contract of this lot: the HEIC family answers the royalty
   refusal, the bombs answer the guard refusal BEFORE any allocation,
   and the empty registry answers the honest NO_CODEC.
   SPDX-License-Identifier: MIT. */
#include "image_convert.h"

#include <exception>
#include <string>

#include "internal/imgc_codec.h"
#include "internal/imgc_detect.h"
#include "internal/imgc_guards.h"
#include "internal/imgc_plan.h"

namespace {

thread_local std::string g_lastError;

void setError(const char* message) { g_lastError = message; }

void detectInto(const unsigned char* data, int len, ImgcProbeResult* info) {
  *info = ImgcProbeResult();
  info->trailingBytes = -1;
  imgc::detect(data, len, info);
}

}  // namespace

IMGC_EXPORT const char* imgc_last_error(void) {
  try {
    return g_lastError.c_str();
  } catch (...) {
    return "";
  }
}

IMGC_EXPORT int imgc_probe(const unsigned char* data, int len,
                           ImgcProbeResult* out) {
  try {
    setError("");
    if (!data || len < 0 || !out) {
      setError("imgc_probe: a null argument, or a negative length");
      return IMGC_ERR_BAD_ARGS;
    }
    ImgcProbeResult info;
    detectInto(data, len, &info);
    if (info.format == IMGC_FMT_UNKNOWN) {
      setError("imgc_probe: the bytes answer no known signature");
      return IMGC_ERR_UNSUPPORTED;
    }
    if (info.width > 0 && info.height > 0 &&
        !imgc::guardsPass(info.width, info.height)) {
      info.flags |= IMGC_PROBE_FLAG_OVERSIZE;
    }
    *out = info;
    return IMGC_OK;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_probe: an unexpected exception crossed the export");
    return IMGC_ERR_INTERNAL;
  }
}

IMGC_EXPORT int imgc_decode_rgb(const unsigned char* src, int srcLen,
                                unsigned char* dst, int dstCap,
                                int* width, int* height, int* stride) {
  try {
    setError("");
    if (!src || srcLen < 0 || !width || !height || !stride) {
      setError("imgc_decode_rgb: a null argument, or a negative length");
      return IMGC_ERR_BAD_ARGS;
    }
    ImgcProbeResult info;
    detectInto(src, srcLen, &info);
    if (info.format == IMGC_FMT_UNKNOWN) {
      setError("imgc_decode_rgb: the bytes answer no known signature");
      return IMGC_ERR_UNSUPPORTED;
    }
    if (info.format == IMGC_FMT_HEIC) {
      setError("imgc_decode_rgb: the HEIC/HEIF family rides the HEVC "
               "patents, the app refuses the format without a royalty");
      return IMGC_ERR_UNSUPPORTED;
    }
    if (info.width > 0 && info.height > 0 &&
        !imgc::guardsPass(info.width, info.height)) {
      setError("imgc_decode_rgb: the bomb guards refuse the image "
               "BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    if (info.width <= 0 || info.height <= 0) {
      setError("imgc_decode_rgb: the dimensions of this format land "
               "with its codec, in a later lot");
      return IMGC_ERR_NO_CODEC;
    }
    const imgc::Codec* codec = imgc::findDecoder(info.format);
    if (!codec) {
      setError("imgc_decode_rgb: the decoder of this format lands in "
               "a later lot ( the registry of the lot 512 stays "
               "empty )");
      return IMGC_ERR_NO_CODEC;
    }
    const long long needed =
        (long long)info.width * (long long)info.height * 3;
    if (!dst && dstCap == 0) {
      *width = info.width;
      *height = info.height;
      *stride = info.width * 3;
      return (int)needed;
    }
    if (!dst) {
      setError("imgc_decode_rgb: dst never answers null");
      return IMGC_ERR_BAD_ARGS;
    }
    if ((long long)dstCap < needed) {
      setError("imgc_decode_rgb: the output buffer is short, probe "
               "the capacity with a null dst first");
      return IMGC_ERR_SHORT_BUFFER;
    }
    return codec->decode(src, srcLen, dst, dstCap, width, height, stride);
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_decode_rgb: an unexpected exception crossed the export");
    return IMGC_ERR_INTERNAL;
  }
}

IMGC_EXPORT int imgc_convert(const unsigned char* src, int srcLen,
                             const ImgcConvertParams* params,
                             unsigned char* dst, int dstCap, int* outLen) {
  try {
    setError("");
    if (!src || srcLen < 0 || !params || !outLen) {
      setError("imgc_convert: a null argument, or a negative length");
      return IMGC_ERR_BAD_ARGS;
    }
    const bool encodable = params->targetFormat == IMGC_FMT_JPEG ||
                           params->targetFormat == IMGC_FMT_PNG ||
                           params->targetFormat == IMGC_FMT_WEBP ||
                           params->targetFormat == IMGC_FMT_AVIF ||
                           params->targetFormat == IMGC_FMT_JXL;
    if (!encodable) {
      setError("imgc_convert: the target format is not encodable, the "
               "tool answers JPEG, PNG, WebP, AVIF and JPEG XL");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->quality < 1 || params->quality > 100) {
      setError("imgc_convert: the quality answers 1..100, the import "
               "default of the cahier des charges is 90");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->maxSide < 0) {
      setError("imgc_convert: maxSide never answers a negative value, "
               "0 keeps the native size");
      return IMGC_ERR_BAD_ARGS;
    }
    ImgcProbeResult info;
    detectInto(src, srcLen, &info);
    if (info.format == IMGC_FMT_UNKNOWN) {
      setError("imgc_convert: the bytes answer no known signature");
      return IMGC_ERR_UNSUPPORTED;
    }
    if (info.format == IMGC_FMT_HEIC) {
      setError("imgc_convert: the HEIC/HEIF family rides the HEVC "
               "patents, the app refuses the format without a royalty");
      return IMGC_ERR_UNSUPPORTED;
    }
    if (info.width > 0 && info.height > 0 &&
        !imgc::guardsPass(info.width, info.height)) {
      setError("imgc_convert: the bomb guards refuse the image "
               "BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    imgc::Plan plan;
    const int rc = imgc::buildPlan(info, *params, &plan);
    if (rc != IMGC_OK) {
      setError(rc == IMGC_ERR_NO_CODEC
                   ? "imgc_convert: the dimensions of this format land "
                     "with its codec, in a later lot"
                   : "imgc_convert: the plan refused the params");
      return rc;
    }
    const imgc::Codec* decoder = imgc::findDecoder(info.format);
    const imgc::Codec* encoder = imgc::findEncoder(params->targetFormat);
    if (!decoder || !encoder) {
      setError("imgc_convert: the decode or the encode of this pair "
               "lands in a later lot ( the registry of the lot 512 "
               "stays empty )");
      return IMGC_ERR_NO_CODEC;
    }
    if (!dst || dstCap < 0) {
      setError("imgc_convert: dst never answers null, the pipeline of "
               "the first codec lot owns the capacity probe");
      return IMGC_ERR_BAD_ARGS;
    }
    /* The decode, the orientation bake, the resample and the encode
       ride behind the two pointers above from the lot of
       libjpeg-turbo. The registry of this lot stays empty, so this
       line never runs before that lot: the refusals above are the
       contract the smoke pins. */
    setError("imgc_convert: the codec pipeline lands with the first "
             "codec, in a later lot");
    return IMGC_ERR_NO_CODEC;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_convert: an unexpected exception crossed the export");
    return IMGC_ERR_INTERNAL;
  }
}
