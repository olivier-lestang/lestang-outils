/* Lot 532: the vendored miniz surface, used only for the zlib
   compressor. The PNG writer of this miniz version is not used:
   stb_image_write keeps its filters and calls miniz only for the
   DEFLATE stream. The vendor bytes stay untouched. This upstream
   amalgamation does not honor MINIZ_NO_ARCHIVE_APIS for its ZIP
   reader, so we do not claim to remove that reader here; the core
   calls no archive entry point. The stdio and archive-writing
   switches honored by the vendor remain active.
    */
#ifndef IMGC_MINIZ_H
#define IMGC_MINIZ_H

#define MINIZ_NO_STDIO
#define MINIZ_NO_ARCHIVE_WRITING_APIS
#define MINIZ_NO_TIME
#define MINIZ_NO_ZLIB_COMPATIBLE_NAMES

/* The vendored amalgamation keeps the common C types after the
   zlib-style declarations. Include their standard definitions first
   so this header is self-contained for a C translation unit too. */
#include <assert.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "../vendor/miniz/miniz.h"

#endif
