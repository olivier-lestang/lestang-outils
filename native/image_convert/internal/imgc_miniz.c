/* Lot 532: compile the vendored miniz amalgamation as C, behind
   the configured surface of imgc_miniz.h. The vendor bytes stay
   untouched; the warning pragmas keep them out of the core build.
   This upstream amalgamation retains its ZIP reader despite the
   documented MINIZ_NO_ARCHIVE_APIS switch; no archive API is called.
    */
#if defined(_MSC_VER)
#pragma warning(push, 0)
#endif
#if defined(__GNUC__)
#pragma GCC diagnostic push
#pragma GCC diagnostic ignored "-Wunused-function"
#pragma GCC diagnostic ignored "-Wsign-compare"
#pragma GCC diagnostic ignored "-Wunused-but-set-variable"
#pragma GCC diagnostic ignored "-Wmaybe-uninitialized"
#pragma GCC diagnostic ignored "-Wparentheses"
#endif

#include "imgc_miniz.h"

/* miniz 2.0.0 enables unaligned loads on x86 and defines
   MZ_READ_LE16/32 from that setting in miniz.h. UBSan correctly
   rejects those loads on the byte buffers used by the PNG writer.
   Keep the vendor files untouched, but select its byte-wise path
   for this translation unit before including the amalgamation. */
#undef MINIZ_USE_UNALIGNED_LOADS_AND_STORES
#define MINIZ_USE_UNALIGNED_LOADS_AND_STORES 0
#undef MZ_READ_LE16
#define MZ_READ_LE16(p) \
  ((mz_uint32)(((const mz_uint8 *)(p))[0]) | \
   ((mz_uint32)(((const mz_uint8 *)(p))[1]) << 8U))
#undef MZ_READ_LE32
#define MZ_READ_LE32(p) \
  ((mz_uint32)(((const mz_uint8 *)(p))[0]) | \
   ((mz_uint32)(((const mz_uint8 *)(p))[1]) << 8U) | \
   ((mz_uint32)(((const mz_uint8 *)(p))[2]) << 16U) | \
   ((mz_uint32)(((const mz_uint8 *)(p))[3]) << 24U))

/* This upstream amalgamation calls mz_zip_writer_end from its generic
   mz_zip_end outside the MINIZ_NO_ARCHIVE_WRITING_APIS guard. Declare
   the hidden entry here and answer a local refusal below, so disabling
   the writers cannot leave an unresolved symbol at link time. */
static mz_bool mz_zip_writer_end(mz_zip_archive* pZip);

#include "../vendor/miniz/miniz.c"

static mz_bool mz_zip_writer_end(mz_zip_archive* pZip) {
  (void)pZip;
  return MZ_FALSE;
}

#if defined(__GNUC__)
#pragma GCC diagnostic pop
#endif
#if defined(_MSC_VER)
#pragma warning(pop)
#endif
