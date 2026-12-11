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
   SPDX-License-Identifier: MIT. */
#include "pdf_crypt_native.h"

#include <cstring>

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
/*  RC4.                                                             */
/* ---------------------------------------------------------------- */

void rc4Crypt(const uint8_t *key, size_t keylen, const uint8_t *in, size_t n,
              uint8_t *out) {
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
  memcpy(prev, iv, 16);
  for (size_t i = 0; i + 16 <= n; i += 16) {
    uint8_t blk[16];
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
  return 0;
}

} /* namespace */

/* ---------------------------------------------------------------- */
/*  The C exports the Dart FFI wrapper resolves.                      */
/* ---------------------------------------------------------------- */

PDFC_EXPORT int pdfc_md5(const uint8_t *in, size_t n, uint8_t out[16]) {
  if (!in || !out) return -1;
  md5(in, n, out);
  return 0;
}

PDFC_EXPORT int pdfc_sha256(const uint8_t *in, size_t n, uint8_t out[32]) {
  if (!in || !out) return -1;
  sha256(in, n, out);
  return 0;
}

PDFC_EXPORT int pdfc_sha384(const uint8_t *in, size_t n, uint8_t out[48]) {
  if (!in || !out) return -1;
  sha384(in, n, out);
  return 0;
}

PDFC_EXPORT int pdfc_sha512(const uint8_t *in, size_t n, uint8_t out[64]) {
  if (!in || !out) return -1;
  sha512(in, n, out);
  return 0;
}

PDFC_EXPORT int pdfc_rc4(const uint8_t *key, size_t keylen, const uint8_t *in,
                         size_t n, uint8_t *out) {
  if (!key || !in || !out || keylen < 1 || keylen > 256) return -1;
  rc4Crypt(key, keylen, in, n, out);
  return 0;
}

PDFC_EXPORT int pdfc_aes_cbc_encrypt(const uint8_t *key, int keybits,
                                     const uint8_t iv[16], const uint8_t *in,
                                     size_t n, uint8_t *out) {
  if (!key || !iv || !in || !out || n % 16 != 0) return -1;
  AesKey ak;
  if (!aesExpand(ak, key, keybits)) return -1;
  return aesCbc(ak, iv, in, n, out, true);
}

PDFC_EXPORT int pdfc_aes_cbc_decrypt(const uint8_t *key, int keybits,
                                     const uint8_t iv[16], const uint8_t *in,
                                     size_t n, uint8_t *out) {
  if (!key || !iv || !in || !out || n % 16 != 0) return -1;
  AesKey ak;
  if (!aesExpand(ak, key, keybits)) return -1;
  return aesCbc(ak, iv, in, n, out, false);
}

PDFC_EXPORT int pdfc_aes_ecb_encrypt_block(const uint8_t *key, int keybits,
                                           const uint8_t in[16],
                                           uint8_t out[16]) {
  if (!key || !in || !out) return -1;
  AesKey ak;
  if (!aesExpand(ak, key, keybits)) return -1;
  aesEncryptBlock(ak, in, out);
  return 0;
}

PDFC_EXPORT int pdfc_aes_ecb_decrypt_block(const uint8_t *key, int keybits,
                                           const uint8_t in[16],
                                           uint8_t out[16]) {
  if (!key || !in || !out) return -1;
  AesKey ak;
  if (!aesExpand(ak, key, keybits)) return -1;
  aesDecryptBlock(ak, in, out);
  return 0;
}
