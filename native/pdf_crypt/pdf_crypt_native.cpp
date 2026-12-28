/* The native cryptography of the PDF crypt panel ( lot 367 ): one
   self-contained C++ file, no external library, every primitive of the
   standard security handler of a PDF in the open so an audit reads
   it line by line. MD5 ( RFC 1321 ), SHA-256/384/512 ( FIPS 180-4 ),
   RC4 and AES 128/192/256 ( FIPS-197, the S-box built through the
   multiplicative inverse of GF(2^8) and the affine transform, like
   the standard writes it ) in raw block and CBC without padding.
   The Dart side resolves the exports on DynamicLibrary.process() and
   falls back on the pure Dart twins when the symbols are absent ( the
   CI runner, the web target ): same algorithms, same test vectors.
   Lot 405: the whole-file pass also runs FILE TO FILE
   ( pdfc_decrypt_pdf_file ): the core reads the ciphertext itself and
   writes the clear copy to a second path, so a 500 MB scan holds two
   buffers where the bytes export held four, and Dart holds none. The
   paths are UTF-8; Windows converts them to UTF-16 and opens them through
   CreateFileW with the long path prefix.
   Lot 407: an INDIRECT /Length ( '/Length 12 0 R', legal ) is resolved
   by reading the integer object it names, in the stream regions as well
   as in the walk, and the reference token becomes a DIRECT number of the
   same width after the decryption ( the digits pad with spaces ), so no
   offset of the header moves; a file whose reference cannot be resolved
   keeps the old veto, all or nothing.
   Lot 404: the /Metadata stream of an /EncryptMetadata false file is
   named by the PAIR /Type /Metadata of its own header, not by the bare
   substring '/Metadata' ( a '/Producer (/Metadata de test)' made the
   walk copy an ENCRYPTED stream verbatim and declare the pass clear );
   the header scans read the WINDOW of the object in place instead of a
   substr of up to 8 KiB per stream, and the stream regions are searched
   by bisection ( the linear walk compared every region of the file per
   token ).
    */
#include "pdf_crypt_native.h"

#include "pdfc_secure.h"
#include "pdfc_env.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <map>
#include <memory>
#include <mutex>
#include <new>
#include <stdexcept>
#include <string>
#include <vector>

/* lot 470: the vector core of AES. The intrinsics of AES-NI only exist
   inside a function the compiler is allowed to build them for:
   GCC and Clang take the target attribute of the declaration ( the
   CI compiles this file without -maes ), MSVC needs no attribute at
   all but has no vector ABI on 32 bits, so the 32 bit MSVC build keeps
   the tables. The AArch64 targets ( the iPad, the Android phone )
   compile none of this. */
#if defined(__x86_64__) || defined(__i386__) || defined(_M_X64)
#define PDFC_AESNI_CODE 1
#if defined(_MSC_VER)
#include <intrin.h>
#include <wmmintrin.h>
#define PDFC_AESNI_TARGET
#else
#include <cpuid.h>
#include <wmmintrin.h>
#define PDFC_AESNI_TARGET __attribute__((target("aes,sse2")))
#endif
#endif

#if defined(_WIN32)
/* lot 405: the file-to-file pass opens the paths with CreateFileW, never a
   UTF-8 fopen: a folder with an accent breaks the byte path, and the
   extended-length prefix of the sandbox paths is refused by it */
#include <windows.h>
#endif

namespace {
#include "pdf_crypt_native/primitives.inc"
#include "pdf_crypt_native/aes_gcm.inc"
} /* namespace */

#include <cstdio>
#include <cstdlib>
#include <map>
#include <string>
#include <vector>

namespace {
#include "pdf_crypt_native/pdf_tokens.inc"
#include "pdf_crypt_native/inflate.inc"
#include "pdf_crypt_native/pdf_rewrite.inc"
} /* namespace */

/* ---------------------------------------------------------------- */
/*  The C exports the Dart FFI wrapper resolves.                      */
/* ---------------------------------------------------------------- */


namespace {
#include "pdf_crypt_native/password_helpers.inc"
} /* namespace */
#include "pdf_crypt_native/core_exports.inc"
namespace {
#include "pdf_crypt_native/session_helpers.inc"
}  // namespace
#include "pdf_crypt_native/session_exports.inc"
namespace {
#include "pdf_crypt_native/rsa_helpers.inc"
}  /* namespace */
#include "pdf_crypt_native/rsa_exports.inc"
