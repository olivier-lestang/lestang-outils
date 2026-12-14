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
   Lot 404: the /Metadata stream of an /EncryptMetadata false file is
   named by the PAIR /Type /Metadata of its own header, not by the bare
   substring '/Metadata' ( a '/Producer (/Metadata de test)' made the
   walk copy an ENCRYPTED stream verbatim and declare the pass clear );
   the header scans read the WINDOW of the object in place instead of a
   substr of up to 8 KiB per stream, and the stream regions are searched
   by bisection ( the linear walk compared every region of the file per
   token ).
   SPDX-License-Identifier: MIT. */
#include "pdf_crypt_native.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <string>
#include <vector>

namespace {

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

void shiftRows(uint8_t s[16]) {
  uint8_t t[16];
  memcpy(t, s, 16);
  for (int r = 1; r < 4; r++)
    for (int c = 0; c < 4; c++) s[r + 4 * c] = t[r + 4 * ((c + r) % 4)];
}

void invShiftRows(uint8_t s[16]) {
  uint8_t t[16];
  memcpy(t, s, 16);
  for (int r = 1; r < 4; r++)
    for (int c = 0; c < 4; c++) s[r + 4 * c] = t[r + 4 * ((c - r + 4) % 4)];
}

void mixColumns(uint8_t s[16]) {
  for (int c = 0; c < 4; c++) {
    const uint8_t a0 = s[0 + 4 * c], a1 = s[1 + 4 * c], a2 = s[2 + 4 * c],
                  a3 = s[3 + 4 * c];
    s[0 + 4 * c] = gfMul(a0, 2) ^ gfMul(a1, 3) ^ a2 ^ a3;
    s[1 + 4 * c] = a0 ^ gfMul(a1, 2) ^ gfMul(a2, 3) ^ a3;
    s[2 + 4 * c] = a0 ^ a1 ^ gfMul(a2, 2) ^ gfMul(a3, 3);
    s[3 + 4 * c] = gfMul(a0, 3) ^ a1 ^ a2 ^ gfMul(a3, 2);
  }
}

void invMixColumns(uint8_t s[16]) {
  for (int c = 0; c < 4; c++) {
    const uint8_t a0 = s[0 + 4 * c], a1 = s[1 + 4 * c], a2 = s[2 + 4 * c],
                  a3 = s[3 + 4 * c];
    s[0 + 4 * c] = gfMul(a0, 14) ^ gfMul(a1, 11) ^ gfMul(a2, 13) ^ gfMul(a3, 9);
    s[1 + 4 * c] = gfMul(a0, 9) ^ gfMul(a1, 14) ^ gfMul(a2, 11) ^ gfMul(a3, 13);
    s[2 + 4 * c] = gfMul(a0, 13) ^ gfMul(a1, 9) ^ gfMul(a2, 14) ^ gfMul(a3, 11);
    s[3 + 4 * c] = gfMul(a0, 11) ^ gfMul(a1, 13) ^ gfMul(a2, 9) ^ gfMul(a3, 14);
  }
}

void aesEncryptBlock(const AesKey &ak, const uint8_t in[16], uint8_t out[16]) {
  const SBoxes &sb = sboxes();
  uint8_t s[16];
  memcpy(s, in, 16);
  addRoundKey(s, ak, 0);
  for (int rnd = 1; rnd < ak.rounds; rnd++) {
    subBytes(s, sb.s);
    shiftRows(s);
    mixColumns(s);
    addRoundKey(s, ak, rnd);
  }
  subBytes(s, sb.s);
  shiftRows(s);
  addRoundKey(s, ak, ak.rounds);
  memcpy(out, s, 16);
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

int aesCbc(const AesKey &ak, const uint8_t iv[16], const uint8_t *in, size_t n,
           uint8_t *out, bool encrypt) {
  if (n % 16 != 0) return -1;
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
int aesGcmDecrypt(const AesKey &ak, const uint8_t iv[12], const uint8_t *in,
                  size_t n, const uint8_t *tag, uint8_t *out) {
  uint8_t h[16];
  uint8_t zero[16];
  uint8_t y[16];
  uint8_t j0[16];
  uint8_t mask[16];
  size_t full = n & ~(size_t)15;
  memset(zero, 0, 16);
  aesEncryptBlock(ak, zero, h);
  memcpy(j0, iv, 12);
  j0[12] = 0;
  j0[13] = 0;
  j0[14] = 0;
  j0[15] = 1;
  memset(y, 0, 16);
  for (size_t i = 0; i < full; i += 16) ghashBlock(y, h, in + i);
  if (n > full) {
    uint8_t tail[16];
    memset(tail, 0, 16);
    memcpy(tail, in + full, n - full);
    ghashBlock(y, h, tail);
    pdfcZero(tail, sizeof tail);
  }
  {
    /* the length block: no AAD, then the ciphertext bit length */
    uint8_t lens[16];
    memset(lens, 0, 16);
    storeBE64(lens + 8, (uint64_t)n * 8);
    ghashBlock(y, h, lens);
    pdfcZero(lens, sizeof lens);
  }
  aesEncryptBlock(ak, j0, mask);
  for (int i = 0; i < 16; i++) mask[i] = (uint8_t)(mask[i] ^ y[i]);
  const bool ok = pdfcEqCt(mask, tag, 16) != 0;
  pdfcZero(mask, sizeof mask);
  pdfcZero(y, sizeof y);
  pdfcZero(h, sizeof h);
  pdfcZero(j0, sizeof j0);
  if (!ok) return 0;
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
                      std::vector<uint8_t> &out) {
  if (pdfcSchemeGcm(scheme)) {
    /* lot 382: IV 12 bytes || ciphertext || tag 16, no padding, and the
       tag is the only proof the key is the right one */
    if (keyLen != 32 || n < 28) return 0;
    AesKey ak;
    if (!aesExpand(ak, key, 256)) return 0;
    std::vector<uint8_t> d(n - 28);
    int ok = d.empty() ? 1 : 0;
    if (!d.empty()) {
      ok = aesGcmDecrypt(ak, raw, raw + 12, d.size(), raw + n - 16, d.data());
    } else {
      /* an empty content still carries a tag over nothing */
      uint8_t none[1] = {0};
      ok = aesGcmDecrypt(ak, raw, none, 0, raw + n - 16, none);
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
                    std::vector<uint8_t> &out) {
  uint8_t key[32];
  size_t keyLen = 0;
  pdfcObjectKey(scheme, lengthBytes, fk, fkLen, obj, gen, key, &keyLen);
  int ok = pdfcDecryptStream(scheme, key, keyLen, raw, n, out);
  pdfcZero(key, sizeof key);
  return ok;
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
  std::string root, sizeS, id, prev, xrefStm, info;
  /* lot 372: every structural scan skips the stream contents */
  auto scanRef = [&](const std::string &needle, std::string &outVal) {
    size_t p = 0;
    bool found = false;
    while ((p = pdfcFindOutside(raw, needle, p, regs)) !=
           std::string::npos) {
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
    while ((p = pdfcFindOutside(raw, needle, p, regs)) !=
           std::string::npos) {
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
  scanRef("/Root", root);
  scanNum("/Size", sizeS);
  scanRef("/Info", info);
  scanNum("startxref", prev);
  scanNum("/XRefStm", xrefStm);
  {
    size_t p = 0;
    while ((p = pdfcFindOutside(raw, "/ID", p, regs)) != std::string::npos) {
      size_t q = p + 3;
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      /* lot 368: the /ID rides as hex strings [<..> <..>] or as
         literal strings (..)(..); lot 372: a literal string parses
         its escapes and nesting, a bare find(')') truncated an
         escaped '\)' */
      if (q < raw.size() && (raw[q] == '[' || raw[q] == '(')) {
        char open = raw[q];
        size_t c1 = open == '['
            ? raw.find(']', q + 1)
            : pdfcLitStringEnd(raw, q);
        if (c1 != std::string::npos) {
          size_t r = c1 + 1;
          while (r < raw.size() && pdfcIsWs((uint8_t)raw[r])) r++;
          if (r < raw.size() && raw[r] == open) {
            size_t c2 = open == '['
                ? raw.find(']', r + 1)
                : pdfcLitStringEnd(raw, r);
            if (c2 != std::string::npos) id = raw.substr(q, c2 + 1 - q);
          }
        }
      }
      p += 3;
    }
  }
  if (root.empty() || sizeS.empty()) return false;
  /* lot 379: strtoll, not atol: long is 32 bits on Windows and a huge
     /Size clamped to 2 GiB there */
  long long size64 = pdfcAtoll(sizeS);
  /* lot 372: an absurd /Size would write 20 bytes per entry; past 2M
     entries the pass vetoes itself, the reader retries with the
     password. lot 375: a /Size of 0 would append a degenerate xref ( the entry loop never runs ), veto it too */
  if (size64 < 1 || size64 > 2000000) return false;
  long long size = size64;
  auto inStream = [&](size_t i) { return pdfcInRegions(i, regs); };
  std::map<long long, std::pair<size_t, long long>> objOld;
  for (size_t i = 0; i + 3 <= raw.size(); i++) {
    PdfcObjHeader h;
    if (!pdfcMatchObjHeader(raw, i, raw.size(), &h)) continue;
    if (inStream(h.start)) continue;
    bool before = h.start == 0 || pdfcIsWs((uint8_t)raw[h.start - 1]) ||
                  raw[h.start - 1] == 62;
    if (!before) continue;
    objOld[h.num] = {h.start, h.gen}; /* the LAST header wins */
  }
  /* lot 390: the fresh table writes a FREE row for every object number it
     did not find, and the new section wins over /Prev: an object the scan
     missed ( a header the token rules reject, a region it skips ) would be
     DELETED from the copy instead of kept. The veto of the first draft
     compared the /Size declared and the objects found, and it refused
     every file whose /Size overstates the objects, which is the common
     case ( the fixtures of the suite declare twelve objects for two ). A
     ratio cannot tell a missed object from a number that is legitimately
     free, so the pass only refuses when the scan found NOTHING at all; the
     limit stays: a file whose headers all escape the token rules answers a
     copy with free rows. */
  long long found = 0;
  for (const auto &it : objOld)
    if (it.first >= 1 && it.first < size) found++;
  if (found == 0) return false;
  /* lot 391: the cumulative deltas, computed ONCE. The old probe walked
     every replacement for every object of the table ( a 100 000 object
     file with 50 000 streams spent five billion steps in it ). The walk
     appends its replacements in increasing [a], so the starts are sorted
     and a lower_bound answers the sum of the deltas of the streams that
     begin before [x]. */
  std::vector<size_t> repStarts;
  std::vector<long long> repCum;
  repStarts.reserve(reps.size());
  repCum.reserve(reps.size() + 1);
  repCum.push_back(0);
  for (const auto &r : reps) {
    repStarts.push_back(r.a);
    repCum.push_back(repCum.back() + r.delta);
  }
  auto deltaBefore = [&](size_t x) {
    const size_t i = (size_t)(std::lower_bound(repStarts.begin(),
                                               repStarts.end(), x) -
                              repStarts.begin());
    return repCum[i];
  };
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
        (long long)it.second.first + (long long)deltaBefore(it.second.first);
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
                            (long long)deltaBefore(it->second.first);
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
