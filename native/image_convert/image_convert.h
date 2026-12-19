/* Lot 512: the C API of the native image conversion core, the
   contract the sandboxed worker ( a later lot ) and the smoke both
   pin. The core owns the pipeline of the cahier des charges of the
   19/12: the detection by magic bytes, the JPEG segment walk with
   the trailing bytes after the EOI, the guards against the
   decompression bombs, the validated conversion plan and, in the
   later lots, the royalty-free codecs ( libjpeg-turbo, libpng +
   zlib, libwebp, libavif + libaom, libtiff, libjxl and stb_image ).
   The HEIC family stays out: the HEVC patents ask a royalty the app
   never pays, an HEIC file answers the explicit refusal.
   SPDX-License-Identifier: MIT. */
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

/* What imgc_probe reports. The probe allocates nothing: it never
   refuses a big image, it raises IMGC_PROBE_FLAG_OVERSIZE instead,
   the decode refuses it. trailingBytes counts the bytes that trail
   the EOI of a JPEG ( a payload never shown can hide there ), -1
   answers every other format. */
typedef struct ImgcProbeResult {
  int format;           /* ImgcFormat */
  int width;            /* 0 while IMGC_PROBE_FLAG_DIMENSIONS_PENDING */
  int height;
  int orientation;      /* ImgcOrientation */
  int trailingBytes;    /* JPEG only, -1 for the other formats */
  int trailingAllZero;  /* 1 when every trailing byte is zero padding */
  int flags;
} ImgcProbeResult;

/* What imgc_convert reads. quality answers 1..100, the import default
   of the cahier des charges is 90. maxSide 0 keeps the native size;
   a page ceiling only ever SHRINKS, the core never upscales. keepIcc
   is the default: the profile crosses the conversion. */
typedef struct ImgcConvertParams {
  int targetFormat; /* jpeg, png, webp, avif or jxl */
  int quality;      /* 1..100 */
  int maxSide;      /* 0 keeps the native size */
  int keepIcc;      /* 1 keeps the ICC profile */
  int reserved[4];  /* zero today, the later lots may read a field */
} ImgcConvertParams;

/* Probes the bytes: the format, the dimensions the probe of this lot
   already walks, the orientation and the trailing bytes after the
   EOI. Returns IMGC_OK, or IMGC_ERR_BAD_ARGS, or IMGC_ERR_UNSUPPORTED
   when the bytes answer no known signature. */
IMGC_EXPORT int imgc_probe(const unsigned char* data, int len,
                           ImgcProbeResult* out);

/* Decodes to packed RGB, 3 bytes a pixel, row stride width * 3, and
   answers the bytes written. The guards run BEFORE any allocation.
   When dst is null and dstCap is 0 the call answers the capacity the
   decode needs instead, a positive count. Returns a negative code on
   refusal; while the codec registry stays empty every decodable
   format answers IMGC_ERR_NO_CODEC. */
IMGC_EXPORT int imgc_decode_rgb(const unsigned char* src, int srcLen,
                                unsigned char* dst, int dstCap,
                                int* width, int* height, int* stride);

/* Converts src to the target format. The sanitisation rides the
   pipeline by construction: everything the decoder ignores never
   reaches the answer, the bytes after the EOI, the EXIF, the GPS and
   the embedded thumbnails all drop, the orientation is baked into
   the pixels and the ICC profile stays when keepIcc answers 1. */
IMGC_EXPORT int imgc_convert(const unsigned char* src, int srcLen,
                             const ImgcConvertParams* params,
                             unsigned char* dst, int dstCap, int* outLen);

/* The message of the last error of THIS thread, "" after a success. */
IMGC_EXPORT const char* imgc_last_error(void);

#endif
