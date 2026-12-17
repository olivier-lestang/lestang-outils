/* Lot 447: the profile of the crypt core. A harness that measures every
   primitive THROUGH THE PUBLIC EXPORTS ONLY: no new export, the header
   and the export count of the lot 410 test do not move. The question left
   open by the lot 435: 137 ms of core for 628812 bytes of AES-GCM
   ( about 4.8 Mo/s ) when AES-GCM should answer tens of Mo/s. The table
   below says which primitive pays: the table AES without AES-NI, the
   bitwise GHASH, the per-object derivation, the copies of the walk, or
   all of them. The job native compiles and runs it with g++ -O2, the job
   native-msvc with cl /W4 /WX on a Windows kernel, and both tables
   ride the ci-log branches ( see ci.yml ). */
#include <algorithm>
#include <chrono>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

#include "pdf_crypt_native.h"

namespace {

const size_t kMiB = 1024u * 1024u;
const size_t kBuf = 32u * kMiB;

double nowMs() {
  return std::chrono::duration<double, std::milli>(
             std::chrono::steady_clock::now().time_since_epoch())
      .count();
}

int gFailures = 0;

void expect(bool ok, const char *what) {
  if (!ok) {
    const char *err = pdfc_last_error();
    std::printf("profile: REFUSED %s ( last_error: %s )\n", what,
                err != nullptr ? err : "none");
    gFailures++;
  }
}

void report(const std::string &name, double ms, size_t bytes) {
  const double mos =
      (ms > 0.0 && bytes > 0) ? (double)bytes / (double)kMiB / (ms / 1000.0) : 0.0;
  std::printf("profile: %-46s %10.2f ms %9.1f Mo/s (%llu bytes)\n", name.c_str(),
              ms, mos, (unsigned long long)bytes);
}

void reportCalls(const std::string &name, double ms, long long calls) {
  const double us = ms * 1000.0 / (double)calls;
  std::printf("profile: %-46s %10.2f ms %9.3f us/call (%lld calls)\n",
              name.c_str(), ms, us, calls);
}

/* The GHASH of the core, bitwise, copied here so the harness can mint a
   VALID tag for an AES-GCM stream: with a wrong tag the core stops after
   the GHASH ( it checks the tag before the counter loop ), and the
   profile wants the full cost, GHASH plus counter. */
void ghashBlock(uint8_t y[16], const uint8_t h[16], const uint8_t blk[16]) {
  uint8_t x[16];
  uint8_t z[16];
  uint8_t v[16];
  for (int i = 0; i < 16; i++) x[i] = (uint8_t)(y[i] ^ blk[i]);
  memset(z, 0, sizeof z);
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

void storeBE64(uint8_t *p, uint64_t v) {
  for (int i = 0; i < 8; i++) p[7 - i] = (uint8_t)(v >> (8 * i));
}

/* The tag of a GCM stream with a null AAD, from the exports alone:
   H = E(K,0) through the ECB export, the GHASH above, mask = E(K,J0). */
void mintTag(const uint8_t key[32], const uint8_t iv[12], const uint8_t *ct,
             size_t ctLen, uint8_t tag[16]) {
  const uint8_t zero[16] = {0};
  uint8_t h[16];
  expect(pdfc_aes_ecb_encrypt_block(key, 256, zero, h) == 0, "ecb H");
  uint8_t y[16] = {0};
  const size_t full = ctLen & ~(size_t)15;
  for (size_t i = 0; i < full; i += 16) ghashBlock(y, h, ct + i);
  if (ctLen > full) {
    uint8_t tail[16] = {0};
    memcpy(tail, ct + full, ctLen - full);
    ghashBlock(y, h, tail);
  }
  uint8_t lens[16] = {0};
  storeBE64(lens + 8, (uint64_t)ctLen * 8u);
  ghashBlock(y, h, lens);
  uint8_t j0[16];
  memcpy(j0, iv, 12);
  j0[12] = 0;
  j0[13] = 0;
  j0[14] = 0;
  j0[15] = 1;
  uint8_t mask[16];
  expect(pdfc_aes_ecb_encrypt_block(key, 256, j0, mask) == 0, "ecb J0");
  for (int i = 0; i < 16; i++) tag[i] = (uint8_t)(mask[i] ^ y[i]);
}

/* One stream payload of scheme [scheme] ( 5 AESV3, 8 AES-GCM ) carrying
   [plainLen] bytes of clear: AESV3 answers IV 16 || ciphertext, GCM
   answers IV 12 || ciphertext || tag 16. The CBC clear carries a full
   PKCS#7 block, the core refuses a stream whose padding does not read. */
std::vector<uint8_t> makePayload(int scheme, const uint8_t fk[32],
                                 size_t plainLen, unsigned seed) {
  std::vector<uint8_t> payload;
  if (scheme == 5) {
    std::vector<uint8_t> plain(plainLen);
    for (size_t i = 0; i < plainLen; i++) plain[i] = (uint8_t)(seed + i * 31u);
    for (size_t i = plainLen - 16; i < plainLen; i++) plain[i] = 0x10;
    uint8_t iv[16];
    for (int i = 0; i < 16; i++) iv[i] = (uint8_t)(0xB0 + seed + i);
    std::vector<uint8_t> ct(plainLen);
    expect(pdfc_aes_cbc_encrypt(fk, 256, iv, plain.data(), plainLen,
                                ct.data()) == 0,
           "cbc encrypt of a synthetic stream");
    payload.reserve(16 + plainLen);
    payload.insert(payload.end(), iv, iv + 16);
    payload.insert(payload.end(), ct.begin(), ct.end());
  } else {
    std::vector<uint8_t> ct(plainLen);
    for (size_t i = 0; i < plainLen; i++) ct[i] = (uint8_t)(seed + i * 17u);
    uint8_t iv[12];
    for (int i = 0; i < 12; i++) iv[i] = (uint8_t)(0xC0 + seed + i);
    uint8_t tag[16];
    mintTag(fk, iv, ct.data(), ct.size(), tag);
    payload.reserve(12 + plainLen + 16);
    payload.insert(payload.end(), iv, iv + 12);
    payload.insert(payload.end(), ct.begin(), ct.end());
    payload.insert(payload.end(), tag, tag + 16);
  }
  return payload;
}

/* A synthetic PDF of [count] stream objects carrying [plainLen] clear
   bytes each, scheme [scheme], file key [fk]: the shape the smoke of
   the lot 367 walks, trailer with a dummy /Encrypt the pass blanks. */
std::string makePdf(int scheme, const uint8_t fk[32], int count,
                    size_t plainLen) {
  std::string raw;
  raw.reserve((size_t)count * (plainLen + 80) + 160);
  raw += "%PDF-1.7\n";
  for (int i = 1; i <= count; i++) {
    const std::vector<uint8_t> payload =
        makePayload(scheme, fk, plainLen, (unsigned)i);
    char head[80];
    std::snprintf(head, sizeof head,
                  "%d 0 obj\n<< /Length %llu >>\nstream\n", i,
                  (unsigned long long)payload.size());
    raw += head;
    raw.append((const char *)payload.data(), payload.size());
    raw += "\nendstream\nendobj\n";
  }
  char tail[96];
  std::snprintf(tail, sizeof tail,
                "trailer\n<< /Size %d /Root 1 0 R /Encrypt 9 0 R >>\n"
                "startxref\n0\n%%%%EOF\n",
                count + 1);
  raw += tail;
  return raw;
}

} /* namespace */

int main() {
  std::printf("profile: lot 447, the crypt core on this machine\n");
  std::vector<uint8_t> src(kBuf);
  std::vector<uint8_t> dst(kBuf);
  for (size_t i = 0; i < kBuf; i++) src[i] = (uint8_t)(i * 131u + 7u);
  uint8_t fk[32];
  for (int i = 0; i < 32; i++) fk[i] = (uint8_t)(0x30 + i);
  uint8_t key16[16];
  for (int i = 0; i < 16; i++) key16[i] = (uint8_t)(0x10 + i);
  uint8_t iv[16] = {0};
  uint8_t dig[64];

  double memcpyMs = 0.0;
  double cbc256Ms = 0.0;
  double gcmFullMs = 0.0;
  double gcmHashMs = 0.0;

  /* the memory and hash baselines */
  {
    double best = 1e30;
    for (int r = 0; r < 5; r++) {
      const double t0 = nowMs();
      memcpy(dst.data(), src.data(), kBuf);
      best = std::min(best, nowMs() - t0);
    }
    memcpyMs = best;
    report("memcpy 32 MiB ( best of 5 )", best, kBuf);
  }
  {
    const double t0 = nowMs();
    expect(pdfc_md5(src.data(), kBuf, dig) == 0, "md5");
    report("pdfc_md5 32 MiB", nowMs() - t0, kBuf);
  }
  {
    const double t0 = nowMs();
    expect(pdfc_sha256(src.data(), kBuf, dig) == 0, "sha256");
    report("pdfc_sha256 32 MiB", nowMs() - t0, kBuf);
  }
  {
    const double t0 = nowMs();
    expect(pdfc_sha512(src.data(), kBuf, dig) == 0, "sha512");
    report("pdfc_sha512 32 MiB", nowMs() - t0, kBuf);
  }

  /* the symmetric primitives */
  {
    const double t0 = nowMs();
    expect(pdfc_rc4(key16, 16, src.data(), kBuf, dst.data()) == 0, "rc4");
    report("pdfc_rc4 32 MiB", nowMs() - t0, kBuf);
  }
  for (int bits = 128; bits <= 256; bits += 128) {
    const uint8_t *k = bits == 128 ? key16 : fk;
    {
      const double t0 = nowMs();
      expect(pdfc_aes_cbc_encrypt(k, bits, iv, src.data(), kBuf, dst.data()) == 0,
             "cbc encrypt");
      const double ms = nowMs() - t0;
      if (bits == 256) cbc256Ms = ms;
      report(std::string("pdfc_aes_cbc_encrypt ") +
                 (bits == 128 ? "128" : "256") + " 32 MiB",
             ms, kBuf);
    }
    {
      const double t0 = nowMs();
      expect(pdfc_aes_cbc_decrypt(k, bits, iv, dst.data(), kBuf, src.data()) == 0,
             "cbc decrypt");
      report(std::string("pdfc_aes_cbc_decrypt ") +
                 (bits == 128 ? "128" : "256") + " 32 MiB",
             nowMs() - t0, kBuf);
    }
  }
  {
    uint8_t blk[16] = {0};
    uint8_t o[16];
    const long long calls = 1000000;
    const double t0 = nowMs();
    int rc = 0;
    for (long long i = 0; i < calls && rc == 0; i++) {
      blk[0] = (uint8_t)i;
      rc = pdfc_aes_ecb_decrypt_block(fk, 256, blk, o);
    }
    expect(rc == 0, "ecb decrypt loop");
    reportCalls("pdfc_aes_ecb_decrypt_block ( one block )", nowMs() - t0, calls);
  }

  /* the derivations */
  {
    const uint8_t pw[] = "lot447";
    const uint8_t salt[8] = {1, 2, 3, 4, 5, 6, 7, 8};
    uint8_t out[32];
    const long long calls = 50;
    const double t0 = nowMs();
    int rc = 0;
    for (long long i = 0; i < calls && rc == 0; i++)
      rc = pdfc_hash_2b(pw, sizeof pw - 1, salt, nullptr, 0, out);
    expect(rc == 0, "hash_2b");
    reportCalls("pdfc_hash_2b ( the R6 password hash )", nowMs() - t0, calls);
  }
  {
    uint8_t ok[32];
    size_t ol = 0;
    const long long calls = 200000;
    int rc = 0;
    double t0 = nowMs();
    for (long long i = 0; i < calls && rc == 0; i++)
      rc = pdfc_object_key(5, 32, fk, 32, 3, 0, ok, sizeof ok, &ol);
    expect(rc == 0, "object_key scheme 5");
    reportCalls("pdfc_object_key scheme 5 ( raw file key )", nowMs() - t0, calls);
    t0 = nowMs();
    rc = 0;
    for (long long i = 0; i < calls && rc == 0; i++)
      rc = pdfc_object_key(2, 16, key16, 16, 3, 0, ok, sizeof ok, &ol);
    expect(rc == 0, "object_key scheme 2");
    reportCalls("pdfc_object_key scheme 2 ( md5 + sAlT )", nowMs() - t0, calls);
  }

  /* one 8 MiB stream alone */
  {
    const std::vector<uint8_t> payload = makePayload(5, fk, 8 * kMiB, 7);
    uint8_t *out = nullptr;
    size_t olen = 0;
    int fb = 0;
    const double t0 = nowMs();
    const int rc = pdfc_decrypt_stream_auto(5, 32, fk, 32, 3, 0, payload.data(),
                                            payload.size(), &out, &olen, &fb);
    const double ms = nowMs() - t0;
    expect(rc == 0, "decrypt_stream_auto scheme 5");
    report("pdfc_decrypt_stream_auto 8 MiB aes256R6", ms, payload.size());
    if (out != nullptr) pdfc_free(out);
  }
  {
    const std::vector<uint8_t> payload = makePayload(8, fk, 8 * kMiB, 9);
    uint8_t *out = nullptr;
    size_t olen = 0;
    const double t0 = nowMs();
    const int rc = pdfc_decrypt_stream(8, fk, 32, payload.data(), payload.size(),
                                        &out, &olen);
    gcmFullMs = nowMs() - t0;
    expect(rc == 0, "decrypt_stream scheme 8 valid tag");
    report("pdfc_decrypt_stream 8 MiB aesGcm valid tag", gcmFullMs,
           payload.size());
    if (out != nullptr) pdfc_free(out);
  }
  {
    std::vector<uint8_t> payload = makePayload(8, fk, 8 * kMiB, 9);
    payload[payload.size() - 1] = (uint8_t)(payload[payload.size() - 1] ^ 0xFF);
    uint8_t *out = nullptr;
    size_t olen = 0;
    const double t0 = nowMs();
    const int rc = pdfc_decrypt_stream(8, fk, 32, payload.data(), payload.size(),
                                        &out, &olen);
    gcmHashMs = nowMs() - t0;
    expect(rc == 1, "decrypt_stream scheme 8 wrong tag");
    report("pdfc_decrypt_stream 8 MiB aesGcm wrong tag ( ghash only )",
           gcmHashMs, payload.size());
    if (out != nullptr) pdfc_free(out);
  }

  /* the whole-file pass, three shapes */
  {
    const std::string pdf = makePdf(5, fk, 8, 1 * kMiB);
    uint8_t *out = nullptr;
    size_t olen = 0;
    int clear = 0;
    const double t0 = nowMs();
    const int rc = pdfc_decrypt_pdf(5, 32, 1, fk, 32,
                                    (const uint8_t *)pdf.data(), pdf.size(),
                                    &out, &olen, &clear);
    const double ms = nowMs() - t0;
    expect(rc == 0 && clear == 1, "decrypt_pdf 8x1MiB scheme 5");
    report("pdfc_decrypt_pdf 8 streams x 1 MiB aes256R6", ms, pdf.size());
    if (out != nullptr) pdfc_free(out);
  }
  {
    const std::string pdf = makePdf(5, fk, 2048, 4 * 1024);
    uint8_t *out = nullptr;
    size_t olen = 0;
    int clear = 0;
    const double t0 = nowMs();
    const int rc = pdfc_decrypt_pdf(5, 32, 1, fk, 32,
                                    (const uint8_t *)pdf.data(), pdf.size(),
                                    &out, &olen, &clear);
    const double ms = nowMs() - t0;
    expect(rc == 0 && clear == 1, "decrypt_pdf 2048x4KiB scheme 5");
    report("pdfc_decrypt_pdf 2048 streams x 4 KiB aes256R6", ms, pdf.size());
    if (out != nullptr) pdfc_free(out);
  }
  {
    const std::string pdf = makePdf(8, fk, 8, 1 * kMiB);
    uint8_t *out = nullptr;
    size_t olen = 0;
    int clear = 0;
    const double t0 = nowMs();
    const int rc = pdfc_decrypt_pdf(8, 32, 1, fk, 32,
                                    (const uint8_t *)pdf.data(), pdf.size(),
                                    &out, &olen, &clear);
    const double ms = nowMs() - t0;
    expect(rc == 0 && clear == 1, "decrypt_pdf 8x1MiB scheme 8");
    report("pdfc_decrypt_pdf 8 streams x 1 MiB aesGcm", ms, pdf.size());
    if (out != nullptr) pdfc_free(out);
  }

  /* the lot 433 path end to end: a GCM file on disk, the session pass */
  {
    const std::string pdf = makePdf(8, fk, 8, 1 * kMiB);
    const char *path = "pdfc_profile_tmp.pdf";
    {
      std::ofstream f(path, std::ios::binary | std::ios::trunc);
      f.write(pdf.data(), (std::streamsize)pdf.size());
    }
    const uint64_t h = pdfc_session_adopt(8, 32, 1, fk, 32);
    expect(h != 0, "session_adopt scheme 8");
    uint8_t *out = nullptr;
    size_t olen = 0;
    int clear = 0;
    const double t0 = nowMs();
    const int rc =
        pdfc_session_decrypt_pdf(h, (const uint8_t *)path, strlen(path), &out,
                                 &olen, &clear);
    const double ms = nowMs() - t0;
    expect(rc == 0 && clear == 1, "session_decrypt_pdf scheme 8");
    report("pdfc_session_decrypt_pdf 8 MiB aesGcm file ( lot 433 path )", ms,
           pdf.size());
    if (out != nullptr) pdfc_free_secure(out, olen);
    expect(pdfc_session_close(h) == 0, "session_close");
    std::remove(path);
  }

  std::printf(
      "profile: lot 447 summary: memcpy %.1f Mo/s, aes-256-cbc %.1f Mo/s, "
      "aes-gcm full %.1f Mo/s ( ghash alone %.1f Mo/s )\n",
      (double)kBuf / (double)kMiB / (memcpyMs / 1000.0),
      (double)kBuf / (double)kMiB / (cbc256Ms / 1000.0),
      (double)(8 * kMiB) / (double)kMiB / (gcmFullMs / 1000.0),
      (double)(8 * kMiB) / (double)kMiB / (gcmHashMs / 1000.0));
  if (gFailures == 0) {
    std::printf("profile: lot 447 done, every export answered\n");
    return 0;
  }
  std::printf("profile: lot 447 done, %d refusal(s)\n", gFailures);
  return 1;
}
