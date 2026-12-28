/* Lot 528: the vendored libavif and libaom AVIF codec. The entries
   follow the exact contract of the webp ones of the lot 527: the
   decode answers the packed RGB and the dims, the SHORT_BUFFER probe
   answers them too, the encode answers the size through outLen and
   never writes past the cap. The avif buffers of the vendor never
   cross the boundary: the decoder, the encoder, the image and the
   rw data own their frees.
    */
#include "imgc_codec_avif.h"

#include <cstdint>
#include <cstring>
#include <vector>

#include "avif/avif.h"

namespace imgc {

bool avifDecodeRgb(const unsigned char* src, int srcLen,
                   std::vector<unsigned char>* rgb, int* width, int* height) {
  avifDecoder* decoder = avifDecoderCreate();
  if (decoder == nullptr) return false;
  decoder->maxThreads = 1;
  bool ok = false;
  int w = 0;
  int h = 0;
  if (avifDecoderSetIOMemory(decoder, src, (size_t)srcLen) == AVIF_RESULT_OK &&
      avifDecoderParse(decoder) == AVIF_RESULT_OK &&
      avifDecoderNextImage(decoder) == AVIF_RESULT_OK &&
      decoder->image != nullptr) {
    const avifImage* image = decoder->image;
    const size_t count =
        (size_t)image->width * (size_t)image->height * 3u;
    avifRGBImage rgbImage;
    avifRGBImageSetDefaults(&rgbImage, image);
    rgbImage.format = AVIF_RGB_FORMAT_RGB;
    rgbImage.depth = 8;
    rgbImage.rowBytes = image->width * 3u;
    std::vector<unsigned char> pixels(count > 0 ? count : 1);
    rgbImage.pixels = pixels.data();
    if (avifImageYUVToRGB(image, &rgbImage) == AVIF_RESULT_OK) {
      rgb->assign(pixels.data(), pixels.data() + count);
      w = (int)image->width;
      h = (int)image->height;
      ok = true;
    }
  }
  avifDecoderDestroy(decoder);
  if (ok) {
    *width = w;
    *height = h;
  }
  return ok;
}

bool avifEncodeRgb(const unsigned char* rgb, int width, int height,
                   int stride, int quality,
                   std::vector<unsigned char>* out) {
  if (width <= 0 || height <= 0 || stride < width * 3) return false;
  if (quality < 1) quality = 1;
  if (quality > 100) quality = 100;
  const bool lossless = quality >= AVIF_QUALITY_LOSSLESS;
  avifImage* image = avifImageCreate((uint32_t)width, (uint32_t)height, 8,
                                     lossless ? AVIF_PIXEL_FORMAT_YUV444
                                              : AVIF_PIXEL_FORMAT_YUV420);
  if (image == nullptr) return false;
  image->yuvRange = AVIF_RANGE_FULL;
  /* the matrix coefficients of the vendor ride an untagged enum, the
     explicit cast keeps the honest /W4 /WX of the MSVC job quiet */
  image->matrixCoefficients = (avifMatrixCoefficients)(lossless
                                  ? AVIF_MATRIX_COEFFICIENTS_IDENTITY
                                  : AVIF_MATRIX_COEFFICIENTS_BT709);
  bool ok = false;
  {
    avifRGBImage rgbImage;
    avifRGBImageSetDefaults(&rgbImage, image);
    rgbImage.format = AVIF_RGB_FORMAT_RGB;
    rgbImage.depth = 8;
    rgbImage.rowBytes = (uint32_t)stride;
    /* the vendor reads the pixels of the caller, the write never
       rides the source buffer */
    rgbImage.pixels =
        const_cast<uint8_t*>(reinterpret_cast<const uint8_t*>(rgb));
    if (avifImageRGBToYUV(image, &rgbImage) == AVIF_RESULT_OK) {
      avifEncoder* encoder = avifEncoderCreate();
      if (encoder != nullptr) {
        encoder->maxThreads = 1;
        encoder->quality = quality;
        /* the rapid preset of the tool: speed 8 answers the REALTIME
           usage of the vendor ( cpu-used 8 ), the default left libaom
           in its slowest GoodQuality mode and a scan outlived the
           client timeout. The lossless of the quality 100 stays byte
           exact at any speed. */
        encoder->speed = 8;
        avifRWData output = AVIF_DATA_EMPTY;
        if (avifEncoderWrite(encoder, image, &output) == AVIF_RESULT_OK) {
          out->assign(output.data, output.data + output.size);
          ok = true;
        }
        avifRWDataFree(&output);
        avifEncoderDestroy(encoder);
      }
    }
  }
  avifImageDestroy(image);
  return ok;
}

}  // namespace imgc

namespace {

int decodeEntry(const unsigned char* src, int srcLen, unsigned char* dst,
                int dstCap, int* width, int* height, int* stride) {
  std::vector<unsigned char> pixels;
  int w = 0;
  int h = 0;
  if (!imgc::avifDecodeRgb(src, srcLen, &pixels, &w, &h)) {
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
  if (!imgc::avifEncodeRgb(rgb, width, height, stride, params->quality,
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

const imgc::Codec kAvifCodecs[] = {
    {IMGC_FMT_AVIF, "libavif AVIF ( vendored )", &decodeEntry, &encodeEntry},
};

}  // namespace

namespace imgc {

const Codec* avifTable() { return kAvifCodecs; }

int avifCount() {
  return (int)(sizeof(kAvifCodecs) / sizeof(kAvifCodecs[0]));
}

}  // namespace imgc
