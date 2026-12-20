/* Lot 512: the exported surface of the image conversion core. Every
   export answers through a try/catch: an exception never crosses the
   FFI, it answers IMGC_ERR_INTERNAL and a message. The refusals are
   the contract: the HEIC family answers the royalty refusal, the
   bombs answer the guard refusal BEFORE any allocation.
   Lot 513: the pipeline rides behind the codec pointers: the decode
   answers the raw pixels, the EXIF orientation bakes into them, the
   box filter shrinks the plan and the re-encode answers the
   sanitised bytes. Everything the decoder ignored never reaches the
   answer: the bytes after the EOI, the EXIF, the GPS and the
   embedded thumbnails all drop, by construction.
   Lot 518: imgc_encode_rgb answers the realignment: the
   deskewed pixels of the confined worker ride the same encoder
   table, the same guards and the same honest refusals.
   Lot 519: imgc_resize_plan and imgc_resize_rgb answer the
   resize: the plan is pure math, the resample runs the bomb
   guards on the input and the target before any allocation.
   Lot 527: the vendored libwebp answers WebP: the decode and the
   encode of the format ride the codec registry through the vendor
   table, the AVIF and JPEG XL libraries keep their honest refusals.
   Lot 528: the vendored libavif and libjxl answer AVIF and JPEG XL
   the same way, only the TIFF decoder keeps its honest later lot.
   SPDX-License-Identifier: MIT. */
#include "image_convert.h"

#include <exception>
#include <limits>
#include <vector>

#include "internal/imgc_codec.h"
#include "internal/imgc_detect.h"
#include "internal/imgc_guards.h"
#include "internal/imgc_meta.h"
#include "internal/imgc_orient.h"
#include "internal/imgc_plan.h"
#include "internal/imgc_resample.h"

/* Lot 530: the conservative headroom of every plan bound. The raw
   RGB of the target plus 1 MiB covers the headers of every codec
   of the registry, the bound never sizes a second walk. */
static const long long kImgcPlanHeadroomBytes = 1048576;

namespace {

thread_local char g_lastError[256] = {};

void setError(const char* message) noexcept {
  if (message == nullptr) message = "";
  int i = 0;
  while (i + 1 < (int)sizeof(g_lastError) && message[i] != '\0') {
    g_lastError[i] = message[i];
    ++i;
  }
  g_lastError[i] = '\0';
}

void detectInto(const unsigned char* data, int len, ImgcProbeResult* info) {
  *info = ImgcProbeResult();
  info->trailingBytes = -1;
  imgc::detect(data, len, info);
  /* Lot 513: the probe answers the EFFECTIVE dims. The EXIF
     orientation of a JPEG bakes into the pixels from this lot, the
     sides swap when the tag says so ( 5..8 ) and the ICC presence
     rides its own flag. */
  if (info->format == IMGC_FMT_JPEG) {
    const int orientation = imgc::jpegExifOrientation(data, len);
    if (orientation >= 5 && orientation <= 8) {
      const int w = info->width;
      info->width = info->height;
      info->height = w;
      info->flags |= IMGC_PROBE_FLAG_EXIF_ROTATED;
      info->orientation = imgc::orientationOf(info->width, info->height);
    }
    if (imgc::jpegHasIccProfile(data, len)) {
      info->flags |= IMGC_PROBE_FLAG_HAS_ICC;
    }
  } else if (info->format == IMGC_FMT_PNG) {
    if (imgc::pngHasIccProfile(data, len)) {
      info->flags |= IMGC_PROBE_FLAG_HAS_ICC;
    }
  }
}

int exifOrientationOf(const ImgcProbeResult& info, const unsigned char* src,
                      int srcLen) {
  if (info.format != IMGC_FMT_JPEG) return 1;
  const int o = imgc::jpegExifOrientation(src, srcLen);
  if (o < 1 || o > 8) return 1;
  return o;
}

}  // namespace

IMGC_EXPORT const char* imgc_last_error(void) noexcept {
  return g_lastError;
}

IMGC_EXPORT int imgc_probe(const unsigned char* data, int len,
                           ImgcProbeResult* out) noexcept {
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
                                int* width, int* height, int* stride) noexcept {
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
    const imgc::Codec* codec = imgc::findDecoder(info.format);
    if (info.width <= 0 || info.height <= 0) {
      if (!codec) {
        setError("imgc_decode_rgb: the dimensions of this format land "
                 "with its codec, in a later lot");
        return IMGC_ERR_NO_CODEC;
      }
      /* Lot 528: the dimensions of AVIF ride inside its codec, the
         SHORT_BUFFER probe reads them BEFORE any allocation, the bomb
         guards follow on the real dims. */
      int pw = 0;
      int ph = 0;
      int ps = 0;
      if (codec->decode(src, srcLen, nullptr, 0, &pw, &ph, &ps) !=
          IMGC_ERR_SHORT_BUFFER) {
        setError("imgc_decode_rgb: the decoder refused the bytes, "
                 "they violate the format");
        return IMGC_ERR_DECODE;
      }
      if (!imgc::guardsPass(pw, ph)) {
        setError("imgc_decode_rgb: the bomb guards refuse the image "
                 "BEFORE any allocation ( see imgc_guards.h )");
        return IMGC_ERR_BOMB;
      }
      info.width = pw;
      info.height = ph;
    } else if (!codec) {
      setError("imgc_decode_rgb: no codec answers this format yet, "
               "the TIFF decoder lands with its library ( the vendored "
               "stb answers JPEG, PNG, BMP, GIF, ICO and TGA, "
               "the vendored libwebp answers WebP, "
               "the vendored libavif answers AVIF, "
               "the vendored libjxl answers JPEG XL )");
      return IMGC_ERR_NO_CODEC;
    }
    /* Lot 513: the orientation bakes into the pixels, the answer is
       upright in every consumer ( the cahier des charges ). */
    const int orientation = exifOrientationOf(info, src, srcLen);
    const bool rotated = orientation >= 5;
    const int rawW = rotated ? info.height : info.width;
    const int rawH = rotated ? info.width : info.height;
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
    if (orientation == 1) {
      int rw = 0;
      int rh = 0;
      int rs = 0;
      const int rc = codec->decode(src, srcLen, dst, dstCap, &rw, &rh, &rs);
      if (rc < 0) {
        setError("imgc_decode_rgb: the decoder refused the bytes, they "
                 "violate the format");
        return rc;
      }
      if (rw != info.width || rh != info.height) {
        setError("imgc_decode_rgb: the decoded dims disagree with the "
                 "probe, the file contradicts itself");
        return IMGC_ERR_DECODE;
      }
      *width = rw;
      *height = rh;
      *stride = rs;
      return rc;
    }
    std::vector<unsigned char> raw(
        (size_t)((long long)rawW * (long long)rawH * 3));
    int rw = 0;
    int rh = 0;
    int rs = 0;
    const int rc =
        codec->decode(src, srcLen, raw.data(), (int)raw.size(), &rw, &rh, &rs);
    if (rc < 0) {
      setError("imgc_decode_rgb: the decoder refused the bytes, they "
               "violate the format");
      return rc;
    }
    if (rw != rawW || rh != rawH) {
      setError("imgc_decode_rgb: the decoded dims disagree with the "
               "probe, the file contradicts itself");
      return IMGC_ERR_DECODE;
    }
    imgc::orientRgb(raw.data(), rawW, rawH, orientation, dst);
    *width = info.width;
    *height = info.height;
    *stride = info.width * 3;
    return (int)needed;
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
                             unsigned char* dst, int dstCap, int* outLen) noexcept {
  try {
    setError("");
    if (!src || srcLen < 0 || !params || !outLen) {
      setError("imgc_convert: a null argument, or a negative length");
      return IMGC_ERR_BAD_ARGS;
    }
    *outLen = 0;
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
    const int prc = imgc::buildPlan(info, *params, &plan);
    if (prc != IMGC_OK) {
      setError(prc == IMGC_ERR_NO_CODEC
                   ? "imgc_convert: the dimensions of this format land "
                     "with its codec, in a later lot"
                   : "imgc_convert: the plan refused the params");
      return prc;
    }
    const imgc::Codec* decoder = imgc::findDecoder(info.format);
    const imgc::Codec* encoder = imgc::findEncoder(params->targetFormat);
    if (!decoder || !encoder) {
      setError("imgc_convert: the decode or the encode of this format "
               "lands with its library ( the vendored stb answers JPEG "
               "and PNG, the vendored libwebp answers WebP, "
               "the vendored libavif answers AVIF, "
               "the vendored libjxl answers JPEG XL, "
               "the TIFF library follows )");
      return IMGC_ERR_NO_CODEC;
    }
    if ((!dst && dstCap != 0) || dstCap < 0) {
      setError("imgc_convert: dst answers null only with a capacity of "
               "0, the capacity probe of the pipeline");
      return IMGC_ERR_BAD_ARGS;
    }
    /* The pipeline: decode, orientation bake, box resample, encode.
       The sanitisation needs no step of its own: everything the
       decoder ignores never reaches the answer. */
    const int orientation = exifOrientationOf(info, src, srcLen);
    const bool rotated = orientation >= 5;
    const int rawW = rotated ? info.height : info.width;
    const int rawH = rotated ? info.width : info.height;
    std::vector<unsigned char> raw(
        (size_t)((long long)rawW * (long long)rawH * 3));
    int rw = 0;
    int rh = 0;
    int rs = 0;
    int rc = decoder->decode(src, srcLen, raw.data(), (int)raw.size(), &rw,
                             &rh, &rs);
    if (rc < 0) {
      setError("imgc_convert: the decoder refused the bytes, they "
               "violate the format");
      return rc;
    }
    if (rw != rawW || rh != rawH) {
      setError("imgc_convert: the decoded dims disagree with the probe, "
               "the file contradicts itself");
      return IMGC_ERR_DECODE;
    }
    std::vector<unsigned char> upright;
    const unsigned char* pixels = raw.data();
    if (orientation != 1) {
      upright.resize((size_t)((long long)info.width * info.height * 3));
      imgc::orientRgb(raw.data(), rawW, rawH, orientation, upright.data());
      pixels = upright.data();
    }
    /* The plan only shrinks ( never upscales ), the box filter owns
       the maxSide ceiling of the import. */
    std::vector<unsigned char> small;
    if (plan.targetW != info.width || plan.targetH != info.height) {
      small.resize((size_t)((long long)plan.targetW * plan.targetH * 3));
      imgc::boxDownscale(pixels, info.width, info.height, small.data(),
                         plan.targetW, plan.targetH);
      pixels = small.data();
    }
    int encoded = 0;
    rc = encoder->encode(pixels, plan.targetW, plan.targetH,
                         plan.targetW * 3, params, dst, dstCap, &encoded);
    if (rc == IMGC_ERR_SHORT_BUFFER) {
      *outLen = encoded;
      if (!dst && dstCap == 0) {
        return encoded;  /* the capacity probe */
      }
      setError("imgc_convert: the output buffer is short, outLen "
               "answers the size the encode needs");
      return IMGC_ERR_SHORT_BUFFER;
    }
    if (rc != IMGC_OK) {
      setError("imgc_convert: the encoder refused the pixels");
      return rc;
    }
    *outLen = encoded;
    return IMGC_OK;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_convert: an unexpected exception crossed the export");
    return IMGC_ERR_INTERNAL;
  }
}

IMGC_EXPORT int imgc_encode_rgb(const unsigned char* rgb, int width,
                                int height, int stride,
                                const ImgcConvertParams* params,
                                unsigned char* dst, int dstCap, int* outLen) noexcept {
  try {
    setError("");
    if (!rgb || !params || !outLen || width <= 0 || height <= 0) {
      setError("imgc_encode_rgb: a null argument, or a non-positive side");
      return IMGC_ERR_BAD_ARGS;
    }
    *outLen = 0;
    const bool encodable = params->targetFormat == IMGC_FMT_JPEG ||
                           params->targetFormat == IMGC_FMT_PNG ||
                           params->targetFormat == IMGC_FMT_WEBP ||
                           params->targetFormat == IMGC_FMT_AVIF ||
                           params->targetFormat == IMGC_FMT_JXL;
    if (!encodable) {
      setError("imgc_encode_rgb: the target format is not encodable, "
               "the tool answers JPEG, PNG, WebP, AVIF and JPEG XL");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->quality < 1 || params->quality > 100) {
      setError("imgc_encode_rgb: the quality answers 1..100, the plan "
               "of the realignment chose 90");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->maxSide != 0) {
      setError("imgc_encode_rgb: the raw encode keeps the native size, "
               "the ceiling of a plan walks imgc_convert");
      return IMGC_ERR_BAD_ARGS;
    }
    if (!imgc::guardsPass(width, height)) {
      setError("imgc_encode_rgb: the bomb guards refuse the pixels "
               "BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    if (stride != width * 3) {
      setError("imgc_encode_rgb: the stride answers the packed row, "
               "width * 3");
      return IMGC_ERR_BAD_ARGS;
    }
    const imgc::Codec* encoder = imgc::findEncoder(params->targetFormat);
    if (!encoder) {
      setError("imgc_encode_rgb: no encoder answers this format, "
               "every encodable format answers its vendored encoder "
               "( the vendored stb answers JPEG and PNG, "
               "the vendored libwebp answers WebP, "
               "the vendored libavif answers AVIF, "
               "the vendored libjxl answers JPEG XL )");
      return IMGC_ERR_NO_CODEC;
    }
    if ((!dst && dstCap != 0) || dstCap < 0) {
      setError("imgc_encode_rgb: dst answers null only with a capacity "
               "of 0, the capacity probe of the encode");
      return IMGC_ERR_BAD_ARGS;
    }
    int encoded = 0;
    const int erc =
        encoder->encode(rgb, width, height, stride, params, dst, dstCap,
                        &encoded);
    if (erc == IMGC_ERR_SHORT_BUFFER) {
      *outLen = encoded;
      if (!dst && dstCap == 0) {
        return encoded;  /* the capacity probe */
      }
      setError("imgc_encode_rgb: the output buffer is short, outLen "
               "answers the size the encode needs");
      return IMGC_ERR_SHORT_BUFFER;
    }
    if (erc != IMGC_OK) {
      setError("imgc_encode_rgb: the encoder refused the pixels");
      return erc;
    }
    *outLen = encoded;
    return IMGC_OK;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_encode_rgb: an unexpected exception crossed the export");
    return IMGC_ERR_INTERNAL;
  }
}

/* Lot 519: the pure target plan of the resize tool. No pixel walks:
   the caller asks the dimensions before it decodes, the tool answers
   its preview with the same math the resize runs. */
IMGC_EXPORT int imgc_resize_plan(int srcWidth, int srcHeight,
                                 const ImgcResizeParams* params,
                                 int* outWidth, int* outHeight) noexcept {
  try {
    setError("");
    if (!params || !outWidth || !outHeight || srcWidth <= 0 ||
        srcHeight <= 0) {
      setError("imgc_resize_plan: a null argument, or a non-positive "
               "side");
      return IMGC_ERR_BAD_ARGS;
    }
    long long tw = 0;
    long long th = 0;
    const int prc =
        imgc::resizeTarget(srcWidth, srcHeight, *params, &tw, &th);
    if (prc != IMGC_OK) {
      setError("imgc_resize_plan: the params answer no honest resize "
               "( a percent 1..1000, a positive side, box or paper )");
      return prc;
    }
    *outWidth = (int)tw;
    *outHeight = (int)th;
    return IMGC_OK;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_resize_plan: an unexpected exception crossed the "
             "export");
    return IMGC_ERR_INTERNAL;
  }
}

/* The bytes of the intermediate of the horizontal pass stay under
   the same ceiling as the pixels of the answer: 768 MiB, the RGB
   budget of the area guard. */
static const long long kImgcMaxResizeIntermediateBytes = 805306368;

/* Lot 519: the resize of packed RGB, the pixel road of the tool. The
   worker chains decodeRgb, resize_rgb and encodeRgb in process: one
   decoder, one resampler, one encoder. */
IMGC_EXPORT int imgc_resize_rgb(const unsigned char* rgb, int width,
                                int height, int stride,
                                const ImgcResizeParams* params,
                                unsigned char* dst, int dstCap,
                                int* outLen, int* outWidth,
                                int* outHeight) noexcept {
  try {
    setError("");
    if (!rgb || !params || !outLen || !outWidth || !outHeight ||
        width <= 0 || height <= 0) {
      setError("imgc_resize_rgb: a null argument, or a non-positive "
               "side");
      return IMGC_ERR_BAD_ARGS;
    }
    *outLen = 0;
    if (params->filter < IMGC_RESIZE_FILTER_AUTO ||
        params->filter > IMGC_RESIZE_FILTER_LANCZOS3 ||
        params->colorSpace < IMGC_RESIZE_COLOR_SRGB ||
        params->colorSpace > IMGC_RESIZE_COLOR_LINEAR) {
      setError("imgc_resize_rgb: the filter and the colour space "
               "answer their pinned ordinals");
      return IMGC_ERR_BAD_ARGS;
    }
    if (stride != width * 3) {
      setError("imgc_resize_rgb: the stride answers the packed row, "
               "width * 3");
      return IMGC_ERR_BAD_ARGS;
    }
    if (!imgc::guardsPass(width, height)) {
      setError("imgc_resize_rgb: the bomb guards refuse the input "
               "BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    long long tw = 0;
    long long th = 0;
    const int prc = imgc::resizeTarget(width, height, *params, &tw, &th);
    if (prc != IMGC_OK) {
      setError("imgc_resize_rgb: the params answer no honest resize "
               "( a percent 1..1000, a positive side, box or paper )");
      return prc;
    }
    if (!imgc::guardsPass(tw, th)) {
      setError("imgc_resize_rgb: the bomb guards refuse the target "
               "BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    const long long intermediate =
        tw * (long long)height * 3 * 4;  /* the float triples */
    if (intermediate > kImgcMaxResizeIntermediateBytes) {
      setError("imgc_resize_rgb: the intermediate of the horizontal "
               "pass stays under the same ceiling as the answer");
      return IMGC_ERR_BOMB;
    }
    if ((!dst && dstCap != 0) || dstCap < 0) {
      setError("imgc_resize_rgb: dst answers null only with a capacity "
               "of 0, the capacity probe of the resize");
      return IMGC_ERR_BAD_ARGS;
    }
    const long long need = tw * th * 3;
    *outLen = (int)need;
    *outWidth = (int)tw;
    *outHeight = (int)th;
    if (!dst && dstCap == 0) {
      return (int)need;  /* the capacity probe */
    }
    if (need > (long long)dstCap) {
      setError("imgc_resize_rgb: the output buffer is short, outLen "
               "answers the size the resize needs");
      return IMGC_ERR_SHORT_BUFFER;
    }
    imgc::resampleRgb(rgb, width, height, (int)tw, (int)th,
                      params->filter, params->colorSpace, dst);
    return IMGC_OK;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_resize_rgb: an unexpected exception crossed the "
             "export");
    return IMGC_ERR_INTERNAL;
  }
}
/* Lot 530: the pure capacity plan of the conversion. No pixel walks:
   the caller asks the target dims and a conservative output bound
   before it allocates, the encode answers once into the buffer the
   plan sized. The bound covers the raw RGB of the target plus the
   headers of every codec of the registry, the bomb guards already
   refused the input and the target. */
IMGC_EXPORT int imgc_convert_plan(const unsigned char* src, int srcLen,
                                  const ImgcConvertParams* params,
                                  int* outWidth, int* outHeight,
                                  int* outMaxBytes) noexcept {
  try {
    setError("");
    if (!src || srcLen < 0 || !params || !outWidth || !outHeight ||
        !outMaxBytes) {
      setError("imgc_convert_plan: a null argument, or a negative "
               "length");
      return IMGC_ERR_BAD_ARGS;
    }
    *outWidth = 0;
    *outHeight = 0;
    *outMaxBytes = 0;
    const bool encodable = params->targetFormat == IMGC_FMT_JPEG ||
                           params->targetFormat == IMGC_FMT_PNG ||
                           params->targetFormat == IMGC_FMT_WEBP ||
                           params->targetFormat == IMGC_FMT_AVIF ||
                           params->targetFormat == IMGC_FMT_JXL;
    if (!encodable) {
      setError("imgc_convert_plan: the target answers one of the five "
               "encodable formats");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->quality < 1 || params->quality > 100) {
      setError("imgc_convert_plan: the quality answers 1..100");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->maxSide < 0) {
      setError("imgc_convert_plan: maxSide answers 0 or a positive "
               "ceiling");
      return IMGC_ERR_BAD_ARGS;
    }
    ImgcProbeResult info;
    detectInto(src, srcLen, &info);
    if (info.format == IMGC_FMT_UNKNOWN) {
      setError("imgc_convert_plan: the bytes answer no known "
               "signature");
      return IMGC_ERR_UNSUPPORTED;
    }
    if (info.format == IMGC_FMT_HEIC) {
      setError("imgc_convert_plan: the HEIC family answers the "
               "royalty refusal, no HEVC decoder rides this core");
      return IMGC_ERR_UNSUPPORTED;
    }
    if (info.width > 0 && info.height > 0 &&
        !imgc::guardsPass(info.width, info.height)) {
      setError("imgc_convert_plan: the bomb guards refuse the image "
               "BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    imgc::Plan plan;
    const int prc = imgc::buildPlan(info, *params, &plan);
    if (prc != IMGC_OK) {
      setError("imgc_convert_plan: the plan refuses the request "
               "( the target, the quality or the ceiling )");
      return prc;
    }
    if (!imgc::guardsPass(plan.targetW, plan.targetH)) {
      setError("imgc_convert_plan: the bomb guards refuse the target "
               "BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    const imgc::Codec* encoder = imgc::findEncoder(params->targetFormat);
    if (!encoder) {
      setError("imgc_convert_plan: no encoder of the registry answers "
               "the target format");
      return IMGC_ERR_NO_CODEC;
    }
    const long long rawBytes =
        (long long)plan.targetW * (long long)plan.targetH * 3;
    const long long bound = rawBytes + kImgcPlanHeadroomBytes;
    if (bound > std::numeric_limits<int>::max()) {
      setError("imgc_convert_plan: the conservative bound crosses the "
               "int ceiling of the ABI");
      return IMGC_ERR_BOMB;
    }
    *outWidth = plan.targetW;
    *outHeight = plan.targetH;
    *outMaxBytes = (int)bound;
    return IMGC_OK;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_convert_plan: an unexpected exception crossed the "
             "export");
    return IMGC_ERR_INTERNAL;
  }
}

/* Lot 530: the pure capacity plan of the raw encode. No pixel
   walks: the caller asks the conservative output bound before it
   allocates, the encode answers once into the buffer the plan
   sized. The bound covers the raw RGB of the pixels plus the
   headers of every codec of the registry, the bomb guards already
   refused the pixels. */
IMGC_EXPORT int imgc_encode_rgb_plan(const unsigned char* rgb, int width,
                                     int height, int stride,
                                     const ImgcConvertParams* params,
                                     int* outMaxBytes) noexcept {
  try {
    setError("");
    if (!rgb || !params || !outMaxBytes || width <= 0 || height <= 0) {
      setError("imgc_encode_rgb_plan: a null argument, or a "
               "non-positive dimension");
      return IMGC_ERR_BAD_ARGS;
    }
    *outMaxBytes = 0;
    const bool encodable = params->targetFormat == IMGC_FMT_JPEG ||
                           params->targetFormat == IMGC_FMT_PNG ||
                           params->targetFormat == IMGC_FMT_WEBP ||
                           params->targetFormat == IMGC_FMT_AVIF ||
                           params->targetFormat == IMGC_FMT_JXL;
    if (!encodable) {
      setError("imgc_encode_rgb_plan: the target answers one of the "
               "five encodable formats");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->quality < 1 || params->quality > 100) {
      setError("imgc_encode_rgb_plan: the quality answers 1..100");
      return IMGC_ERR_BAD_ARGS;
    }
    if (params->maxSide != 0) {
      setError("imgc_encode_rgb_plan: maxSide answers 0 alone, the "
               "ceiling of a plan belongs to imgc_convert");
      return IMGC_ERR_BAD_ARGS;
    }
    if (!imgc::guardsPass(width, height)) {
      setError("imgc_encode_rgb_plan: the bomb guards refuse the "
               "pixels BEFORE any allocation ( see imgc_guards.h )");
      return IMGC_ERR_BOMB;
    }
    if (stride != width * 3) {
      setError("imgc_encode_rgb_plan: the stride answers the packed "
               "row, width * 3");
      return IMGC_ERR_BAD_ARGS;
    }
    const imgc::Codec* encoder = imgc::findEncoder(params->targetFormat);
    if (!encoder) {
      setError("imgc_encode_rgb_plan: no encoder of the registry "
               "answers the target format");
      return IMGC_ERR_NO_CODEC;
    }
    const long long rawBytes = (long long)width * (long long)height * 3;
    const long long bound = rawBytes + kImgcPlanHeadroomBytes;
    if (bound > std::numeric_limits<int>::max()) {
      setError("imgc_encode_rgb_plan: the conservative bound crosses "
               "the int ceiling of the ABI");
      return IMGC_ERR_BOMB;
    }
    *outMaxBytes = (int)bound;
    return IMGC_OK;
  } catch (const std::exception& e) {
    setError(e.what());
    return IMGC_ERR_INTERNAL;
  } catch (...) {
    setError("imgc_encode_rgb_plan: an unexpected exception crossed "
             "the export");
    return IMGC_ERR_INTERNAL;
  }
}

