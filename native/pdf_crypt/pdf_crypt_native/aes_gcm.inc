// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: AES-NI, CBC, GHASH, and GCM decryption.
//
// Textually included inside the first anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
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

