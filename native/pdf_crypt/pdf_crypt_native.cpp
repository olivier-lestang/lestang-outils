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

/* ---------------------------------------------------------------- */
/*  Lot 431: a refusal says what it was.                             */
/* ---------------------------------------------------------------- */

/* The message of the last trapped exception of THIS thread: a worker has
   its own, so two render workers never read each other's. A fixed array,
   not a std::string: recording inside a catch handler must not allocate,
   because a throw there would leave the export body and call
   std::terminate, which is exactly what the catch exists to prevent. */
thread_local char gLastFailure[160];

/* Copies [where] into the thread message. Never allocates, never throws. */
void pdfcRecordFailure(const char *where) {
  static const char kPrefix[] = "C++ exception in ";
  const char *src =
      (where != nullptr && where[0] != '\0') ? where : "an export";
  size_t i = 0;
  while (kPrefix[i] != '\0' && i < sizeof gLastFailure - 1) {
    gLastFailure[i] = kPrefix[i];
    i++;
  }
  size_t j = 0;
  while (src[j] != '\0' && i < sizeof gLastFailure - 1) {
    gLastFailure[i++] = src[j++];
  }
  gLastFailure[i] = '\0';
}

/* Answers [code] to the export that caught an exception, naming the
   export in the thread message. The catch used to answer a bare -1: a
   refused argument and a std::out_of_range read the same from Dart, and
   the log of a protected document could not say which one refused it.
   A template, so the three shapes of return ( int, void, uint64_t )
   share one call. */
template <typename T>
T pdfcFail(const char *where, T code) {
  pdfcRecordFailure(where);
  return code;
}

/* ---------------------------------------------------------------- */
/*  Small helpers: loads/stores and rotations.                       */
/* ---------------------------------------------------------------- */

inline uint32_t loadLE32(const uint8_t *p) {
  return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) |
         ((uint32_t)p[3] << 24);
}
inline uint32_t loadBE32(const uint8_t *p) {
  return ((uint32_t)p[0] << 24) | ((uint32_t)p[1] << 16) |
         ((uint32_t)p[2] << 8) | (uint32_t)p[3];
}
inline uint64_t loadBE64(const uint8_t *p) {
  return ((uint64_t)p[0] << 56) | ((uint64_t)p[1] << 48) |
         ((uint64_t)p[2] << 40) | ((uint64_t)p[3] << 32) |
         ((uint64_t)p[4] << 24) | ((uint64_t)p[5] << 16) |
         ((uint64_t)p[6] << 8) | (uint64_t)p[7];
}
inline void storeBE32(uint8_t *p, uint32_t v) {
  p[0] = (uint8_t)(v >> 24);
  p[1] = (uint8_t)(v >> 16);
  p[2] = (uint8_t)(v >> 8);
  p[3] = (uint8_t)v;
}
inline void storeBE64(uint8_t *p, uint64_t v) {
  for (int k = 0; k < 8; k++) p[k] = (uint8_t)(v >> (56 - 8 * k));
}
inline uint32_t rotr32(uint32_t x, int c) {
  return (x >> c) | (x << (32 - c));
}
inline uint64_t rotr64(uint64_t x, int c) {
  return (x >> c) | (x << (64 - c));
}
inline uint32_t rotl32(uint32_t x, int c) {
  return (x << c) | (x >> (32 - c));
}
inline uint8_t rotl8(int x, int c) {
  return (uint8_t)(((x << c) | (x >> (8 - c))) & 0xFF);
}

/* ---------------------------------------------------------------- */
/*  MD5 ( RFC 1321 ).                                                 */
/* ---------------------------------------------------------------- */

const uint32_t kMd5K[64] = {
    0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a,
    0xa8304613, 0xfd469501, 0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be,
    0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821, 0xf61e2562, 0xc040b340,
    0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
    0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8,
    0x676f02d9, 0x8d2a4c8a, 0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c,
    0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70, 0x289b7ec6, 0xeaa127fa,
    0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
    0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92,
    0xffeff47d, 0x85845dd1, 0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1,
    0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391};

const int kMd5S[64] = {7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22,
                       5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20,
                       4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
                       6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21};

void md5Block(uint32_t st[4], const uint8_t blk[64]) {
  uint32_t m[16];
  for (int i = 0; i < 16; i++) m[i] = loadLE32(blk + 4 * i);
  uint32_t a = st[0], b = st[1], c = st[2], d = st[3];
  for (int i = 0; i < 64; i++) {
    uint32_t f;
    int g;
    if (i < 16) {
      f = (b & c) | (~b & d);
      g = i;
    } else if (i < 32) {
      f = (d & b) | (~d & c);
      g = (5 * i + 1) % 16;
    } else if (i < 48) {
      f = b ^ c ^ d;
      g = (3 * i + 5) % 16;
    } else {
      f = c ^ (b | ~d);
      g = (7 * i) % 16;
    }
    f += a + kMd5K[i] + m[g];
    a = d;
    d = c;
    c = b;
    b += rotl32(f, kMd5S[i]);
  }
  st[0] += a;
  st[1] += b;
  st[2] += c;
  st[3] += d;
}

void md5(const uint8_t *in, size_t n, uint8_t out[16]) {
  uint32_t st[4] = {0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476};
  size_t i = 0;
  for (; i + 64 <= n; i += 64) md5Block(st, in + i);
  uint8_t tail[128];
  size_t r = n - i;
  if (r > 0) memcpy(tail, in + i, r);
  tail[r++] = 0x80;
  const size_t blocks = (r <= 56) ? 1 : 2;
  memset(tail + r, 0, blocks * 64 - r);
  const uint64_t bits = (uint64_t)n * 8;
  for (int k = 0; k < 8; k++) tail[blocks * 64 - 8 + k] = (uint8_t)(bits >> (8 * k));
  for (size_t off = 0; off < blocks * 64; off += 64) md5Block(st, tail + off);
  for (int k = 0; k < 4; k++) {
    out[4 * k] = (uint8_t)st[k];
    out[4 * k + 1] = (uint8_t)(st[k] >> 8);
    out[4 * k + 2] = (uint8_t)(st[k] >> 16);
    out[4 * k + 3] = (uint8_t)(st[k] >> 24);
  }
}

/* ---------------------------------------------------------------- */
/*  SHA-256 ( FIPS 180-4 ).                                          */
/* ---------------------------------------------------------------- */

const uint32_t kSha256K[64] = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2};

void sha256Block(uint32_t st[8], const uint8_t blk[64]) {
  uint32_t w[64];
  for (int i = 0; i < 16; i++) w[i] = loadBE32(blk + 4 * i);
  for (int i = 16; i < 64; i++) {
    const uint32_t s0 = rotr32(w[i - 15], 7) ^ rotr32(w[i - 15], 18) ^ (w[i - 15] >> 3);
    const uint32_t s1 = rotr32(w[i - 2], 17) ^ rotr32(w[i - 2], 19) ^ (w[i - 2] >> 10);
    w[i] = w[i - 16] + s0 + w[i - 7] + s1;
  }
  uint32_t a = st[0], b = st[1], c = st[2], d = st[3];
  uint32_t e = st[4], f = st[5], g = st[6], h = st[7];
  for (int i = 0; i < 64; i++) {
    const uint32_t s1 = rotr32(e, 6) ^ rotr32(e, 11) ^ rotr32(e, 25);
    const uint32_t ch = (e & f) ^ (~e & g);
    const uint32_t t1 = h + s1 + ch + kSha256K[i] + w[i];
    const uint32_t s0 = rotr32(a, 2) ^ rotr32(a, 13) ^ rotr32(a, 22);
    const uint32_t maj = (a & b) ^ (a & c) ^ (b & c);
    const uint32_t t2 = s0 + maj;
    h = g; g = f; f = e; e = d + t1;
    d = c; c = b; b = a; a = t1 + t2;
  }
  st[0] += a; st[1] += b; st[2] += c; st[3] += d;
  st[4] += e; st[5] += f; st[6] += g; st[7] += h;
}

void sha256(const uint8_t *in, size_t n, uint8_t out[32]) {
  uint32_t st[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                   0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19};
  size_t i = 0;
  for (; i + 64 <= n; i += 64) sha256Block(st, in + i);
  uint8_t tail[128];
  size_t r = n - i;
  if (r > 0) memcpy(tail, in + i, r);
  tail[r++] = 0x80;
  const size_t blocks = (r <= 56) ? 1 : 2;
  memset(tail + r, 0, blocks * 64 - r);
  const uint64_t bits = (uint64_t)n * 8;
  for (int k = 0; k < 8; k++) tail[blocks * 64 - 8 + k] = (uint8_t)(bits >> (56 - 8 * k));
  for (size_t off = 0; off < blocks * 64; off += 64) sha256Block(st, tail + off);
  for (int k = 0; k < 8; k++) storeBE32(out + 4 * k, st[k]);
}

/* ---------------------------------------------------------------- */
/*  SHA-512 and SHA-384 ( FIPS 180-4, one 64-bit core ).             */
/* ---------------------------------------------------------------- */

const uint64_t kSha512K[80] = {
    0x428a2f98d728ae22ULL, 0x7137449123ef65cdULL, 0xb5c0fbcfec4d3b2fULL,
    0xe9b5dba58189dbbcULL, 0x3956c25bf348b538ULL, 0x59f111f1b605d019ULL,
    0x923f82a4af194f9bULL, 0xab1c5ed5da6d8118ULL, 0xd807aa98a3030242ULL,
    0x12835b0145706fbeULL, 0x243185be4ee4b28cULL, 0x550c7dc3d5ffb4e2ULL,
    0x72be5d74f27b896fULL, 0x80deb1fe3b1696b1ULL, 0x9bdc06a725c71235ULL,
    0xc19bf174cf692694ULL, 0xe49b69c19ef14ad2ULL, 0xefbe4786384f25e3ULL,
    0x0fc19dc68b8cd5b5ULL, 0x240ca1cc77ac9c65ULL, 0x2de92c6f592b0275ULL,
    0x4a7484aa6ea6e483ULL, 0x5cb0a9dcbd41fbd4ULL, 0x76f988da831153b5ULL,
    0x983e5152ee66dfabULL, 0xa831c66d2db43210ULL, 0xb00327c898fb213fULL,
    0xbf597fc7beef0ee4ULL, 0xc6e00bf33da88fc2ULL, 0xd5a79147930aa725ULL,
    0x06ca6351e003826fULL, 0x142929670a0e6e70ULL, 0x27b70a8546d22ffcULL,
    0x2e1b21385c26c926ULL, 0x4d2c6dfc5ac42aedULL, 0x53380d139d95b3dfULL,
    0x650a73548baf63deULL, 0x766a0abb3c77b2a8ULL, 0x81c2c92e47edaee6ULL,
    0x92722c851482353bULL, 0xa2bfe8a14cf10364ULL, 0xa81a664bbc423001ULL,
    0xc24b8b70d0f89791ULL, 0xc76c51a30654be30ULL, 0xd192e819d6ef5218ULL,
    0xd69906245565a910ULL, 0xf40e35855771202aULL, 0x106aa07032bbd1b8ULL,
    0x19a4c116b8d2d0c8ULL, 0x1e376c085141ab53ULL, 0x2748774cdf8eeb99ULL,
    0x34b0bcb5e19b48a8ULL, 0x391c0cb3c5c95a63ULL, 0x4ed8aa4ae3418acbULL,
    0x5b9cca4f7763e373ULL, 0x682e6ff3d6b2b8a3ULL, 0x748f82ee5defb2fcULL,
    0x78a5636f43172f60ULL, 0x84c87814a1f0ab72ULL, 0x8cc702081a6439ecULL,
    0x90befffa23631e28ULL, 0xa4506cebde82bde9ULL, 0xbef9a3f7b2c67915ULL,
    0xc67178f2e372532bULL, 0xca273eceea26619cULL, 0xd186b8c721c0c207ULL,
    0xeada7dd6cde0eb1eULL, 0xf57d4f7fee6ed178ULL, 0x06f067aa72176fbaULL,
    0x0a637dc5a2c898a6ULL, 0x113f9804bef90daeULL, 0x1b710b35131c471bULL,
    0x28db77f523047d84ULL, 0x32caab7b40c72493ULL, 0x3c9ebe0a15c9bebcULL,
    0x431d67c49c100d4cULL, 0x4cc5d4becb3e42b6ULL, 0x597f299cfc657e2aULL,
    0x5fcb6fab3ad6faecULL, 0x6c44198c4a475817ULL};

/* One SHA-512 compression: the message schedule walks a 1024-bit
   block, 128 bytes ( 16 words of 8 bytes ). */
void sha512Block(uint64_t st[8], const uint8_t blk[128]) {
  uint64_t w[80];
  for (int i = 0; i < 16; i++) w[i] = loadBE64(blk + 8 * i);
  for (int i = 16; i < 80; i++) {
    const uint64_t s0 = rotr64(w[i - 15], 1) ^ rotr64(w[i - 15], 8) ^ (w[i - 15] >> 7);
    const uint64_t s1 = rotr64(w[i - 2], 19) ^ rotr64(w[i - 2], 61) ^ (w[i - 2] >> 6);
    w[i] = w[i - 16] + s0 + w[i - 7] + s1;
  }
  uint64_t a = st[0], b = st[1], c = st[2], d = st[3];
  uint64_t e = st[4], f = st[5], g = st[6], h = st[7];
  for (int i = 0; i < 80; i++) {
    const uint64_t s1 = rotr64(e, 14) ^ rotr64(e, 18) ^ rotr64(e, 41);
    const uint64_t ch = (e & f) ^ (~e & g);
    const uint64_t t1 = h + s1 + ch + kSha512K[i] + w[i];
    const uint64_t s0 = rotr64(a, 28) ^ rotr64(a, 34) ^ rotr64(a, 39);
    const uint64_t maj = (a & b) ^ (a & c) ^ (b & c);
    const uint64_t t2 = s0 + maj;
    h = g; g = f; f = e; e = d + t1;
    d = c; c = b; b = a; a = t1 + t2;
  }
  st[0] += a; st[1] += b; st[2] += c; st[3] += d;
  st[4] += e; st[5] += f; st[6] += g; st[7] += h;
}

void sha512core(const uint8_t *in, size_t n, uint8_t out[64], const uint64_t iv[8]) {
  uint64_t st[8];
  memcpy(st, iv, sizeof(st));
  size_t i = 0;
  for (; i + 128 <= n; i += 128) sha512Block(st, in + i);
  uint8_t tail[256];
  size_t r = n - i;
  if (r > 0) memcpy(tail, in + i, r);
  tail[r++] = 0x80;
  const size_t blocks = (r <= 112) ? 1 : 2;
  memset(tail + r, 0, blocks * 128 - r);
  const uint64_t bits = (uint64_t)n * 8;
  /* the 128-bit length of FIPS 180-4: the high word stays zero for
     every file the editor opens */
  for (int k = 0; k < 8; k++) tail[blocks * 128 - 16 + k] = 0;
  for (int k = 0; k < 8; k++) tail[blocks * 128 - 8 + k] = (uint8_t)(bits >> (56 - 8 * k));
  /* the padded tail is one or two 128-byte compression blocks */
  for (size_t off = 0; off < blocks * 128; off += 128) sha512Block(st, tail + off);
  for (int k = 0; k < 8; k++) storeBE64(out + 8 * k, st[k]);
}

const uint64_t kSha512Iv[8] = {0x6a09e667f3bcc908ULL, 0xbb67ae8584caa73bULL,
                               0x3c6ef372fe94f82bULL, 0xa54ff53a5f1d36f1ULL,
                               0x510e527fade682d1ULL, 0x9b05688c2b3e6c1fULL,
                               0x1f83d9abfb41bd6bULL, 0x5be0cd19137e2179ULL};
const uint64_t kSha384Iv[8] = {0xcbbb9d5dc1059ed8ULL, 0x629a292a367cd507ULL,
                               0x9159015a3070dd17ULL, 0x152fecd8f70e5939ULL,
                               0x67332667ffc00b31ULL, 0x8eb44a8768581511ULL,
                               0xdb0c2e0d64f98fa7ULL, 0x47b5481dbefa4fa4ULL};

void sha512(const uint8_t *in, size_t n, uint8_t out[64]) {
  sha512core(in, n, out, kSha512Iv);
}
void sha384(const uint8_t *in, size_t n, uint8_t out[48]) {
  uint8_t full[64];
  sha512core(in, n, full, kSha384Iv);
  memcpy(out, full, 48);
}

/* ---------------------------------------------------------------- */
/*  lot 379: constant-time compare, secret wiping, 64-bit atol.      */
/* ---------------------------------------------------------------- */

/* Compares [n] bytes without an early exit: the timing of a password
   check must not depend on the first byte that differs. */
static bool pdfcEqCt(const uint8_t *a, const uint8_t *b, size_t n) {
  volatile uint8_t acc = 0;
  for (size_t i = 0; i < n; i++) acc = (uint8_t)(acc | (a[i] ^ b[i]));
  return acc == 0;
}

/* Overwrites [n] bytes of a secret through a volatile pointer: the
   compiler cannot drop the stores, the key leaves the stack. */
static void pdfcZero(void *p, size_t n) {
  volatile uint8_t *q = (volatile uint8_t *)p;
  while (n--) *q++ = 0;
}

/* lot 410: a buffer that scrubs itself. The manual pdfcZero calls of the
   lots 380 and 390 wiped on the happy path only: an exception in the
   derivation ( a vector that cannot grow, a std::string that throws )
   jumped straight to catch ( ... ) and every byte of key material stayed
   on the stack, and any return a later lot adds before the wipe does the
   same. The guard runs at every exit, the throw included. Declare it
   right AFTER its buffer: the buffer is constructed first and destroyed
   last, so the wipe always walks a live array. */
struct PdfcScrub {
  void *p;
  size_t n;
  PdfcScrub(void *buf, size_t len) : p(buf), n(len) {}
  ~PdfcScrub() {
    if (p != nullptr && n != 0) pdfcZero(p, n);
  }
  PdfcScrub(const PdfcScrub &) = delete;
  PdfcScrub &operator=(const PdfcScrub &) = delete;
};

/* The same guard for the std::vector that carries a password or a key
   ( the owner candidate of algorithm 3.2, the SASLprep buffer of 2.B ). */
struct PdfcScrubVec {
  std::vector<uint8_t> v;
  ~PdfcScrubVec() {
    if (!v.empty()) pdfcZero(v.data(), v.size());
  }
};

/* strtoll with the atol silence ( a huge run of digits clamps to
   LLONG_MAX, the callers bound the result themselves ). lot 379: long
   is 32 bits on Windows, so atol truncated every offset past 2 GiB. */
static long long pdfcAtoll(const std::string &v) {
  return strtoll(v.c_str(), nullptr, 10);
}

/* lot 389: strtoll over a run of digits of [s] without the std::string
   temporary pdfcAtoll( s.substr( ... ) ) allocated for every object
   header and every /Length of the file ( one malloc and one free per
   stream ). The callers hand digits only, the copy is bounded. */
static long long pdfcAtollRange(const std::string &s, size_t from,
                                size_t len) {
  if (from >= s.size()) return 0;
  if (len > s.size() - from) len = s.size() - from;
  char buf[24];
  const size_t n = len < sizeof buf - 1 ? len : sizeof buf - 1;
  memcpy(buf, s.data() + from, n);
  buf[n] = 0;
  return strtoll(buf, nullptr, 10);
}

/* ---------------------------------------------------------------- */
/*  RC4.                                                             */
/* ---------------------------------------------------------------- */

void rc4Crypt(const uint8_t *key, size_t keylen, const uint8_t *in, size_t n,
              uint8_t *out) {
  /* lot 375: keylen 0 is a division by zero in the KSA below ( key[i % keylen] ), a SIGFPE that no try/catch can catch: refuse instead */
  if (keylen == 0) return;
  uint8_t s[256];
  for (int i = 0; i < 256; i++) s[i] = (uint8_t)i;
  int j = 0;
  for (int i = 0; i < 256; i++) {
    j = (j + s[i] + key[i % keylen]) & 0xFF;
    const uint8_t t = s[i];
    s[i] = s[j];
    s[j] = t;
  }
  int i2 = 0;
  j = 0;
  for (size_t k = 0; k < n; k++) {
    i2 = (i2 + 1) & 0xFF;
    j = (j + s[i2]) & 0xFF;
    const uint8_t t = s[i2];
    s[i2] = s[j];
    s[j] = t;
    out[k] = in[k] ^ s[(s[i2] + s[j]) & 0xFF];
  }
  /* lot 389: the key schedule is the secret RC4 keeps, it does not
     outlive the call on the stack */
  pdfcZero(s, sizeof s);
}

/* ---------------------------------------------------------------- */
/*  AES ( FIPS-197 ), 128/192/256, block and CBC without padding.   */
/* ---------------------------------------------------------------- */

struct SBoxes {
  uint8_t s[256];
  uint8_t inv[256];
};

uint8_t gfXtime(uint8_t a) {
  return (a & 0x80) ? (uint8_t)((a << 1) ^ 0x1B) : (uint8_t)(a << 1);
}
uint8_t gfMul(uint8_t a, uint8_t b) {
  uint8_t r = 0;
  for (int k = 0; k < 8; k++) {
    if (b & 1) r ^= a;
    a = gfXtime(a);
    b >>= 1;
  }
  return r;
}

SBoxes buildSBoxes() {
  SBoxes sb;
  memset(sb.s, 0, sizeof(sb.s));
  /* the S-box of FIPS-197: the multiplicative inverse in GF(2^8)
     walked by the p/q loop of the standard, then the affine transform */
  int p = 1, q = 1;
  while (true) {
    /* multiply p by 3 */
    p = p ^ ((p << 1) & 0xFF) ^ ((p & 0x80) ? 0x1B : 0);
    /* divide q by 3 ( equals a multiplication by 0xF6 ) */
    q ^= (q << 1) & 0xFF;
    q ^= (q << 2) & 0xFF;
    q ^= (q << 4) & 0xFF;
    if (q & 0x80) q ^= 0x09;
    const int x = q ^ rotl8(q, 1) ^ rotl8(q, 2) ^ rotl8(q, 3) ^ rotl8(q, 4);
    sb.s[p] = (uint8_t)(x ^ 0x63);
    if (p == 1) break;
  }
  sb.s[0] = 0x63;
  for (int i = 0; i < 256; i++) sb.inv[sb.s[i]] = (uint8_t)i;
  return sb;
}

const SBoxes &sboxes() {
  static const SBoxes sb = buildSBoxes();
  return sb;
}

/* lot 413: the tables of the block cipher. A column of the state is
   four lookups of 32 bits here, not four gfMul loops of eight rounds,
   and a round of the key is one uint32. Algorithm 2.B encrypts
   ( password || K || udata ) repeated 64 times, 64 times over, at
   every password check: some twenty thousand blocks per check, and
   the byte at a time mix of the lots 369-412 spent a second of the
   debug build on that alone. The tables are built once, at the first
   block. */
struct AesTeTables {
  uint32_t te[4][256];
};

AesTeTables buildAesTeTables() {
  AesTeTables t;
  const SBoxes &sb = buildSBoxes();
  for (int i = 0; i < 256; i++) {
    const uint8_t s = sb.s[i];
    const uint32_t w = ((uint32_t)gfMul(s, 2) << 24) | ((uint32_t)s << 16) |
                       ((uint32_t)s << 8) | (uint32_t)gfMul(s, 3);
    /* the row masks are ( 2,1,1,3 ) ( 3,2,1,1 ) ( 1,3,2,1 )
       ( 1,1,3,2 ): a step of the same three bytes, not a shift of
       the whole word, so the rotate goes the other way round ( a
       left rotate of 8 carries the mask of row 3 to row 1 ) */
    t.te[0][i] = w;
    t.te[1][i] = rotl32(w, 24);
    t.te[2][i] = rotl32(w, 16);
    t.te[3][i] = rotl32(w, 8);
  }
  return t;
}

const AesTeTables &teTables() {
  static const AesTeTables t = buildAesTeTables();
  return t;
}

/* lot 413: the factors of the inverse mix, one table each. Decryption
   keeps its literal walk ( a stream is decrypted once, the check
   encrypts twenty thousand blocks ) but its column mix stops paying
   eight GF rounds per byte. */
struct AesMulTables {
  uint8_t m9[256], m11[256], m13[256], m14[256];
};

AesMulTables buildAesMulTables() {
  AesMulTables m;
  for (int i = 0; i < 256; i++) {
    m.m9[i] = gfMul((uint8_t)i, 9);
    m.m11[i] = gfMul((uint8_t)i, 11);
    m.m13[i] = gfMul((uint8_t)i, 13);
    m.m14[i] = gfMul((uint8_t)i, 14);
  }
  return m;
}

const AesMulTables &mulTables() {
  static const AesMulTables m = buildAesMulTables();
  return m;
}

const uint8_t kRcon[12] = {0x01, 0x02, 0x04, 0x08, 0x10, 0x20,
                           0x40, 0x80, 0x1B, 0x36, 0x6C, 0xD8};

struct AesKey {
  int rounds;
  uint8_t w[60][4]; /* 4 * ( rounds + 1 ) words, 60 max for AES-256 */
};

bool aesExpand(AesKey &ak, const uint8_t *key, int keybits) {
  if (keybits != 128 && keybits != 192 && keybits != 256) return false;
  const int nk = keybits / 32;
  ak.rounds = nk + 6;
  const int total = 4 * (ak.rounds + 1);
  const SBoxes &sb = sboxes();
  for (int i = 0; i < nk; i++)
    for (int j = 0; j < 4; j++) ak.w[i][j] = key[4 * i + j];
  for (int i = nk; i < total; i++) {
    uint8_t t[4] = {ak.w[i - 1][0], ak.w[i - 1][1], ak.w[i - 1][2], ak.w[i - 1][3]};
    if (i % nk == 0) {
      const uint8_t tmp = t[0];
      t[0] = t[1];
      t[1] = t[2];
      t[2] = t[3];
      t[3] = tmp;
      for (int j = 0; j < 4; j++) t[j] = sb.s[t[j]];
      t[0] ^= kRcon[i / nk - 1];
    } else if (nk > 6 && i % nk == 4) {
      for (int j = 0; j < 4; j++) t[j] = sb.s[t[j]];
    }
    for (int j = 0; j < 4; j++) ak.w[i][j] = ak.w[i - nk][j] ^ t[j];
  }
  return true;
}

void addRoundKey(uint8_t s[16], const AesKey &ak, int rnd) {
  for (int c = 0; c < 4; c++)
    for (int r = 0; r < 4; r++) s[r + 4 * c] ^= ak.w[rnd * 4 + c][r];
}

void subBytes(uint8_t s[16], const uint8_t *box) {
  for (int i = 0; i < 16; i++) s[i] = box[s[i]];
}

void invShiftRows(uint8_t s[16]) {
  uint8_t t[16];
  memcpy(t, s, 16);
  for (int r = 1; r < 4; r++)
    for (int c = 0; c < 4; c++) s[r + 4 * c] = t[r + 4 * ((c - r + 4) % 4)];
}

/* lot 413: the same mix, one lookup per factor ( see the tables above ). */
void invMixColumns(uint8_t s[16]) {
  const AesMulTables &m = mulTables();
  for (int c = 0; c < 4; c++) {
    const uint8_t a0 = s[0 + 4 * c], a1 = s[1 + 4 * c], a2 = s[2 + 4 * c],
                  a3 = s[3 + 4 * c];
    s[0 + 4 * c] = m.m14[a0] ^ m.m11[a1] ^ m.m13[a2] ^ m.m9[a3];
    s[1 + 4 * c] = m.m9[a0] ^ m.m14[a1] ^ m.m11[a2] ^ m.m13[a3];
    s[2 + 4 * c] = m.m13[a0] ^ m.m9[a1] ^ m.m14[a2] ^ m.m11[a3];
    s[3 + 4 * c] = m.m11[a0] ^ m.m13[a1] ^ m.m9[a2] ^ m.m14[a3];
  }
}

/* lot 413: the word [i] of the expanded key, the order addRoundKey
   reads: the bytes w[i][0..3] are the column, most significant first. */
uint32_t rkWord(const AesKey &ak, int i) {
  return ((uint32_t)ak.w[i][0] << 24) | ((uint32_t)ak.w[i][1] << 16) |
         ((uint32_t)ak.w[i][2] << 8) | (uint32_t)ak.w[i][3];
}

/* lot 413: a round is four lookups, the last round the S-box alone. */
void aesEncryptBlock(const AesKey &ak, const uint8_t in[16], uint8_t out[16]) {
  const AesTeTables &t = teTables();
  const SBoxes &sb = sboxes();
  uint32_t s0 = ((uint32_t)in[0] << 24) | ((uint32_t)in[1] << 16) |
                ((uint32_t)in[2] << 8) | (uint32_t)in[3];
  uint32_t s1 = ((uint32_t)in[4] << 24) | ((uint32_t)in[5] << 16) |
                ((uint32_t)in[6] << 8) | (uint32_t)in[7];
  uint32_t s2 = ((uint32_t)in[8] << 24) | ((uint32_t)in[9] << 16) |
                ((uint32_t)in[10] << 8) | (uint32_t)in[11];
  uint32_t s3 = ((uint32_t)in[12] << 24) | ((uint32_t)in[13] << 16) |
                ((uint32_t)in[14] << 8) | (uint32_t)in[15];
  s0 ^= rkWord(ak, 0);
  s1 ^= rkWord(ak, 1);
  s2 ^= rkWord(ak, 2);
  s3 ^= rkWord(ak, 3);
  for (int rnd = 1; rnd < ak.rounds; rnd++) {
    const int r = rnd * 4;
    const uint32_t t0 = t.te[0][s0 >> 24] ^ t.te[1][(s1 >> 16) & 0xFF] ^
                        t.te[2][(s2 >> 8) & 0xFF] ^ t.te[3][s3 & 0xFF] ^
                        rkWord(ak, r);
    const uint32_t t1 = t.te[0][s1 >> 24] ^ t.te[1][(s2 >> 16) & 0xFF] ^
                        t.te[2][(s3 >> 8) & 0xFF] ^ t.te[3][s0 & 0xFF] ^
                        rkWord(ak, r + 1);
    const uint32_t t2 = t.te[0][s2 >> 24] ^ t.te[1][(s3 >> 16) & 0xFF] ^
                        t.te[2][(s0 >> 8) & 0xFF] ^ t.te[3][s1 & 0xFF] ^
                        rkWord(ak, r + 2);
    const uint32_t t3 = t.te[0][s3 >> 24] ^ t.te[1][(s0 >> 16) & 0xFF] ^
                        t.te[2][(s1 >> 8) & 0xFF] ^ t.te[3][s2 & 0xFF] ^
                        rkWord(ak, r + 3);
    s0 = t0;
    s1 = t1;
    s2 = t2;
    s3 = t3;
  }
  const int last = ak.rounds * 4;
  const uint32_t y0 = ((uint32_t)sb.s[s0 >> 24] << 24) |
                      ((uint32_t)sb.s[(s1 >> 16) & 0xFF] << 16) |
                      ((uint32_t)sb.s[(s2 >> 8) & 0xFF] << 8) |
                      (uint32_t)sb.s[s3 & 0xFF];
  const uint32_t y1 = ((uint32_t)sb.s[s1 >> 24] << 24) |
                      ((uint32_t)sb.s[(s2 >> 16) & 0xFF] << 16) |
                      ((uint32_t)sb.s[(s3 >> 8) & 0xFF] << 8) |
                      (uint32_t)sb.s[s0 & 0xFF];
  const uint32_t y2 = ((uint32_t)sb.s[s2 >> 24] << 24) |
                      ((uint32_t)sb.s[(s3 >> 16) & 0xFF] << 16) |
                      ((uint32_t)sb.s[(s0 >> 8) & 0xFF] << 8) |
                      (uint32_t)sb.s[s1 & 0xFF];
  const uint32_t y3 = ((uint32_t)sb.s[s3 >> 24] << 24) |
                      ((uint32_t)sb.s[(s0 >> 16) & 0xFF] << 16) |
                      ((uint32_t)sb.s[(s1 >> 8) & 0xFF] << 8) |
                      (uint32_t)sb.s[s2 & 0xFF];
  const uint32_t o0 = y0 ^ rkWord(ak, last);
  const uint32_t o1 = y1 ^ rkWord(ak, last + 1);
  const uint32_t o2 = y2 ^ rkWord(ak, last + 2);
  const uint32_t o3 = y3 ^ rkWord(ak, last + 3);
  out[0] = (uint8_t)(o0 >> 24);
  out[1] = (uint8_t)(o0 >> 16);
  out[2] = (uint8_t)(o0 >> 8);
  out[3] = (uint8_t)o0;
  out[4] = (uint8_t)(o1 >> 24);
  out[5] = (uint8_t)(o1 >> 16);
  out[6] = (uint8_t)(o1 >> 8);
  out[7] = (uint8_t)o1;
  out[8] = (uint8_t)(o2 >> 24);
  out[9] = (uint8_t)(o2 >> 16);
  out[10] = (uint8_t)(o2 >> 8);
  out[11] = (uint8_t)o2;
  out[12] = (uint8_t)(o3 >> 24);
  out[13] = (uint8_t)(o3 >> 16);
  out[14] = (uint8_t)(o3 >> 8);
  out[15] = (uint8_t)o3;
}

void aesDecryptBlock(const AesKey &ak, const uint8_t in[16], uint8_t out[16]) {
  const SBoxes &sb = sboxes();
  uint8_t s[16];
  memcpy(s, in, 16);
  addRoundKey(s, ak, ak.rounds);
  for (int rnd = ak.rounds - 1; rnd >= 1; rnd--) {
    invShiftRows(s);
    subBytes(s, sb.inv);
    addRoundKey(s, ak, rnd);
    invMixColumns(s);
  }
  invShiftRows(s);
  subBytes(s, sb.inv);
  addRoundKey(s, ak, 0);
  memcpy(out, s, 16);
}

/* ---------------------------------------------------------------- */
/*  Lot 470: the vector core of AES.                                  */
/*                                                                   */
/*  The tables above are correct and portable, and they are the WALL */
/*  of the heavy documents: an AES-256 stream of 173 MB left the     */
/*  process busy for the two minutes the log of the lot 462 shows.   */
/*  AES-NI computes a block in the four cycles of one aesenc, and    */
/*  eight independent chains hide the latency of a round: the        */
/*  keystream of GCM and the chain of CBC answer ten cycles a block  */
/*  instead of some thirty.                                          */
/*                                                                   */
/*  Two rules of this file hold:                                     */
/*  - aesExpand stays the ONE key schedule. The words it writes are  */
/*    already the round keys of FIPS-197, byte for byte, so the      */
/*    vector core LOADS them ( ak.w[4 * round], sixteen contiguous   */
/*    bytes ) and never expands a schedule of its own: the tables    */
/*    remain the definition and the oracle of the vector path.       */
/*  - the cpuid bit is read at the first call, the variable          */
/*    PDFC_NO_AESNI=1 forces the tables for a whole run ( the CI     */
/*    runs the smoke and the profile twice, once per core ).         */
/* ---------------------------------------------------------------- */

#if defined(PDFC_AESNI_CODE)
bool pdfcAesNiSupported() {
#if defined(_MSC_VER)
  int regs[4];
  __cpuid(regs, 1);
  return (regs[2] & (1 << 25)) != 0; /* ECX bit 25, the AES of FIPS-197 */
#else
  unsigned int a = 0, b = 0, c = 0, d = 0;
  if (__get_cpuid(1, &a, &b, &c, &d) == 0) return false;
  return (c & (1u << 25)) != 0;
#endif
}

bool pdfcAesNiEnabled() {
  static int cached = -1;
  if (cached < 0) {
    bool on = pdfcAesNiSupported();
    /* lot 468: the variable goes through the reader of pdfc_env.h, getenv
       raises C4996 under the /WX of windows/CMakeLists.txt */
    const std::string off = pdfcEnv("PDFC_NO_AESNI");
    if (!off.empty() && off[0] != '0') on = false;
    cached = on ? 1 : 0;
  }
  return cached == 1;
}

/* The keystream of GCM: the counter of the mode is the last four bytes
   of the block, big endian, and it wraps at 2^32 ( SP 800-38D ). Eight
   counters at a time, the bytes stay the source of truth of the
   increment and the eight chains fill the pipeline of aesenc. */
PDFC_AESNI_TARGET void aesNiCtrXor(const AesKey &ak, const uint8_t iv[12],
                                   const uint8_t *in, size_t n, uint8_t *out,
                                   uint32_t start) {
  uint8_t ctr[8][16];
  uint8_t ks[16];
  __m128i b[8];
  uint32_t c = start;
  size_t off = 0;
  while (off < n) {
    const size_t take = n - off < 128 ? n - off : 128;
    const int nb = (int)((take + 15) / 16);
    for (int k = 0; k < nb; k++) {
      memcpy(ctr[k], iv, 12);
      ctr[k][12] = (uint8_t)(c >> 24);
      ctr[k][13] = (uint8_t)(c >> 16);
      ctr[k][14] = (uint8_t)(c >> 8);
      ctr[k][15] = (uint8_t)c;
      c++;
    }
    for (int k = 0; k < nb; k++)
      b[k] = _mm_loadu_si128((const __m128i *)(const void *)ctr[k]);
    __m128i rk = _mm_loadu_si128((const __m128i *)(const void *)ak.w);
    for (int k = 0; k < nb; k++) b[k] = _mm_xor_si128(b[k], rk);
    for (int r = 1; r < ak.rounds; r++) {
      rk = _mm_loadu_si128((const __m128i *)(const void *)ak.w[4 * r]);
      for (int k = 0; k < nb; k++) b[k] = _mm_aesenc_si128(b[k], rk);
    }
    rk = _mm_loadu_si128((const __m128i *)(const void *)ak.w[4 * ak.rounds]);
    for (int k = 0; k < nb; k++) b[k] = _mm_aesenclast_si128(b[k], rk);
    for (int k = 0; k < nb; k++) {
      const size_t at = off + (size_t)k * 16;
      const size_t len = n - at < 16 ? n - at : 16;
      _mm_storeu_si128((__m128i *)(void *)ks, b[k]);
      for (size_t j = 0; j < len; j++)
        out[at + j] = (uint8_t)(in[at + j] ^ ks[j]);
    }
    off += take;
  }
  pdfcZero(ks, sizeof ks);
  pdfcZero(ctr, sizeof ctr);
}

/* The chain of CBC, decryption only: every ciphertext block is known
   before the loop starts, so four of them walk the four pipelines and
   the exclusive or of the previous block comes AFTER the inverse
   cipher ( the definition of the mode ). The encryption side stays on
   the tables: its chain is serial by construction, a vector block would
   pay the latency of the ten rounds and win nothing. */
PDFC_AESNI_TARGET void aesNiCbcDecrypt(const AesKey &ak, const uint8_t iv[16],
                                       const uint8_t *in, size_t n,
                                       uint8_t *out) {
  const __m128i k0 = _mm_loadu_si128((const __m128i *)(const void *)ak.w);
  const __m128i kLast =
      _mm_loadu_si128((const __m128i *)(const void *)ak.w[4 * ak.rounds]);
  __m128i prev = _mm_loadu_si128((const __m128i *)(const void *)iv);
  __m128i c[4];
  __m128i p[4];
  size_t i = 0;
  for (; i + 64 <= n; i += 64) {
    for (int k = 0; k < 4; k++)
      c[k] = _mm_loadu_si128((const __m128i *)(const void *)(in + i + 16 * k));
    for (int k = 0; k < 4; k++) p[k] = _mm_xor_si128(c[k], kLast);
    for (int r = ak.rounds - 1; r >= 1; r--) {
      const __m128i rk = _mm_aesimc_si128(
          _mm_loadu_si128((const __m128i *)(const void *)ak.w[4 * r]));
      for (int k = 0; k < 4; k++) p[k] = _mm_aesdec_si128(p[k], rk);
    }
    for (int k = 0; k < 4; k++) p[k] = _mm_aesdeclast_si128(p[k], k0);
    _mm_storeu_si128((__m128i *)(void *)(out + i), _mm_xor_si128(p[0], prev));
    _mm_storeu_si128((__m128i *)(void *)(out + i + 16),
                     _mm_xor_si128(p[1], c[0]));
    _mm_storeu_si128((__m128i *)(void *)(out + i + 32),
                     _mm_xor_si128(p[2], c[1]));
    _mm_storeu_si128((__m128i *)(void *)(out + i + 48),
                     _mm_xor_si128(p[3], c[2]));
    prev = c[3];
  }
  for (; i + 16 <= n; i += 16) {
    const __m128i cc = _mm_loadu_si128((const __m128i *)(const void *)(in + i));
    __m128i pp = _mm_xor_si128(cc, kLast);
    for (int r = ak.rounds - 1; r >= 1; r--)
      pp = _mm_aesdec_si128(
          pp, _mm_aesimc_si128(
                  _mm_loadu_si128((const __m128i *)(const void *)ak.w[4 * r])));
    pp = _mm_aesdeclast_si128(pp, k0);
    _mm_storeu_si128((__m128i *)(void *)(out + i), _mm_xor_si128(pp, prev));
    prev = cc;
  }
}
#endif /* PDFC_AESNI_CODE */


int aesCbc(const AesKey &ak, const uint8_t iv[16], const uint8_t *in, size_t n,
           uint8_t *out, bool encrypt) {
  if (n % 16 != 0) return -1;
#if defined(PDFC_AESNI_CODE)
  if (!encrypt && pdfcAesNiEnabled()) {
    aesNiCbcDecrypt(ak, iv, in, n, out);
    return 0;
  }
#endif
  uint8_t prev[16];
  /* lot 380: the block rides outside the loop so the last plaintext
     one leaves the stack with the chain ( the key schedule is wiped
     by the callers, the data blocks were not ) */
  uint8_t blk[16];
  memcpy(prev, iv, 16);
  for (size_t i = 0; i + 16 <= n; i += 16) {
    if (encrypt) {
      for (int k = 0; k < 16; k++) blk[k] = in[i + k] ^ prev[k];
      aesEncryptBlock(ak, blk, out + i);
      memcpy(prev, out + i, 16);
    } else {
      aesDecryptBlock(ak, in + i, blk);
      for (int k = 0; k < 16; k++) out[i + k] = blk[k] ^ prev[k];
      memcpy(prev, in + i, 16);
    }
  }
  pdfcZero(prev, sizeof prev);
  pdfcZero(blk, sizeof blk);
  return 0;
}

/* lot 382: AES-GCM ( NIST SP 800-38D ), the mode of the /AESV4 crypt
   filter of ISO/TS 32003. The PDF handler never authenticates
   associated data ( AAD nil ), so the tag is E( K, IV || 00 00 00 01 )
   XOR GHASH( C || 00..00 || bitlen( C ) ) and the keystream starts on
   the counter block IV || 00 00 00 02. [n] is the ciphertext length,
   the caller keeps the 12 byte IV at the head of the stream and the 16
   byte tag at its end. */
void ghashBlock(uint8_t y[16], const uint8_t h[16], const uint8_t blk[16]) {
  uint8_t x[16];
  uint8_t z[16];
  uint8_t v[16];
  for (int i = 0; i < 16; i++) x[i] = (uint8_t)(y[i] ^ blk[i]);
  memset(z, 0, 16);
  memcpy(v, h, 16);
  for (int i = 0; i < 128; i++) {
    const int byte = i >> 3;
    const int bit = 7 - (i & 7);
    if ((x[byte] >> bit) & 1)
      for (int k = 0; k < 16; k++) z[k] ^= v[k];
    const bool lsb = (v[15] & 1) != 0;
    for (int k = 15; k > 0; k--)
      v[k] = (uint8_t)((v[k] >> 1) | ((v[k - 1] & 1) << 7));
    v[0] = (uint8_t)(v[0] >> 1);
    if (lsb) v[0] ^= 0xE1;
  }
  memcpy(y, z, 16);
}

/* lot 448: the GHASH above walks 128 bits per block, one branch and
   sixteen xors for each. The profile of the lot 447 measured 12.7 Mo/s of
   GHASH alone on the Linux runner ( 2.4 on Windows ) and 94 % of an
   AES-GCM stream, the counter loop paying the rest. The multiplication is
   LINEAR in the bits of x, so the table below holds the contribution of
   each nibble at each of the 32 four bit steps: one block becomes 32
   lookups and 32 xors of 16 bytes, no branch, no loop of 128.
   lot 449: the rows are READ AS WORDS ( two uint64_t per row ), so a
   block is 64 xors of 64 bits and not 512 xors of one byte. g++
   vectorised the byte loop of the lot 448 by itself ( 569 Mo/s of
   GHASH on the runner ) but cl kept it scalar ( 21,9 Mo/s on the
   Windows runner, 0,7 G octets-xor/s, which is a scalar loop ), and
   the width of the xor is not something to leave to a compiler.
   The bitwise routine stays the DEFINITION of the first step, its
   sixteen rows are minted by it, so the table can never disagree with the
   routine the smoke vectors pin; a step beyond the first is four of the
   same shifts with the same reduction. The block is exact, not
   approximate: every input bit contributes its row and nothing else. */
void ghashShift1(uint8_t v[16]) {
  const bool lsb = (v[15] & 1) != 0;
  for (int k = 15; k > 0; k--)
    v[k] = (uint8_t)((v[k] >> 1) | ((v[k - 1] & 1) << 7));
  v[0] = (uint8_t)(v[0] >> 1);
  if (lsb) v[0] ^= 0xE1;
}

struct GhashTable {
  uint64_t row[32][16][2]; /* [step][nibble][word] */
};

void buildGhashTable(GhashTable &t, const uint8_t h[16]) {
  for (int v = 0; v < 16; v++) {
    uint8_t zero[16];
    uint8_t blk[16];
    memset(zero, 0, sizeof zero);
    memset(blk, 0, sizeof blk);
    blk[0] = (uint8_t)(v << 4);
    ghashBlock(zero, h, blk);
    memcpy(t.row[0][v], zero, 16);
  }
  /* the steps beyond the first are four shifts of the same 16 bytes:
     the buffer is local, the row is written back as words */
  for (int p = 1; p < 32; p++)
    for (int v = 0; v < 16; v++) {
      uint8_t step[16];
      memcpy(step, t.row[p - 1][v], 16);
      for (int s = 0; s < 4; s++) ghashShift1(step);
      memcpy(t.row[p][v], step, 16);
    }
}

/* lot 469: h = E_k(0) answers the key alone, so the table of the four
   bit steps is the same for every stream that carries the same key, and
   an AESV3 or AES-GCM file gives that key to every stream ( lot 381 ).
   The build is 16 ghashBlock and 496 ghashShift1 bit by bit: a file of
   2048 streams paid it 2048 times. The cache keeps the table of the key
   it holds and rebuilds only when the key changes. */
struct GhashCache {
  uint8_t h[16];
  bool ready;
  GhashTable table;
};

void ghashCacheClear(GhashCache &c) {
  pdfcZero(c.h, sizeof c.h);
  pdfcZero(&c.table, sizeof c.table);
  c.ready = false;
}

/* The table of [ak], built once and kept in [c]. */
const GhashTable &ghashTableOf(GhashCache &c, const AesKey &ak) {
  uint8_t h[16];
  uint8_t zero[16];
  memset(zero, 0, 16);
  aesEncryptBlock(ak, zero, h);
  if (c.ready && pdfcEqCt(c.h, h, 16)) {
    pdfcZero(h, sizeof h);
    return c.table;
  }
  buildGhashTable(c.table, h);
  memcpy(c.h, h, 16);
  pdfcZero(h, sizeof h);
  c.ready = true;
  return c.table;
}

void ghashBlockFast(const GhashTable &t, uint8_t y[16],
                    const uint8_t blk[16]) {
  uint64_t z[2];
  z[0] = 0;
  z[1] = 0;
  for (int p = 0; p < 32; p++) {
    const uint8_t b = (uint8_t)(y[p >> 1] ^ blk[p >> 1]);
    const unsigned nib =
        (p & 1) != 0 ? (unsigned)(b & 15u) : (unsigned)(b >> 4);
    const uint64_t *row = t.row[p][nib];
    z[0] ^= row[0];
    z[1] ^= row[1];
  }
  memcpy(y, z, 16);
}

/* 1 = the tag matches and [out] carries the plaintext, 0 = the tag
   refuses ( a wrong key, a truncated or tampered stream ).
   lot 389: the limits of this decryptor, documented instead of guessed.
   - The IV is EXACTLY 12 bytes ( J0 = IV || 0x00000001 ), the only
     length the PDF AES-GCM crypt filter writes. The 8 byte IV of
     SP 800-38D, which needs the GHASH construction of J0, is not
     implemented: a caller with another length never reaches J0, the
     'n < 28' test of pdfcDecryptStream refuses such a stream.
   - The counter starts at 2 and rides on 32 bits, so one stream past
     2^32 - 2 blocks ( about 64 GiB ) wraps and every block after the
     wrap repeats a keystream. A PDF cannot reach it ( the 2 GiB /Length
     cap of the format ), so the wrap is not detected: it cannot happen.
   - No AAD. The PDF crypt filter authenticates the ciphertext alone and
     the length block of GHASH carries 0 bits of associated data, which
     is what every producer writes. */
/* [gt] is the table of the key of [ak] ( lot 469: the caller owns it ).
   1 = the tag matches and [out] carries the plaintext, 0 = refused. */
int aesGcmDecrypt(const AesKey &ak, const GhashTable &gt, const uint8_t iv[12],
                  const uint8_t *in, size_t n, const uint8_t *tag,
                  uint8_t *out) {
  uint8_t y[16];
  uint8_t j0[16];
  uint8_t mask[16];
  const size_t full = n & ~(size_t)15;
  memcpy(j0, iv, 12);
  j0[12] = 0;
  j0[13] = 0;
  j0[14] = 0;
  j0[15] = 1;
  memset(y, 0, 16);
  for (size_t i = 0; i < full; i += 16) ghashBlockFast(gt, y, in + i);
  if (n > full) {
    uint8_t tail[16];
    memset(tail, 0, 16);
    memcpy(tail, in + full, n - full);
    ghashBlockFast(gt, y, tail);
    pdfcZero(tail, sizeof tail);
  }
  {
    /* the length block: no AAD, then the ciphertext bit length */
    uint8_t lens[16];
    memset(lens, 0, 16);
    storeBE64(lens + 8, (uint64_t)n * 8);
    ghashBlockFast(gt, y, lens);
    pdfcZero(lens, sizeof lens);
  }
  aesEncryptBlock(ak, j0, mask);
  for (int i = 0; i < 16; i++) mask[i] = (uint8_t)(mask[i] ^ y[i]);
  const bool ok = pdfcEqCt(mask, tag, 16) != 0;
  pdfcZero(mask, sizeof mask);
  pdfcZero(y, sizeof y);
  pdfcZero(j0, sizeof j0);
  if (!ok) return 0;
#if defined(PDFC_AESNI_CODE)
  if (pdfcAesNiEnabled()) {
    /* lot 470: the keystream of the vector core, eight counters a
       turn, the block 2 of the mode as the first of the run */
    aesNiCtrXor(ak, iv, in, n, out, 2);
    return 1;
  }
#endif
  {
    uint8_t ctr[16];
    uint8_t ks[16];
    memcpy(ctr, iv, 12);
    uint32_t c = 2;
    for (size_t off = 0; off < n; off += 16) {
      ctr[12] = (uint8_t)(c >> 24);
      ctr[13] = (uint8_t)(c >> 16);
      ctr[14] = (uint8_t)(c >> 8);
      ctr[15] = (uint8_t)c;
      aesEncryptBlock(ak, ctr, ks);
      const size_t take = n - off < 16 ? n - off : 16;
      for (size_t k = 0; k < take; k++) out[off + k] = (uint8_t)(in[off + k] ^ ks[k]);
      c++;
    }
    pdfcZero(ks, sizeof ks);
    pdfcZero(ctr, sizeof ctr);
  }
  return 1;
}

/* lot 469: the form for a caller that holds no cache ( one stream, a
   probe ): the table is built here and wiped before the answer leaves. */
int aesGcmDecryptOnce(const AesKey &ak, const uint8_t iv[12],
                      const uint8_t *in, size_t n, const uint8_t *tag,
                      uint8_t *out) {
  uint8_t h[16];
  uint8_t zero[16];
  memset(zero, 0, 16);
  aesEncryptBlock(ak, zero, h);
  GhashTable gt;
  buildGhashTable(gt, h);
  const int ok = aesGcmDecrypt(ak, gt, iv, in, n, tag, out);
  pdfcZero(&gt, sizeof gt);
  pdfcZero(h, sizeof h);
  return ok;
}

} /* namespace */

#include <cstdio>
#include <cstdlib>
#include <map>
#include <string>
#include <vector>

namespace {

/* ---------------------------------------------------------------- */
/*  The whole-file decryption pass ( lot 367 ).                      */
/*                                                                   */
/*  The same pass the Dart twin of stream_crypt.dart runs on the CI  */
/*  runner: every stream content is decrypted with its object key    */
/*  ( algorithm 3.1, the file key itself for an AESV3 file, 381 ),   */
/*  a direct /Length is rewritten at the same width, the /Encrypt    */
/*  entries OUTSIDE the streams are blanked at the same width, and   */
/*  when an AES stream shrank a fresh xref table + trailer are       */
/*  appended as an incremental update with the recalculated offsets  */
/*  ( the LAST 'N G obj' of the file wins, a header inside a stream  */
/*  content is skipped; when the previous revision is an xref       */
/*  stream the new trailer carries /XRefStm so the hybrid readers   */
/*  keep the compressed objects ). All or nothing: one stream that   */
/*  resists answers the ORIGINAL bytes with allClear = 0 and         */
/*  /Encrypt left alone.                                             */
/* ---------------------------------------------------------------- */

bool pdfcIsWs(uint8_t c) {
  return c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;
}
bool pdfcIsDig(uint8_t c) { return c >= '0' && c <= '9'; }

bool pdfcOpensStream(const std::string &raw, size_t k) {
  if (k == 0) return true;
  uint8_t c = (uint8_t)raw[k - 1];
  return pdfcIsWs(c) || c == 62; /* '>' */
}

bool pdfcAtEndstream(const std::string &raw, size_t j) {
  while (j < raw.size() && pdfcIsWs((uint8_t)raw[j])) j++;
  return raw.compare(j, 9, "endstream") == 0;
}

struct PdfcObjHeader {
  /* lot 389: 64 bits, like every offset of the pass ( long is 32 bits
     on Windows, so an object number past 2^31 wrapped ) */
  long long num;
  long long gen;
  size_t start;
};

/* Matches 'N G obj' at [i] and parses the two numbers backwards. */
bool pdfcMatchObjHeader(const std::string &s, size_t i, size_t end,
                        PdfcObjHeader *out) {
  if (i + 3 > end || s.compare(i, 3, "obj") != 0) return false;
  size_t q = i;
  while (q > 0 && pdfcIsWs((uint8_t)s[q - 1])) q--;
  size_t d2e = q;
  while (q > 0 && pdfcIsDig((uint8_t)s[q - 1])) q--;
  if (q == d2e) return false;
  const long long gen = pdfcAtollRange(s, q, d2e - q);
  size_t w = q;
  while (w > 0 && pdfcIsWs((uint8_t)s[w - 1])) w--;
  size_t d1e = w;
  while (w > 0 && pdfcIsDig((uint8_t)s[w - 1])) w--;
  if (w == d1e) return false;
  const long long num = pdfcAtollRange(s, w, d1e - w);
  /* lot 382: 'obj' must END a token and the number must START one: a
     '3 0 obj' inside a /Producer string or an 'objective' in a title
     used to win over the real header of the object */
  if (i + 3 < end) {
    const uint8_t nxt = (uint8_t)s[i + 3];
    if (!pdfcIsWs(nxt) && nxt != '<' && nxt != '[' && nxt != '/' &&
        nxt != '(' && nxt != '%' && nxt != '>')
      return false;
  }
  if (w > 0) {
    const uint8_t prv = (uint8_t)s[w - 1];
    if (!pdfcIsWs(prv) && prv != '>' && prv != ']' && prv != ')' &&
        prv != '}' && prv != '/')
      return false;
  }
  /* lot 390: [out] is written on the SUCCESS path only. The first draft
     filled it before the two boundary checks, so a REJECTED candidate
     still overwrote the struct of its caller: pdfcObjRefOf keeps one
     struct for the whole window, accepted the real '3 0 obj', then the
     decoy '(12 0 obj)' of the /Producer string failed the check AFTER
     writing num = 12, and the stream decrypted with the key of object
     12 ( RC4 carries no integrity check, the copy went out as silent
     garbage ). The Dart twin builds a fresh record per candidate, so
     only the C++ side read the poisoned struct. */
  out->num = num;
  out->gen = gen;
  out->start = w;
  return true;
}

/* The window of an object starts on the digits of the LAST 'N G obj'
   before the stream keyword at [k]. */
size_t pdfcObjectStart(const std::string &raw, size_t k) {
  /* lot 382: 8 KiB, not 2 KiB: a long dictionary ( an annotation, a
     form XObject with a colour space and a font dict ) pushed its own
     header out of the window, the object read as 0 0 and every stream
     of the pass vetoed the copy */
  size_t from = k > 8192 ? k - 8192 : 0;
  bool found = false;
  size_t start = from;
  /* lot 389: the loop used to try EVERY byte of the window ( 8 KiB of
     compare( i, 3, "obj" ) per stream, twice: the regions pass and the
     walk ). rfind only visits the occurrences of the keyword, and the
     LAST one of the window is what the window wants. */
  size_t o = k >= 3 ? k - 3 : 0;
  while (true) {
    if (o < from) break;
    const size_t i = raw.rfind("obj", o);
    if (i == std::string::npos) break;
    PdfcObjHeader h;
    if (pdfcMatchObjHeader(raw, i, k, &h)) {
      found = true;
      start = h.start;
      break;
    }
    if (i == 0 || i < from) break;
    o = i - 1;
  }
  if (found) return start;
  size_t objK = k > 0 ? raw.rfind("obj", k - 1) : std::string::npos;
  /* lot 390: the same 8 KiB window as the search above ( the two cores
     used to disagree on the fallback, 4 KiB here against 8 KiB in the
     Dart _objectStart ) */
  if (objK != std::string::npos && k - objK < 8192) return objK;
  return from;
}

void pdfcObjRefOf(const std::string &raw, size_t k, long long *num,
                  long long *gen) {
  size_t ws = pdfcObjectStart(raw, k);
  std::string window = raw.substr(ws, k - ws);
  bool found = false;
  /* lot 382: MSVC C4701, pdfcMatchObjHeader writes the struct only on
     its success path; the value-initialization is what the 'found'
     branch already guarantees, zeroed to keep the compiler honest */
  PdfcObjHeader h = {0, 0, 0};
  for (size_t i = 0; i + 3 <= window.size(); i++) {
    if (pdfcMatchObjHeader(window, i, window.size(), &h)) found = true;
  }
  if (found) {
    *num = h.num;
    *gen = h.gen;
  } else {
    *num = 0;
    *gen = 0;
  }
}

/* lot 389: a PDF name is a run of regular characters, so a key such as
   /Length ends only on whitespace, a delimiter or the end of the
   buffer. The two scans below used the bare find, and '/Length 8
   /Length1 50' ( the dictionary of a Type1 font stream ) answered the
   value of '/Length1', then rewrote that very key: a corrupt font
   dictionary and a delta of three bytes the fresh xref absorbed in
   silence. The Dart twin always required the blank ( its regex spells
   /\s+/ ), so the two sides disagreed on the very files this helper
   exists for. */
static bool pdfcNameEnds(const std::string &s, size_t e) {
  if (e >= s.size()) return true;
  const uint8_t c = (uint8_t)s[e];
  if (pdfcIsWs(c)) return true;
  switch (c) {
    case '(': case ')': case '<': case '>': case '[': case ']':
    case '{': case '}': case '/': case '%':
      return true;
    default:
      return false;
  }
}

/* lot 404: the very boundary of pdfcNameEnds, read inside ONE buffer
   bound [..to): the /Length and /Type scans of the walk look at a
   WINDOW of the document in place, they no longer pay a substr of up to
   8 KiB per stream ( twice over: the regions pass and the walk ). The
   token must END inside the window: a name that straddles [to] belongs
   to the next segment, not to this header. */
static bool pdfcNameEndsIn(const std::string &s, size_t to, size_t e) {
  if (e >= to || e >= s.size()) return true;
  const uint8_t c = (uint8_t)s[e];
  if (pdfcIsWs(c)) return true;
  switch (c) {
    case '(': case ')': case '<': case '>': case '[': case ']':
    case '{': case '}': case '/': case '%':
      return true;
    default:
      return false;
  }
}

struct PdfcLen {
  bool found;
  /* lot 382: the value is a byte count, size_t keeps it exact on a
     64-bit /Length ( long is 32 bits on Windows ) */
  size_t value;
  int digits;
};

/* The LAST direct /Length of the object header [from, to) of [raw]; an
   indirect /Length ( N G R ) is excluded.
   lot 404: the scan reads the WINDOW of the header in place ( the same
   rules as the former pdfcLastDirectLength, which took a std::string
   copy of up to 8 KiB per stream, twice: the regions pass and the
   walk ). */
PdfcLen pdfcLastDirectLengthIn(const std::string &raw, size_t from,
                               size_t to, size_t maxVal) {
  PdfcLen lm;
  lm.found = false;
  lm.value = 0;
  lm.digits = 0;
  if (to > raw.size()) to = raw.size();
  size_t p = from;
  while (p < to) {
    const size_t hit = raw.find("/Length", p);
    if (hit == std::string::npos || hit + 7 > to) break;
    /* lot 389: '/Length1', '/Length2' and '/Length3' are the keys of a
       Type1 font stream, not a /Length of 1, 2 or 3 */
    if (!pdfcNameEndsIn(raw, to, hit + 7)) {
      p = hit + 7;
      continue;
    }
    size_t q = hit + 7;
    while (q < to && pdfcIsWs((uint8_t)raw[q])) q++;
    size_t de = q;
    while (q < to && pdfcIsDig((uint8_t)raw[q])) q++;
    if (q == de) {
      p = hit + 7;
      continue;
    }
    long long v64 = pdfcAtollRange(raw, de, q - de);
    /* lot 379: a /Length past the window cannot point inside it.
       lot 382: the window is the OBJECT HEADER of a few hundred bytes
       while the value counts the stream CONTENT, so the bound is the
       room left in the FILE after the stream EOL [maxVal]. Clamping to
       the window size squeezed every real /Length down to the header
       size, pdfcAtEndstream never landed and the C++ walked the
       endstream search where the Dart twin used the exact length. */
    if (v64 < 0) v64 = 0;
    if ((unsigned long long)v64 > (unsigned long long)maxVal)
      v64 = (long long)maxVal;
    size_t val = (size_t)v64;
    size_t r = q;
    while (r < to && pdfcIsWs((uint8_t)raw[r])) r++;
    size_t d2 = r;
    while (r < to && pdfcIsDig((uint8_t)raw[r])) r++;
    if (r > d2) {
      size_t r2 = r;
      while (r2 < to && pdfcIsWs((uint8_t)raw[r2])) r2++;
      if (r2 < to && (raw[r2] == 'R' || raw[r2] == 'r')) {
        p = q; /* indirect reference: not a length */
        continue;
      }
    }
    lm.found = true;
    lm.value = val;
    lm.digits = (int)(q - de);
    p = q;
  }
  return lm;
}

/* lot 404: the /Metadata stream of an /EncryptMetadata false file is
   named by the PAIR /Type /Metadata of its own object header, never by
   the bare substring '/Metadata'. The window test of the lots 367-382
   also matched '/Producer (/Metadata de test)' ( or any dictionary that
   spells the word ), copied a stream that WAS encrypted verbatim and
   declared the whole pass clear: the reader opens the copy and draws
   garbage, with no refusal to fall back on. */
static bool pdfcHeaderIsMetadata(const std::string &raw, size_t from,
                                 size_t to) {
  if (to > raw.size()) to = raw.size();
  size_t p = from;
  while (p < to) {
    const size_t hit = raw.find("/Type", p);
    if (hit == std::string::npos || hit + 5 > to) return false;
    if (pdfcNameEndsIn(raw, to, hit + 5)) {
      size_t q = hit + 5;
      while (q < to && pdfcIsWs((uint8_t)raw[q])) q++;
      if (q + 9 <= to && raw.compare(q, 9, "/Metadata") == 0 &&
          pdfcNameEndsIn(raw, to, q + 9))
        return true;
    }
    p = hit + 5;
  }
  return false;
}

/* lot 407: an INDIRECT /Length ( '/Length 12 0 R' ) is legal, and the
   walk used to veto the WHOLE file on it ( no direct /Length in the
   header meant allClear = false, the reader fell back on the password ).
   Real producers write it, and the value is two steps away: this helper
   reads the LAST reference of the window, [refStart] and [refEnd] being
   the exact bytes of the target token ( '12 0 R' ). */
static bool pdfcIndirectRefIn(const std::string &raw, size_t from, size_t to,
                              size_t *refStart, size_t *refEnd, long long *num,
                              long long *gen) {
  size_t p = from;
  bool found = false;
  while (p < to) {
    const size_t hit = raw.find("/Length", p);
    if (hit == std::string::npos || hit + 7 > to) break;
    if (pdfcNameEndsIn(raw, to, hit + 7)) {
      size_t q = hit + 7;
      while (q < to && pdfcIsWs((uint8_t)raw[q])) q++;
      const size_t d1 = q;
      while (q < to && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d1) {
        size_t r = q;
        while (r < to && pdfcIsWs((uint8_t)raw[r])) r++;
        const size_t d2 = r;
        while (r < to && pdfcIsDig((uint8_t)raw[r])) r++;
        if (r > d2) {
          size_t r3 = r;
          while (r3 < to && pdfcIsWs((uint8_t)raw[r3])) r3++;
          if (r3 < to && (raw[r3] == 'R' || raw[r3] == 'r')) {
            found = true;
            *refStart = d1;
            *refEnd = r3 + 1;
            *num = pdfcAtollRange(raw, d1, q - d1);
            *gen = pdfcAtollRange(raw, d2, r - d2);
          }
        }
      }
    }
    p = hit + 7;
  }
  return found;
}

/* The integer of the object [num] [gen] ( '/Length 12 0 R' ->
   '12 0 obj 96 endobj' ). The LAST header wins, like the fresh table
   ( an incremental update may override the length ). */
static bool pdfcIndirectLengthValue(const std::string &raw, long long num,
                                    long long gen, size_t *out) {
  if (num < 0) return false;
  size_t p = 0;
  bool found = false;
  size_t value = 0;
  while (true) {
    const size_t i = raw.find("obj", p);
    if (i == std::string::npos) break;
    p = i + 3;
    PdfcObjHeader h;
    if (!pdfcMatchObjHeader(raw, i, raw.size(), &h)) continue;
    if (h.num != num || h.gen != gen) continue;
    size_t q = i + 3;
    while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
    const size_t de = q;
    while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
    if (q == de) continue;
    const long long v = pdfcAtollRange(raw, de, q - de);
    if (v < 0) continue;
    found = true;
    value = (size_t)v;
  }
  if (!found) return false;
  *out = value;
  return true;
}

/* lot 372: the position of the LAST direct /Length of [win] ( the
   same rule pdfcLastDirectLength applies to the value ), npos when
   none. The rewrite of the decrypted stream must hit THIS entry,
   not the first one of the window. */
static size_t pdfcLastDirectLengthPos(const std::string &win, int *digits) {
  size_t best = std::string::npos;
  size_t p = 0;
  while (true) {
    size_t k = win.find("/Length", p);
    if (k == std::string::npos) break;
    /* lot 389: the same name boundary as pdfcLastDirectLength, the
       rewrite must hit the entry the value came from */
    if (!pdfcNameEnds(win, k + 7)) {
      p = k + 7;
      continue;
    }
    size_t q = k + 7;
    while (q < win.size() && pdfcIsWs((uint8_t)win[q])) q++;
    size_t de = q;
    while (q < win.size() && pdfcIsDig((uint8_t)win[q])) q++;
    if (q == de) {
      p = k + 7;
      continue;
    }
    size_t r = q;
    while (r < win.size() && pdfcIsWs((uint8_t)win[r])) r++;
    size_t d2 = r;
    while (r < win.size() && pdfcIsDig((uint8_t)win[r])) r++;
    if (r > d2) {
      size_t r2 = r;
      while (r2 < win.size() && pdfcIsWs((uint8_t)win[r2])) r2++;
      if (r2 < win.size() && (win[r2] == 'R' || win[r2] == 'r')) {
        p = q; /* indirect reference: not a length */
        continue;
      }
    }
    best = k;
    if (digits) *digits = (int)(q - de);
    p = q;
  }
  return best;
}

/* lot 372: the end of the literal string opening at [q] ( a '(' ):
   a backslash escapes the next byte, parentheses nest. The naive
   find(')') truncated an escaped '\)' of the /ID. */
static size_t pdfcLitStringEnd(const std::string &s, size_t q) {
  int depth = 1;
  size_t i = q + 1;
  while (i < s.size()) {
    uint8_t c = (uint8_t)s[i];
    if (c == 92) {
      i += 2;
      continue;
    }
    if (c == 40) {
      depth++;
    } else if (c == 41) {
      depth--;
      if (depth == 0) return i;
    }
    i++;
  }
  return std::string::npos;
}

/* Blanks the /Encrypt entries of one NON-STREAM segment [from,to[ of
   [raw], same width, and APPENDS it to [dst]: the trailer carries the
   entries, a decrypted stream content is never touched even when it
   spells '/Encrypt 9 0 R'.
   lot 391: this function used to take a std::string BY VALUE and return
   another one, and every caller handed it a substr: three copies of the
   segment per call, and on a veto path ( the stream that runs to the end
   of the file ) three copies of the WHOLE REST of the document, twice
   over while the append grew the output. The walk now writes its
   segments straight into the output, no temporary survives the call.
   The rules of the token are unchanged: an indirect reference
   '/Encrypt N G R', an inline dictionary with BALANCED angle brackets
   ( lot 372: /CF << /StdCF << ... >> ... >> , the first ">>" truncated
   the blanking and left a fragment of the dictionary alive ), anything
   else copied verbatim. */
void pdfcBlankEncryptInto(const std::string &raw, size_t from, size_t to,
                          std::string &dst) {
  size_t p = from;
  while (p < to) {
    size_t hit = raw.find("/Encrypt", p);
    /* the keyword must lie ENTIRELY inside the segment: a token that
       straddles its end belongs to the next one ( the old code could not
       see it either, its search was bounded by the segment ) */
    if (hit == std::string::npos || hit + 8 > to) break;
    size_t q = hit + 8;
    while (q < to && pdfcIsWs((uint8_t)raw[q])) q++;
    size_t d = q;
    while (q < to && pdfcIsDig((uint8_t)raw[q])) q++;
    size_t end = 0;
    bool hitRef = false;
    if (q > d) {
      size_t r = q;
      while (r < to && pdfcIsWs((uint8_t)raw[r])) r++;
      size_t d2 = r;
      while (r < to && pdfcIsDig((uint8_t)raw[r])) r++;
      if (r > d2) {
        size_t r2 = r;
        while (r2 < to && pdfcIsWs((uint8_t)raw[r2])) r2++;
        if (r2 < to && raw[r2] == 'R') {
          end = r2 + 1;
          hitRef = true;
        }
      }
    }
    if (!hitRef) {
      size_t r = hit + 8;
      while (r < to && pdfcIsWs((uint8_t)raw[r])) r++;
      if (r + 1 < to && raw[r] == '<' && raw[r + 1] == '<') {
        int depth = 0;
        size_t j = r;
        bool closed = false;
        while (j + 1 < to) {
          if (raw[j] == '<' && raw[j + 1] == '<') {
            depth++;
            j += 2;
          } else if (raw[j] == '>' && raw[j + 1] == '>') {
            depth--;
            j += 2;
            if (depth == 0) {
              closed = true;
              break;
            }
          } else {
            j++;
          }
        }
        if (closed) {
          end = j;
          hitRef = true;
        }
      }
    }
    if (hitRef) {
      if (hit > p) dst.append(raw, p, hit - p);
      dst.append(end - hit, ' ');
      p = end;
    } else {
      /* nothing to blank here: the bytes run through, keyword included */
      dst.append(raw, p, hit + 8 - p);
      p = hit + 8;
    }
  }
  if (to > p) dst.append(raw, p, to - p);
}

bool pdfcSchemeAes(int scheme) {
  return scheme == 3 || scheme == 4 || scheme == 5;
}
bool pdfcSchemeRc4(int scheme) { return scheme == 1 || scheme == 2; }
/* lot 382: /V 6 /R 7 /CFM /AESV4 ( ISO/TS 32003 ): AES-256-GCM. The
   password algorithms are the R6 ones, the file key is the object key
   like an AESV3 file, a stream carries a 12 byte IV at its head and a
   16 byte tag at its end, no padding and no per-object derivation. */
bool pdfcSchemeGcm(int scheme) { return scheme == 8; }

/* The object key of algorithm 3.1: an AESV3 ( R5/R6 ) file answers its
   FILE KEY untouched, V4 AESV2 and the RC4 filters hash MD5 of the file
   key, the object number and the generation number, AESV2 appending the
   four byte salt 'sAlT' ( 73 41 6C 54 ), and keep min( n + 5, 16 ) bytes.
   lot 381: the lots 367-380 hashed SHA-256( fk || obj || gen ) for V5
   and forgot the salt for AESV2, so no stream of a real file decrypted
   with the key its producer used: the reader fell back on the raw file
   key, which IS the V5 object key, the 'PXC v2' trap was this bug. */
void pdfcObjectKey(int scheme, int lengthBytes, const uint8_t *fk,
                   size_t fkLen, long long obj, long long gen, uint8_t *out,
                   size_t *outLen) {
  /* lot 382: an AES-GCM ( V6/R7 ) file answers its file key like an
     AESV3 one, the crypt filter derives no per-object key */
  if (scheme == 4 || scheme == 5 || scheme == 8) {
    size_t n = fkLen > 32 ? 32 : fkLen;
    memcpy(out, fk, n);
    *outLen = n;
    return;
  }
  std::vector<uint8_t> in(fk, fk + fkLen);
  in.push_back((uint8_t)(obj & 0xFF));
  in.push_back((uint8_t)((obj >> 8) & 0xFF));
  in.push_back((uint8_t)((obj >> 16) & 0xFF));
  in.push_back((uint8_t)(gen & 0xFF));
  in.push_back((uint8_t)((gen >> 8) & 0xFF));
  if (scheme == 3) {
    /* the sAlT of an AESV2 crypt filter, the RC4 filters never carry it */
    in.push_back(0x73);
    in.push_back(0x41);
    in.push_back(0x6C);
    in.push_back(0x54);
  }
  uint8_t h[16];
  md5(in.data(), in.size(), h);
  /* lot 382: the sum is computed in 64 bits, an int overflow is UB and
     a /Length of INT_MAX wrapped the clamp */
  long long keepL = (long long)lengthBytes + 5;
  if (keepL > 16) keepL = 16;
  if (keepL < 1) keepL = 1;
  int keep = (int)keepL;
  memcpy(out, h, (size_t)keep);
  pdfcZero(h, sizeof h);
  *outLen = (size_t)keep;
  if (!in.empty()) pdfcZero(in.data(), in.size());
}

/* 1 = decrypted into [out], 0 = the bytes do not fit ( too short, not
   a block multiple, invalid PKCS#7 padding ). */
int pdfcDecryptStream(int scheme, const uint8_t *key, size_t keyLen,
                      const uint8_t *raw, size_t n,
                      std::vector<uint8_t> &out,
                      GhashCache *gcmTable = nullptr) {
  if (pdfcSchemeGcm(scheme)) {
    /* lot 382: IV 12 bytes || ciphertext || tag 16, no padding, and the
       tag is the only proof the key is the right one */
    if (keyLen != 32 || n < 28) return 0;
    AesKey ak;
    if (!aesExpand(ak, key, 256)) return 0;
    /* lot 469: the caller's cache answers the table of the key, a caller
       without one pays the build and wipes it */
    const GhashTable *gt =
        gcmTable == nullptr ? nullptr : &ghashTableOf(*gcmTable, ak);
    std::vector<uint8_t> d(n - 28);
    int ok = d.empty() ? 1 : 0;
    if (!d.empty()) {
      ok = gt != nullptr ? aesGcmDecrypt(ak, *gt, raw, raw + 12, d.size(),
                                          raw + n - 16, d.data())
                         : aesGcmDecryptOnce(ak, raw, raw + 12, d.size(),
                                             raw + n - 16, d.data());
    } else {
      /* an empty content still carries a tag over nothing */
      uint8_t none[1] = {0};
      ok = gt != nullptr ? aesGcmDecrypt(ak, *gt, raw, none, 0, raw + n - 16, none)
                         : aesGcmDecryptOnce(ak, raw, none, 0, raw + n - 16, none);
    }
    pdfcZero(&ak, sizeof ak);
    if (!ok) {
      if (!d.empty()) pdfcZero(d.data(), d.size());
      return 0;
    }
    out.assign(d.begin(), d.end());
    if (!d.empty()) pdfcZero(d.data(), d.size());
    return 1;
  }
  if (pdfcSchemeAes(scheme)) {
    if (n < 32 || (n - 16) % 16 != 0) return 0;
    AesKey ak;
    if (!aesExpand(ak, key, (int)keyLen * 8)) return 0;
    std::vector<uint8_t> d(n - 16);
    /* lot 389: the four refusals below used to return between the
       expansion and the wipes, leaving the round keys and the
       half-unpadded plaintext on the heap of the caller ( malloc'd
       through the vector, never scrubbed ). One exit, one wipe. */
    bool ok = aesCbc(ak, raw, raw + 16, n - 16, d.data(), false) == 0;
    const size_t dn = d.size();
    if (ok) ok = dn != 0 && dn % 16 == 0;
    if (ok) {
      const uint8_t pad = d[dn - 1];
      ok = pad >= 1 && pad <= 16;
      if (ok) {
        for (size_t i = dn - pad; i < dn; i++)
          if (d[i] != pad) {
            ok = false;
            break;
          }
      }
      if (ok) out.assign(d.begin(), d.begin() + (dn - pad));
    }
    if (!d.empty()) pdfcZero(d.data(), d.size());
    pdfcZero(&ak, sizeof ak);
    return ok ? 1 : 0;
  }
  if (pdfcSchemeRc4(scheme)) {
    /* lot 390: the standard handler keys hold 5 to 16 bytes ( algorithm
       3.1 keeps min( n + 5, 16 ) of a 5..16 byte file key ); a shorter or
       longer key only comes from a malformed call, and rc4Crypt would run
       it against the whole stream */
    if (keyLen < 5 || keyLen > 16) return 0;
    out.resize(n);
    rc4Crypt(key, keyLen, raw, n, out.data());
    return 1;
  }
  return 0;
}

/* One stream with the object key of algorithm 3.1. lot 381: the raw
   file key fallback of the lots 367-380 is gone, the object key of an
   AESV3 file IS the file key, the second attempt would have decrypted
   with the very same bytes. */
int pdfcDecryptAuto(int scheme, int lengthBytes, const uint8_t *fk,
                    size_t fkLen, long long obj, long long gen,
                    const uint8_t *raw, size_t n,
                    std::vector<uint8_t> &out,
                    GhashCache *gcmTable = nullptr) {
  uint8_t key[32];
  size_t keyLen = 0;
  pdfcObjectKey(scheme, lengthBytes, fk, fkLen, obj, gen, key, &keyLen);
  int ok = pdfcDecryptStream(scheme, key, keyLen, raw, n, out, gcmTable);
  pdfcZero(key, sizeof key);
  return ok;
}

/* ---------------------------------------------------------------- */
/*  Lot 409: the inflate and the /ObjStm reader of the pass.           */
/*  A compressed object lives inside an object stream: the fresh       */
/*  table has to name the stream and the index of the object, and the  */
/*  walk only knows them once the /ObjStm decodes, which is Flate.     */
/* ---------------------------------------------------------------- */

/* A little endian bit reader over a deflate stream ( the format packs
   its codes starting at the low bit of each byte ). */
struct PdfcBits {
  const uint8_t *p;
  size_t n;
  size_t pos;
  uint32_t buf;
  int cnt;
  bool bad;
};

/* The low [need] bits of the stream, LSB first. [bad] says the input
   ran out: the caller then refuses the whole inflate ( a truncated
   stream must never answer half a document ). */
static uint32_t pdfcTake(PdfcBits &b, int need) {
  while (b.cnt < need) {
    if (b.pos >= b.n) {
      b.bad = true;
      return 0;
    }
    b.buf |= (uint32_t)b.p[b.pos++] << b.cnt;
    b.cnt += 8;
  }
  const uint32_t v = b.buf & ((1u << need) - 1u);
  b.buf >>= need;
  b.cnt -= need;
  return v;
}

/* The canonical Huffman table of one block: how many codes of each
   length, then the symbols in code order ( RFC 1951 3.2.2 ). */
struct PdfcHuffman {
  uint16_t count[16];
  uint16_t sym[288];
};

static bool pdfcHuffmanBuild(PdfcHuffman &h, const uint8_t *len, int n) {
  for (int i = 0; i < 16; i++) h.count[i] = 0;
  for (int i = 0; i < n; i++) {
    /* a length of 16 or more is not a deflate code, and the count
       array has sixteen entries: refuse before it writes outside */
    if (len[i] > 15) return false;
    h.count[len[i]]++;
  }
  if (h.count[0] == n) return true; /* no code at all ( empty table ) */
  int left = 1;
  for (int i = 1; i < 16; i++) {
    left <<= 1;
    left -= (int)h.count[i];
    if (left < 0) return false; /* over subscribed, the stream lies */
  }
  uint16_t offs[16];
  offs[1] = 0;
  for (int i = 1; i < 15; i++) {
    offs[i + 1] = (uint16_t)(offs[i] + h.count[i]);
  }
  for (int i = 0; i < n; i++) {
    if (len[i] != 0) h.sym[offs[len[i]]++] = (uint16_t)i;
  }
  return true;
}

/* The symbol [b] reads with the table [h], -1 when no code of the
   table matches ( a corrupt block ). */
static int pdfcHuffmanDecode(PdfcBits &b, const PdfcHuffman &h) {
  int code = 0;
  int first = 0;
  int index = 0;
  for (int len = 1; len < 16; len++) {
    code |= (int)pdfcTake(b, 1);
    if (b.bad) return -1;
    const int count = (int)h.count[len];
    if (code - first < count) return (int)h.sym[index + (code - first)];
    index += count;
    first = (first + count) << 1;
    code <<= 1;
  }
  return -1;
}

/* the length and distance codes of RFC 1951 3.2.5 */
static const uint16_t pdfcLenBase[29] = {
    3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51,
    59, 67, 83, 99, 115, 131, 163, 195, 227, 258};
static const uint8_t pdfcLenExtra[29] = {0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1,
                                         1, 2, 2, 2, 2, 3, 3, 3, 3, 4,
                                         4, 4, 4, 5, 5, 5, 5, 0};
static const uint16_t pdfcDistBase[30] = {
    1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385,
    513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385,
    24577};
static const uint8_t pdfcDistExtra[30] = {0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4,
                                          4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9,
                                          10, 10, 11, 11, 12, 12, 13, 13};

/* the lengths of the fixed Huffman block, RFC 1951 3.2.6 */
static void pdfcFixedLengths(uint8_t *lens) {
  int i = 0;
  for (; i < 144; i++) lens[i] = 8;
  for (; i < 256; i++) lens[i] = 9;
  for (; i < 280; i++) lens[i] = 7;
  for (; i < 288; i++) lens[i] = 8;
  for (i = 0; i < 30; i++) lens[i + 288] = 5;
}

/* The clear bytes of a raw deflate stream ( RFC 1951: stored, fixed and
   dynamic blocks, the 32 KiB sliding window ). [cap] bounds the output:
   a stream that inflates past it is refused, not truncated. Answers
   false on anything it cannot read exactly, the caller vetoes. */
static bool pdfcInflateRaw(const uint8_t *in, size_t n, std::string &out,
                           size_t cap) {
  out.clear();
  PdfcBits b;
  b.p = in;
  b.n = n;
  b.pos = 0;
  b.buf = 0;
  b.cnt = 0;
  b.bad = false;
  int last = 0;
  while (!last) {
    last = (int)pdfcTake(b, 1);
    const int type = (int)pdfcTake(b, 2);
    if (b.bad) return false;
    if (type == 0) {
      /* stored: the rest of the current byte is skipped, then the
         length, its complement, and the bytes as they lie */
      b.buf = 0;
      b.cnt = 0;
      if (b.pos + 4 > b.n) return false;
      const unsigned blen =
          (unsigned)b.p[b.pos] | ((unsigned)b.p[b.pos + 1] << 8);
      const unsigned blen2 =
          (unsigned)b.p[b.pos + 2] | ((unsigned)b.p[b.pos + 3] << 8);
      b.pos += 4;
      if ((blen ^ 0xFFFFu) != blen2) return false;
      if (b.pos + blen > b.n) return false;
      if (out.size() + blen > cap) return false;
      out.append((const char *)b.p + b.pos, blen);
      b.pos += blen;
      continue;
    }
    if (type == 3) return false; /* reserved, a stream that lies */
    PdfcHuffman lit;
    PdfcHuffman dist;
    uint8_t lens[320];
    if (type == 1) {
      pdfcFixedLengths(lens);
      if (!pdfcHuffmanBuild(lit, lens, 288)) return false;
      if (!pdfcHuffmanBuild(dist, lens + 288, 30)) return false;
    } else {
      const int nlen = (int)pdfcTake(b, 5) + 257;
      const int ndist = (int)pdfcTake(b, 5) + 1;
      const int ncode = (int)pdfcTake(b, 4) + 4;
      if (b.bad) return false;
      if (nlen > 286 || ndist > 30) return false;
      static const uint8_t order[19] = {16, 17, 18, 0, 8,  7, 9,  6, 10, 5,
                                        11, 4,  12, 3, 13, 2, 14, 1, 15};
      uint8_t clen[19];
      for (int i = 0; i < 19; i++) clen[i] = 0;
      for (int i = 0; i < ncode; i++) clen[order[i]] = (uint8_t)pdfcTake(b, 3);
      if (b.bad) return false;
      PdfcHuffman ch;
      if (!pdfcHuffmanBuild(ch, clen, 19)) return false;
      int i = 0;
      const int total = nlen + ndist;
      while (i < total) {
        const int sym = pdfcHuffmanDecode(b, ch);
        if (sym < 0) return false;
        if (sym < 16) {
          lens[i++] = (uint8_t)sym;
          continue;
        }
        int rep = 0;
        uint8_t val = 0;
        if (sym == 16) {
          if (i == 0) return false; /* nothing to repeat */
          val = lens[i - 1];
          rep = 3 + (int)pdfcTake(b, 2);
        } else if (sym == 17) {
          rep = 3 + (int)pdfcTake(b, 3);
        } else {
          rep = 11 + (int)pdfcTake(b, 7);
        }
        if (b.bad) return false;
        if (i + rep > total) return false;
        while (rep-- > 0) lens[i++] = val;
      }
      if (lens[256] == 0) return false; /* no end of block code */
      if (!pdfcHuffmanBuild(lit, lens, nlen)) return false;
      if (!pdfcHuffmanBuild(dist, lens + nlen, ndist)) return false;
    }
    /* the symbols of the block: literal bytes, then a match of
       [length] bytes taken [d] bytes back in the output itself */
    while (true) {
      const int sym = pdfcHuffmanDecode(b, lit);
      if (sym < 0) return false;
      if (sym < 256) {
        if (out.size() + 1 > cap) return false;
        out.push_back((char)(unsigned char)sym);
        continue;
      }
      if (sym == 256) break;
      const int li = sym - 257;
      if (li >= 29) return false;
      int len = (int)pdfcLenBase[li];
      const int lex = (int)pdfcLenExtra[li];
      if (lex != 0) len += (int)pdfcTake(b, lex);
      const int ds = pdfcHuffmanDecode(b, dist);
      if (ds < 0 || ds >= 30) return false;
      int d = (int)pdfcDistBase[ds];
      const int dex = (int)pdfcDistExtra[ds];
      if (dex != 0) d += (int)pdfcTake(b, dex);
      if (b.bad) return false;
      if ((size_t)d > out.size()) return false; /* before the start */
      if (out.size() + (size_t)len > cap) return false;
      for (int k = 0; k < len; k++) {
        /* the byte is copied OUT of the buffer first: push_back of a
           reference into the very string may reallocate it */
        const char ch = out[out.size() - (size_t)d];
        out.push_back(ch);
      }
    }
  }
  if (b.bad) return false;
  return true;
}

/* A /FlateDecode stream of a PDF is the zlib data format ( RFC 1950 ):
   two header bytes, the deflate blocks, then the Adler-32 of the clear
   bytes. Some producers write the raw deflate instead: the header is
   recognised and skipped when it is there. The checksum is NOT
   verified: a wrong Adler costs nothing here, the pass vetoes on what
   it cannot decode, never on the honesty of a checksum. */
static bool pdfcInflate(const uint8_t *in, size_t n, std::string &out,
                        size_t cap) {
  size_t start = 0;
  if (n >= 2) {
    const unsigned b0 = in[0];
    const unsigned b1 = in[1];
    if ((b0 & 0x0Fu) == 8u && (((b0 << 8) | b1) % 31u) == 0u) start = 2;
  }
  return pdfcInflateRaw(in + start, n - start, out, cap);
}

/* The position of the whole name [key] in [s] ( '/N' must not match
   '/Name' ), or npos. */
static size_t pdfcWholeName(const std::string &s, const std::string &key) {
  size_t p = 0;
  while ((p = s.find(key, p)) != std::string::npos) {
    if (pdfcNameEndsIn(s, s.size(), p + key.size())) return p;
    p += key.size();
  }
  return std::string::npos;
}

/* The value of the LAST direct integer after [key] in [s] ( a decoy may
   come first, like every other scan of this file ). */
static bool pdfcLastIntAfter(const std::string &s, const std::string &key,
                             long long &out) {
  bool found = false;
  size_t p = 0;
  while (p < s.size()) {
    const size_t hit = s.find(key, p);
    if (hit == std::string::npos) break;
    p = hit + key.size();
    if (!pdfcNameEndsIn(s, s.size(), p)) continue;
    size_t q = p;
    while (q < s.size() && pdfcIsWs((uint8_t)s[q])) q++;
    const size_t ds = q;
    while (q < s.size() && pdfcIsDig((uint8_t)s[q])) q++;
    if (q == ds) continue;
    out = pdfcAtollRange(s, ds, q - ds);
    found = true;
  }
  return found;
}

/* Is the stream of the header window [w] an /ObjStm? The PAIR of names
   (/Type /ObjStm), never the bare word: a /Producer string that spells
   '/ObjStm' would make the pass read a stream that is not one. */
static bool pdfcHeaderIsObjStm(const std::string &w) {
  size_t p = 0;
  while (p < w.size()) {
    const size_t hit = w.find("/Type", p);
    if (hit == std::string::npos) return false;
    p = hit + 5;
    if (!pdfcNameEndsIn(w, w.size(), p)) continue;
    size_t q = p;
    while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
    if (q < w.size() && w[q] == '/' && q + 7 <= w.size() &&
        w.compare(q, 7, "/ObjStm") == 0 &&
        pdfcNameEndsIn(w, w.size(), q + 7))
      return true;
  }
  return false;
}

/* The filter chain of an /ObjStm: Flate ( [flate] true ) or no filter
   at all ( false ). Anything else, a second filter of the array or a
   /DecodeParms ( a predictor, which the xref streams carry and the
   object streams do not ) is refused: the caller vetoes the pass
   instead of reading garbage as object numbers. */
static bool pdfcObjStmFilter(const std::string &w, bool &flate) {
  flate = false;
  const size_t f = pdfcWholeName(w, "/Filter");
  const bool params = pdfcWholeName(w, "/DecodeParms") != std::string::npos;
  if (f == std::string::npos) return !params;
  if (params) return false;
  size_t q = f + 7;
  while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
  bool bracketed = false;
  if (q < w.size() && w[q] == '[') {
    bracketed = true;
    q++;
    while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
  }
  if (q + 12 > w.size() || w.compare(q, 12, "/FlateDecode") != 0) return false;
  q += 12;
  while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
  if (bracketed) {
    if (q >= w.size() || w[q] != ']') return false;
    q++;
    while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
    if (q < w.size() && w[q] == '/') return false; /* a second filter */
  }
  flate = true;
  return true;
}

/* The objects an /ObjStm carries, added to [comp] as
   number -> ( number of the stream, index in the stream ). The decoded
   data is '/N' pairs 'num offset' up to /First, then the objects; the
   offsets are relative to /First, and the /Crypt layer runs BEFORE
   Flate, so they describe the plaintext layout exactly. Answers false
   on anything it cannot read: the caller vetoes the pass instead of
   writing a table whose row points nowhere. */
static bool pdfcCollectObjStm(
    const std::string &w, long long objNum, const uint8_t *dec,
    size_t decLen, std::map<long long, std::pair<long long, long long>> &comp) {
  bool flate = false;
  if (!pdfcObjStmFilter(w, flate)) return false;
  long long n = 0;
  long long first = 0;
  if (!pdfcLastIntAfter(w, "/N", n)) return false;
  if (!pdfcLastIntAfter(w, "/First", first)) return false;
  if (n < 0 || n > 2000000) return false;
  if (first < 0) return false;
  std::string plain;
  if (flate) {
    /* the decoded objects are smaller than the file: the stream plus a
       megabyte of slack is the bound of one that inflates sanely */
    const size_t cap = decLen + (size_t)(1u << 20);
    if (!pdfcInflate(dec, decLen, plain, cap)) return false;
  } else {
    plain.assign((const char *)dec, decLen);
  }
  if ((size_t)first > plain.size()) return false;
  const size_t head = (size_t)first;
  size_t p = 0;
  for (long long i = 0; i < n; i++) {
    while (p < head && pdfcIsWs((uint8_t)plain[p])) p++;
    const size_t ds = p;
    while (p < head && pdfcIsDig((uint8_t)plain[p])) p++;
    if (p == ds) return false;
    const long long num = pdfcAtollRange(plain, ds, p - ds);
    while (p < head && pdfcIsWs((uint8_t)plain[p])) p++;
    const size_t os = p;
    while (p < head && pdfcIsDig((uint8_t)plain[p])) p++;
    if (p == os) return false;
    const long long off = pdfcAtollRange(plain, os, p - os);
    if (num < 1) return false;
    if (off < 0 || (size_t)off >= plain.size() - head) return false;
    if (comp.find(num) != comp.end()) return false; /* two streams claim it */
    comp[num] = {objNum, i};
  }
  return true;
}

struct PdfcRep {
  size_t a;
  size_t end;
  /* lot 390: long long, like every other offset of the pass ( long is 32
     bits on Windows, so a stream past 2 GiB truncated its delta ) */
  long long delta;
};

/* lot 372: the [from..to[ regions of the stream CONTENTS of [raw]
   ( the same detection the walk runs: a real 'stream' keyword, its
   EOL, then the declared /Length or the next 'endstream' ). The
   structural scans ( /ObjStm, /Encrypt, /Root, /Size, /Info, /ID,
   /XRefStm, startxref ) must skip them: a binary stream can spell
   any of those words by chance. */
static void pdfcStreamRegions(
    const std::string &raw, std::vector<std::pair<size_t, size_t>> &regs) {
  size_t pos = 0;
  while (true) {
    size_t k = raw.find("stream", pos);
    if (k == std::string::npos) break;
    if (!pdfcOpensStream(raw, k)) {
      pos = k + 6;
      continue;
    }
    size_t a = k + 6;
    bool hadEol = false;
    if (a < raw.size() && raw[a] == 13) {
      a++;
      hadEol = true;
    }
    if (a < raw.size() && raw[a] == 10) {
      a++;
      hadEol = true;
    }
    if (!hadEol) {
      pos = k + 6;
      continue;
    }
    size_t ws = pdfcObjectStart(raw, k);
    /* lot 404: the header is read IN PLACE, no substr per stream */
    PdfcLen lm = pdfcLastDirectLengthIn(raw, ws, k, raw.size() - a);
    /* lot 407: an indirect /Length is resolved here too ( the value of the
       object it names ), a binary stream must not make the region scan
       read its own 'endstream' bytes */
    if (!lm.found) {
      long long rn = 0, rg = 0;
      size_t rs = 0, re = 0;
      if (pdfcIndirectRefIn(raw, ws, k, &rs, &re, &rn, &rg)) {
        size_t v = 0;
        if (pdfcIndirectLengthValue(raw, rn, rg, &v) && v <= raw.size() - a) {
          lm.found = true;
          lm.value = v;
          lm.digits = 0;
        }
      }
    }
    size_t contentEnd;
    if (lm.found) {
      /* lot 382: lm.value is bounded by raw.size() - a, the sum cannot
         wrap ( the old long was 32 bits on Windows ) */
      size_t cand = a + lm.value;
      if (cand <= raw.size() && pdfcAtEndstream(raw, cand)) {
        contentEnd = cand;
      } else {
        size_t w = raw.find("endstream", a);
        if (w == std::string::npos) {
          /* lot 389: without its endstream the stream runs to the end of
             the file; registering it keeps the structural scans out of
             the binary that follows instead of leaving them free */
          regs.push_back({a, raw.size()});
          break;
        }
        contentEnd = w;
      }
    } else {
      size_t w = raw.find("endstream", a);
      if (w == std::string::npos) {
        regs.push_back({a, raw.size()});
        break;
      }
      contentEnd = w;
    }
    regs.push_back({a, contentEnd});
    pos = contentEnd;
  }
}

/* lot 404: is [i] inside one of the stream content regions? The regions
   come out of pdfcStreamRegions sorted and disjoint, so a binary search
   answers where the old linear walk compared every region of the file.
   The structural scans ( /ObjStm, /Encrypt, /Root, /Size, /Info, /ID,
   /XRefStm, startxref ) called it once per occurrence and the fresh
   table once per object header: on a 100 000 object file with 50 000
   streams that was billions of comparisons, all of them for nothing. */
static bool pdfcInRegions(
    size_t i, const std::vector<std::pair<size_t, size_t>> &regs) {
  size_t lo = 0;
  size_t hi = regs.size();
  while (lo < hi) {
    const size_t mid = lo + (hi - lo) / 2;
    if (regs[mid].second <= i) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo < regs.size() && i >= regs[lo].first;
}

/* The next [needle] at or after [from] that lies OUTSIDE the stream
   regions ( lot 372 ). */
static size_t pdfcFindOutside(
    const std::string &raw, const std::string &needle, size_t from,
    const std::vector<std::pair<size_t, size_t>> &regs) {
  size_t p = from;
  while (true) {
    size_t k = raw.find(needle, p);
    if (k == std::string::npos) return k;
    /* lot 404: binary search over the sorted regions */
    if (!pdfcInRegions(k, regs)) return k;
    p = k + needle.size();
  }
}

/* lot 409: the trailer keys of the last revision, read once for the two
   emitters of the pass ( the classic table and the xref stream that
   carries the compressed objects ). Every structural scan skips the
   stream contents [regs]: a binary stream can spell '/Root' by chance. */
struct PdfcTrailerKeys {
  std::string root;
  std::string size;
  std::string info;
  std::string id;
  std::string prev;
  std::string xrefStm;
};

static bool pdfcTrailerKeys(const std::string &raw,
                            const std::vector<std::pair<size_t, size_t>> &regs,
                            PdfcTrailerKeys &k) {
  auto scanRef = [&](const std::string &needle, std::string &outVal) {
    size_t p = 0;
    bool found = false;
    while ((p = pdfcFindOutside(raw, needle, p, regs)) != std::string::npos) {
      size_t q = p + needle.size();
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      size_t d1 = q;
      while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d1) {
        size_t r = q;
        while (r < raw.size() && pdfcIsWs((uint8_t)raw[r])) r++;
        size_t d2 = r;
        while (r < raw.size() && pdfcIsDig((uint8_t)raw[r])) r++;
        if (r > d2) {
          size_t r2 = r;
          while (r2 < raw.size() && pdfcIsWs((uint8_t)raw[r2])) r2++;
          if (r2 < raw.size() && raw[r2] == 'R') {
            outVal = raw.substr(d1, r2 + 1 - d1);
            found = true;
          }
        }
      }
      p = q > p ? q : p + needle.size();
    }
    return found;
  };
  auto scanNum = [&](const std::string &needle, std::string &outVal) {
    size_t p = 0;
    bool found = false;
    while ((p = pdfcFindOutside(raw, needle, p, regs)) != std::string::npos) {
      size_t q = p + needle.size();
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      size_t d = q;
      while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d) {
        outVal = raw.substr(d, q - d);
        found = true;
      }
      p = q > p ? q : p + needle.size();
    }
    return found;
  };
  scanRef("/Root", k.root);
  scanNum("/Size", k.size);
  scanRef("/Info", k.info);
  scanNum("startxref", k.prev);
  scanNum("/XRefStm", k.xrefStm);
  {
    size_t p = 0;
    while ((p = pdfcFindOutside(raw, "/ID", p, regs)) != std::string::npos) {
      size_t q = p + 3;
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      /* lot 368: the /ID rides as hex strings [<..> <..>] or as
         literal strings (..)(..); lot 372: a literal string parses
         its escapes and nesting, a bare find(')') truncated an
         escaped '\\)' */
      if (q < raw.size() && (raw[q] == '[' || raw[q] == '(')) {
        char open = raw[q];
        size_t c1 =
            open == '[' ? raw.find(']', q + 1) : pdfcLitStringEnd(raw, q);
        if (c1 != std::string::npos) {
          size_t r = c1 + 1;
          while (r < raw.size() && pdfcIsWs((uint8_t)raw[r])) r++;
          if (r < raw.size() && raw[r] == open) {
            size_t c2 =
                open == '[' ? raw.find(']', r + 1) : pdfcLitStringEnd(raw, r);
            if (c2 != std::string::npos) k.id = raw.substr(q, c2 + 1 - q);
          }
        }
      }
      p += 3;
    }
  }
  return !k.root.empty() && !k.size.empty();
}

/* lot 409: what both emitters of the pass need from the document: the
   real /Size, the objects the scan found ( with their offset and their
   generation ) and the cumulative deltas of the replacements. Read
   once, shared by the classic table and the xref stream. */
struct PdfcTablePlan {
  long long size;
  std::map<long long, std::pair<size_t, long long>> objOld;
  std::vector<size_t> repStarts;
  std::vector<long long> repCum;
  /* lot 391: the sum of the deltas of the streams that begin before
     [x], by bisection over the sorted starts of the walk */
  long long deltaBefore(size_t x) const {
    const size_t i = (size_t)(std::lower_bound(repStarts.begin(),
                                               repStarts.end(), x) -
                              repStarts.begin());
    return repCum[i];
  }
};

static bool pdfcTablePlan(const std::string &raw, const std::string &sizeS,
                          const std::vector<PdfcRep> &reps,
                          const std::vector<std::pair<size_t, size_t>> &regs,
                          PdfcTablePlan &p) {
  /* lot 379: strtoll, not atol: long is 32 bits on Windows and a huge
     /Size clamped to 2 GiB there.
     lot 372: an absurd /Size would write 20 bytes per entry; past 2M
     entries the pass vetoes itself, the reader retries with the
     password. lot 375: a /Size of 0 would append a degenerate xref ( the
     entry loop never runs ), veto it too */
  const long long size64 = pdfcAtoll(sizeS);
  if (size64 < 1 || size64 > 2000000) return false;
  p.size = size64;
  /* lot 469: an object header can only open on an 'obj', so the scan
     jumps from one 'obj' to the next instead of asking the matcher at
     every byte of the file ( 8.4 M calls on 8 MiB, 173 M on 173 MB:
     the fixed cost the profile blamed ). The window opens 64 bytes
     before the 'obj', which covers '12 0 obj' many times over, the
     order stays growing, so the LAST header still wins and the answer
     is the one of the byte by byte scan. */
  size_t o = 0;
  size_t lastSeen = 0;
  bool seen = false;
  for (;;) {
    const size_t objAt = raw.find("obj", o);
    if (objAt == std::string::npos) break;
    const size_t winFrom = objAt > 64 ? objAt - 64 : 0;
    size_t i = winFrom;
    while (i + 3 <= raw.size()) {
      PdfcObjHeader h;
      const bool hit = pdfcMatchObjHeader(raw, i, raw.size(), &h);
      /* a header an earlier window already read is not read twice, so a
         redeclaration can never be undone by the header it replaces */
      if (hit && h.start >= winFrom && (!seen || h.start > lastSeen)) {
        lastSeen = h.start;
        seen = true;
        if (!pdfcInRegions(h.start, regs)) {
          const bool before =
              h.start == 0 || pdfcIsWs((uint8_t)raw[h.start - 1]) ||
              raw[h.start - 1] == 62;
          if (before) p.objOld[h.num] = {h.start, h.gen}; /* LAST wins */
        }
      }
      const size_t step = hit && h.start >= i ? h.start + 1 : i + 1;
      if (step > objAt) break;
      i = step;
    }
    o = objAt + 3;
  }
  /* lot 390: the fresh table writes a FREE row for every object number
     it did not find, and the new section wins over /Prev: an object the
     scan missed ( a header the token rules reject, a region it skips )
     would be DELETED from the copy instead of kept. The veto of the
     first draft compared the /Size declared and the objects found, and
     it refused every file whose /Size overstates the objects, which is
     the common case ( the fixtures of the suite declare twelve objects
     for two ). A ratio cannot tell a missed object from a number that
     is legitimately free, so the pass only refuses when the scan found
     NOTHING at all; the limit stays: a file whose headers all escape the
     token rules answers a copy with free rows. */
  long long found = 0;
  for (const auto &it : p.objOld) {
    if (it.first >= 1 && it.first < p.size) found++;
  }
  if (found == 0) return false;
  /* lot 391: the cumulative deltas, computed ONCE. The old probe walked
     every replacement for every object of the table ( a 100 000 object
     file with 50 000 streams spent five billion steps in it ). The walk
     appends its replacements in increasing [a], so the starts are sorted
     and a lower_bound answers the sum of the deltas of the streams that
     begin before [x]. */
  p.repStarts.reserve(reps.size());
  p.repCum.reserve(reps.size() + 1);
  p.repCum.push_back(0);
  for (const auto &r : reps) {
    p.repStarts.push_back(r.a);
    p.repCum.push_back(p.repCum.back() + r.delta);
  }
  return true;
}

/* Appends the incremental update: a fresh classic xref table over
   0..Size-1 with the recalculated offsets ( and the real generation
   of each object ), a trailer without /Encrypt but WITH the /Info
   of the last revision, a new startxref and %%EOF. Answers false
   when the /Size is absurd ( the table would eat 20 bytes per entry
   ): the caller then vetoes the pass, the reader retries with the
   password. */
bool pdfcAppendFreshXref(const std::string &raw, std::string &text,
                         const std::vector<PdfcRep> &reps,
                         const std::vector<std::pair<size_t, size_t>> &regs) {
  PdfcTrailerKeys keys;
  if (!pdfcTrailerKeys(raw, regs, keys)) return false;
  const std::string &root = keys.root;
  const std::string &sizeS = keys.size;
  const std::string &id = keys.id;
  const std::string &prev = keys.prev;
  const std::string &xrefStm = keys.xrefStm;
  const std::string &info = keys.info;
  /* lot 409: the plan ( real /Size, objects found, cumulative deltas )
     is shared with the xref stream emitter below */
  PdfcTablePlan plan;
  if (!pdfcTablePlan(raw, sizeS, reps, regs, plan)) return false;
  const long long size = plan.size;
  const auto &objOld = plan.objOld;
  /* when the previous revision is an xref STREAM ( not a classic
     table ) the new trailer carries /XRefStm so the hybrid readers
     keep the compressed objects; an original /XRefStm of a hybrid
     trailer is copied too */
  std::string xrefStmPart;
  if (!prev.empty()) {
    long long pp64 = pdfcAtoll(prev);
    size_t pp = pp64 < 0 ? 0 : (size_t)pp64;
    while (pp < raw.size() && pdfcIsWs((uint8_t)raw[pp])) pp++;
    if (pp < raw.size() && raw.compare(pp, 4, "xref") != 0) xrefStmPart = " /XRefStm " + prev;
  }
  if (xrefStmPart.empty() && !xrefStm.empty())
    xrefStmPart = " /XRefStm " + xrefStm;
  /* lot 391: the offsets are validated BEFORE a byte is written ( the old
     draft answered false in the middle of the entry loop, the caller's
     buffer half built ), and the table is appended to [text] IN PLACE:
     the lot 389 version assigned a COPY of the whole document into a
     second string, so the peak of a pass held two full copies of the
     file until the swap. The tail is built apart ( twenty bytes per
     object, small ) and one append hands it over: when the room the walk
     already took covers it, not a byte is reallocated. */
  const size_t xrefPos = text.size();
  /* the rows the table will carry ( 1..Size-1 ), the very set the entry
     loop writes: an object numbered past /Size never got a row and never
     vetoed, before or after this lot */
  for (const auto &it : objOld) {
    if (it.first < 1 || it.first >= size) continue;
    const long long off =
        (long long)it.second.first + (long long)plan.deltaBefore(it.second.first);
    if (off < 0 || off > 9999999999LL) return false;
  }
  std::string tail;
  tail.reserve(128 + (size_t)size * 20);
  tail += "xref\n0 " + sizeS + "\n";
  tail += "0000000000 65535 f \n";
  char entry[32];
  for (long long i = 1; i < size; i++) {
    auto it = objOld.find(i);
    if (it == objOld.end()) {
      tail += "0000000000 65535 f \n";
    } else {
      /* lot 372: the real generation of the object rides in the
         entry ( 00000 was wrong for a gen > 0 object ).
         lot 380: the offset is 64-bit ( long is 32 bits on Windows, so
         a file past 2 GiB went negative and broke the 20 byte rows ),
         the generation is clamped to the 0..65535 the field carries ( a
         malformed header wrote a 21 byte row ), and an offset the ten
         digits cannot hold vetoes the pass instead of writing a table
         the reader misreads */
      const long long off = (long long)it->second.first +
                            (long long)plan.deltaBefore(it->second.first);
      long long gen = it->second.second;
      if (gen < 0) gen = 0;
      if (gen > 65535) gen = 65535;
      snprintf(entry, sizeof entry, "%010lld %05lld n \n", off, gen);
      tail += entry;
    }
  }
  tail += "trailer\n<< /Size " + sizeS + " /Root " + root;
  /* lot 372: the /Info of the last revision rides too, the fresh
     trailer must not drop the metadata pointer */
  if (!info.empty()) tail += " /Info " + info;
  if (!id.empty()) tail += " /ID " + id;
  if (!prev.empty()) tail += " /Prev " + prev;
  tail += xrefStmPart;
  tail += " >>\n";
  char sx[48];
  snprintf(sx, sizeof sx, "startxref\n%zu\n%%%%EOF\n", xrefPos);
  tail += sx;
  if (text.capacity() < text.size() + tail.size()) {
    text.reserve(text.size() + tail.size() + 64);
  }
  text += tail;
  return true;
}

/* lot 409: the fresh table of a file whose objects live in /ObjStm
   streams. A CLASSIC table cannot describe them: a row says only 'in
   use at offset N' or 'free', a compressed object has no offset of its
   own, and the free row the classic emitter writes for every number the
   scan did not find would DELETE it. Type 2 exists only in a
   cross-reference STREAM ( /Type /XRef, binary rows, /W widths ): the
   row ( 2, stream, index ) reads 'this object is the entry [index] of
   the object stream [stream]'. So the pass appends one, with
   /W [1 5 3]: one byte of type, five of field 2 ( the offset of a type 1
   object, the number of the stream of a type 2, the next free object of
   a type 0 ), three of field 3 ( the generation, the index in the
   stream, 0 ). The rows keep the rule of the classic table: a number the
   scan did not find is free. Answers false on anything it cannot
   describe ( a number past /Size, a number both compressed and top
   level, an offset past the five bytes of the field ): the caller vetoes
   the pass and the reader retries with its password. */
bool pdfcAppendFreshXrefStream(
    const std::string &raw, std::string &text,
    const std::vector<PdfcRep> &reps,
    const std::vector<std::pair<size_t, size_t>> &regs,
    const std::map<long long, std::pair<long long, long long>> &comp) {
  if (comp.empty()) return false;
  PdfcTrailerKeys keys;
  if (!pdfcTrailerKeys(raw, regs, keys)) return false;
  PdfcTablePlan plan;
  if (!pdfcTablePlan(raw, keys.size, reps, regs, plan)) return false;
  const long long size = plan.size;
  const long long selfNum = size; /* the first number past the objects */
  const long long newSize = size + 1;
  for (const auto &it : comp) {
    if (it.first < 1 || it.first >= size) return false;
    if (it.second.first < 1 || it.second.first >= size) return false;
    if (it.second.second < 0 || it.second.second > 16777215LL) return false;
    if (plan.objOld.find(it.first) != plan.objOld.end()) return false;
    if (plan.objOld.find(it.second.first) == plan.objOld.end()) return false;
  }
  if ((size_t)newSize > (size_t)-1 / 9) return false;
  std::string rows;
  rows.reserve((size_t)newSize * 9);
  auto put = [](std::string &s, unsigned long long v, int width) {
    for (int b = width - 1; b >= 0; b--) {
      s.push_back((char)(unsigned char)((v >> (8 * b)) & 0xFFu));
    }
  };
  /* object 0: the head of the free list, generation 65535 */
  put(rows, 0, 1);
  put(rows, 0, 5);
  put(rows, 65535, 3);
  for (long long i = 1; i < newSize; i++) {
    if (i == selfNum) {
      /* the xref stream itself: its offset is known once the tail is
         complete, the row is rewritten below */
      put(rows, 1, 1);
      put(rows, 0, 5);
      put(rows, 0, 3);
      continue;
    }
    const auto c = comp.find(i);
    if (c != comp.end()) {
      put(rows, 2, 1);
      put(rows, (unsigned long long)c->second.first, 5);
      put(rows, (unsigned long long)c->second.second, 3);
      continue;
    }
    const auto o = plan.objOld.find(i);
    if (o == plan.objOld.end()) {
      put(rows, 0, 1);
      put(rows, 0, 5);
      put(rows, 0, 3);
      continue;
    }
    /* lot 391: the delta of the streams before the object */
    const long long off =
        (long long)o->second.first + plan.deltaBefore(o->second.first);
    if (off < 0 || off > 999999999999LL) return false;
    long long gen = o->second.second;
    if (gen < 0) gen = 0;
    if (gen > 16777215LL) gen = 16777215LL;
    put(rows, 1, 1);
    put(rows, (unsigned long long)off, 5);
    put(rows, (unsigned long long)gen, 3);
  }
  /* the header of the stream: everything but its own offset, which its
     row carries. No /Prev and no /XRefStm: the rows cover 0..Size, a
     chain to the previous revision would only offer a second, still
     encrypted answer */
  /* one line break then the header, always: the walk may end the copy on
     any byte, and a blank line before an object is legal PDF whitespace
     ( the Dart twin writes the very same byte, a pass and its twin
     answer the same document ) */
  const size_t selfPos = text.size() + 1;
  if (selfPos > 999999999999ULL) return false;
  rows[(size_t)selfNum * 9] = (char)1;
  for (int b = 0; b < 5; b++) {
    rows[(size_t)selfNum * 9 + 1 + (size_t)b] =
        (char)(unsigned char)((selfPos >> (8 * (4 - b))) & 0xFFu);
  }
  rows[(size_t)selfNum * 9 + 6] = 0;
  rows[(size_t)selfNum * 9 + 7] = 0;
  rows[(size_t)selfNum * 9 + 8] = 0;
  std::string tail;
  tail += '\n';
  char head[160];
  snprintf(head, sizeof head, "%lld 0 obj\n", selfNum);
  tail += head;
  tail += "<< /Type /XRef /Size ";
  tail += std::to_string(newSize);
  tail += " /W [1 5 3] /Root " + keys.root;
  if (!keys.info.empty()) tail += " /Info " + keys.info;
  if (!keys.id.empty()) tail += " /ID " + keys.id;
  tail += " /Length " + std::to_string(rows.size()) + " >>\nstream\n";
  tail += rows;
  tail += "\nendstream\nendobj\n";
  char sx[64];
  snprintf(sx, sizeof sx, "startxref\n%zu\n%%%%EOF\n", selfPos);
  tail += sx;
  if (text.capacity() < text.size() + tail.size()) {
    text.reserve(text.size() + tail.size() + 64);
  }
  text += tail;
  return true;
}

/* The balanced << ... >> dictionary starting at or after [from]
   ( angle brackets nest, a first-">>" scan would truncate ). */
static std::string pdfcDictAt(const std::string &s, size_t from) {
  if (from == std::string::npos || from >= s.size()) return std::string();
  size_t q = from;
  while (q < s.size() && pdfcIsWs((uint8_t)s[q])) q++;
  if (q + 1 >= s.size() || s[q] != '<' || s[q + 1] != '<')
    return std::string();
  int depth = 0;
  for (size_t i = q; i + 1 < s.size(); i++) {
    if (s[i] == '<' && s[i + 1] == '<') {
      depth++;
      i++;
    } else if (s[i] == '>' && s[i + 1] == '>') {
      depth--;
      i++;
      if (depth == 0) return s.substr(q, i + 1 - q);
    }
  }
  return std::string();
}

/* The position of the PDF name [key] used as a whole name ( /CF
   must not match /CFM, /Encrypt must not match /EncryptMetadata ). */
static size_t pdfcKeyPos(const std::string &s, const std::string &key) {
  size_t p = 0;
  while ((p = s.find(key, p)) != std::string::npos) {
    size_t e = p + key.size();
    if (e >= s.size()) return p;
    uint8_t c = (uint8_t)s[e];
    bool nameChar = pdfcIsDig(c) || (c >= 'a' && c <= 'z') ||
                    (c >= 'A' && c <= 'Z') || c == '_' || c == '#';
    if (!nameChar) return p;
    p = e;
  }
  return std::string::npos;
}

static std::string pdfcDictAfterKey(const std::string &s,
                                    const std::string &key) {
  size_t p = pdfcKeyPos(s, key);
  if (p == std::string::npos) return std::string();
  return pdfcDictAt(s, p + key.size());
}

/* lot 368: true when the /Encrypt dictionary routes the streams
   through a crypt filter whose /CFM is /None or /Identity ( or a
   /StmF /Identity ): the streams are then PLAIN in an encrypted
   file ( decrypting them would corrupt them ). lot 372: the scan
   skips the stream contents [regs], a binary stream must not be
   read as a dictionary. */
bool pdfcStreamsPlain(
    const std::string &raw,
    const std::vector<std::pair<size_t, size_t>> &regs) {
  std::string encDict;
  /* lot 390: a whole PDF name, like every other scan of the file ( a
     /CFM must not match /CFMxxx, a /StmF not /StmFxxx ): pdfcKeyPos
     carries the rule, the bare find used to answer the prefix */
  auto nameOf = [](const std::string &s, const std::string &key) {
    size_t p = pdfcKeyPos(s, key);
    if (p == std::string::npos) return std::string();
    size_t q = p + key.size();
    while (q < s.size() && pdfcIsWs((uint8_t)s[q])) q++;
    if (q < s.size() && s[q] == '/') {
      q++;
      size_t e = q;
      while (e < s.size()) {
        uint8_t c = (uint8_t)s[e];
        bool ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
                  pdfcIsDig(c) || c == '_';
        if (!ok) break;
        e++;
      }
      return s.substr(q, e - q);
    }
    return std::string();
  };
  {
    bool found = false;
    size_t objNum = 0;
    size_t p = 0;
    while ((p = pdfcFindOutside(raw, "/Encrypt", p, regs)) !=
           std::string::npos) {
      size_t q = p + 8;
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      size_t d = q;
      while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d) {
        size_t r = q;
        while (r < raw.size() && pdfcIsWs((uint8_t)raw[r])) r++;
        size_t d2 = r;
        while (r < raw.size() && pdfcIsDig((uint8_t)raw[r])) r++;
        if (r > d2) {
          size_t r2 = r;
          while (r2 < raw.size() && pdfcIsWs((uint8_t)raw[r2])) r2++;
          if (r2 < raw.size() && raw[r2] == 'R') {
            found = true;
            long long on = pdfcAtollRange(raw, d, q - d);
            objNum = on < 0 ? 0 : (size_t)on;
          }
        }
      }
      p += 8;
    }
    if (found) {
      std::string head = std::to_string(objNum) + " 0 obj";
      size_t hp = 0, lastH = std::string::npos;
      while ((hp = pdfcFindOutside(raw, head, hp, regs)) !=
             std::string::npos) {
        lastH = hp;
        hp += head.size();
      }
      if (lastH != std::string::npos)
        encDict = pdfcDictAt(raw, lastH + head.size());
    } else {
      /* lot 382: MSVC C4456, an inner 'p' would shadow the scan index
         of the indirect-reference loop above; this second pass hunts
         the INLINE /Encrypt dictionary, its cursor is 'ip' */
      size_t ip = 0, lastP = std::string::npos;
      while ((ip = pdfcFindOutside(raw, "/Encrypt", ip, regs)) !=
             std::string::npos) {
        size_t q = ip + 8;
        while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
        if (q < raw.size() && raw[q] == '<') lastP = ip;
        ip += 8;
      }
      if (lastP != std::string::npos)
        encDict = pdfcDictAt(raw, lastP + 8);
    }
  }
  if (encDict.empty()) return false;
  std::string stmF = nameOf(encDict, "/StmF");
  if (stmF.empty()) stmF = "StdCF";
  if (stmF == "Identity" || stmF == "None") return true;
  std::string cfDict = pdfcDictAfterKey(encDict, "/CF");
  if (cfDict.empty()) return false;
  std::string entry = pdfcDictAfterKey(cfDict, "/" + stmF);
  if (entry.empty()) return false;
  std::string cfm = nameOf(entry, "/CFM");
  return cfm == "None" || cfm == "Identity";
}

void pdfcDecryptPdfWalk(int scheme, int lengthBytes, int encryptMetadata,
                        const uint8_t *fk, size_t fkLen,
                        const std::string &raw, std::string &out,
                        bool &allClear) {
  std::vector<PdfcRep> reps;
  allClear = true;
  /* lot 469: one table of the GHASH for the whole pass, the key never
     changes inside a file */
  GhashCache gcmTable;
  /* lot 389: the copy starts empty ( the walk only appends ) and its
     capacity is taken once, not grown by the growth policy on every
     segment of a 5000 stream file */
  out.clear();
  out.reserve(raw.size() + 128);
  /* lot 372: the stream regions first, every structural scan skips
     them ( a binary stream can spell '/ObjStm' or '/Encrypt' by
     chance ) */
  std::vector<std::pair<size_t, size_t>> regs;
  pdfcStreamRegions(raw, regs);
  /* lot 409: the objects the /ObjStm streams carry, their number, the
     number of the stream that holds each one and its index in it. A
     classic table cannot point at them, the fresh table of such a file
     is an xref STREAM with type 2 rows ( see pdfcAppendFreshXrefStream ).
     lot 368 vetoed the pass on the FIRST /ObjStm it met; the guard is
     gone, and what the walk cannot read is what vetoes now ( an unknown
     filter, a pair table that does not parse, an object stream nobody
     collected: see the test after the loop ). */
  std::map<long long, std::pair<long long, long long>> comp;
  bool streamsArePlain = pdfcStreamsPlain(raw, regs);
  /* lot 391: one plaintext buffer for the whole walk, its room reused by
     every stream and its bytes wiped after each one: the old declaration
     allocated ( and freed, UNSSCRUBBED ) a fresh vector per stream, on
     top of the buffer pdfcDecryptStream allocates for itself */
  std::vector<uint8_t> content;
  size_t pos = 0;
  while (true) {
    size_t k = raw.find("stream", pos);
    if (k == std::string::npos) {
      pdfcBlankEncryptInto(raw, pos, raw.size(), out);
      break;
    }
    if (!pdfcOpensStream(raw, k)) {
      pdfcBlankEncryptInto(raw, pos, k + 6, out);
      pos = k + 6;
      continue;
    }
    size_t a = k + 6;
    bool hadEol = false;
    if (a < raw.size() && raw[a] == 13) {
      a++;
      hadEol = true;
    }
    if (a < raw.size() && raw[a] == 10) {
      a++;
      hadEol = true;
    }
    size_t ws = pdfcObjectStart(raw, k);
    /* lot 404: the header is read IN PLACE ( the /Length scan and the
       /Type /Metadata test ), the substr of the window is gone */
    PdfcLen lm = pdfcLastDirectLengthIn(raw, ws, k, raw.size() - a);
    /* lot 407: an INDIRECT /Length ( '/Length 12 0 R' ) is legal. The walk
       used to veto the whole file on it. The value is resolved here ( the
       object it names ), and the reference token is rewritten as a direct
       number of the SAME width after the decryption, so no offset moves. */
    bool indirectLen = false;
    size_t refStart = 0;
    size_t refEnd = 0;
    if (!lm.found) {
      long long rn = 0, rg = 0;
      if (pdfcIndirectRefIn(raw, ws, k, &refStart, &refEnd, &rn, &rg)) {
        size_t v = 0;
        if (pdfcIndirectLengthValue(raw, rn, rg, &v) && v <= raw.size() - a) {
          lm.found = true;
          lm.value = v;
          lm.digits = 0;
          indirectLen = true;
        }
      }
    }
    bool isMeta = !encryptMetadata && pdfcHeaderIsMetadata(raw, ws, k);
    size_t contentEnd = 0;
    bool lenUsable = false;
    if (lm.found && hadEol) {
      lenUsable = true;
      size_t cand = a + lm.value;
      if (cand <= raw.size() && pdfcAtEndstream(raw, cand)) {
        contentEnd = cand;
      } else {
        size_t w = raw.find("endstream", a);
        if (w == std::string::npos) {
          /* lot 389: the rest of the file still holds this stream's
             CIPHERTEXT; copying it and answering a clear pass handed
             the reader a file full of garbage */
          allClear = false;
          pdfcBlankEncryptInto(raw, pos, raw.size(), out);
          pos = raw.size();
          break;
        }
        contentEnd = w;
      }
    } else if (!lm.found && hadEol) {
      size_t w = raw.find("endstream", a);
      if (w == std::string::npos) {
        allClear = false;
        pdfcBlankEncryptInto(raw, pos, raw.size(), out);
        pos = raw.size();
        break;
      }
      contentEnd = w;
      allClear = false;
    } else {
      /* a fake 'stream' inside a plain string: not a keyword */
      pdfcBlankEncryptInto(raw, pos, k + 6, out);
      pos = k + 6;
      continue;
    }
    if (isMeta) {
      pdfcBlankEncryptInto(raw, pos, contentEnd, out);
      pos = contentEnd;
      continue;
    }
    size_t clen = contentEnd - a;
    /* lot 368: a /CFM /None ( or /StmF /Identity ) routes the streams
       through a PLAIN crypt filter: like an empty stream, copied
       verbatim, never a veto */
    if (streamsArePlain || clen == 0 ||
        (pdfcSchemeAes(scheme) && clen < 32) ||
        (pdfcSchemeGcm(scheme) && clen < 28)) {
      /* an empty stream ( or too short for an AES one ) is plain:
         copied verbatim, it never vetoes the whole file */
      pdfcBlankEncryptInto(raw, pos, contentEnd, out);
      pos = contentEnd;
      continue;
    }
    std::string header = raw.substr(pos, a - pos);
    long long obj, gen;
    pdfcObjRefOf(raw, k, &obj, &gen);
    size_t end = contentEnd;
    int ok = pdfcDecryptAuto(scheme, lengthBytes, fk, fkLen, obj, gen,
                             (const uint8_t *)raw.data() + a, clen, content,
                             &gcmTable);
    /* lot 368: some producers count the EOL before endstream in the
       /Length: when the decryption refuses, retry without the one or
       two trailing EOL bytes */
    if (!ok && lenUsable) {
      for (int trim = 1; trim <= 2; trim++) {
        size_t ce = contentEnd - (size_t)trim;
        if (ce <= a) break;
        uint8_t cu = (uint8_t)raw[ce];
        if (cu != 10 && cu != 13) break;
        if (pdfcDecryptAuto(scheme, lengthBytes, fk, fkLen, obj, gen,
                            (const uint8_t *)raw.data() + a, ce - a, content,
                            &gcmTable)) {
          ok = 1;
          end = ce;
          break;
        }
      }
    }
    clen = end - a;
    if (ok) {
      /* lot 409: the objects of an /ObjStm, so the fresh table can point
         at them with type 2 rows. No window copy for the common stream:
         the name test runs on the raw bytes, the substring is built
         only when the header window can hold an object stream */
      const size_t hit = raw.find("/ObjStm", ws);
      if (hit < k) {
        const std::string window = raw.substr(ws, k - ws);
        if (pdfcHeaderIsObjStm(window) &&
            !pdfcCollectObjStm(window, obj, (const uint8_t *)content.data(),
                               content.size(), comp))
          allClear = false;
      }
    }
    if (ok && lenUsable) {
      std::string newLen = std::to_string(content.size());
      /* lot 372: rewrite the LAST direct /Length of the header, the
         same entry the value was computed from ( the first one of
         the window may be a decoy ).
         lot 380: the separator of the ORIGINAL token is kept as it
         lies and the digits keep their exact width ( '/Length  976'
         for '/Length 1008' ), so the token never changes length and
         the delta of the segment stays the delta of the content. The
         old line assumed one space and a shorter value: the token
         grew or shrank by the difference and every offset after it
         pointed one or two bytes off. */
      long long headerDelta = 0;
      int ldigits = 0;
      size_t hp = pdfcLastDirectLengthPos(header, &ldigits);
      if (hp == std::string::npos && indirectLen && refEnd > refStart &&
          refEnd <= pos + header.size() && refStart >= pos) {
        /* lot 407: the reference becomes a DIRECT number padded with
           spaces to the exact width of the token ( '12 0 R' -> '64    ' ),
           so the header keeps its size and the offsets after it stay what
           the content moved. A value with more digits than the token had
           room for cannot be written without moving everything: the pass
           vetoes itself, all or nothing. */
        const size_t room = refEnd - refStart;
        if (newLen.size() <= room) {
          std::string repl = newLen;
          repl.append(room - repl.size(), ' ');
          header.replace(refStart - pos, room, repl);
        } else {
          allClear = false;
        }
      }
      if (hp != std::string::npos) {
        size_t q = hp + 7;
        while (q < header.size() && pdfcIsWs((uint8_t)header[q])) q++;
        size_t de = q;
        while (q < header.size() && pdfcIsDig((uint8_t)header[q])) q++;
        if (q > de) {
          size_t digits = q - de;
          std::string repl = header.substr(hp, de - hp);
          if (newLen.size() < digits) repl.append(digits - newLen.size(), ' ');
          repl += newLen;
          headerDelta = (long long)repl.size() - (long long)(q - hp);
          header.replace(hp, q - hp, repl);
        }
      }
      PdfcRep r;
      r.a = a;
      r.end = end;
      r.delta = (long long)content.size() - (long long)clen + headerDelta;
      reps.push_back(r);
      pdfcBlankEncryptInto(header, 0, header.size(), out);
      /* lot 389: an empty decrypted stream has a null data() and
         append( nullptr, 0 ) is undefined behaviour */
      if (!content.empty())
        out.append((const char *)content.data(), content.size());
    } else {
      if (lenUsable) allClear = false;
      pdfcBlankEncryptInto(raw, pos, contentEnd, out);
    }
    /* lot 391: the plaintext of this stream leaves the buffer before the
       next one takes its room, and the room itself STAYS: the biggest
       stream of the file allocates once, not once per stream */
    if (!content.empty()) {
      pdfcZero(content.data(), content.size());
      content.clear();
    }
    pos = end;
  }
  if (!allClear) {
    out.assign(raw);
    ghashCacheClear(gcmTable);
    return;
  }
  /* lot 409: an /ObjStm the walk did not read ( a plain crypt filter, a
     filter that is not Flate, a header that does not parse ) would get a
     FREE row from the fresh table and be deleted from the copy: the
     whole pass vetoes instead, like lot 368 did */
  if (comp.empty() && pdfcFindOutside(raw, "/ObjStm", 0, regs) !=
                           std::string::npos) {
    allClear = false;
    out.assign(raw);
    ghashCacheClear(gcmTable);
    return;
  }
  /* lot 389: the criterion is 'an object moved', not 'the deltas do not
     cancel'. A copy whose streams shrank by 16 bytes and whose /Length
     token grew by a byte adds no delta to the other, and the old test
     only saw a non-zero SUM: every offset past a replacement pointed
     elsewhere while the copy went out without a table, and the reader
     resolved the objects at the ciphertext offsets. */
  bool moved = false;
  for (const auto &r : reps)
    if (r.delta != 0) moved = true;
  /* lot 372: an absurd /Size vetoes the pass ( the fresh xref would
     eat 20 bytes per entry ), the original bytes come back and the
     reader retries with the password */
  if (moved) {
    /* lot 409: a file whose objects are compressed needs the type 2 rows
       of an xref stream, the classic table would delete them */
    const bool tableOk =
        comp.empty() ? pdfcAppendFreshXref(raw, out, reps, regs)
                     : pdfcAppendFreshXrefStream(raw, out, reps, regs, comp);
    if (!tableOk) {
      allClear = false;
      out.assign(raw);
      ghashCacheClear(gcmTable);
      return;
    }
  }
}

} /* namespace */

/* ---------------------------------------------------------------- */
/*  The C exports the Dart FFI wrapper resolves.                      */
/* ---------------------------------------------------------------- */


namespace {

/* ---------------------------------------------------------------- */
/*  Lot 369: the standard security handler, coded in the open so the
    Dart side can run the whole password check inside the C++ core
    of the runner ( native ?? Dart ). No buffer aliases: every helper
    copies into its own temporaries before writing [out]. */

static const uint8_t kPdfPad[32] = {
    0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41,
    0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
    0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
    0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A};

/* Algorithm 3.2 step (a): the padding string is appended FROM ITS
   FIRST BYTE. lot 380: the old line read kPdfPad[i], so every password
   shorter than 32 bytes mixed the pad with its own offset and derived a
   key no producer writes ( the vectors of the lots 367-379 had been
   regenerated from this code, so the suite never saw it ). */
static void pdfcPadPw(const uint8_t *pw, size_t pwLen, uint8_t out[32]) {
  size_t len = pwLen > 32 ? 32 : pwLen;
  for (int i = 0; i < 32; i++)
    out[i] = (size_t)i < len ? pw[i] : kPdfPad[i - len];
}

static void pdfcInt32LE(int32_t p, uint8_t out[4]) {
  uint32_t v = (uint32_t)p;
  out[0] = (uint8_t)(v & 0xFF);
  out[1] = (uint8_t)((v >> 8) & 0xFF);
  out[2] = (uint8_t)((v >> 16) & 0xFF);
  out[3] = (uint8_t)((v >> 24) & 0xFF);
}

/* Algorithm 2.B ( R5, R6 and R7 ): SHA-256 of P || S || U, then at
   least 64 rounds of AES-128-CBC over ( P || K || U ) repeated 64
   times ( the key is K[0..16), the IV K[16..32) ), rehashed through
   SHA-256/384/512 on the sum of the first 16 bytes of the output; the
   loop stops when the last byte of E is small enough. 32 bytes out.
   lot 382: the rounds ran in AES-256-CBC with the 32 bytes of K as the
   key, which no producer writes ( ISO 32000-2 7.6.4.4.4 step (b), the
   qpdf reading of the same clause ). Every /U and /O of a real R5/R6
   file refused, fileKeyOf answered null and the panel said 'invalid
   password' on a file pdfium then opened by itself. The fixtures had
   been regenerated FROM this code, so the suite stayed green: the /U
   frozen in test/pdf_crypt_test.dart is the AES-128 one. */
static void pdfcHash2b(const uint8_t *pw, size_t pwLen,
                       const uint8_t salt[8], const uint8_t *udata,
                       size_t udataLen, uint8_t out[32]) {
  /* lot 379: the spec truncates the password to 127 bytes; the export
     and the Dart twin clamp the same way, so every caller agrees */
  if (pwLen > 127) pwLen = 127;
  std::vector<uint8_t> buf;
  buf.insert(buf.end(), pw, pw + pwLen);
  buf.insert(buf.end(), salt, salt + 8);
  if (udataLen > 0) buf.insert(buf.end(), udata, udata + udataLen);
  /* lot 382: K keeps the WHOLE digest of the round, 32, 48 or 64 bytes,
     and the next K1 is ( password || K || udata ) over that whole value;
     only the answer is cut to 32 bytes. Cutting K to 32 at every round
     ( the memcpy of lots 369-381 ) changes every round after the first
     SHA-384 or SHA-512, so /U and /O of a real R5/R6 file still refused
     once the AES-256 of step (b) was fixed: the fixture frozen in
     test/pdf_crypt_test.dart is the full digest one. */
  std::vector<uint8_t> k(32, 0);
  sha256(buf.data(), buf.size(), k.data());
  std::vector<uint8_t> k1;
  std::vector<uint8_t> e;
  std::vector<uint8_t> full;
  for (int round = 1;; round++) {
    k1.clear();
    k1.reserve((pwLen + k.size() + udataLen) * 64);
    for (int i = 0; i < 64; i++) {
      k1.insert(k1.end(), pw, pw + pwLen);
      k1.insert(k1.end(), k.begin(), k.end());
      if (udataLen > 0) k1.insert(k1.end(), udata, udata + udataLen);
    }
    AesKey ak;
    /* lot 382: AES-128, the key is K[0..16), the IV K[16..32). K is at
       least 32 bytes on every round, so both slices exist. */
    aesExpand(ak, k.data(), 128);
    uint8_t iv[16];
    memcpy(iv, k.data() + 16, 16);
    e.assign(k1.size(), 0);
    aesCbc(ak, iv, k1.data(), k1.size(), e.data(), true);
    int sum = 0;
    for (int i = 0; i < 16; i++) sum += e[i];
    full.assign(64, 0);
    size_t fullLen;
    if (sum % 3 == 0) {
      sha256(e.data(), e.size(), full.data());
      fullLen = 32;
    } else if (sum % 3 == 1) {
      sha384(e.data(), e.size(), full.data());
      fullLen = 48;
    } else {
      sha512(e.data(), e.size(), full.data());
      fullLen = 64;
    }
    k.assign(full.begin(), full.begin() + (long)fullLen);
    /* lot 379: the threshold is compared as an int, like the Dart twin
       and the spec: the old (uint8_t) cast wrapped at round 288 and a
       hash that reached it could spin forever */
    if (round >= 64 && (int)e[e.size() - 1] <= round - 32) {
      memcpy(out, k.data(), 32);
      pdfcZero(&ak, sizeof ak);
      if (!k.empty()) pdfcZero(k.data(), k.size());
      if (!full.empty()) pdfcZero(full.data(), full.size());
      pdfcZero(iv, sizeof iv);
      if (!buf.empty()) pdfcZero(buf.data(), buf.size());
      if (!k1.empty()) pdfcZero(k1.data(), k1.size());
      if (!e.empty()) pdfcZero(e.data(), e.size());
      return;
    }
  }
}

/* Algorithm 3.2 ( R2-R4 ): MD5 of the padded password, then /O, /P,
   /ID and ( R4 with the metadata off ) four 0xFF, 50 rounds of MD5
   keeping the first [n] bytes. [out] receives [n] bytes, n in 5..16. */
static void pdfcKey2a(const uint8_t pw32[32], const uint8_t *o, size_t oLen,
                      int32_t p, const uint8_t *id0, size_t id0Len, int r,
                      int n, bool encMeta, uint8_t *out) {
  std::vector<uint8_t> buf(pw32, pw32 + 32);
  /* lot 380: /O, /P and /ID ride in the hash of EVERY revision, R2
     included ( algorithm 3.2 step b: the old r >= 3 guard hashed the
     password alone on R2 and answered a key no file carries ). Only the
     50 rounds and the FF FF FF FF of a clear metadata are R3/R4. */
  if (oLen > 32) oLen = 32;
  buf.insert(buf.end(), o, o + oLen);
  uint8_t p4[4];
  pdfcInt32LE(p, p4);
  buf.insert(buf.end(), p4, p4 + 4);
  buf.insert(buf.end(), id0, id0 + id0Len);
  if (r >= 4 && !encMeta) {
    buf.push_back(0xFF);
    buf.push_back(0xFF);
    buf.push_back(0xFF);
    buf.push_back(0xFF);
  }
  uint8_t d[16];
  md5(buf.data(), buf.size(), d);
  if (r >= 3)
    for (int i = 0; i < 50; i++) {
      uint8_t t[16];
      md5(d, (size_t)n, t);
      memcpy(d, t, 16);
      pdfcZero(t, sizeof t);
    }
  memcpy(out, d, (size_t)n);
  pdfcZero(d, sizeof d);
  if (!buf.empty()) pdfcZero(buf.data(), buf.size());
}

/* Algorithm 2.A: the /U proof, 32 bytes for R2, 16 for R3/R4. */
static void pdfcU2a(const uint8_t pw32[32], const uint8_t *id0,
                    size_t id0Len, const uint8_t *key, size_t keyLen, int r,
                    uint8_t out[32], size_t *outLen) {
  (void)pw32;
  /* lot 378: ki[16] below is filled on keyLen bytes: clamp it like
     pdfc_check_password clamps n to 5..16, so no caller can write past
     the stack buffer */
  if (keyLen > 16) keyLen = 16;
  if (r == 2) {
    rc4Crypt(key, keyLen, kPdfPad, 32, out);
    *outLen = 32;
    return;
  }
  std::vector<uint8_t> x(kPdfPad, kPdfPad + 32);
  x.insert(x.end(), id0, id0 + id0Len);
  uint8_t d[16];
  md5(x.data(), x.size(), d);
  uint8_t cur[16];
  memcpy(cur, d, 16);
  for (int i = 0; i < 20; i++) {
    uint8_t ki[16];
    for (size_t j = 0; j < keyLen; j++) ki[j] = (uint8_t)(key[j] ^ (uint8_t)i);
    uint8_t t[16];
    rc4Crypt(ki, keyLen, cur, 16, t);
    memcpy(cur, t, 16);
    pdfcZero(ki, sizeof ki);
    pdfcZero(t, sizeof t);
  }
  memcpy(out, cur, 16);
  pdfcZero(cur, sizeof cur);
  pdfcZero(d, sizeof d);
  if (!x.empty()) pdfcZero(x.data(), x.size());
  *outLen = 16;
}

/* Algorithm 3.3 ( R2-R4 ): the owner key from the padded owner
   password, 50 rounds of MD5 keeping the first [n] bytes. */
static void pdfcOwnerKey2a(const uint8_t pw32[32], int r, int n,
                            uint8_t *out) {
  uint8_t d[16];
  md5(pw32, 32, d);
  if (r >= 3)
    for (int i = 0; i < 50; i++) {
      uint8_t t[16];
      md5(d, (size_t)n, t);
      memcpy(d, t, 16);
      pdfcZero(t, sizeof t);
    }
  memcpy(out, d, (size_t)n);
  pdfcZero(d, sizeof d);
}

/* Algorithms 3.4/3.5: decrypt /O ( the user password, 32 bytes ), 20
   RC4 rounds with the owner key xored by the round index. */
static void pdfcDecryptO(const uint8_t *ok, size_t okLen, const uint8_t *o,
                         size_t oLen, int r, uint8_t *out) {
  /* lot 378: same clamp, ki[16] below is filled on okLen bytes */
  if (okLen > 16) okLen = 16;
  if (r == 2) {
    rc4Crypt(ok, okLen, o, oLen, out);
    return;
  }
  std::vector<uint8_t> d(o, o + oLen);
  for (int i = 19; i >= 0; i--) {
    uint8_t ki[16];
    for (size_t j = 0; j < okLen; j++) ki[j] = (uint8_t)(ok[j] ^ (uint8_t)i);
    std::vector<uint8_t> t(d.size());
    rc4Crypt(ki, okLen, d.data(), d.size(), t.data());
    d.swap(t);
    pdfcZero(ki, sizeof ki);
    if (!t.empty()) pdfcZero(t.data(), t.size());
  }
  memcpy(out, d.data(), oLen);
  if (!d.empty()) pdfcZero(d.data(), d.size());
}

} /* namespace */

/* Lot 431: the reason of the last trapped exception of this thread, or
   null when nothing threw since the last clear. The message names the
   export, never an argument: a path or a password has no business in a
   log. */
PDFC_EXPORT const char *pdfc_last_error(void) {
  return gLastFailure[0] == '\0' ? nullptr : gLastFailure;
}

/* Forgets the message of this thread. */
PDFC_EXPORT void pdfc_last_error_clear(void) {
  gLastFailure[0] = '\0';
}

/* Algorithm 2.B alone ( the R6 hash ), 32 bytes out. */
PDFC_EXPORT int pdfc_hash_2b(const uint8_t *pw, size_t pwLen,
                             const uint8_t salt[8], const uint8_t *udata,
                             size_t udataLen, uint8_t out[32]) {
  try {

    if (!pw || !salt || !out) return -1;
    if (udataLen > 0 && !udata) return -1;
    /* lot 379: the spec truncates the password to 127 bytes */
    pdfcHash2b(pw, pwLen > 127 ? 127 : pwLen, salt, udata, udataLen, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Algorithm 3.2 alone ( R2-R4 ), [n] bytes of the file key into [out]. */
PDFC_EXPORT int pdfc_key_2a(const uint8_t pw32[32], const uint8_t *o,
                            size_t oLen, int32_t p, const uint8_t *id0,
                            size_t id0Len, int r, int n, int encryptMetadata,
                            uint8_t *out, size_t outCap) {
  try {

    if (!pw32 || !o || !id0 || !out) return -1;
    if (n < 5 || n > 16 || outCap < (size_t)n) return -1;
    pdfcKey2a(pw32, o, oLen, p, id0, id0Len, r, n, encryptMetadata != 0, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Algorithm 2.A alone: the /U proof ( 32 bytes R2, 16 bytes R3/R4 ). */
PDFC_EXPORT int pdfc_u_2a(const uint8_t pw32[32], const uint8_t *id0,
                          size_t id0Len, const uint8_t *key, size_t keyLen,
                          int r, uint8_t out[32], size_t *outLen) {
  try {

    if (!pw32 || !id0 || !key || !out || !outLen) return -1;
    /* lot 410: a refusal or a throw answers zero here, never the value
       the caller left on its own stack */
    *outLen = 0;
    /* lot 375: keyLen 0 is a SIGFPE in the RC4 KSA; lot 378: keyLen > 16 would overflow ki[16] in pdfcU2a */
    if (keyLen == 0 || keyLen > 16) return -1;
    pdfcU2a(pw32, id0, id0Len, key, keyLen, r, out, outLen);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Algorithm 3.3 alone: the owner key, [n] bytes into [out]. */
PDFC_EXPORT int pdfc_owner_key_2a(const uint8_t pw32[32], int r, int n,
                                  uint8_t *out, size_t outCap) {
  try {

    if (!pw32 || !out) return -1;
    if (n < 5 || n > 16 || outCap < (size_t)n) return -1;
    pdfcOwnerKey2a(pw32, r, n, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Algorithms 3.4/3.5 alone: the decrypted /O, oLen bytes into [out]. */
PDFC_EXPORT int pdfc_decrypt_o(const uint8_t *ok, size_t okLen,
                               const uint8_t *o, size_t oLen, int r,
                               uint8_t *out, size_t outCap) {
  try {

    if (!ok || !o || !out) return -1;
    /* lot 375: okLen 0 is a SIGFPE in the RC4 KSA; lot 378: okLen > 16 would overflow ki[16] in pdfcDecryptO */
    if (okLen == 0 || okLen > 16) return -1;
    if (outCap < oLen) return -1;
    pdfcDecryptO(ok, okLen, o, oLen, r, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* The whole password check of the standard security handler: *userOk
   / *ownerOk answer which side [pw] opens, *fileKey / *fileKeyLen
   answer the file key ( a 0 length when nothing opens ). R2-R4:
   algorithm 3.2 from the password or from the decrypted /O; R5/R6:
   AES-256-CBC of /UE or /OE with a zero IV, no unpadding. Returns 0
   on a well-formed call, -1 on a bad argument. The password never
   leaves this call. */
PDFC_EXPORT int pdfc_check_password(
    int scheme, int r, int lengthBytes, int32_t p, int encryptMetadata,
    const uint8_t *u, size_t uLen, const uint8_t *o, size_t oLen,
    const uint8_t *ue, size_t ueLen, const uint8_t *oe, size_t oeLen,
    const uint8_t *id0, size_t id0Len, const uint8_t *pw, size_t pwLen,
    int *userOk, int *ownerOk, uint8_t *fileKey, size_t *fileKeyLen,
    size_t fileKeyCap) {
  try {

    if (!u || !o || !id0 || !pw || !userOk || !ownerOk || !fileKey || !fileKeyLen)
      return -1;
    *userOk = 0;
    *ownerOk = 0;
    *fileKeyLen = 0;
    if (scheme >= 1 && scheme <= 3) {
      /* lot 382: the caller hands the capacity of its file key buffer
         like every other export does, the memcpy below writes n bytes
         ( 5..16 ) into it */
      if (fileKeyCap < 16) return -1;
      /* lot 390: an absurd entry is refused before any allocation ( the
         owner path below holds a vector of oLen bytes and runs twenty RC4
         rounds over it, once per password attempt ) */
      if (uLen < 32 || oLen < 32 || uLen > 4096 || oLen > 4096) return 0;
      int n = lengthBytes;
      if (n < 5) n = 5;
      if (n > 16) n = 16;
      bool encMeta = encryptMetadata != 0;
      uint8_t pw32[32];
      PdfcScrub gPw32(pw32, sizeof pw32);
      pdfcPadPw(pw, pwLen, pw32);
      uint8_t key[16];
      PdfcScrub gKey(key, sizeof key);
      pdfcKey2a(pw32, o, oLen, p, id0, id0Len, r, n, encMeta, key);
      uint8_t uu[32];
      PdfcScrub gUu(uu, sizeof uu);
      size_t uuLen = 0;
      pdfcU2a(pw32, id0, id0Len, key, (size_t)n, r, uu, &uuLen);
      bool user = uuLen <= uLen && pdfcEqCt(uu, u, uuLen);
      uint8_t ok[16];
      PdfcScrub gOk(ok, sizeof ok);
      pdfcOwnerKey2a(pw32, r, n, ok);
      PdfcScrubVec guardUser32;
      std::vector<uint8_t> &user32 = guardUser32.v;
      user32.assign(oLen, 0);
      pdfcDecryptO(ok, (size_t)n, o, oLen, r, user32.data());
      uint8_t key2[16];
      PdfcScrub gKey2(key2, sizeof key2);
      pdfcKey2a(user32.data(), o, oLen, p, id0, id0Len, r, n, encMeta, key2);
      uint8_t uu2[32];
      PdfcScrub gUu2(uu2, sizeof uu2);
      size_t uu2Len = 0;
      pdfcU2a(user32.data(), id0, id0Len, key2, (size_t)n, r, uu2, &uu2Len);
      bool owner = uu2Len <= uLen && pdfcEqCt(uu2, u, uu2Len);
      *userOk = user ? 1 : 0;
      *ownerOk = owner ? 1 : 0;
      if (user) {
        memcpy(fileKey, key, (size_t)n);
        *fileKeyLen = (size_t)n;
      } else if (owner) {
        memcpy(fileKey, key2, (size_t)n);
        *fileKeyLen = (size_t)n;
      }
      pdfcZero(pw32, sizeof pw32);
      pdfcZero(key, sizeof key);
      pdfcZero(key2, sizeof key2);
      pdfcZero(ok, sizeof ok);
      pdfcZero(uu, sizeof uu);
      pdfcZero(uu2, sizeof uu2);
      if (!user32.empty()) pdfcZero(user32.data(), user32.size());
      return 0;
    }
    /* lot 382: R7 ( /V 6 /CFM /AESV4 ) runs the very algorithms of R6,
       the salt at 32..48 and the 48 byte /U of /O, only the stream
       cipher changes */
    if (scheme == 4 || scheme == 5 || scheme == 8) {
      /* lot 382: the file key of an AES-256 file is 32 bytes */
      if (fileKeyCap < 32) return -1;
      if (uLen < 48 || oLen < 48 || uLen > 4096 || oLen > 4096) return 0;
      size_t rawLen = pwLen > 127 ? 127 : pwLen;
      bool user = false;
      bool owner = false;
      uint8_t h[32];
      PdfcScrub gH(h, sizeof h);
      if (scheme == 4) {
        PdfcScrubVec guardB;
        std::vector<uint8_t> &b = guardB.v;
        b.insert(b.end(), pw, pw + rawLen);
        b.insert(b.end(), u + 32, u + 40);
        sha256(b.data(), b.size(), h);
        user = pdfcEqCt(h, u, 32);
        if (!b.empty()) pdfcZero(b.data(), b.size());
        b.clear();
        b.insert(b.end(), pw, pw + rawLen);
        b.insert(b.end(), o + 32, o + 40);
        b.insert(b.end(), u, u + 48);
        sha256(b.data(), b.size(), h);
        owner = pdfcEqCt(h, o, 32);
        /* lot 380: the buffer of the owner derivation never leaves the
           password behind */
        if (!b.empty()) pdfcZero(b.data(), b.size());
      } else {
        pdfcHash2b(pw, rawLen, u + 32, nullptr, 0, h);
        user = pdfcEqCt(h, u, 32);
        pdfcHash2b(pw, rawLen, o + 32, u, 48, h);
        owner = pdfcEqCt(h, o, 32);
      }
      *userOk = user ? 1 : 0;
      *ownerOk = owner ? 1 : 0;
      uint8_t zero[16] = {0};
      if (user && ue && ueLen >= 32) {
        uint8_t k[32];
        PdfcScrub gK(k, sizeof k);
        if (scheme == 4) {
          PdfcScrubVec guardB;
        std::vector<uint8_t> &b = guardB.v;
          b.insert(b.end(), pw, pw + rawLen);
          b.insert(b.end(), u + 40, u + 48);
          sha256(b.data(), b.size(), k);
          if (!b.empty()) pdfcZero(b.data(), b.size());
        } else {
          /* lot 380: the /UE key hashes the U key salt ALONE, the
             48 byte /U rides only in the /OE derivation ( algorithm
             3.8 step 2, the qpdf formula ): hashing it here answered a
             wrong file key on every R6 file, the whole-file copy then
             fell back on the reader and the /Perms proof failed */
          pdfcHash2b(pw, rawLen, u + 40, nullptr, 0, k);
        }
        AesKey ak;
        PdfcScrub gAk(&ak, sizeof ak);
        if (!aesExpand(ak, k, 256)) {
          /* lot 380: an early exit never leaves the key material */
          pdfcZero(k, sizeof k);
          pdfcZero(h, sizeof h);
          return -1;
        }
        uint8_t fk[32];
        PdfcScrub gFk(fk, sizeof fk);
        if (aesCbc(ak, zero, ue, 32, fk, false) != 0) {
          /* lot 390: a refusal leaves no round key and no key salt */
          pdfcZero(fk, sizeof fk);
          pdfcZero(&ak, sizeof ak);
          pdfcZero(k, sizeof k);
          pdfcZero(h, sizeof h);
          return -1;
        }
        memcpy(fileKey, fk, 32);
        *fileKeyLen = 32;
        pdfcZero(fk, sizeof fk);
        pdfcZero(&ak, sizeof ak);
        pdfcZero(k, sizeof k);
      } else if (owner && oe && oeLen >= 32) {
        uint8_t k[32];
        PdfcScrub gK(k, sizeof k);
        if (scheme == 4) {
          /* lot 380: the /OE key hashes the O KEY salt o[40..48], not
             the validation salt o[32..40] ( algorithm 3.9 step 2 ):
             the validation salt answered a wrong file key on every R5
             file opened with the owner password */
          PdfcScrubVec guardB;
        std::vector<uint8_t> &b = guardB.v;
          b.insert(b.end(), pw, pw + rawLen);
          b.insert(b.end(), o + 40, o + 48);
          b.insert(b.end(), u, u + 48);
          sha256(b.data(), b.size(), k);
          if (!b.empty()) pdfcZero(b.data(), b.size());
        } else {
          /* R6: the /OE key salt rides at o[40..48], the 48 byte /U
             is the udata of algorithm 2.B */
          pdfcHash2b(pw, rawLen, o + 40, u, 48, k);
        }
        AesKey ak;
        PdfcScrub gAk(&ak, sizeof ak);
        if (!aesExpand(ak, k, 256)) {
          /* lot 380: an early exit never leaves the key material */
          pdfcZero(k, sizeof k);
          pdfcZero(h, sizeof h);
          return -1;
        }
        uint8_t fk[32];
        PdfcScrub gFk(fk, sizeof fk);
        if (aesCbc(ak, zero, oe, 32, fk, false) != 0) {
          /* lot 390: a refusal leaves no round key and no key salt */
          pdfcZero(fk, sizeof fk);
          pdfcZero(&ak, sizeof ak);
          pdfcZero(k, sizeof k);
          pdfcZero(h, sizeof h);
          return -1;
        }
        memcpy(fileKey, fk, 32);
        *fileKeyLen = 32;
        pdfcZero(fk, sizeof fk);
        pdfcZero(&ak, sizeof ak);
        pdfcZero(k, sizeof k);
      }
      pdfcZero(h, sizeof h);
      return 0;
    }
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Algorithm 3.1 as an export: the object key of [obj]/[gen] into
   [out] ( capacity [outCap] >= 32 ), 0 on success, -1 on a bad
   argument. lot 381: [fkLen] is bounded to 1..32 like the other
   exports, an AESV3 answer copies the file key as it is. */
PDFC_EXPORT int pdfc_object_key(int scheme, int lengthBytes,
                                const uint8_t *fk, size_t fkLen, int32_t obj,
                                int32_t gen, uint8_t *out, size_t outCap,
                                size_t *outLen) {
  try {

    if (!fk || !out || !outLen || outCap < 32) return -1;
    /* lot 410: a refusal or a throw answers zero here, never the value
       the caller left on its own stack */
    *outLen = 0;
    if (fkLen == 0 || fkLen > 32) return -1;
    size_t n = 0;
    pdfcObjectKey(scheme, lengthBytes, fk, fkLen, (long long)obj,
                  (long long)gen, out, &n);
    if (n == 0) return -1;
    /* lot 382: algorithm 3.1 keeps min( n + 5, 16 ) bytes ( 10 for
       RC4-40, 16 for AESV2 and RC4-128, the file key itself for
       AESV3/GCM ): without this answer the caller could not know how
       many of the 32 bytes are the key and decrypted AES-128 streams
       in AES-256 with 16 bytes of uninitialised heap */
    *outLen = n;
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* One stream: 0 = decrypted into a malloc'd [*outBuf] ( release with
   pdfc_free ), 1 = the bytes refuse ( length, PKCS#7 padding ),
   -1 = bad argument. */
PDFC_EXPORT int pdfc_decrypt_stream(int scheme, const uint8_t *key,
                                    size_t keyLen, const uint8_t *raw,
                                    size_t n, uint8_t **outBuf,
                                    size_t *outLen) {
  try {

    if (!key || !raw || !outBuf || !outLen) return -1;
    /* lot 410: a refusal or a throw answers zero here, never the value
       the caller left on its own stack */
    *outBuf = nullptr;
    *outLen = 0;
    /* lot 375: keyLen 0 is a SIGFPE in the RC4 KSA; lot 379: the
       contract is 1..32 ( 5..16 RC4, 16/32 AES ), a longer length
       would read past the caller's key */
    if (keyLen == 0 || keyLen > 32) return -1;
    std::vector<uint8_t> out;
    if (!pdfcDecryptStream(scheme, key, keyLen, raw, n, out)) return 1;
    uint8_t *buf = (uint8_t *)malloc(out.size() > 0 ? out.size() : 1);
    if (!buf) return -1;
    if (!out.empty()) memcpy(buf, out.data(), out.size());
    *outBuf = buf;
    *outLen = out.size();
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* One stream with the object key derived inside ( algorithm 3.1 ):
   0 = decrypted, 1 = nothing answered, -1 = bad argument. lot 381:
   *fallbackUsed stays in the signature for the ABI and always reads 0,
   the raw file key fallback of the lots 367-380 decrypted with the
   object key of an AESV3 file, which IS that file key. */
PDFC_EXPORT int pdfc_decrypt_stream_auto(int scheme, int lengthBytes,
                                         const uint8_t *fk, size_t fkLen,
                                         int32_t obj, int32_t gen,
                                         const uint8_t *raw, size_t n,
                                         uint8_t **outBuf, size_t *outLen,
                                         int *fallbackUsed) {
  try {

    if (!fk || !raw || !outBuf || !outLen || !fallbackUsed) return -1;
    /* lot 410: a refusal or a throw answers zero here, never the value
       the caller left on its own stack */
    *outBuf = nullptr;
    *outLen = 0;
    *fallbackUsed = 0;
    /* lot 375: a zero file key length derives nothing; lot 379: the
       file key never exceeds 32 bytes */
    if (fkLen == 0 || fkLen > 32) return -1;
    std::vector<uint8_t> out;
    uint8_t key[32];
    size_t keyLen = 0;
    pdfcObjectKey(scheme, lengthBytes, fk, fkLen, (long long)obj,
                  (long long)gen, key, &keyLen);
    int ok = pdfcDecryptStream(scheme, key, keyLen, raw, n, out);
    pdfcZero(key, sizeof key);
    if (!ok) return 1;
    *fallbackUsed = 0;
    uint8_t *buf = (uint8_t *)malloc(out.size() > 0 ? out.size() : 1);
    if (!buf) return -1;
    if (!out.empty()) memcpy(buf, out.data(), out.size());
    *outBuf = buf;
    *outLen = out.size();
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* The /Perms proof: AES-256-CBC of the 16 bytes with a zero IV, the
   'adb' mark must ride at 8..10 or 9..11. 0 = decoded into *p and
   *encryptMetadata, -1 = bad argument ( null pointer, a key that is not
   32 bytes, an entry shorter than 16, lot 382 ), -2 = no 'adb' mark (
   the key proves nothing ). */
PDFC_EXPORT int pdfc_decrypt_perms(const uint8_t *fileKey, size_t fileKeyLen,
                                   const uint8_t *perms, size_t permsLen,
                                   int32_t *p, int *encryptMetadata) {
  try {

    if (!fileKey || !perms || !p || !encryptMetadata) return -1;
    /* lot 410: a refusal or a throw answers zero here, never the value
       the caller left on its own stack */
    *p = 0;
    *encryptMetadata = 0;
    /* lot 382: a wrong length is a bad ARGUMENT ( -1 ), not the absence
       of the 'adb' mark ( -2 ): the two causes shared one code and the
       caller could not tell a malformed call from a wrong key */
    if (fileKeyLen != 32 || permsLen < 16) return -1;
    AesKey ak;
    if (!aesExpand(ak, fileKey, 256)) return -1;
    uint8_t zero[16] = {0};
    uint8_t d[16];
    /* lot 390: one exit per cause, and every one of them wipes the round
       keys and the decoded block ( the two early returns used to leave the
       AES-256 schedule of the file key on the stack ) */
    const bool decoded = aesCbc(ak, zero, perms, 16, d, false) == 0;
    pdfcZero(&ak, sizeof ak);
    if (!decoded) {
      pdfcZero(d, sizeof d);
      return -1;
    }
    bool hasAdb = false;
    for (int i = 8; i + 3 <= 16; i++) {
      if (d[i] == 0x61 && d[i + 1] == 0x64 && d[i + 2] == 0x62) {
        hasAdb = true;
        break;
      }
    }
    if (!hasAdb) {
      pdfcZero(d, sizeof d);
      return -2;
    }
    uint32_t v = (uint32_t)d[0] | ((uint32_t)d[1] << 8) |
                 ((uint32_t)d[2] << 16) | ((uint32_t)d[3] << 24);
    *p = (int32_t)v;
    *encryptMetadata = d[8] == 0x54 ? 1 : 0;
    pdfcZero(d, sizeof d);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_md5(const uint8_t *in, size_t n, uint8_t out[16]) {
  try {

    /* lot 382: a null [in] of length 0 is the EMPTY message, which the
       Dart twin hashes: the old guard refused it and the two sides
       documented two contracts */
    if (!out || (!in && n > 0)) return -1;
    md5(in, n, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_sha256(const uint8_t *in, size_t n, uint8_t out[32]) {
  try {

    /* lot 390: a null [in] of length 0 is the EMPTY message, like
       pdfc_md5: the Dart twins hash an empty list, the two sides used to
       document two contracts */
    if (!out || (!in && n > 0)) return -1;
    sha256(in, n, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_sha384(const uint8_t *in, size_t n, uint8_t out[48]) {
  try {

    /* lot 390: a null [in] of length 0 is the EMPTY message, like
       pdfc_md5: the Dart twins hash an empty list, the two sides used to
       document two contracts */
    if (!out || (!in && n > 0)) return -1;
    sha384(in, n, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_sha512(const uint8_t *in, size_t n, uint8_t out[64]) {
  try {

    /* lot 390: a null [in] of length 0 is the EMPTY message, like
       pdfc_md5: the Dart twins hash an empty list, the two sides used to
       document two contracts */
    if (!out || (!in && n > 0)) return -1;
    sha512(in, n, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_rc4(const uint8_t *key, size_t keylen, const uint8_t *in,
                         size_t n, uint8_t *out) {
  try {

    if (!key || !in || !out || keylen < 1 || keylen > 256) return -1;
    rc4Crypt(key, keylen, in, n, out);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_aes_cbc_encrypt(const uint8_t *key, int keybits,
                                     const uint8_t iv[16], const uint8_t *in,
                                     size_t n, uint8_t *out) {
  try {

    if (!key || !iv || !in || !out || n % 16 != 0) return -1;
    AesKey ak;
    if (!aesExpand(ak, key, keybits)) return -1;
    int rc = aesCbc(ak, iv, in, n, out, true);
    pdfcZero(&ak, sizeof ak);
    return rc;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_aes_cbc_decrypt(const uint8_t *key, int keybits,
                                     const uint8_t iv[16], const uint8_t *in,
                                     size_t n, uint8_t *out) {
  try {

    if (!key || !iv || !in || !out || n % 16 != 0) return -1;
    AesKey ak;
    if (!aesExpand(ak, key, keybits)) return -1;
    int rc = aesCbc(ak, iv, in, n, out, false);
    pdfcZero(&ak, sizeof ak);
    return rc;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_aes_ecb_encrypt_block(const uint8_t *key, int keybits,
                                           const uint8_t in[16],
                                           uint8_t out[16]) {
  try {

    if (!key || !in || !out) return -1;
    AesKey ak;
    if (!aesExpand(ak, key, keybits)) return -1;
    aesEncryptBlock(ak, in, out);
    pdfcZero(&ak, sizeof ak);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_aes_ecb_decrypt_block(const uint8_t *key, int keybits,
                                           const uint8_t in[16],
                                           uint8_t out[16]) {
  try {

    if (!key || !in || !out) return -1;
    AesKey ak;
    if (!aesExpand(ak, key, keybits)) return -1;
    aesDecryptBlock(ak, in, out);
    pdfcZero(&ak, sizeof ak);
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

/* lot 433: one place turns a ciphertext buffer into the answer buffer, so
   the bytes export of the lot 367 and the memory pass of the lot 433
   cannot drift apart on the wipe, the allocation or the allClear flag.
   The input buffer is wiped and released whatever the answer, and so is
   the decrypted copy once the caller's buffer holds it: the peak of a
   pass is one whole file, never two. */
static int pdfcDecryptRaw(int scheme, int lengthBytes, int encryptMetadata,
                          const uint8_t *fileKey, size_t fileKeyLen,
                          std::string &raw, uint8_t **outBuf, size_t *outLen,
                          int *allClear, size_t *outCap = nullptr) {
  *outBuf = nullptr;
  *outLen = 0;
  *allClear = 0;
  /* lot 496: the _ex exports return the real malloc capacity beside the
     logical length. The old exports keep their ABI and pass nullptr. */
  if (outCap) *outCap = 0;
  std::string out;
  bool clear = false;
  pdfcDecryptPdfWalk(scheme, lengthBytes, encryptMetadata, fileKey, fileKeyLen,
                     raw, out, clear);
  if (!raw.empty()) pdfcZero(&raw[0], raw.size());
  std::string().swap(raw);
  /* the length is read BEFORE the buffer is released: the swap of the
     first draft emptied out and every pass answered an empty document
     ( 0 bytes, rc 0 ), which the smoke of the lot walks on */
  const size_t n = out.size();
  uint8_t *buf = (uint8_t *)malloc(n > 0 ? n : 1);
  if (!buf) {
    if (n > 0) pdfcZero(&out[0], n);
    return -1;
  }
  if (n > 0) memcpy(buf, out.data(), n);
  if (n > 0) pdfcZero(&out[0], n);
  std::string().swap(out);
  *outBuf = buf;
  *outLen = n;
  *allClear = clear ? 1 : 0;
  /* an empty answer still owns one malloc'd byte, never zero */
  if (outCap) *outCap = n > 0 ? n : 1;
  return 0;
}

PDFC_EXPORT int pdfc_decrypt_pdf(int scheme, int lengthBytes, int encryptMetadata,
                                 const uint8_t *fileKey, size_t fileKeyLen,
                                 const uint8_t *in, size_t inLen,
                                 uint8_t **outBuf, size_t *outLen,
                                 int *allClear) {
  try {

    if (!fileKey || !in || !outBuf || !outLen || !allClear) return -1;
    /* lot 410: a refusal or a throw answers zero here, never the value
       the caller left on its own stack */
    *outBuf = nullptr;
    *outLen = 0;
    *allClear = 0;
    /* lot 379: the file key is 5..16 ( R2-R4 ) or 32 ( R5/R6 ) */
    if (fileKeyLen == 0 || fileKeyLen > 32 || inLen == 0) return -1;
    /* lot 382: the AES-GCM scheme ( 8 ) walks the same file */
    if (scheme < 1 || (scheme > 5 && scheme != 8)) return -1;
    std::string raw((const char *)in, inLen);
    /* lot 433: the walk and the answer buffer live in ONE helper, shared
       with the memory pass of the session: the wipe, the allocation and
       the allClear flag cannot drift apart between the two entries. */
    return pdfcDecryptRaw(scheme, lengthBytes, encryptMetadata, fileKey,
                          fileKeyLen, raw, outBuf, outLen, allClear);
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* lot 496: the same whole-file walk with the actual allocation capacity.
   The extra output lets Dart validate outLen before asTypedList and wipe
   exactly the allocation with pdfc_free_secure. The cryptographic walk is
   the same pdfcDecryptRaw helper; no key, IV, padding or byte changes. */
PDFC_EXPORT int pdfc_decrypt_pdf_ex(int scheme, int lengthBytes, int encryptMetadata,
                                    const uint8_t *fileKey, size_t fileKeyLen,
                                    const uint8_t *in, size_t inLen,
                                    uint8_t **outBuf, size_t *outLen,
                                    int *allClear, size_t *outCap) {
  try {
    if (outCap) *outCap = 0;
    if (!fileKey || !in || !outBuf || !outLen || !allClear || !outCap) return -1;
    *outBuf = nullptr;
    *outLen = 0;
    *allClear = 0;
    if (fileKeyLen == 0 || fileKeyLen > 32 || inLen == 0) return -1;
    if (scheme < 1 || (scheme > 5 && scheme != 8)) return -1;
    std::string raw((const char *)in, inLen);
    return pdfcDecryptRaw(scheme, lengthBytes, encryptMetadata, fileKey,
                          fileKeyLen, raw, outBuf, outLen, allClear, outCap);
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* ---------------------------------------------------------------- */
/*  Lot 405: the two file helpers of pdfc_decrypt_pdf_file.          */
/* ---------------------------------------------------------------- */

#if defined(_WIN32)
/* The UTF-8 path [p] of [n] bytes as a wide path the Windows API opens.
   The extended-length prefix ( the four character device prefix of Win32 )
   lifts the 260 character limit and needs a fully qualified path ( a drive
   letter or a UNC share ): a relative path keeps none, and a path already
   carrying the prefix is left alone. */
static std::wstring pdfcWidePath(const uint8_t *p, size_t n) {
  if (p == nullptr || n == 0 || n > 32767) return std::wstring();
  const int wlen =
      MultiByteToWideChar(CP_UTF8, 0, (const char *)p, (int)n, nullptr, 0);
  if (wlen <= 0) return std::wstring();
  std::wstring w((size_t)wlen, L'\0');
  if (MultiByteToWideChar(CP_UTF8, 0, (const char *)p, (int)n, &w[0], wlen) !=
      wlen)
    return std::wstring();
  /* lot 410: the extended-length prefix turns the Win32 normalisation OFF,
     so a forward slash of a path a POSIX-shaped caller built stays a slash
     and every open fails ( ERROR_INVALID_NAME ) the moment the prefix is
     there. The smoke of the file pass found it: the same path answered
     without the prefix and refused with it. */
  for (size_t i = 0; i < w.size(); i++)
    if (w[i] == L'/') w[i] = L'\\';
  if (w.size() >= 4 && w.compare(0, 4, L"\\\\?\\") == 0) return w;
  const bool drive =
      w.size() >= 3 && w[1] == L':' &&
      ((w[0] >= L'A' && w[0] <= L'Z') || (w[0] >= L'a' && w[0] <= L'z'));
  if (drive) return std::wstring(L"\\\\?\\") + w;
  if (w.size() >= 2 && w[0] == L'\\' && w[1] == L'\\')
    return std::wstring(L"\\\\?\\UNC\\") + w.substr(2);
  return w;
}
#endif

/* Reads the whole file [path] into [out], false on any failure ( missing
   file, empty file, an allocation the machine cannot honour ). One read,
   the size first: the pass never grows the string by the read policy of a
   half megabyte at a time. */
static bool pdfcReadWholeFile(const uint8_t *path, size_t n,
                              std::string &out) {
  out.clear();
  if (path == nullptr || n == 0 || n > 32767) return false;
#if defined(_WIN32)
  const std::wstring w = pdfcWidePath(path, n);
  if (w.empty()) return false;
  HANDLE h = CreateFileW(w.c_str(), GENERIC_READ,
                         FILE_SHARE_READ | FILE_SHARE_WRITE, nullptr,
                         OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (h == INVALID_HANDLE_VALUE) return false;
  LARGE_INTEGER sz;
  if (!GetFileSizeEx(h, &sz) || sz.QuadPart <= 0) {
    CloseHandle(h);
    return false;
  }
  const unsigned long long want = (unsigned long long)sz.QuadPart;
  if (want > (unsigned long long)((size_t)-1) - 64ull) {
    CloseHandle(h);
    return false;
  }
  std::string buf;
  buf.resize((size_t)want);
  size_t got = 0;
  while (got < buf.size()) {
    const size_t left = buf.size() - got;
    DWORD chunk = (DWORD)(left > (size_t)(1u << 20) ? (size_t)(1u << 20) : left);
    DWORD rd = 0;
    if (!ReadFile(h, &buf[got], chunk, &rd, nullptr) || rd == 0) break;
    got += (size_t)rd;
  }
  CloseHandle(h);
  if (got != buf.size()) return false;
  out.swap(buf);
  return true;
#else
  const std::string name((const char *)path, n);
  FILE *f = std::fopen(name.c_str(), "rb");
  if (f == nullptr) return false;
  bool ok = false;
  if (std::fseek(f, 0, SEEK_END) == 0) {
    const long long size = (long long)std::ftell(f);
    if (size > 0 && std::fseek(f, 0, SEEK_SET) == 0) {
      std::string buf;
      buf.resize((size_t)size);
      const size_t got = std::fread(&buf[0], 1, (size_t)size, f);
      if (got == (size_t)size) {
        out.swap(buf);
        ok = true;
      }
    }
  }
  std::fclose(f);
  return ok;
#endif
}

/* Writes [data] to [path], truncating. The file is opened ONLY here, after
   the walk answered clear: a refused pass leaves no half written copy, and
   the caller keeps its own ciphertext. */
static bool pdfcWriteWholeFile(const uint8_t *path, size_t n,
                               const std::string &data) {
  if (path == nullptr || n == 0 || n > 32767) return false;
#if defined(_WIN32)
  const std::wstring w = pdfcWidePath(path, n);
  if (w.empty()) return false;
  HANDLE h = CreateFileW(w.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS,
                         FILE_ATTRIBUTE_NORMAL, nullptr);
  if (h == INVALID_HANDLE_VALUE) return false;
  size_t done = 0;
  while (done < data.size()) {
    const size_t left = data.size() - done;
    DWORD chunk = (DWORD)(left > (size_t)(1u << 20) ? (size_t)(1u << 20) : left);
    DWORD wr = 0;
    if (!WriteFile(h, data.data() + done, chunk, &wr, nullptr) || wr == 0) {
      CloseHandle(h);
      return false;
    }
    done += (size_t)wr;
  }
  CloseHandle(h);
  return true;
#else
  const std::string name((const char *)path, n);
  FILE *f = std::fopen(name.c_str(), "wb");
  if (f == nullptr) return false;
  bool ok = true;
  if (!data.empty())
    ok = std::fwrite(data.data(), 1, data.size(), f) == data.size();
  if (std::fclose(f) != 0) ok = false;
  return ok;
#endif
}

PDFC_EXPORT int pdfc_decrypt_pdf_file(
    int scheme, int lengthBytes, int encryptMetadata, const uint8_t *fileKey,
    size_t fileKeyLen, const uint8_t *inPath, size_t inPathLen,
    const uint8_t *outPath, size_t outPathLen, int *allClear) {
  try {

    if (!fileKey || !inPath || !outPath || !allClear) return -1;
    /* lot 410: a refusal or a throw answers zero here, never the value
       the caller left on its own stack */
    *allClear = 0;
    /* lot 379: the file key is 5..16 ( R2-R4 ) or 32 ( R5/R6 ) */
    if (fileKeyLen == 0 || fileKeyLen > 32) return -1;
    if (inPathLen == 0 || inPathLen > 32767 || outPathLen == 0 ||
        outPathLen > 32767)
      return -1;
    /* lot 382: the AES-GCM scheme ( 8 ) walks the same file */
    if (scheme < 1 || (scheme > 5 && scheme != 8)) return -1;
    /* one file cannot be both: the writer would truncate the ciphertext the
       reader is about to read */
    if (inPathLen == outPathLen && std::memcmp(inPath, outPath, inPathLen) == 0)
      return -1;
    std::string raw;
    if (!pdfcReadWholeFile(inPath, inPathLen, raw)) return -1;
    std::string out;
    bool clear = false;
    pdfcDecryptPdfWalk(scheme, lengthBytes, encryptMetadata, fileKey, fileKeyLen,
                       raw, out, clear);
    /* the ciphertext copy leaves the heap before the answer is written: the
       peak of a 500 MB pass is the file plus the copy, not four buffers */
    if (!raw.empty()) pdfcZero(&raw[0], raw.size());
    std::string().swap(raw);
    if (!clear) {
      /* a refused pass answered the ORIGINAL bytes: writing them would copy
         the file the caller already has */
      if (!out.empty()) pdfcZero(&out[0], out.size());
      std::string().swap(out);
      return 1;
    }
    const bool wrote = pdfcWriteWholeFile(outPath, outPathLen, out);
    if (!out.empty()) pdfcZero(&out[0], out.size());
    std::string().swap(out);
    if (!wrote) return -1;
    *allClear = 1;
    return 0;

  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT void pdfc_free(void *p) {
  try {
   free(p); 
  } catch (...) { pdfcRecordFailure(__func__); return; }
}

/* lot 390: the answer of pdfc_decrypt_pdf is a decrypted document and the
   caller knows its length: the buffer leaves zeroed instead of free for the
   next allocation of the process to read. pdfc_free stays for the callers
   that only hold the pointer ( the bytes of one stream ). */
PDFC_EXPORT void pdfc_free_secure(void *p, size_t n) {
  try {
    if (!p) return;
    pdfcZero(p, n);
    free(p);
  } catch (...) { pdfcRecordFailure(__func__); return; }
}

/* ---------------------------------------------------------------- */
/*  Lot 411: the session, the file key NEVER in Dart.                 */
/*  The standard security handler derives the file key from the      */
/*  password inside the core and KEEPS it there: the caller holds an */
/*  opaque handle and never a key. The two uses the render worker had */
/*  of a Dart-held key keep working without one Dart byte of it, the  */
/*  file to file pass of the lot 405 and the /Contents of a signature */
/*  of the lot 372, both routed through the handle.                   */
/* ---------------------------------------------------------------- */

namespace {

/* One open document: the scheme of the walk, the flag of the metadata
   and the file key. The key lives in a heap block the registry owns and
   every path that frees the block zeroes it first. */
struct PdfcSession {
  int scheme;
  int lengthBytes;
  int encryptMetadata;
  int locked;
  size_t fkLen;
  uint8_t fk[32];

  /* lot 469: the table of the GHASH of the key, built once for the
     session. The streams of an AESV3 file all carry the file key
     ( lot 381 ), so the table never changes and the 512 bit by bit
     steps of its build left the fast path. The mutex guards the table,
     not the key: two threads may decrypt two objects, but they share
     the one cache. */
  GhashCache gc;
  std::mutex gcLock;

  /* Lot 431: the destructor is the ONE place that unlocks and wipes the
     key, whatever path the caller took ( a close, a failed pass, the
     death of the worker ). A close no longer zeroes a block another
     thread may still be reading. */
  ~PdfcSession() {
    pdfcUnlockMemory(fk, sizeof fk);
    pdfcZero(fk, sizeof fk);
    ghashCacheClear(gc);
  }
};

/* The registry. The handle is a COUNTER, never a pointer: a stale or
   twice closed handle answers -3 instead of walking freed memory, and a
   close that races an open cannot hand back a block a running call still
   reads. Dart isolates are threads of ONE process and two render workers
   open at the same time, so the map is guarded. */
std::mutex gSessionLock;
std::map<uint64_t, std::shared_ptr<PdfcSession>> gSessions;
uint64_t gSessionNext = 1;

/* lot 431: the find answers a shared_ptr, not the raw pointer it used to.
   The guard of the map ended before the caller read the key, so a close
   that ran in between deleted the session under a running pass: two
   workers are two threads of one process. The session now lives until the
   last holder lets it go. */
std::shared_ptr<PdfcSession> pdfcSessionFind(uint64_t h) {
  std::lock_guard<std::mutex> guard(gSessionLock);
  std::map<uint64_t, std::shared_ptr<PdfcSession>>::iterator it =
      gSessions.find(h);
  if (it == gSessions.end()) return std::shared_ptr<PdfcSession>();
  return it->second;
}

/* lot 432: ONE place mints a session from a key, so the password path of
   the lot 411 ( pdfc_session_open ) and the adopted key of the lot 432
   cannot drift apart on the bounds, the lock or the registry. Answers 0
   when an argument is refused or the allocation fails: no handle, no row,
   nothing to close. */
uint64_t pdfcSessionMint(int scheme, int lengthBytes, int encryptMetadata,
                         const uint8_t *fk, size_t fkLen) {
  if (!fk || fkLen == 0 || fkLen > sizeof(PdfcSession::fk)) return 0;
  /* a scheme no walk decrypts would only carry a key nobody can use */
  if (scheme < 1 || (scheme > 5 && scheme != 8)) return 0;
  std::shared_ptr<PdfcSession> s(new (std::nothrow) PdfcSession());
  if (!s) return 0;
  s->scheme = scheme;
  s->lengthBytes = lengthBytes;
  s->encryptMetadata = encryptMetadata;
  s->locked = 0;
  s->fkLen = fkLen;
  memcpy(s->fk, fk, fkLen);
  /* lot 431: the key rides on pages the OS keeps out of a core dump and,
     where it can, out of the swap ( VirtualLock under Windows, mlock
     elsewhere, MADV_DONTDUMP on Linux ). A refusal of the OS is not a
     failure of the open: the destructor wipes the key whatever happened,
     and the probe of the smoke says what this machine answered. */
  s->locked = pdfcLockMemory(s->fk, sizeof s->fk) ? 1 : 0;
  uint64_t h = 0;
  {
    std::lock_guard<std::mutex> guard(gSessionLock);
    h = gSessionNext++;
    gSessions[h] = s;
  }
  return h;
}

}  // namespace

/* Opens a session: the whole password check of pdfc_check_password, and
   the file key it derives stays HERE. Answers 0 when the password opens
   nothing, when the arguments are refused or when the allocation fails
   ( the caller then keeps its Dart twin ), a non-zero handle otherwise.
   *userOk / *ownerOk say which side opened, like the export of the
   lot 369. The password buffer is never kept: it dies with the call. */
PDFC_EXPORT uint64_t pdfc_session_open(
    int scheme, int r, int lengthBytes, int32_t p, int encryptMetadata,
    const uint8_t *u, size_t uLen, const uint8_t *o, size_t oLen,
    const uint8_t *ue, size_t ueLen, const uint8_t *oe, size_t oeLen,
    const uint8_t *id0, size_t id0Len, const uint8_t *pw, size_t pwLen,
    int *userOk, int *ownerOk) {
  try {
    if (userOk) *userOk = 0;
    if (ownerOk) *ownerOk = 0;
    /* a scheme no walk decrypts would only carry a key nobody can use */
    if (scheme < 1 || (scheme > 5 && scheme != 8)) return 0;
    uint8_t fk[32];
    PdfcScrub gFk(fk, sizeof fk);
    size_t fkLen = 0;
    int user = 0;
    int owner = 0;
    const int rc = pdfc_check_password(
        scheme, r, lengthBytes, p, encryptMetadata, u, uLen, o, oLen, ue, ueLen,
        oe, oeLen, id0, id0Len, pw, pwLen, &user, &owner, fk, &fkLen,
        sizeof fk);
    if (userOk) *userOk = user;
    if (ownerOk) *ownerOk = owner;
    if (rc < 0 || fkLen == 0 || fkLen > sizeof fk) return 0;
    /* lot 432: the registry, the bounds and the lock live in ONE helper,
       shared with pdfc_session_adopt: two entries, one way to mint. */
    return pdfcSessionMint(scheme, lengthBytes, encryptMetadata, fk, fkLen);
  } catch (...) { return pdfcFail(__func__, (uint64_t)0); }
}

/* lot 432: opens a session from a file key the caller ALREADY derived ( the
   check of the lots 369-382 answered it, the worker keeps it for the pass
   of the lot 405 ). The password path of the lot 411 walked 2.B a second
   time for a key it had: an opening of a large document paid the whole
   derivation twice. Same bounds, same lock, same registry and the same
   wipe as the password path; no verdict to report, so 0 says "refused,
   keep your Dart twin" and nothing else. */
PDFC_EXPORT uint64_t pdfc_session_adopt(int scheme, int lengthBytes,
                                        int encryptMetadata,
                                        const uint8_t *fk, size_t fkLen) {
  try {
    return pdfcSessionMint(scheme, lengthBytes, encryptMetadata, fk, fkLen);
  } catch (...) { return pdfcFail(__func__, (uint64_t)0); }
}

/* The file to file pass of the lot 405 with the key of the session: same
   arguments, same answers ( 0 = the clear copy is written with *allClear
   = 1, 1 = the pass refused the file and wrote nothing, -1 = the
   arguments or the disk ), plus -2 for an unknown or closed handle. */
PDFC_EXPORT int pdfc_session_decrypt_file(uint64_t h, const uint8_t *inPath,
                                          size_t inPathLen,
                                          const uint8_t *outPath,
                                          size_t outPathLen, int *allClear) {
  try {
    if (!allClear) return -1;
    *allClear = 0;
    std::shared_ptr<PdfcSession> s = pdfcSessionFind(h);
    if (s == nullptr) return -2;
    return pdfc_decrypt_pdf_file(s->scheme, s->lengthBytes, s->encryptMetadata,
                                 s->fk, s->fkLen, inPath, inPathLen, outPath,
                                 outPathLen, allClear);
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* lot 433: the whole document in memory, the ciphertext read by PATH and
   the key of the session. 0 = decrypted into a malloc'd *outBuf the caller
   releases with pdfc_free_secure ( which wipes it ), 1 = the pass refused
   the file, -1 = a bad argument, an unreadable file or no memory, -2 = an
   unknown or closed handle. The clear text lives in the caller's buffer and
   in nothing else: the worker feeds pdfium from it and writes no copy. */
PDFC_EXPORT int pdfc_session_decrypt_pdf(uint64_t h, const uint8_t *inPath,
                                         size_t inPathLen, uint8_t **outBuf,
                                         size_t *outLen, int *allClear) {
  try {
    if (outBuf) *outBuf = nullptr;
    if (outLen) *outLen = 0;
    if (allClear) *allClear = 0;
    if (!inPath || !outBuf || !outLen || !allClear) return -1;
    std::shared_ptr<PdfcSession> s = pdfcSessionFind(h);
    if (s == nullptr) return -2;
    std::string raw;
    /* the ciphertext is read by the core: 500 MB never crosses the Dart
       heap on the way in, only the clear document on the way out */
    if (!pdfcReadWholeFile(inPath, inPathLen, raw)) return -1;
    return pdfcDecryptRaw(s->scheme, s->lengthBytes, s->encryptMetadata,
                          s->fk, s->fkLen, raw, outBuf, outLen, allClear);
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* lot 496: session whole-file answer with its real allocation capacity.
   This export reads the same file and calls the same pdfcDecryptRaw walk
   as pdfc_session_decrypt_pdf; only the ABI answer gains outCap. */
PDFC_EXPORT int pdfc_session_decrypt_pdf_ex(uint64_t h, const uint8_t *inPath,
                                            size_t inPathLen, uint8_t **outBuf,
                                            size_t *outLen, int *allClear,
                                            size_t *outCap) {
  try {
    if (outBuf) *outBuf = nullptr;
    if (outLen) *outLen = 0;
    if (allClear) *allClear = 0;
    if (outCap) *outCap = 0;
    if (!inPath || !outBuf || !outLen || !allClear || !outCap) return -1;
    std::shared_ptr<PdfcSession> s = pdfcSessionFind(h);
    if (s == nullptr) return -2;
    std::string raw;
    if (!pdfcReadWholeFile(inPath, inPathLen, raw)) return -1;
    return pdfcDecryptRaw(s->scheme, s->lengthBytes, s->encryptMetadata,
                          s->fk, s->fkLen, raw, outBuf, outLen, allClear,
                          outCap);
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* One stream with the object key of algorithm 3.1 derived from the key of
   the session ( the /Contents of a signature, a test ): 0 = decrypted
   into a malloc'd *outBuf the caller releases with pdfc_free, 1 = the
   bytes refuse ( the tag of an AES-GCM stream does not authenticate, the
   PKCS#7 padding is wrong ), -1 = a bad argument, -2 = an unknown or
   closed handle. */
PDFC_EXPORT int pdfc_session_decrypt_stream(uint64_t h, int32_t obj,
                                            int32_t gen, const uint8_t *raw,
                                            size_t n, uint8_t **outBuf,
                                            size_t *outLen, int *fallbackUsed) {
  try {
    if (outBuf) *outBuf = nullptr;
    if (outLen) *outLen = 0;
    if (fallbackUsed) *fallbackUsed = 0;
    if (!raw || !outBuf || !outLen) return -1;
    std::shared_ptr<PdfcSession> s = pdfcSessionFind(h);
    if (s == nullptr) return -2;
    std::vector<uint8_t> out;
    /* lot 469: the cache of the session answers the table, the guard keeps
       two streams from building it at the same time */
    std::lock_guard<std::mutex> guard(s->gcLock);
    const int ok = pdfcDecryptAuto(s->scheme, s->lengthBytes, s->fk, s->fkLen,
                                   (long long)obj, (long long)gen, raw, n, out,
                                   &s->gc);
    if (ok != 1) {
      if (!out.empty()) pdfcZero(&out[0], out.size());
      return 1;
    }
    uint8_t *buf = (uint8_t *)malloc(out.empty() ? 1 : out.size());
    if (buf == nullptr) {
      if (!out.empty()) pdfcZero(&out[0], out.size());
      return -1;
    }
    if (!out.empty()) memcpy(buf, &out[0], out.size());
    *outBuf = buf;
    *outLen = out.size();
    if (!out.empty()) pdfcZero(&out[0], out.size());
    return 0;
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Releases a session: the key leaves zeroed. Answers 0, -3 for an unknown
   or already closed handle ( closing twice is a bug of the caller that
   never walks freed memory ). */
PDFC_EXPORT int pdfc_session_close(uint64_t h) {
  try {
    /* lot 431: removing the handle is all a close does. The session leaves
       with the last holder, and its destructor unlocks and wipes the key: a
       close that races an in-flight pass can no longer wipe a key that pass
       is reading. */
    std::lock_guard<std::mutex> guard(gSessionLock);
    std::map<uint64_t, std::shared_ptr<PdfcSession>>::iterator it =
        gSessions.find(h);
    if (it == gSessions.end()) return -3;
    gSessions.erase(it);
    return 0;
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Lot 494: the lock of the key pages, read from the outside. The smoke
   of the lot 431 proved it through pdfc_test_session_locked; this export
   answers the app, so the report of a run says whether the OS really locked
   the pages instead of describing the promise. */
PDFC_EXPORT int pdfc_session_locked(uint64_t h) {
  try {
    std::shared_ptr<PdfcSession> s = pdfcSessionFind(h);
    if (!s) return -3;
    return s->locked;
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Lot 603: the inflate of the core for the docinfo scan of the worker,
   the export of the lot 409 walk ( the fuzz hook of the lot 432 stays a
   seam of the CI builds alone ). The worker reads the object streams of
   the skeleton through this door: 0 = decoded, 1 = the stream refuses
   ( a cap run over included ), -1 = a bad argument; the caller releases
   the buffer with pdfc_free. The plain content of a document is no
   secret, the zeroing of the test hook answers the streams of the
   decrypt pass alone. */
PDFC_EXPORT int pdfc_inflate(const uint8_t *in, size_t n,
                            uint8_t **outBuf, size_t *outLen,
                            size_t cap) {
  try {
    if (outBuf) *outBuf = nullptr;
    if (outLen) *outLen = 0;
    if (!in || !outBuf || !outLen) return -1;
    std::string plain;
    if (!pdfcInflate(in, n, plain, cap)) return 1;
    const size_t size = plain.empty() ? 1 : plain.size();
    uint8_t *buf = static_cast<uint8_t *>(malloc(size));
    if (buf == nullptr) return -1;
    if (!plain.empty()) {
      memcpy(buf, plain.data(), plain.size());
    }
    *outBuf = buf;
    *outLen = plain.size();
    return 0;
  } catch (...) { return pdfcFail(__func__, -1); }
}

/* Lot 604: the RSA PKCS#1 v1.5 verification of the signature core.
   The worker walks the CMS of a /Sig dictionary and the certificates
   of its bundle; the public operation sig^e mod n and the EMSA compare
   live here, beside the hashes and the ciphers, so the smoke proves
   them on every platform. The walk never reads a secret: the
   exponentiation runs Montgomery multiplication on 32-bit limbs, the
   modulus is odd ( every RSA modulus is ), the keys stay under 1024
   bytes ( past every real certificate ), and the compare walks every
   byte of the block whatever it finds. */
namespace {

/* the big integers of the walk, least significant 32-bit limb first */
typedef std::vector<uint32_t> RsaLimbs;

void RsaFromBe(const uint8_t *bytes, size_t n, RsaLimbs *out) {
  out->assign((n + 3) / 4, 0);
  for (size_t i = 0; i < n; ++i) {
    (*out)[i / 4] |= static_cast<uint32_t>(bytes[n - 1 - i])
                     << ((i % 4) * 8);
  }
}

void RsaToBe(const RsaLimbs &a, uint8_t *out, size_t n) {
  for (size_t i = 0; i < n; ++i) {
    out[n - 1 - i] = static_cast<uint8_t>(a[i / 4] >> ((i % 4) * 8));
  }
}

/* n' = -n^-1 mod 2^32, the modulus odd so the inverse exists */
uint32_t RsaMontPrime(uint32_t n0) {
  uint32_t x = 1; /* five Newton steps cover the whole word */
  for (int i = 0; i < 5; ++i) {
    x *= 2 - n0 * x;
  }
  return 0 - x;
}

/* a < n, both walking the same limb count */
bool RsaLess(const RsaLimbs &a, const RsaLimbs &n) {
  for (size_t j = n.size(); j-- > 0;) {
    if (a[j] != n[j]) {
      return a[j] < n[j];
    }
  }
  return false;
}

/* r = a * b * R^-1 mod n, with a and b inside [0, n): the CIOS walk,
   one limb of a at a time, the low word of the reduction folded into
   the carry so nothing wider than 96 bits ever lives */
void RsaMontMul(const RsaLimbs &a, const RsaLimbs &b, const RsaLimbs &n,
                uint32_t nprime, RsaLimbs *r) {
  const size_t s = n.size();
  RsaLimbs t(s + 2, 0);
  for (size_t i = 0; i < s; ++i) {
    uint64_t carry = 0;
    for (size_t j = 0; j < s; ++j) {
      const uint64_t cur = t[j] + (uint64_t)a[i] * b[j] + carry;
      t[j] = static_cast<uint32_t>(cur);
      carry = cur >> 32;
    }
    uint64_t cur = t[s] + carry;
    t[s] = static_cast<uint32_t>(cur);
    carry = cur >> 32;
    t[s + 1] += static_cast<uint32_t>(carry);
    const uint32_t m = t[0] * nprime;
    uint64_t fold = t[0] + (uint64_t)m * n[0];
    carry = fold >> 32;
    for (size_t j = 1; j < s; ++j) {
      const uint64_t walk = t[j] + (uint64_t)m * n[j] + carry;
      t[j - 1] = static_cast<uint32_t>(walk);
      carry = walk >> 32;
    }
    cur = t[s] + carry;
    t[s - 1] = static_cast<uint32_t>(cur);
    carry = cur >> 32;
    t[s] = t[s + 1] + static_cast<uint32_t>(carry);
    t[s + 1] = 0;
  }
  /* the last carry leaves at most one limb past n: compare from the
     top, subtract once when t walks past the modulus */
  bool over = t[s] != 0;
  for (size_t j = s; j-- > 0;) {
    if (t[j] != n[j]) {
      over = over || t[j] > n[j];
      break;
    }
  }
  if (over) {
    uint64_t borrow = 0;
    for (size_t j = 0; j < s; ++j) {
      const uint64_t cur = (uint64_t)t[j] - n[j] - borrow;
      t[j] = static_cast<uint32_t>(cur);
      borrow = (cur >> 32) & 1;
    }
  }
  r->assign(t.begin(), t.begin() + s);
}

/* x = 2x mod n, one step of the plain walk that lifts a value into
   the Montgomery form */
RsaLimbs RsaDoubleMod(const RsaLimbs &x, const RsaLimbs &n) {
  const size_t s = n.size();
  RsaLimbs r(s, 0);
  uint32_t carry = 0;
  for (size_t j = 0; j < s; ++j) {
    const uint64_t cur = (uint64_t)x[j] * 2 + carry;
    r[j] = static_cast<uint32_t>(cur);
    carry = static_cast<uint32_t>(cur >> 32);
  }
  if (carry != 0 || !RsaLess(r, n)) {
    uint64_t borrow = 0;
    for (size_t j = 0; j < s; ++j) {
      const uint64_t cur = (uint64_t)r[j] - n[j] - borrow;
      r[j] = static_cast<uint32_t>(cur);
      borrow = (cur >> 32) & 1;
    }
  }
  return r;
}

/* sig^e mod n on the Montgomery walk: the hat form of the signature
   lifts by 32 * s doublings, the exponent squares below its leading
   bit, and the last fold brings the plain value home */
RsaLimbs RsaModPow(const RsaLimbs &n, const RsaLimbs &e,
                   const RsaLimbs &sig) {
  const size_t s = n.size();
  const uint32_t nprime = RsaMontPrime(n[0]);
  RsaLimbs shat = sig;
  for (size_t k = 0; k < 32 * s; ++k) {
    shat = RsaDoubleMod(shat, n);
  }
  RsaLimbs x = shat;
  int msb = -1;
  for (size_t i = e.size(); i-- > 0;) {
    for (int b = 31; b >= 0; --b) {
      if ((e[i] >> b) & 1) {
        msb = static_cast<int>(i * 32 + b);
        break;
      }
    }
    if (msb >= 0) {
      break;
    }
  }
  for (int bit = msb - 1; bit >= 0; --bit) {
    RsaLimbs sq;
    RsaMontMul(x, x, n, nprime, &sq);
    x = sq;
    if ((e[bit / 32] >> (bit % 32)) & 1) {
      RsaLimbs mul;
      RsaMontMul(x, shat, n, nprime, &mul);
      x = mul;
    }
  }
  RsaLimbs one(s, 0);
  one[0] = 1;
  RsaLimbs out;
  RsaMontMul(x, one, n, nprime, &out);
  return out;
}

/* the DigestInfo prefixes of EMSA-PKCS1-v1_5, 19 bytes each */
const uint8_t kDigestInfo[3][19] = {
    {0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
     0x65, 0x03, 0x04, 0x02, 0x01, 0x05, 0x00, 0x04, 0x20},
    {0x30, 0x41, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
     0x65, 0x03, 0x04, 0x02, 0x02, 0x05, 0x00, 0x04, 0x30},
    {0x30, 0x51, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01,
     0x65, 0x03, 0x04, 0x02, 0x03, 0x05, 0x00, 0x04, 0x40},
};

}  /* namespace */

/* the public door of the RSA walk: 1 the block matches the digest,
   0 it does not, -1 the caller handed it nonsense */
PDFC_EXPORT int pdfc_rsa_verify(const uint8_t *n, size_t n_len,
                                const uint8_t *e, size_t e_len,
                                const uint8_t *sig, size_t sig_len,
                                int digest_alg,
                                const uint8_t *digest, size_t digest_len) {
  try {
    if (n == NULL || e == NULL || sig == NULL || digest == NULL) {
      return -1;
    }
    if (n_len == 0 || n_len > 1024) {
      return -1;
    }
    if ((n[n_len - 1] & 1) == 0) {
      return -1;  /* every RSA modulus is odd */
    }
    if (e_len == 0 || e_len > 8) {
      return -1;
    }
    uint64_t ev = 0;
    for (size_t i = 0; i < e_len; ++i) {
      ev = (ev << 8) | e[i];
    }
    if (ev < 3) {
      return -1;
    }
    if (sig_len != n_len) {
      return 0;  /* the block carries k bytes, nothing else */
    }
    if (digest_alg < 0 || digest_alg > 2) {
      return -1;
    }
    const size_t want = digest_alg == 0 ? 32 : digest_alg == 1 ? 48 : 64;
    if (digest_len != want) {
      return -1;
    }
    RsaLimbs nn;
    RsaFromBe(n, n_len, &nn);
    RsaLimbs ee;
    RsaFromBe(e, e_len, &ee);
    RsaLimbs ss;
    RsaFromBe(sig, sig_len, &ss);
    const RsaLimbs mm = RsaModPow(nn, ee, ss);
    uint8_t em[1024];
    RsaToBe(mm, em, n_len);
    /* EMSA-PKCS1-v1_5: 00 01, at least eight 0xff, 00, DigestInfo */
    if (em[0] != 0x00 || em[1] != 0x01) {
      return 0;
    }
    size_t i = 2;
    while (i < n_len && em[i] == 0xff) {
      ++i;
    }
    if (i < 10 || i >= n_len || em[i] != 0x00) {
      return 0;  /* the padding walks at least eight bytes */
    }
    ++i;
    if (n_len != i + 19 + want) {
      return 0;
    }
    for (size_t j = 0; j < 19; ++j) {
      if (em[i + j] != kDigestInfo[digest_alg][j]) {
        return 0;
      }
    }
    for (size_t j = 0; j < want; ++j) {
      if (em[i + 19 + j] != digest[j]) {
        return 0;
      }
    }
    return 1;
  } catch (...) {
    pdfcFail(__func__, -1);
    return -1;
  }
}

#if defined(PDFC_TEST_HOOKS)
/* The seams of the smoke ( -DPDFC_TEST_HOOKS, the CI only; no build of the
   app defines it ): a way to throw on purpose and a way to read the lock
   of a session, so the message and the locked pages of the lot 431 are
   PROVEN by the job instead of described in a comment. */
PDFC_EXPORT int pdfc_test_throw(void) {
  try {
    throw std::runtime_error("pdfc_test_throw: the seam");
  } catch (...) { return pdfcFail(__func__, -1); }
}

PDFC_EXPORT int pdfc_test_session_locked(uint64_t h) {
  std::shared_ptr<PdfcSession> s = pdfcSessionFind(h);
  return s ? s->locked : -1;
}
#endif

/* lot 432: the inflate of the core, handed to its own fuzz. The reader
   decodes every /FlateDecode stream of a document it did not write: the
   walk of zlib is where a crafted stream turns into an overrun, a hang or
   a clear of the wrong length, and the smoke of the lots before only read
   streams written by hand, all of them valid. The hook answers the split
   the pass itself reads ( 0 = decoded, 1 = refused, -1 = a bad argument )
   and hands back a buffer the caller releases with pdfc_free_secure. It
   exists only in a build that defines PDFC_TEST_HOOKS: the export table of
   a release build carries none of it. */
#if defined(PDFC_TEST_HOOKS)
PDFC_EXPORT int pdfc_test_inflate(const uint8_t *in, size_t n,
                                  uint8_t **outBuf, size_t *outLen,
                                  size_t cap) {
  try {
    if (outBuf) *outBuf = nullptr;
    if (outLen) *outLen = 0;
    if (!in || !outBuf || !outLen) return -1;
    std::string plain;
    if (!pdfcInflate(in, n, plain, cap)) {
      if (!plain.empty()) pdfcZero(&plain[0], plain.size());
      return 1;
    }
    const size_t size = plain.empty() ? 1 : plain.size();
    uint8_t *buf = static_cast<uint8_t *>(malloc(size));
    if (buf == nullptr) {
      if (!plain.empty()) pdfcZero(&plain[0], plain.size());
      return -1;
    }
    if (!plain.empty()) {
      memcpy(buf, plain.data(), plain.size());
      pdfcZero(&plain[0], plain.size());
    }
    *outBuf = buf;
    *outLen = plain.size();
    return 0;
  } catch (...) { return pdfcFail(__func__, -1); }
}
#endif /* PDFC_TEST_HOOKS */

