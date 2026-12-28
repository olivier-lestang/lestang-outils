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
