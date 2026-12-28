/* Lot 512: the C API of the native image conversion core, the
   contract the sandboxed worker ( a later lot ) and the smoke both
   pin. The core owns the pipeline of the cahier des charges of the
   19/12: the detection by magic bytes, the JPEG segment walk with
   the trailing bytes after the EOI, the guards against the
   decompression bombs, the validated conversion plan and the
   royalty-free codecs. The HEIC family stays out: the HEVC patents
   ask a royalty the app never pays, an HEIC file answers the
   explicit refusal.
   Lot 513: the vendored codecs answer real pixels: stb_image ( public
   domain ) decodes JPEG, PNG, BMP, GIF, ICO and TGA, stb_image_write
   encodes JPEG and PNG, the EXIF orientation bakes into the pixels
   and the re-encode sanitises by construction.
   Lot 518: imgc_encode_rgb answers the realignment: the deskewed
   pixels of the confined worker ride the one encoder of the app,
   the entry the pure Dart encoder of the deskew road retired.
   Lot 519: imgc_resize_plan and imgc_resize_rgb answer the resize
   tool: the aspect ratio survives every mode, the enlargement is an
   honest ask bounded by the bomb guards, the box and lanczos3
   filters resample in sRGB or in linear light.
   Lot 530: imgc_convert_plan and imgc_encode_rgb_plan answer the
   capacity BEFORE the pixels: the target dims and a conservative
   output bound, the facade allocates once and the double walk of
   the capacity probe retires.
   Lot 531: the JPEG to JPEG policy keeps ICC, rights, description
   and EXIF resolution while GPS, serial numbers, MakerNotes, XMP
   and C2PA stay out by construction. imgc_inject_jpeg_metadata
   reapplies that policy after the raw RGB roads of the worker.
   Lot 532: the JPEG to PNG route keeps the same policy as iCCP,
   pHYs and eXIf, and miniz answers the PNG DEFLATE stream.
    */
#ifndef IMAGE_CONVERT_H
#define IMAGE_CONVERT_H

/* The exports walk the PDFO_EXPORT of the OCR core ( see
   native/pdf_ocr/pdf_ocr_native.h ) for the same reason: MSVC keeps
   an extern "C" symbol of an EXECUTABLE inside the image,
   DynamicLibrary.process() answers null and the whole conversion
   dies on the first import. The native job proves the export table
   with objdump, the MSVC job with dumpbin, on every push. */
#if defined(_WIN32)
#define IMGC_EXPORT extern "C" __declspec(dllexport)
#else
#define IMGC_EXPORT extern "C" __attribute__((visibility("default")))
#endif

/* The formats the core detects. The HEIC entry exists only to NAME
   the honest refusal: no HEVC decoder ever rides this core. */
enum ImgcFormat {
  IMGC_FMT_UNKNOWN = 0,
  IMGC_FMT_JPEG,    /* JFIF/EXIF, the import and the page export */
  IMGC_FMT_PNG,
  IMGC_FMT_WEBP,
  IMGC_FMT_AVIF,
  IMGC_FMT_TIFF,
  IMGC_FMT_BMP,
  IMGC_FMT_GIF,
  IMGC_FMT_ICO,
  IMGC_FMT_TGA,
  IMGC_FMT_JXL,     /* JPEG XL, the archive codec of the tool */
  IMGC_FMT_HEIC     /* detected, then refused: the HEVC royalty */
};

/* The orientation the page import derives from the proportions, the
   cahier des charges asks it automatic. */
enum ImgcOrientation {
  IMGC_ORIENT_UNKNOWN = 0,
  IMGC_ORIENT_PORTRAIT,   /* height > width */
  IMGC_ORIENT_LANDSCAPE,  /* width > height */
  IMGC_ORIENT_SQUARE
};

/* The error contract: 0 answers success, every negative code crosses
   the FFI unchanged, and imgc_last_error() explains the last refusal
   of the calling thread. */
#define IMGC_OK 0
#define IMGC_ERR_SHORT_BUFFER -1 /* the output buffer is short */
#define IMGC_ERR_BAD_ARGS -2     /* a null argument, or an out-of-range field */
#define IMGC_ERR_UNSUPPORTED -3  /* no decoder for this format, ever ( HEIC ) */
#define IMGC_ERR_BOMB -4         /* the guards refuse BEFORE any allocation */
#define IMGC_ERR_DECODE -5       /* the bytes violate the format */
#define IMGC_ERR_ENCODE -6       /* the encoder refused the pixels */
#define IMGC_ERR_NO_CODEC -7     /* the codec lands in a later lot */
#define IMGC_ERR_INTERNAL -8    /* an exception crossed an export */

/* The probe flags. */
#define IMGC_PROBE_FLAG_ANIMATED 1         /* more than one frame */
#define IMGC_PROBE_FLAG_OVERSIZE 2         /* the guards will refuse it */
#define IMGC_PROBE_FLAG_DIMENSIONS_PENDING 4 /* dims land with the codec */
#define IMGC_PROBE_FLAG_NO_EOI 8           /* a truncated JPEG */
#define IMGC_PROBE_FLAG_HAS_ICC 16         /* the profile rides the file */
#define IMGC_PROBE_FLAG_EXIF_ROTATED 32   /* the dims answer the bake */

/* What imgc_probe reports. The probe allocates nothing: it never
   refuses a big image, it raises IMGC_PROBE_FLAG_OVERSIZE instead,
   the decode refuses it. trailingBytes counts the bytes that trail
   the EOI of a JPEG ( a payload never shown can hide there ), -1
   answers every other format. Lot 513: width and height answer the
   EFFECTIVE dimensions, the EXIF orientation bakes into the pixels
   from this lot, the dims swap when the tag says so and the
   EXIF_ROTATED flag says it happened. */
typedef struct ImgcProbeResult {
  int format;           /* ImgcFormat */
  int width;            /* effective dims, 0 while DIMENSIONS_PENDING */
  int height;
  int orientation;      /* ImgcOrientation, effective proportions */
  int trailingBytes;    /* JPEG only, -1 for the other formats */
  int trailingAllZero;  /* 1 when every trailing byte is zero padding */
  int flags;
} ImgcProbeResult;

/* What imgc_convert reads. quality answers 1..100, the import default
   of the cahier des charges is 90. maxSide 0 keeps the native size;
   a page ceiling only ever SHRINKS, the core never upscales. keepIcc
   is the default: the profile stays. Since lot 531 the JPEG to JPEG
   route carries it for real ( APP2 segments reassembled then split
   again ), the other codecs keep their honest refusal of the lot 513:
   the probe answers HAS_ICC so the caller knows what rides the
   input. */
typedef struct ImgcConvertParams {
  int targetFormat; /* jpeg, png, webp, avif or jxl */
  int quality;      /* 1..100 */
  int maxSide;      /* 0 keeps the native size */
  int keepIcc;      /* 1 keeps the ICC profile */
  int reserved[4];  /* zero today, the later lots may read a field */
} ImgcConvertParams;

/* Lot 519: the resize request of the tool. The plan keeps the
   aspect ratio on every road: one value decides, the other side
   follows. The enlargement is an honest ask here, the import
   ceiling of imgc_convert stays reduction only, and the bomb
   guards bound the target. */
#define IMGC_RESIZE_NONE 0
#define IMGC_RESIZE_PERCENT 1
#define IMGC_RESIZE_TARGET_WIDTH 2
#define IMGC_RESIZE_TARGET_HEIGHT 3
#define IMGC_RESIZE_FIT_BOX 4
#define IMGC_RESIZE_LONG_SIDE 5
#define IMGC_RESIZE_PAPER 6
#define IMGC_RESIZE_FILTER_AUTO 0
#define IMGC_RESIZE_FILTER_BOX 1
#define IMGC_RESIZE_FILTER_LANCZOS3 2
#define IMGC_RESIZE_COLOR_SRGB 0
#define IMGC_RESIZE_COLOR_LINEAR 1

/* The params of the resize: value, value2 and value3 answer the
   numbers of the mode ( the percent, a side in pixels, the fit
   box, the paper points and its dpi ), the filter and the colour
   space answer their pinned ordinals. */
typedef struct ImgcResizeParams {
  int mode;
  int value;
  int value2;
  int value3;
  int filter;
  int colorSpace;
  int reserved[2];
} ImgcResizeParams;

/* Probes the bytes: the format, the effective dimensions, the
   orientation, the trailing bytes after the EOI and the ICC
   presence. Returns IMGC_OK, or IMGC_ERR_BAD_ARGS, or
   IMGC_ERR_UNSUPPORTED when the bytes answer no known signature. */
IMGC_EXPORT int imgc_probe(const unsigned char* data, int len,
                           ImgcProbeResult* out) noexcept;

/* Decodes to packed RGB, 3 bytes a pixel, row stride width * 3, and
   answers the bytes written. The guards run BEFORE any allocation.
   The EXIF orientation bakes into the pixels: the answer is upright
   in every consumer. When dst is null and dstCap is 0 the call
   answers the capacity the decode needs instead, a positive count.
   Returns a negative code on refusal. */
IMGC_EXPORT int imgc_decode_rgb(const unsigned char* src, int srcLen,
                                unsigned char* dst, int dstCap,
                                int* width, int* height, int* stride) noexcept;

/* Converts src to the target format. The sanitisation rides the
   pipeline by construction: the bytes after the EOI, GPS positions,
   serial numbers, MakerNotes, XMP, C2PA and embedded thumbnails
   never reach the answer. Since lot 531 the JPEG to JPEG route also
   keeps the policy segments of ICC, rights, description and EXIF
   resolution. The orientation bakes into the pixels and maxSide
   only ever shrinks ( the plan ). When dst is
   null and dstCap is 0 the call runs the pipeline, answers the size
   of the encode through *outLen and returns it as a positive count;
   when the buffer is short it answers IMGC_ERR_SHORT_BUFFER and the
   size through *outLen. */
IMGC_EXPORT int imgc_convert(const unsigned char* src, int srcLen,
                             const ImgcConvertParams* params,
                             unsigned char* dst, int dstCap, int* outLen) noexcept;

/* Lot 530: the pure capacity plan of the conversion, no pixel walks.
   The caller asks the target dims and a conservative output bound
   BEFORE the allocation, the encode answers once into the buffer
   the plan sized. Returns IMGC_OK or a negative refusal. */
IMGC_EXPORT int imgc_convert_plan(const unsigned char* src, int srcLen,
                                  const ImgcConvertParams* params,
                                  int* outWidth, int* outHeight,
                                  int* outMaxBytes) noexcept;

/* Lot 518: the encode of packed RGB, the output road of the
   realignment ( the deskewed pixels of the confined worker ride
   the one encoder of the app ). The pixels come from a trusted
   resampler of the app itself, so no decode walks, but the
   guards still run BEFORE any allocation and the target obeys
   the same contract as imgc_convert. maxSide answers 0 alone,
   the ceiling of a plan belongs to imgc_convert. When dst is
   null and dstCap is 0 the call answers the capacity the encode
   needs instead, a positive count. */
IMGC_EXPORT int imgc_encode_rgb(const unsigned char* rgb, int width,
                                int height, int stride,
                                const ImgcConvertParams* params,
                                unsigned char* dst, int dstCap, int* outLen) noexcept;

/* Lot 531: the raw RGB roads of the confined worker encode pixels
   alone. This export reapplies the metadata policy after that encode:
   the source JPEG supplies the kept segments and both JPEG headers
   provide the effective dimensions the EXIF resolution scales from.
   It never decodes or resamples pixels. When dst is null and dstCap
   is 0 the call answers the exact capacity of the answer, metadata
   included; a source without kept metadata answers a copy of jpeg. */
IMGC_EXPORT int imgc_inject_jpeg_metadata(
    const unsigned char* jpeg, int jpegLen, const unsigned char* source,
    int sourceLen, int keepIcc, unsigned char* dst, int dstCap,
    int* outLen) noexcept;

/* Lot 532: the same policy after a raw RGB PNG encode. The source JPEG
   supplies iCCP, pHYs and eXIf, both PNG/JPEG headers provide the
   effective dimensions the resolution scales from. The capacity probe
   answers the exact total, chunks included. */
IMGC_EXPORT int imgc_inject_png_metadata(
    const unsigned char* png, int pngLen, const unsigned char* source,
    int sourceLen, int keepIcc, unsigned char* dst, int dstCap,
    int* outLen) noexcept;

/* Lot 530: the pure capacity plan of the raw encode, no pixel walks.
   The caller asks the conservative output bound BEFORE the
   allocation, the encode answers once into the buffer the plan
   sized. Returns IMGC_OK or a negative refusal. */
IMGC_EXPORT int imgc_encode_rgb_plan(const unsigned char* rgb, int width,
                                     int height, int stride,
                                     const ImgcConvertParams* params,
                                     int* outMaxBytes) noexcept;

/* Lot 519: the pure target plan of the resize, no pixel walks. The
   tool asks its preview the same math the resize runs: the aspect
   ratio survives every mode ( the percent, one side, the fit box,
   the paper with its dpi and its automatic orientation ), the
   enlargement answers an honest ask and the bomb guards of the
   caller bound the answer. Returns IMGC_OK or IMGC_ERR_BAD_ARGS. */
IMGC_EXPORT int imgc_resize_plan(int srcWidth, int srcHeight,
                                 const ImgcResizeParams* params,
                                 int* outWidth, int* outHeight) noexcept;

/* Lot 519: the resize of packed RGB. The plan runs first, then the
   bomb guards refuse the input AND the target BEFORE any
   allocation, and the intermediate of the horizontal pass answers
   the same ceiling as the pixels of the answer. When dst is null
   and dstCap is 0 the call answers the capacity the resize needs
   instead, a positive count, and the target dims answer through
   outWidth and outHeight. */
IMGC_EXPORT int imgc_resize_rgb(const unsigned char* rgb, int width,
                                int height, int stride,
                                const ImgcResizeParams* params,
                                unsigned char* dst, int dstCap,
                                int* outLen, int* outWidth, int* outHeight) noexcept;

/* The message of the last error of THIS thread, "" after a success. */
IMGC_EXPORT const char* imgc_last_error(void) noexcept;

#endif
