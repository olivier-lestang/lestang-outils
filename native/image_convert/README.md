# The native image conversion core ( lot 512 )

This module is the shared image conversion core of Lestang Outils, the
L1 foundation of the cahier des charges of the 19/12: one C core here,
one sandboxed worker and one Dart facade in the later lots. The app
never links a codec with a royalty: the HEIC/HEIF family is detected
then refused ( the HEVC patents ), the libraries the later lots embed
( libjpeg-turbo, libpng + zlib, libwebp, libavif + libaom, libtiff,
libjxl and stb_image ) answer everything else.

## Layout

    native/image_convert/
      image_convert.h           the public C ABI ( IMGC_EXPORT )
      image_convert.cpp         the exports, try/catch, last_error
      image_convert_smoke.cpp   the deterministic smoke, synthetic fixtures
      internal/
        imgc_guards.h           the decompression bomb ceilings
        imgc_detect.{h,cpp}     the magic bytes, the cheap dimensions
        imgc_jpeg_scan.{h,cpp}  the segment walk, the bytes after the EOI
        imgc_plan.{h,cpp}       the validated plan, reduction only
        imgc_codec.{h,cpp}      the extensible codec registry ( empty )

## The ABI

Four exports cross the FFI: imgc_probe ( the metadata ), imgc_decode_rgb
( the pixels, packed RGB ), imgc_convert ( the re-encode ) and
imgc_last_error ( the message of the last refusal of the thread ).
Every export answers through a try/catch: an exception never crosses
the FFI, it answers IMGC_ERR_INTERNAL. The MSVC job proves the export
table with dumpbin, the native job with objdump, on every push.

## The honest refusals

- HEIC/HEIF: detected, then refused, the message names the HEVC
  patents. No royalty is ever paid.
- The bomb guards ( 32768 px a side, 256 megapixels an area ) refuse
  an image BEFORE any allocation; the probe never refuses, it raises
  IMGC_PROBE_FLAG_OVERSIZE so the UI can answer why.
- The codec registry stays empty in this lot: every decodable format
  answers IMGC_ERR_NO_CODEC until the first codec table lands. A
  codec that answers nothing never reaches the app.

## What the probe answers

The format, the dimensions the cheap headers carry ( JPEG, PNG, GIF,
BMP, WebP, ICO ), the orientation the page import derives from the
proportions, and the bytes that trail the EOI of a JPEG: a payload
never shown can hide there, the probe reports the count and whether
it is all zero padding. The formats whose dimensions need the codec
walk ( TIFF, AVIF, JXL, HEIC, TGA ) answer the DIMENSIONS_PENDING
flag.

## What the CI proves

The smoke runs on g++ ( -Wall -Wextra ), under ASAN and UBSAN with
leak detection, cross-compiles with mingw in both Windows word
sizes, links as a DLL and answers its export table through objdump,
and the MSVC job compiles it with /W4 /WX, runs it and reads the
export table through dumpbin. The Dart suite pins the source
contracts in test/image_convert_lot512_test.dart.
