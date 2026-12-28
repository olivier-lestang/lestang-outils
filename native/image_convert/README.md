# The native image conversion core ( lots 512, 513, 527, 528, 530, 531 and 532 )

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
        imgc_meta.{h,cpp}       the EXIF orientation, the ICC presence,
                                the metadata policy of the lot 531
        imgc_orient.{h,cpp}     the EXIF bake, the eight cases of the spec
        imgc_resample.{h,cpp}   the box filter of the plan
        imgc_codec.{h,cpp}      the extensible codec registry
        imgc_codec_stb.{h,cpp}  the built-in stb codec table
        imgc_codec_webp.{h,cpp} the vendored libwebp WebP table ( lot 527 )
        imgc_codec_avif.{h,cpp} the vendored libavif AVIF table ( lot 528 )
        imgc_codec_jxl.{h,cpp}  the vendored libjxl JPEG XL table ( lot 528 )
        imgc_stb.{h,cpp}        the vendored stb surface, the warnings stay the vendor's
        imgc_miniz.{h,c}        the configured miniz surface, compiled as C
        imgc_plan.{h,cpp}       the validated plan, reduction only
      vendor/
        stb_image.h             stb v2.34, public domain, untouched
        stb_image_write.h       stb_image_write v1.19, public domain
        miniz/                  miniz 2.0.0, MIT, the DEFLATE stream of the PNG answers
        libwebp/                libwebp v1.6.0, BSD ( COPYING ), the WebP codec
        libavif/                libavif v1.4.2, BSD-2-Clause, the AVIF container ( lot 528 )
        libaom/                 libaom, BSD + the AOMedia patent license, the AV1 codec ( lot 528 )
        libyuv/                 libyuv 1994, BSD + patent grant, the scaling of the AVIF decode ( lot 528 )
        libjxl/                 libjxl 0.13.0, BSD-style + the patent grant, the JPEG XL codec ( lot 528 )

## The ABI

Eleven exports cross the FFI: imgc_probe ( the metadata ),
imgc_decode_rgb ( the pixels, packed RGB ), imgc_convert ( the
re-encode ), imgc_convert_plan ( the pure capacity plan of the
conversion ), imgc_encode_rgb ( the raw encode ),
imgc_encode_rgb_plan ( the pure capacity plan of the raw encode ),
imgc_inject_jpeg_metadata ( the lot 531 policy after a raw encode ),
imgc_inject_png_metadata ( the lot 532 policy after a raw PNG encode ),
imgc_resize_plan ( the pure target plan of the resize ),
imgc_resize_rgb ( the resize itself ) and imgc_last_error ( the
message of the last refusal of the thread ). Every export answers
through a try/catch: an exception never crosses the FFI, it answers
IMGC_ERR_INTERNAL. The plans never walk pixels, they answer the
target dims and a conservative bound, the facade allocates once and
the capacity probe of the encode retires. The message of
imgc_last_error lives in a fixed thread_local buffer of 256 bytes,
so the error road itself never allocates. The MSVC job proves the
export table with dumpbin, the native job with objdump, on every push.

## The pipeline of the lot 513

The vendored stb codecs answer real pixels: stb_image decodes JPEG,
PNG, BMP, GIF, ICO and TGA, stb_image_write encodes JPEG and PNG. The
convert rides the plan: the decode answers the raw pixels, the EXIF
orientation bakes into them ( the probe swaps the dims when the tag
says so, the EXIF_ROTATED flag says it happened ), the box filter
shrinks the maxSide ceiling, the re-encode answers the sanitised
bytes. The sanitisation is by construction: the bytes after the EOI,
GPS positions, serial numbers, MakerNotes, XMP, C2PA and embedded
thumbnails never reach the answer. Since lot 531 the JPEG to JPEG
route also keeps the policy segments of ICC, rights, description
and EXIF resolution; since lot 532 the JPEG to PNG route keeps the
same policy as iCCP, pHYs and eXIf chunks. The PNG DEFLATE stream
is compressed by the vendored miniz at level 9 while stb_image_write
keeps its filters. The upstream amalgamation retains its ZIP reader
although it documents MINIZ_NO_ARCHIVE_APIS; the vendor bytes stay
untouched and the core calls no archive entry point. A local refusal
of mz_zip_writer_end closes the generic mz_zip_end reference left by
that amalgamation when the writers are disabled. The capacity
probe answers first: a null dst
with a capacity of 0 runs the pipeline and
returns the size the encode needs, a short buffer answers
IMGC_ERR_SHORT_BUFFER with the size through outLen.

## The honest refusals

- HEIC/HEIF: detected, then refused, the message names the HEVC
  patents. No royalty is ever paid.
- The bomb guards ( 32768 px a side, 256 megapixels an area ) refuse
  an image BEFORE any allocation; the probe never refuses, it raises
  IMGC_PROBE_FLAG_OVERSIZE so the UI can answer why.
- The formats without a library yet ( TIFF ) answer IMGC_ERR_NO_CODEC,
  the message names what lands next. A codec that answers nothing
  never reaches the app. The vendored libwebp answers WebP since the
  lot 527, the vendored libavif answers AVIF and the vendored libjxl
  answers JPEG XL since the lot 528, every encodable format answers
  its vendored encoder.

## The WebP route of the lot 527

The vendored libwebp ( v1.6.0, BSD, the COPYING rides its root )
answers the WebP decode and the encode through the codec registry,
behind the registered tables and before the built-in stb. The encode
answers the quality knob of the ABI ( 1..100, the lossy engine ), the
ICC profile never rides a WebP answer of this build. The vendor
compiles as C, scalar ( no SIMD define ), in every job of the CI: gcc
on Linux, the mingw gcc for the DLL of the export table, ASAN/UBSAN
for the sanitizer walk and cl without /W4 on the MSVC job. The Dart
suite pins the contracts in test/image_convert_lot527_test.dart,
test/image_convert_lot528_test.dart.

## The AVIF route of the lot 528

The vendored libavif ( v1.4.2, BSD-2-Clause, the LICENSE rides its
root ) drives the AVIF container and the vendored libaom ( the AV1
codec of the AOMedia consortium, BSD with its royalty free patent
license, the LICENSE and the PATENTS ride its root ) answers the
encode and the decode behind it, the vendored libyuv ( version 1994
  of the 20/12/2026, BSD with its patent grant, the LICENSE and the
  PATENTS ride its root ) answers the scaling of the tiles the decode
  walks through. The quality knob of the ABI rides
the avif encoder: the quality 100 answers the lossless of the AVIF
spec ( the identity matrix carries the RGB through the YUV planes,
byte exact ), the qualities under 100 answer the lossy BT709 4:2:0.
The rapid preset of the tool rides the encoder: speed 8, the REALTIME
usage of the vendor ( cpu-used 8 ) ; the default left libaom in its
slowest GoodQuality mode and a scan outlived the client timeout, the
lossless of the quality 100 stays byte exact at any speed.
The ICC profile never rides an AVIF answer of this build. The vendor
of libaom reads its own cmake everywhere ( the rtcd and the config
headers are generated by its build, the raw cc of the webp vendor
cannot read this tree, the target cpu answers generic, the scalar
build, no yasm and no nasm ever rides a runner, the SIMD of the
vendor waits for its own lot ), the files of libavif compile as
plain C in
every job: gcc on Linux, the mingw gcc for the DLL of the export
table, the sanitizer walk and cl without /W4 on the MSVC job. The
Dart suite pins the contracts in test/image_convert_lot528_test.dart.

## The JPEG XL route of the lot 528

The vendored libjxl ( v0.13.0, the BSD-style license of the JPEG XL
Project Authors, the LICENSE and the PATENTS ride its root ) answers
the JPEG XL decode and the encode through the codec registry, behind
the avif table and before the built-in stb. The highway, brotli and
skcms of its third_party ride its own cmake, the tools, the examples
and the tests never build, the link walks the jxl archive and the
vendors behind it. The quality knob of the ABI rides the jxl encoder:
the quality 100 answers the distance 0.0 of the spec ( the lossless
keeps the original profile, byte exact ), the qualities under 100
answer the sRGB distance, a tenth per step under 100. The rapid preset
rides the effort: 3 ( falcon ) instead of the default 7 ( squirrel ),
a scan outlived the client timeout at the default, the lossless stays
byte exact at any effort. The ICC profile
never rides a JPEG XL answer of this build. The Dart suite pins the
contracts in test/image_convert_lot528_test.dart.

## The metadata policy of the lots 531 and 532

The conversion keeps what the cahier des charges keeps and drops the
rest by construction, not by filtering after the fact. On the JPEG to
JPEG and JPEG to PNG routes, imgc_convert reads the source segments and
rides what the policy keeps into the answer:

- the ICC profile: the APP2 segments are reassembled by sequence
  number ( whatever their arrival order ) and split again into a JPEG
  answer, or compressed into an iCCP chunk of a PNG answer, when
  keepIcc answers 1. keepIcc 0 opts the profile out, the rights ride
  anyway.
- the rights and description of EXIF IFD0: ImageDescription 0x010E,
  Artist 0x013B and Copyright 0x8298, rebuilt as a fresh little
  endian EXIF block that carries these tags alone. A JPEG answer
  receives it as APP1, a PNG answer as eXIf. The orientation tag is
  never rewritten: the pixels were already baked, carrying it would
  rotate them twice.
- the EXIF resolution: XResolution 0x011A, YResolution 0x011B and
  ResolutionUnit 0x0128 are kept as the fidelity of the source, in
  the source unit ( inch or cm ). On a resize the values are scaled
  by the ratio target side / effective source side, rounded to the
  nearest integer and written as N / 1, so the physical print size
  stays constant: a half sized image answers half the dpi. The JFIF
  density is never read nor rewritten, the EXIF alone carries the
  value. An incomplete or unitless resolution is dropped rather than
  guessed. A PNG answer also carries pHYs in pixels per metre, converted
  from the same scaled EXIF value.
- GPS positions, serial numbers, MakerNotes, XMP packets and C2PA
  manifests are never read: the walker ignores every tag but the
  kept ones and never follows the GPS pointer.

Every walk is bounds checked and every count is capped against
hostile inputs, the assembled profile is capped at 4 MiB. The
capacity probe of the convert answers the exact total, metadata
included. The raw RGB roads of the confined worker call
imgc_inject_jpeg_metadata or imgc_inject_png_metadata after their
encode: the source JPEG supplies the kept segments or chunks and both
headers provide the effective dimensions the EXIF resolution scales
from. A source without kept metadata answers an exact copy of the
encoded answer. The other routes keep their honest sanitisation: the
WebP, AVIF and JPEG XL answers carry their metadata in their own lots.
The smoke tests testMetadataPolicy and testMetadataResolution pin the
policy with synthetic fixtures, testMetadataRawRoad proves the JPEG
raw road and testMetadataPngRoad proves the PNG raw and convert roads:
out of order ICC segments, a GPS pointer the walker never follows,
the keepIcc opt out, the scaled resolution and the plain route of a
source without kept metadata.

## What the probe answers

The format, the dimensions the cheap headers carry ( JPEG, PNG, GIF,
BMP, WebP, ICO ), the EFFECTIVE orientation the page import derives
from the proportions ( a JPEG shot in portrait answers portrait dims
whatever the reader, the EXIF_ROTATED flag says the bake happened ),
and the bytes that trail the EOI of a JPEG: a payload never shown can
hide there, the probe reports the count and whether it is all zero
padding. The ICC presence rides the HAS_ICC flag ( the APP2 of a JPEG,
the iCCP of a PNG ): the JPEG and PNG answer routes carry the profile
through the metadata policy, the other codecs keep their own lots.
The formats whose dimensions need the codec walk ( TIFF, AVIF, JXL,
HEIC, TGA ) answer the DIMENSIONS_PENDING flag.

## What the CI proves

The smoke runs on g++ ( -Wall -Wextra ), miniz is compiled as C and
linked into every road, under ASAN and UBSAN with
leak detection, cross-compiles with mingw in both Windows word
sizes, links as a DLL and answers its export table through objdump,
and the MSVC job compiles it with /W4 /WX, runs it and reads the
export table through dumpbin. The Dart suite pins the source
contracts in test/image_convert_lot512_test.dart,
test/image_convert_lot513_test.dart and
test/image_convert_lot527_test.dart,
test/image_convert_lot528_test.dart.
