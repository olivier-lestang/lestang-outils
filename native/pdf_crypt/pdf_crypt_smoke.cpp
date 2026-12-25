/* The smoke of the native crypt core ( lots 380 and 381 ): the CI job
   `native` compiles pdf_crypt_native.cpp and links this main, so the
   C++ of the app is compiled and RUN on every push, not only when a
   release builds the Windows runner ( the analyze-and-test job never
   sees a C++ file ).
   The vectors are the published ones: RFC 1321 for MD5, FIPS 180-4 for
   the SHA family, FIPS-197 for the AES ECB block, SP 800-38A for the
   CBC chaining, the RC4 test of the Wikipedia page, all independent of
   this code. The rest pins the lot 379, 380 and 381 guards: the
   127-byte clamp of algorithm 2.B, the 1..32 bounds of the exports, the
   exact width of the rewritten /Length, the 20-byte rows of the fresh
   xref, the clamp of a giant generation, the veto of an absurd /Size,
   and the object key of algorithm 3.1 ( the file key itself for AESV3,
   the 'sAlT' salt of AESV2, no salt for RC4 ).
   Lot 382 adds the two vectors the suite could not see before, because
   both sides of the app were regenerated from the same code: the /U and
   /O of algorithm 2.B in AES-128-CBC, and an AES-GCM stream whose
   plaintext the Dart twin also pins. Both come from outside this file.
   Lot 389 pins the /Length name boundary: the '/Length 8 /Length1 50'
   dictionary of a Type1 font stream must come back with its three keys
   intact.
   Lot 390 pins the decoy header ( a '/Producer (12 0 obj)' never owns
   the stream of object 3 ), the coverage veto of the fresh table ( a
   /Size the scan does not honour used to delete objects ), the 5..16
   bound of an RC4 key and the empty message of the SHA family.
   Answers 0 when every check passes, 1 otherwise.
    */
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#if defined(_WIN32)
/* lot 410: the fixture writer of the file pass converts the UTF-8 path to
   UTF-16 exactly like the core does, so the test and the code under test
   name the same file */
#include <windows.h>
#endif

#include "pdf_crypt_native.h"

#include "pdfc_env.h"

#if defined(PDFC_TEST_HOOKS)
/* lot 431: the two seams the smoke builds for itself, the only code of the
   core that exists under -DPDFC_TEST_HOOKS */
extern "C" int pdfc_test_throw(void);
extern "C" int pdfc_test_session_locked(uint64_t h);
#endif

namespace {

int failures = 0;

void check(bool ok, const char *what) {
  if (!ok) {
    std::printf("NOT OK  %s\n", what);
    failures++;
  }
}

std::string hexOf(const uint8_t *p, size_t n) {
  static const char *d = "0123456789abcdef";
  std::string s;
  for (size_t i = 0; i < n; i++) {
    s.push_back(d[p[i] >> 4]);
    s.push_back(d[p[i] & 15]);
  }
  return s;
}

void checkHex(const uint8_t *p, size_t n, const char *want, const char *what) {
  const std::string got = hexOf(p, n);
  if (got != want) {
    std::printf("NOT OK  %s\n  got  %s\n  want %s\n", what, got.c_str(), want);
    failures++;
  }
}

std::vector<uint8_t> unhex(const char *s) {
  std::vector<uint8_t> v;
  auto val = [](char c) -> int {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return 0;
  };
  for (size_t i = 0; s[i] != 0 && s[i + 1] != 0; i += 2) {
    v.push_back((uint8_t)((val(s[i]) << 4) | val(s[i + 1])));
  }
  return v;
}

/* True when [needle] rides in [hay]. */
bool has(const std::string &hay, const std::string &needle) {
  return hay.find(needle) != std::string::npos;
}

void testHashes() {
  const char *abc = "abc";
  const size_t n = 3;
  uint8_t out[64];
  if (pdfc_md5((const uint8_t *)abc, n, out) != 0) {
    check(false, "pdfc_md5 returns 0");
  } else {
    checkHex(out, 16, "900150983cd24fb0d6963f7d28e17f72", "MD5(abc)");
  }
  if (pdfc_sha256((const uint8_t *)abc, n, out) != 0) {
    check(false, "pdfc_sha256 returns 0");
  } else {
    checkHex(out, 32,
             "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
             "SHA-256(abc)");
  }
  if (pdfc_sha384((const uint8_t *)abc, n, out) != 0) {
    check(false, "pdfc_sha384 returns 0");
  } else {
    checkHex(out, 48,
             "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed"
             "8086072ba1e7cc2358baeca134c825a7",
             "SHA-384(abc)");
  }
  if (pdfc_sha512((const uint8_t *)abc, n, out) != 0) {
    check(false, "pdfc_sha512 returns 0");
  } else {
    checkHex(out, 64,
             "ddaf35a193617abacc417349ae20413112e6fa4e89a97ea20a9eeee64b55d39a"
             "2192992a274fc1a836ba3c23a3feebbd454d4423643ce80e2a9ac94fa54ca49f",
             "SHA-512(abc)");
  }
}

void testRc4() {
  const std::vector<uint8_t> key = unhex("4b6579");           /* Key */
  const std::vector<uint8_t> pt = unhex("506c61696e74657874"); /* Plaintext */
  std::vector<uint8_t> ct(pt.size());
  if (pdfc_rc4(key.data(), key.size(), pt.data(), pt.size(),
               ct.data()) != 0) {
    check(false, "pdfc_rc4 returns 0");
    return;
  }
  checkHex(ct.data(), ct.size(), "bbf316e8d940af0ad3", "RC4(Key, Plaintext)");
  std::vector<uint8_t> back(pt.size());
  if (pdfc_rc4(key.data(), key.size(), ct.data(), ct.size(),
               back.data()) != 0) {
    check(false, "pdfc_rc4 decrypts");
    return;
  }
  check(back == pt, "RC4 is its own inverse");
}

void testAes() {
  const std::vector<uint8_t> pt = unhex("00112233445566778899aabbccddeeff");
  uint8_t out[16];
  const std::vector<uint8_t> k128 = unhex("000102030405060708090a0b0c0d0e0f");
  if (pdfc_aes_ecb_encrypt_block(k128.data(), 128, pt.data(), out) != 0) {
    check(false, "pdfc_aes_ecb_encrypt_block returns 0");
  } else {
    checkHex(out, 16, "69c4e0d86a7b0430d8cdb78070b4c55a", "AES-128 block");
  }
  const std::vector<uint8_t> k256 = unhex(
      "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f");
  if (pdfc_aes_ecb_encrypt_block(k256.data(), 256, pt.data(), out) != 0) {
    check(false, "pdfc_aes_ecb_encrypt_block 256 returns 0");
  } else {
    checkHex(out, 16, "8ea2b7ca516745bfeafc49904b496089", "AES-256 block");
  }
  uint8_t back[16];
  if (pdfc_aes_ecb_decrypt_block(k256.data(), 256, out, back) != 0) {
    check(false, "pdfc_aes_ecb_decrypt_block returns 0");
  } else {
    check(std::memcmp(back, pt.data(), 16) == 0, "AES-256 decrypts its block");
  }
  /* SP 800-38A F.2.1: two blocks, the chaining of the second one */
  const std::vector<uint8_t> k = unhex("2b7e151628aed2a6abf7158809cf4f3c");
  const std::vector<uint8_t> iv = unhex("000102030405060708090a0b0c0d0e0f");
  const std::vector<uint8_t> clear = unhex(
      "6bc1bee22e409f96e93d7e117393172aae2d8a571e03ac9c9eb76fac45af8e51");
  std::vector<uint8_t> ct(clear.size());
  if (pdfc_aes_cbc_encrypt(k.data(), 128, iv.data(), clear.data(), clear.size(),
                           ct.data()) != 0) {
    check(false, "pdfc_aes_cbc_encrypt returns 0");
  } else {
    checkHex(ct.data(), ct.size(),
             "7649abac8119b246cee98e9b12e9197d5086cb9b507219ee95db113a917678b2",
             "AES-128-CBC of SP 800-38A");
    std::vector<uint8_t> dec(ct.size());
    if (pdfc_aes_cbc_decrypt(k.data(), 128, iv.data(), ct.data(), ct.size(),
                             dec.data()) != 0) {
      check(false, "pdfc_aes_cbc_decrypt returns 0");
    } else {
      check(dec == clear, "AES-128-CBC decrypts the vector");
    }
  }
}

void testBounds() {
  uint8_t key[40];
  uint8_t raw[32];
  uint8_t fk[32];
  std::memset(key, 7, sizeof key);
  std::memset(raw, 9, sizeof raw);
  std::memset(fk, 3, sizeof fk);
  uint8_t *out = nullptr;
  size_t outLen = 0;
  int fallback = 0;
  int allClear = 0;
  size_t outCap = 99;
  check(pdfc_decrypt_pdf_ex(3, 16, 1, fk, 33, raw, sizeof raw, &out, &outLen,
                            &allClear, &outCap) == -1 &&
            outCap == 0 && out == nullptr && outLen == 0,
        "lot 496: a refused _ex pass resets every output");
  check(pdfc_decrypt_pdf_ex(3, 16, 1, fk, sizeof fk, raw, sizeof raw, &out,
                            &outLen, &allClear, nullptr) == -1,
        "lot 496: _ex refuses a missing capacity output");
  check(pdfc_decrypt_stream(3, key, 33, raw, 16, &out, &outLen) == -1,
        "pdfc_decrypt_stream answers -1 above a 32 byte key");
  check(pdfc_decrypt_stream(3, key, 0, raw, 16, &out, &outLen) == -1,
        "pdfc_decrypt_stream answers -1 on an empty key");
  check(pdfc_decrypt_stream_auto(3, 16, fk, 33, 1, 0, raw, 32, &out, &outLen,
                                 &fallback) == -1,
        "pdfc_decrypt_stream_auto answers -1 above a 32 byte key");
  check(pdfc_decrypt_pdf(3, 16, 1, fk, 33, raw, sizeof raw, &out, &outLen,
                         &allClear) == -1,
        "pdfc_decrypt_pdf answers -1 above a 32 byte key");
  if (out != nullptr) pdfc_free(out);
}

/* Algorithm 2.B truncates the password to 127 bytes: a 200 byte string
   hashes as its own head. */
void testHash2bClamp() {
  std::vector<uint8_t> pw(200, 'a');
  uint8_t salt[8] = {1, 2, 3, 4, 5, 6, 7, 8};
  uint8_t h1[32];
  uint8_t h2[32];
  if (pdfc_hash_2b(pw.data(), pw.size(), salt, salt, 0, h1) != 0) {
    check(false, "pdfc_hash_2b returns 0");
    return;
  }
  if (pdfc_hash_2b(pw.data(), 127, salt, salt, 0, h2) != 0) {
    check(false, "pdfc_hash_2b returns 0 on 127 bytes");
    return;
  }
  check(std::memcmp(h1, h2, 32) == 0,
        "algorithm 2.B hashes 200 bytes as their 127 byte head");
}

/* Algorithm 2.B on a published pair: the /U and /O of the R6 fixture
   ( test/pdf_crypt_test.dart ) computed OUTSIDE this code from the
   clause, with AES-128-CBC and a K that keeps the whole SHA-384/512
   digest between rounds. Two lot 382 fixes: AES-256 answered
   566265ce85461e93bcb58d7c9650ce9677180df5f16084ac0cc61f32b376b378
   for the first one, and a K cut to 32 bytes answered
   4598c34f38735346e4165af9aef9d3dbfbbb68a3dc782ab88fcf9563e2e285af,
   so every real R5/R6 file refused its password. */
void testHash2bVector() {
  const uint8_t saltU[8] = {0x00, 0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77};
  uint8_t h[32];
  check(pdfc_hash_2b((const uint8_t *)"user123", 7, saltU, nullptr, 0, h) == 0,
        "pdfc_hash_2b answers 0 on the /U salt");
  checkHex(h, 32,
           "290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae1",
           "algorithm 2.B runs its rounds in AES-128-CBC ( the /U of R6 )");
  /* the owner side: salt o[32..40], the 48 byte /U as the udata */
  const uint8_t saltO[8] = {0xA1, 0xA2, 0xA3, 0xA4, 0xA5, 0xA6, 0xA7, 0xA8};
  const std::vector<uint8_t> u = unhex(
      "290be92f6a8c1c63ab04f127c03f78e2125bc228c8b1c0efdeb132f7b19e1ae1"
      "00112233445566778899aabbccddeeff");
  check(pdfc_hash_2b((const uint8_t *)"owner456", 8, saltO, u.data(), u.size(),
                     h) == 0,
        "pdfc_hash_2b answers 0 on the /O derivation");
  checkHex(h, 32,
           "4d1eaaaf015fd00512366807cd007a8f0aff49f70ff5ba4a35f5a75df10881a2",
           "algorithm 2.B hashes the 48 byte /U as the udata of /O");
}

/* AES-GCM ( /CFM /AESV4, ISO/TS 32003 ): IV 12 || ciphertext || tag 16,
   the file key as the object key, no padding. The vector was produced
   OUTSIDE this code ( NIST SP 800-38D GHASH and CTR ), and the Dart
   twin is pinned on the very same bytes by
   test/pdf_crypt_stream_test.dart. */
void testGcm() {
  uint8_t fk[32];
  for (int i = 0; i < 32; i++) fk[i] = (uint8_t)i;
  const std::vector<uint8_t> st = unhex(
      "0102030405060708090a0b0c"
      "4d8f36b983b4a0c20a82103362768b456e639596fe1e70acd27f984abef73396a9"
      "a3d8924ec58df8d58cd98aabaf9d33ead7"
      "1975f9f3b8c4d69dbb207a182c979ff8");
  uint8_t *out = nullptr;
  size_t outLen = 0;
  const int rc = pdfc_decrypt_stream(8, fk, 32, st.data(), st.size(), &out,
                                     &outLen);
  check(rc == 0, "pdfc_decrypt_stream answers 0 on an AES-GCM stream");
  if (rc == 0) {
    checkHex(out, outLen,
             "48656c6c6f205044462073747265616d2c207468697320697320616e204145"
             "532d47434d207061676520636f6e74656e7421",
             "AES-GCM answers the plaintext of the vector");
    pdfc_free(out);
  }
  /* a tampered tag is the only proof the key is right: it must refuse */
  std::vector<uint8_t> bad = st;
  bad[bad.size() - 1] ^= 0x01;
  out = nullptr;
  outLen = 0;
  check(pdfc_decrypt_stream(8, fk, 32, bad.data(), bad.size(), &out, &outLen) == 1,
        "AES-GCM refuses a stream whose tag does not authenticate");
  if (out != nullptr) pdfc_free(out);
  /* 28 bytes is the shortest serialized stream, a shorter one refuses */
  out = nullptr;
  outLen = 0;
  check(pdfc_decrypt_stream(8, fk, 32, st.data(), 27, &out, &outLen) == 1,
        "AES-GCM refuses a stream shorter than IV + tag");
  /* the object key of an AES-GCM file is the file key itself */
  uint8_t key[32];
  size_t keyLen = 0;
  check(pdfc_object_key(8, 32, fk, 32, 42, 7, key, sizeof key, &keyLen) == 0,
        "pdfc_object_key answers 0 for AES-GCM");
  check(keyLen == 32 && std::memcmp(key, fk, 32) == 0,
        "an AES-GCM object key is the file key itself");
}

/* lot 469: the table of the GHASH of a key is built once per pass and
   kept. Two AES-GCM streams of one file carry the SAME key ( the file
   key itself, lot 381 ), so the second one answers the cache the first
   already filled: it must decrypt and authenticate exactly like the
   first, and a broken tag must still veto the whole pass ( a table that
   answered the wrong key would hand back a stream the tag accepts ). */
void testGcmCache() {
  uint8_t fk[32];
  for (int i = 0; i < 32; i++) fk[i] = (uint8_t)i;
  const std::vector<uint8_t> st = unhex(
      "0102030405060708090a0b0c"
      "4d8f36b983b4a0c20a82103362768b456e639596fe1e70acd27f984abef73396a9"
      "a3d8924ec58df8d58cd98aabaf9d33ead7"
      "1975f9f3b8c4d69dbb207a182c979ff8");
  const std::string plain =
      "Hello PDF stream, this is an AES-GCM page content!";
  std::string raw;
  raw += "%PDF-1.7\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  for (int i = 0; i < 2; i++) {
    raw += std::to_string(3 + i) + " 0 obj\n<< /Length ";
    raw += std::to_string(st.size());
    raw += " >>\nstream\n";
    raw.append((const char *)st.data(), st.size());
    raw += "\nendstream\nendobj\n";
  }
  raw += "trailer\n<< /Size 5 /Root 1 0 R /Encrypt 9 0 R >>\n";
  raw += "startxref\n0\n%%EOF\n";

  uint8_t *out = nullptr;
  size_t outLen = 0;
  int allClear = 0;
  int rc = pdfc_decrypt_pdf(8, 32, 1, fk, sizeof fk,
                            (const uint8_t *)raw.data(), raw.size(), &out,
                            &outLen, &allClear);
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free(out);
  check(rc == 0, "gcm cache: the pass returns 0");
  check(allClear == 1, "gcm cache: the pass clears the two streams");
  const size_t first = text.find(plain);
  check(first != std::string::npos,
        "gcm cache: the first stream answers its plaintext");
  check(first != std::string::npos &&
            text.find(plain, first + plain.size()) != std::string::npos,
        "gcm cache: the stream of the cached table answers its plaintext");
  /* the tag of the SECOND stream no longer authenticates */
  std::string bad = raw;
  const size_t s1 = bad.find("stream\n");
  const size_t s2 = s1 == std::string::npos
                       ? std::string::npos
                       : bad.find("stream\n", s1 + 7);
  check(s2 != std::string::npos, "gcm cache: the fixture carries two streams");
  if (s2 != std::string::npos) {
    const size_t tagByte = s2 + 7 + st.size() - 1; /* last byte of the tag */
    bad[tagByte] = (char)(bad[tagByte] ^ 0x01);
    out = nullptr;
    outLen = 0;
    allClear = 0;
    rc = pdfc_decrypt_pdf(8, 32, 1, fk, sizeof fk,
                          (const uint8_t *)bad.data(), bad.size(), &out,
                          &outLen, &allClear);
    if (out != nullptr) pdfc_free(out);
    check(rc == 0, "gcm cache: a broken tag still answers 0");
    check(allClear == 0, "gcm cache: a broken tag still vetoes the pass");
  }
}

/* A tiny encrypted PDF: one AES-128 stream of 1008 bytes ( IV + 992 of
   ciphertext ) and one object with a giant generation. The pass must
   rewrite /Length at the exact width, append a 20-byte-row xref whose
   offsets are the real ones, and clamp the generation to 65535. */
void testWholeFile(bool absurdSize) {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(i + 1);
  /* the export wants outCap >= 32 whatever the scheme: the AES-128 key
     fills the first 16 bytes of the 32 the buffer offers */
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  if (pdfc_object_key(3, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                      &kl) != 0) {
    check(false, "pdfc_object_key returns 0");
    return;
  }
  uint8_t iv[16];
  for (int i = 0; i < 16; i++) iv[i] = (uint8_t)(0xA0 + i);
  /* 976 clear bytes of 'A' and the full block of PKCS#7 padding */
  std::vector<uint8_t> padded(976, 0x41);
  padded.resize(992, 0x10);
  std::vector<uint8_t> ct(padded.size());
  if (pdfc_aes_cbc_encrypt(objKey, 128, iv, padded.data(), padded.size(),
                           ct.data()) != 0) {
    check(false, "pdfc_aes_cbc_encrypt of the synthetic stream returns 0");
    return;
  }
  std::string raw;
  raw += "%PDF-1.4\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  raw += "3 0 obj\n<< /Length 1008 >>\nstream\n";
  raw.append((const char *)iv, 16);
  raw.append((const char *)ct.data(), ct.size());
  raw += "\nendstream\nendobj\n";
  raw += "4 999999 obj\n<< /Type /X >>\nendobj\n";
  raw += "trailer\n<< /Size ";
  raw += absurdSize ? "9999999" : "5";
  raw += " /Root 1 0 R /Encrypt 9 0 R"
         " /ID [<00112233445566778899aabbccddeeff>"
         " <00112233445566778899aabbccddeeff>] >>\n";
  raw += "startxref\n0\n%%EOF\n";

  uint8_t *out = nullptr;
  size_t outLen = 0;
  int clear = 0;
  const int rc = pdfc_decrypt_pdf(3, 16, 1, fk, sizeof fk,
                                  (const uint8_t *)raw.data(), raw.size(), &out,
                                  &outLen, &clear);
  check(rc == 0, "pdfc_decrypt_pdf returns 0");
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);

  /* lot 496: _ex walks the same fixture and must answer the same bytes.
     Its capacity is independent from outLen and is the only wipe size. */
  uint8_t *exOut = nullptr;
  size_t exLen = 0;
  size_t exCap = 0;
  int exClear = 0;
  const int exRc = pdfc_decrypt_pdf_ex(
      3, 16, 1, fk, sizeof fk, (const uint8_t *)raw.data(), raw.size(),
      &exOut, &exLen, &exClear, &exCap);
  check(exRc == rc && exClear == clear && exLen == outLen,
        "lot 496: _ex keeps the status, flag and logical length");
  check(exCap >= exLen && exCap == (exLen > 0 ? exLen : 1),
        "lot 496: _ex reports the real allocation capacity");
  std::string exText;
  if (exOut != nullptr) exText.assign((const char *)exOut, exLen);
  check(exText == text, "lot 496: _ex and the old export answer identical bytes");
  if (exOut != nullptr) pdfc_free_secure(exOut, exCap);
  if (out != nullptr) pdfc_free(out);
  if (rc != 0) return;
  if (absurdSize) {
    /* the fresh xref would eat 20 bytes per entry: the pass vetoes
       itself, the ORIGINAL bytes come back with /Encrypt kept */
    check(clear == 0, "an absurd /Size vetoes the pass");
    check(text.size() == raw.size() && text == raw,
          "the veto answers the original bytes");
    return;
  }
  check(clear == 1, "every stream was cleared");
  check(has(text, "/Length  976"),
        "the rewritten /Length keeps the width of the old digits");
  check(!has(text, "@@"), "no broken token in the copy");
  check(!has(text, "/Length 1008"), "the old /Length is gone");
  check(has(text, std::string(976, 'A')), "the decrypted content reads");
  const size_t sx = text.rfind("startxref\n");
  check(sx != std::string::npos, "the copy carries a startxref");
  if (sx == std::string::npos) return;
  size_t xrefPos = 0;
  for (size_t i = sx + 10; i < text.size() && text[i] >= '0' && text[i] <= '9';
       i++) {
    xrefPos = xrefPos * 10 + (size_t)(text[i] - '0');
  }
  check(text.compare(xrefPos, 5, "xref\n") == 0,
        "startxref points at the new table");
  const std::string head = "xref\n0 5\n";
  check(text.compare(xrefPos, head.size(), head) == 0,
        "the table covers the 5 objects of /Size");
  const size_t rowsAt = xrefPos + head.size();
  for (int i = 0; i < 5; i++) {
    const std::string row = text.substr(rowsAt + (size_t)i * 20, 20);
    check(row.size() == 20u, "every row is 20 bytes");
    if (row.size() != 20u) continue;
    check(row[10] == ' ', "the offset field is 10 digits then a space");
    check(row[16] == ' ', "the generation field is 5 digits then a space");
    check(row[18] == ' ' && row[19] == '\n',
          "the row ends on a space and a newline");
    if (i == 0) check(row[17] == 'f', "object 0 is free");
    if (i != 0) check(row[17] == 'n', "a live object wears n");
  }
  auto rowOffset = [&](int i) {
    return text.substr(rowsAt + (size_t)i * 20, 10);
  };
  auto pad10 = [](size_t v) {
    std::string s = std::to_string(v);
    if (s.size() < 10) s.insert(s.begin(), 10 - s.size(), '0');
    return s;
  };
  const size_t obj3 = text.find("3 0 obj");
  check(obj3 != std::string::npos, "object 3 rides in the copy");
  check(rowOffset(3) == pad10(obj3),
        "the row of object 3 points at its header");
  const size_t obj4 = text.find("4 999999 obj");
  check(obj4 != std::string::npos, "object 4 rides in the copy");
  check(rowOffset(4) == pad10(obj4),
        "the row of object 4 points at its header");
  check(text.compare(rowsAt + (size_t)4 * 20 + 11, 5, "65535") == 0,
        "a giant generation is clamped to 65535");
}

/* lot 404: /Metadata is a NAME PAIR, never a word. A dictionary whose
   /Producer string spells '/Metadata de test' used to turn an ENCRYPTED
   stream into a clear one ( the copy went out green with the ciphertext
   in it, no refusal to fall back on ), while a real /Type /Metadata
   stream of an encryptMetadata false file IS copied verbatim: its
   content is not a multiple of 16 bytes, so a walk that tries to
   decrypt it vetoes the whole pass ( clear = 0 ). */
void testMetadataDecoy() {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(i + 1);
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  if (pdfc_object_key(3, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                      &kl) != 0) {
    check(false, "metadata decoy: pdfc_object_key returns 0");
    return;
  }
  uint8_t iv[16];
  for (int i = 0; i < 16; i++) iv[i] = (uint8_t)(0xA0 + i);
  /* 64 clear bytes of 'B' and a full block of PKCS#7 padding */
  std::vector<uint8_t> padded(64, 0x42);
  padded.resize(80, 0x10);
  std::vector<uint8_t> ct(padded.size());
  if (pdfc_aes_cbc_encrypt(objKey, 128, iv, padded.data(), padded.size(),
                           ct.data()) != 0) {
    check(false, "metadata decoy: pdfc_aes_cbc_encrypt returns 0");
    return;
  }
  /* (a) the decoy: an encrypted stream whose dictionary spells the word
     inside a /Producer string, and no /Type /Metadata anywhere */
  std::string raw;
  raw += "%PDF-1.4\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  raw += "3 0 obj\n<< /Producer (/Metadata de test) /Length 96 >>\nstream\n";
  raw.append((const char *)iv, 16);
  raw.append((const char *)ct.data(), ct.size());
  raw += "\nendstream\nendobj\n";
  raw += "trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n";
  raw += "startxref\n0\n%%EOF\n";
  uint8_t *out = nullptr;
  size_t outLen = 0;
  int clear = 0;
  int rc = pdfc_decrypt_pdf(3, 16, 0, fk, sizeof fk,
                            (const uint8_t *)raw.data(), raw.size(), &out,
                            &outLen, &clear);
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free(out);
  check(rc == 0, "metadata decoy: the pass returns 0");
  check(clear == 1, "metadata decoy: the pass clears the stream");
  check(has(text, std::string(64, 'B')),
        "metadata decoy: a /Producer string that spells /Metadata does not "
        "hide the stream");
  /* (b) the real thing: /Type /Metadata of an encryptMetadata false file,
     copied verbatim even though no filter could decrypt it */
  const std::string meta = "<x:xmpmeta>clear metadata, not encrypted</x:xmpmeta>";
  std::string raw2;
  raw2 += "%PDF-1.4\n";
  raw2 += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R /Metadata 3 0 R >>\nendobj\n";
  raw2 += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  raw2 += "3 0 obj\n<< /Type /Metadata /Subtype /XML /Length " +
          std::to_string(meta.size()) + " >>\nstream\n";
  raw2 += meta;
  raw2 += "\nendstream\nendobj\n";
  raw2 += "trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n";
  raw2 += "startxref\n0\n%%EOF\n";
  out = nullptr;
  outLen = 0;
  clear = 0;
  rc = pdfc_decrypt_pdf(3, 16, 0, fk, sizeof fk,
                        (const uint8_t *)raw2.data(), raw2.size(), &out,
                        &outLen, &clear);
  std::string text2;
  if (out != nullptr) text2.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free(out);
  check(rc == 0, "metadata: the pass returns 0");
  check(clear == 1, "metadata: a clear /Type /Metadata stream never vetoes");
  check(has(text2, meta),
        "metadata: the /Type /Metadata stream is copied verbatim");
}

/* lot 407: an INDIRECT /Length ( '/Length 12 0 R' ) is legal, and the
   walk used to veto the WHOLE file on it ( no direct /Length in the
   header meant allClear = false ). The value is resolved two steps away,
   the stream decrypts, and the reference token becomes a DIRECT number
   padded to its exact width, so the header keeps its size and every
   offset after it stays what the content moved. */
void testIndirectLength() {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(i + 1);
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  if (pdfc_object_key(3, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                      &kl) != 0) {
    check(false, "indirect: pdfc_object_key returns 0");
    return;
  }
  uint8_t iv[16];
  for (int i = 0; i < 16; i++) iv[i] = (uint8_t)(0xB0 + i);
  /* 64 clear bytes of 'I' and a full block of PKCS#7 padding */
  std::vector<uint8_t> padded(64, 0x49);
  padded.resize(80, 0x10);
  std::vector<uint8_t> ct(padded.size());
  if (pdfc_aes_cbc_encrypt(objKey, 128, iv, padded.data(), padded.size(),
                           ct.data()) != 0) {
    check(false, "indirect: pdfc_aes_cbc_encrypt returns 0");
    return;
  }
  std::string raw;
  raw += "%PDF-1.4\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  raw += "3 0 obj\n<< /Producer (indirect) /Length 12 0 R >>\nstream\n";
  raw.append((const char *)iv, 16);
  raw.append((const char *)ct.data(), ct.size());
  raw += "\nendstream\nendobj\n";
  /* the integer object the reference names, AFTER the stream */
  raw += "12 0 obj\n96\nendobj\n";
  raw += "trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R >>\n";
  raw += "startxref\n0\n%%EOF\n";

  uint8_t *out = nullptr;
  size_t outLen = 0;
  int clear = 0;
  const int rc = pdfc_decrypt_pdf(3, 16, 1, fk, sizeof fk,
                                  (const uint8_t *)raw.data(), raw.size(), &out,
                                  &outLen, &clear);
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free(out);
  check(rc == 0, "indirect: the pass returns 0");
  check(clear == 1, "indirect: an indirect /Length no longer vetoes the file");
  check(has(text, std::string(64, 'I')),
        "indirect: the stream of an indirect /Length is decrypted");
  check(!has(text, "/Length 12 0 R"),
        "indirect: the reference left the header");
  check(has(text, "/Length 64"),
        "indirect: the header carries the new length as a direct number");
  check(has(text, "12 0 obj"),
        "indirect: the object the reference named still rides the copy");
  /* the token kept its WIDTH: '12 0 R' ( six bytes ) -> '64' plus four
     spaces, so nothing after the header moved but the content */
  const size_t lp = text.find("/Length 64");
  check(lp != std::string::npos && text.compare(lp + 8, 6, "64    ") == 0,
        "indirect: the direct number is padded to the width of the token");
}

/* lot 409: an object stream ( /Type /ObjStm ) carries its objects with
   internal offsets, and a CLASSIC xref cannot point at them: the row of
   a compressed object has no offset of its own, and the free row the
   fresh table writes for every number the scan did not find would delete
   it. The pass appends an xref STREAM with type 2 rows instead. This
   fixture is three object streams, one per block kind of RFC 1951 ( the
   dynamic and fixed Huffman blocks and a stored one ), each carrying a
   single object: '6 0 ' then '/First 4', so the pairs and the decoded
   objects are the ones a real producer writes. The vectors come from
   zlib, the encrypted bytes from the same primitives as the fixtures of
   the lots 404 and 407. */
void testObjStm() {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(i + 1);
  struct Stm {
    long long num;     /* the object stream */
    long long carried; /* the object it holds */
    const char *zhex;  /* the Flate bytes of '6 0 << /Type /Page .. >>' */
  };
  const Stm stms[3] = {
      {3, 6,
       "789c33533050b0b151d00fa92c4855d00f484c079345a979250a4640a920053b"
       "3b00a4e80945"},
      {4, 7,
       "780133573050b0b151d00fa92c4855d00f484c079345a979250a4640a920053b"
       "3b00a50b0946"},
      {5, 8,
       "7801012300dcff382030203c3c202f54797065202f50616765202f50617265"
       "6e74203220302052203e3ea52e0947"},
  };
  std::string raw;
  raw += "%PDF-1.4\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  for (int i = 0; i < 3; i++) {
    const std::vector<uint8_t> z = unhex(stms[i].zhex);
    std::vector<uint8_t> padded = z;
    const size_t pad = 16 - (z.size() % 16);
    padded.insert(padded.end(), pad, (uint8_t)pad);
    uint8_t objKey[32] = {0};
    size_t kl = 0;
    if (pdfc_object_key(3, 16, fk, sizeof fk, (int32_t)stms[i].num, 0,
                        objKey, sizeof objKey, &kl) != 0) {
      check(false, "objstm: pdfc_object_key returns 0");
      return;
    }
    uint8_t iv[16];
    for (int j = 0; j < 16; j++) iv[j] = (uint8_t)(0xC0 + 16 * i + j);
    std::vector<uint8_t> ct(padded.size());
    if (pdfc_aes_cbc_encrypt(objKey, 128, iv, padded.data(), padded.size(),
                             ct.data()) != 0) {
      check(false, "objstm: pdfc_aes_cbc_encrypt returns 0");
      return;
    }
    raw += std::to_string(stms[i].num) + " 0 obj\n";
    raw += "<< /Type /ObjStm /N 1 /First 4 /Filter /FlateDecode /Length ";
    raw += std::to_string(16 + ct.size()) + " >>\nstream\n";
    raw.append((const char *)iv, 16);
    raw.append((const char *)ct.data(), ct.size());
    raw += "\nendstream\nendobj\n";
  }
  raw += "trailer\n<< /Size 13 /Root 1 0 R /Encrypt 9 0 R >>\n";
  raw += "startxref\n0\n%%EOF\n";

  uint8_t *out = nullptr;
  size_t outLen = 0;
  int clear = 0;
  const int rc = pdfc_decrypt_pdf(3, 16, 1, fk, sizeof fk,
                                  (const uint8_t *)raw.data(), raw.size(), &out,
                                  &outLen, &clear);
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free(out);
  check(rc == 0, "objstm: the pass returns 0");
  check(clear == 1, "objstm: an object stream no longer vetoes the file");
  check(has(text, "/Type /XRef"), "objstm: the fresh table is an xref stream");
  check(has(text, "/W [1 5 3]"), "objstm: the xref stream carries /W [1 5 3]");
  check(has(text, "/Size 14"),
        "objstm: the xref stream counts the object it adds");
  check(!has(text, "\nxref\n"), "objstm: no classic table rides the copy");
  check(!has(text, "/Encrypt"), "objstm: the /Encrypt of the trailer left");
  check(!has(text, "6 0 obj"),
        "objstm: a compressed object has no header of its own");
  /* the three streams decrypted: the PKCS#7 padding is gone ( 38 and 46
     compressed bytes ), the compressed bytes themselves stay what the
     reader inflates */
  check(has(text, "/Length 38"),
        "objstm: the decrypted stream keeps its compressed bytes");
  const size_t hx = text.find("/Type /XRef");
  size_t st = hx == std::string::npos ? std::string::npos
                                      : text.find("stream\n", hx);
  if (st == std::string::npos) {
    check(false, "objstm: the xref stream carries no data");
    return;
  }
  st += 7;
  /* 0..13, nine bytes each ( /W [1 5 3] ), big endian */
  if (text.size() < st + 9 * 14) {
    check(false, "objstm: the xref stream is shorter than its rows");
    return;
  }
  auto rowType = [&](long long num) {
    return (unsigned char)text[st + (size_t)num * 9];
  };
  auto rowField = [&](long long num, int from) {
    unsigned long long v = 0;
    for (int b = from; b < from + (from == 1 ? 5 : 3); b++) {
      v = (v << 8) | (unsigned char)text[st + (size_t)num * 9 + (size_t)b];
    }
    return v;
  };
  check(rowType(0) == 0 && rowField(0, 6) == 65535,
        "objstm: object 0 stays the head of the free list");
  check(rowType(1) == 1 && rowField(1, 1) == (unsigned long long)text.find("1 0 obj"),
        "objstm: object 1 keeps its offset");
  check(rowType(6) == 2 && rowField(6, 1) == 3 && rowField(6, 6) == 0,
        "objstm: object 6 is the first entry of stream 3");
  check(rowType(7) == 2 && rowField(7, 1) == 4 && rowField(7, 6) == 0,
        "objstm: object 7 is the first entry of stream 4");
  check(rowType(8) == 2 && rowField(8, 1) == 5 && rowField(8, 6) == 0,
        "objstm: object 8 is the first entry of stream 5");
  check(rowType(9) == 0, "objstm: the blanked /Encrypt object is free");
  check(rowType(13) == 1 &&
            rowField(13, 1) == (unsigned long long)text.find("13 0 obj"),
        "objstm: the xref stream names its own offset");
}

/* The folder of the temporary files: TMPDIR on the runner, TEMP in a
   Windows shell, the working folder when neither is set. */
std::string smokeTempDir() {
  std::string dir = pdfcEnv("TMPDIR");
  if (dir.empty()) dir = pdfcEnv("TEMP");
  if (dir.empty()) return std::string(".");
  while (dir.size() > 1 && dir.back() == '/') dir.pop_back();
  return dir;
}

/* lot 410: the fixture of the file pass opens with the path encoding of
   the core. fopen takes the bytes of the ANSI code page on Windows while
   pdfc_decrypt_pdf_file converts the UTF-8 path and opens it with
   CreateFileW: the accented fixture landed under one name for the test
   and the core looked for another, so the MSVC runner failed the whole
   file pass with a valid fixture. */
std::FILE *smokeOpen(const std::string &path, const char *mode) {
#if defined(_WIN32)
  const int n =
      MultiByteToWideChar(CP_UTF8, 0, path.data(), (int)path.size(), nullptr, 0);
  if (n <= 0) return nullptr;
  std::wstring w((size_t)n, L'\0');
  if (MultiByteToWideChar(CP_UTF8, 0, path.data(), (int)path.size(), &w[0],
                          n) != n)
    return nullptr;
  std::wstring m;
  for (const char *c = mode; *c != '\0'; c++) m.push_back((wchar_t)*c);
  /* lot 468: _wfopen carries the same C4996 as getenv, and the smoke now
     compiles under the same /W4 /WX as the core. The secure twin fills the
     handle and answers 0 on success: the caller keeps the contract of
     fopen, a null pointer when the open fails. */
  std::FILE *f = nullptr;
  if (_wfopen_s(&f, w.c_str(), m.c_str()) != 0) return nullptr;
  return f;
#else
  return std::fopen(path.c_str(), mode);
#endif
}

/* lot 410: the removal walks the same conversion. std::remove takes the
   bytes of the ANSI code page on Windows, so the test erased one name and
   read another: the veto check found the clear copy the pass never wrote. */
int smokeRemove(const std::string &path) {
#if defined(_WIN32)
  const int n =
      MultiByteToWideChar(CP_UTF8, 0, path.data(), (int)path.size(), nullptr, 0);
  if (n <= 0) return -1;
  std::wstring w((size_t)n, L'\0');
  if (MultiByteToWideChar(CP_UTF8, 0, path.data(), (int)path.size(), &w[0],
                          n) != n)
    return -1;
  return _wremove(w.c_str());
#else
  return std::remove(path.c_str());
#endif
}

/* lot 405: the FILE TO FILE pass, on a real file of the disk ( an accented
   name: the path the Windows conversion has to keep ), the clear copy
   written next to it, a refusal that writes NOTHING, and the bad
   arguments. The bytes export and the file export must answer the same
   document, byte for byte. */
void testFilePath() {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(i + 1);
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  if (pdfc_object_key(3, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                      &kl) != 0) {
    check(false, "file path: pdfc_object_key returns 0");
    return;
  }
  uint8_t iv[16];
  for (int i = 0; i < 16; i++) iv[i] = (uint8_t)(0xA0 + i);
  /* 64 clear bytes of 'C' and a full block of PKCS#7 padding */
  std::vector<uint8_t> padded(64, 0x43);
  padded.resize(80, 0x10);
  std::vector<uint8_t> ct(padded.size());
  if (pdfc_aes_cbc_encrypt(objKey, 128, iv, padded.data(), padded.size(),
                           ct.data()) != 0) {
    check(false, "file path: pdfc_aes_cbc_encrypt returns 0");
    return;
  }
  auto build = [&](bool absurdSize) {
    std::string raw;
    raw += "%PDF-1.4\n";
    raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
    raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
    raw += "3 0 obj\n<< /Producer (file to file) /Length 96 >>\nstream\n";
    raw.append((const char *)iv, 16);
    raw.append((const char *)ct.data(), ct.size());
    raw += "\nendstream\nendobj\n";
    raw += "trailer\n<< /Size ";
    raw += absurdSize ? "9999999" : "4";
    raw += " /Root 1 0 R /Encrypt 9 0 R >>\nstartxref\n0\n%%EOF\n";
    return raw;
  };
  auto writeFile = [](const std::string &path, const std::string &data) {
    FILE *f = smokeOpen(path, "wb");
    if (f == nullptr) return false;
    const size_t n = std::fwrite(data.data(), 1, data.size(), f);
    std::fclose(f);
    return n == data.size();
  };
  auto readFile = [](const std::string &path, std::string &out) {
    out.clear();
    FILE *f = smokeOpen(path, "rb");
    if (f == nullptr) return false;
    char buf[512];
    size_t n = 0;
    while ((n = std::fread(buf, 1, sizeof buf, f)) > 0) out.append(buf, n);
    std::fclose(f);
    return true;
  };
  const std::string dir = smokeTempDir();
  const std::string inPath = dir + "/pdfc_405_in_" + "\xc3\xa9" + ".pdf";
  const std::string outPath = dir + "/pdfc_405_out_" + "\xc3\xa9" + ".pdf";
  const std::string raw = build(false);
  check(writeFile(inPath, raw), "file path: the fixture lands on the disk");
  int allClear = 0;
  int rc = pdfc_decrypt_pdf_file(
      3, 16, 1, fk, sizeof fk, (const uint8_t *)inPath.data(), inPath.size(),
      (const uint8_t *)outPath.data(), outPath.size(), &allClear);
  check(rc == 0, "file path: the pass answers 0");
  check(allClear == 1, "file path: every stream was cleared");
  std::string got;
  const bool read = readFile(outPath, got);
  check(read, "file path: the clear copy exists");
  check(has(got, std::string(64, 'C')),
        "file path: the copy holds the plaintext");
  check(!has(got, "/Encrypt"), "file path: the /Encrypt entry is blanked");
  check(has(got, "/Length  64") || has(got, "/Length 64"),
        "file path: the /Length token follows the plaintext");
  /* the same document through the bytes export: one document, two calls */
  uint8_t *bytesOut = nullptr;
  size_t bytesLen = 0;
  int bytesClear = 0;
  const int brc = pdfc_decrypt_pdf(3, 16, 1, fk, sizeof fk,
                                   (const uint8_t *)raw.data(), raw.size(),
                                   &bytesOut, &bytesLen, &bytesClear);
  std::string bytesCopy;
  if (bytesOut != nullptr) bytesCopy.assign((const char *)bytesOut, bytesLen);
  if (bytesOut != nullptr) pdfc_free(bytesOut);
  check(brc == 0, "file path: the bytes pass answers 0");
  check(bytesClear == 1, "file path: the bytes pass clears the same stream");
  check(bytesCopy == got, "file path: the two exports write the same document");
  /* a refused pass writes NOTHING ( the caller keeps its ciphertext ) */
  check(writeFile(inPath, build(true)), "file path: the absurd fixture lands");
  smokeRemove(outPath);
  allClear = 0;
  rc = pdfc_decrypt_pdf_file(
      3, 16, 1, fk, sizeof fk, (const uint8_t *)inPath.data(), inPath.size(),
      (const uint8_t *)outPath.data(), outPath.size(), &allClear);
  check(rc == 1, "file path: a veto answers 1");
  check(allClear == 0, "file path: a veto answers allClear 0");
  std::string none;
  check(!readFile(outPath, none), "file path: a veto writes no output file");
  /* the arguments */
  check(pdfc_decrypt_pdf_file(3, 16, 1, fk, sizeof fk, nullptr, inPath.size(),
                              (const uint8_t *)outPath.data(), outPath.size(),
                              &allClear) == -1,
        "file path: a null input path answers -1");
  check(pdfc_decrypt_pdf_file(3, 16, 1, fk, sizeof fk,
                              (const uint8_t *)inPath.data(), 0,
                              (const uint8_t *)outPath.data(), outPath.size(),
                              &allClear) == -1,
        "file path: an empty input path answers -1");
  check(pdfc_decrypt_pdf_file(3, 16, 1, fk, sizeof fk,
                              (const uint8_t *)inPath.data(), inPath.size(),
                              (const uint8_t *)inPath.data(), inPath.size(),
                              &allClear) == -1,
        "file path: the same path twice answers -1");
  check(pdfc_decrypt_pdf_file(3, 16, 1, fk, sizeof fk,
                              (const uint8_t *)dir.data(), dir.size(),
                              (const uint8_t *)outPath.data(), outPath.size(),
                              &allClear) == -1,
        "file path: a directory answers -1");
  check(pdfc_decrypt_pdf_file(3, 16, 1, fk, sizeof fk,
                              (const uint8_t *)inPath.data(), inPath.size(),
                              (const uint8_t *)outPath.data(), outPath.size(),
                              nullptr) == -1,
        "file path: a null allClear answers -1");
  smokeRemove(inPath);
  smokeRemove(outPath);
}

/* Algorithm 3.1, the lot 381: an AESV3 ( R5/R6 ) file answers its file
   key untouched, AESV2 salts the MD5 with 'sAlT' and the RC4 filters do
   not. The two MD5 vectors come from the formulas of ISO 32000-2
   computed outside this code ( file key 7070..., object 7, gen 3 ). */
void testObjectKey() {
  size_t n = 0;
  uint8_t fk32[32];
  for (int i = 0; i < 32; i++) fk32[i] = (uint8_t)i;
  uint8_t out[32];
  std::memset(out, 0, sizeof out);
  check(pdfc_object_key(5, 32, fk32, sizeof fk32, 42, 7, out, sizeof out, &n) == 0,
        "pdfc_object_key answers 0 for AESV3");
  check(std::memcmp(out, fk32, 32) == 0,
        "an AESV3 object key is the file key itself");
  std::memset(out, 0, sizeof out);
  check(pdfc_object_key(4, 32, fk32, sizeof fk32, 42, 7, out, sizeof out, &n) == 0,
        "pdfc_object_key answers 0 for R5");
  check(std::memcmp(out, fk32, 32) == 0,
        "an R5 object key is the file key itself");

  const uint8_t fk16[16] = {0x70, 0x70, 0x10, 0x45, 0x80, 0x19, 0x88, 0x5B,
                            0x5D, 0xF4, 0x1C, 0xFE, 0xA1, 0xE2, 0x24, 0xC8};
  std::memset(out, 0, sizeof out);
  check(pdfc_object_key(3, 16, fk16, sizeof fk16, 7, 3, out, sizeof out, &n) == 0,
        "pdfc_object_key answers 0 for AESV2");
  check(hexOf(out, 16) == "16488bdcff77a9d0582f2ebedf96eb61",
        "an AESV2 object key salts the MD5 with sAlT");
  std::memset(out, 0, sizeof out);
  check(pdfc_object_key(2, 16, fk16, sizeof fk16, 7, 3, out, sizeof out, &n) == 0,
        "pdfc_object_key answers 0 for RC4");
  check(hexOf(out, 16) == "a5402672a9afc2aad1578dbb0a9b49e6",
        "an RC4 object key hashes without the sAlT");
  /* lot 381: the bounds of the export, no out of range read */
  check(pdfc_object_key(3, 16, fk16, 0, 7, 3, out, sizeof out, &n) == -1,
        "pdfc_object_key refuses an empty file key");
  check(pdfc_object_key(3, 16, fk16, 33, 7, 3, out, sizeof out, &n) == -1,
        "pdfc_object_key refuses a file key above 32 bytes");
  /* lot 382: the answer carries its real length, the caller used to
     read 32 bytes whatever the scheme ( AES-128 decrypted in AES-256
     with 16 bytes of heap, RC4 with a 32 byte key ) */
  n = 0;
  check(pdfc_object_key(3, 16, fk16, sizeof fk16, 7, 3, out, sizeof out, &n) == 0,
        "pdfc_object_key answers 0 for AESV2 ( length )");
  check(n == 16, "an AESV2 object key is 16 bytes");
  n = 0;
  check(pdfc_object_key(1, 5, fk16, sizeof fk16, 7, 3, out, sizeof out, &n) == 0,
        "pdfc_object_key answers 0 for RC4-40 ( length )");
  check(n == 10, "an RC4-40 object key is min( 5 + 5, 16 ) = 10 bytes");
  n = 0;
  check(pdfc_object_key(5, 32, fk32, sizeof fk32, 42, 7, out, sizeof out, &n) == 0,
        "pdfc_object_key answers 0 for AESV3 ( length )");
  check(n == 32, "an AESV3 object key is 32 bytes");
}

/* lot 389: '/Length 8 /Length1 50' in one dictionary. The scan used to
   read the LAST occurrence of the bare text, '/Length1', take its 1 as
   the stream length, then rewrite that very key: the font dictionary of
   the copy came back as '/Length8 50'. The three keys must survive, the
   8 content bytes must come out clear. Before the fix this case fails
   on both checks. */
void testLengthNames() {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(0x10 + i);
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  if (pdfc_object_key(2, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                      &kl) != 0) {
    check(false, "pdfc_object_key returns 0 for RC4-128");
    return;
  }
  const std::string plain = "ABCDEFGH";
  std::vector<uint8_t> ct(plain.size());
  if (pdfc_rc4(objKey, kl, (const uint8_t *)plain.data(), plain.size(),
               ct.data()) != 0) {
    check(false, "pdfc_rc4 of the synthetic stream returns 0");
    return;
  }
  std::string raw;
  raw += "%PDF-1.4\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  raw += "3 0 obj\n<< /Length 8 /Length1 50 /Length2 40 /Length3 30"
         " /Filter /Standard >>\nstream\n";
  raw.append((const char *)ct.data(), ct.size());
  raw += "\nendstream\nendobj\n";
  raw += "trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\n";
  raw += "startxref\n0\n%%EOF\n";

  uint8_t *out = nullptr;
  size_t outLen = 0;
  int clearFlag = 0;
  const int rc = pdfc_decrypt_pdf(2, 16, 1, fk, sizeof fk,
                                  (const uint8_t *)raw.data(), raw.size(), &out,
                                  &outLen, &clearFlag);
  check(rc == 0, "pdfc_decrypt_pdf returns 0 on a Type1 stream");
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free(out);
  if (rc != 0) return;
  check(clearFlag == 1, "the Type1 stream is cleared");
  check(has(text, "/Length 8 /Length1 50 /Length2 40 /Length3 30"),
        "the /Length1 /Length2 /Length3 keys survive the pass");
  check(!has(text, "/Length8"), "no /Length key was renamed");
  check(has(text, plain), "the 8 content bytes come out clear");
}

/* lot 390: a producer string that spells '(12 0 obj)' sits in the
   dictionary of object 3, in front of its stream keyword. PDF treats it
   as text; a bare digit-scan of the window reads it as the owner of the
   stream, derives the key of object 12, and the 976 bytes of RC4 then
   decode to garbage that no padding test can catch ( RC4 carries no
   integrity check ). Both cores must keep object 3. */
void testObjectDecoy() {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(0x10 + i);
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  if (pdfc_object_key(2, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                      &kl) != 0) {
    check(false, "pdfc_object_key answers the key of object 3");
    return;
  }
  std::vector<uint8_t> clear(976, 'A');
  std::vector<uint8_t> ct(clear.size());
  if (pdfc_rc4(objKey, kl, clear.data(), clear.size(), ct.data()) != 0) {
    check(false, "pdfc_rc4 encrypts the decoy stream");
    return;
  }
  std::string raw;
  raw += "%PDF-1.4\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  raw += "3 0 obj\n<< /Length 976 /Producer (12 0 obj) >>\nstream\n";
  raw.append((const char *)ct.data(), ct.size());
  raw += "\nendstream\nendobj\n";
  raw += "trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R"
         " /ID [<00112233445566778899aabbccddeeff>"
         " <00112233445566778899aabbccddeeff>] >>\n";
  raw += "startxref\n0\n%%EOF\n";
  uint8_t *out = nullptr;
  size_t outLen = 0;
  int clearFlag = 0;
  const int rc = pdfc_decrypt_pdf(2, 16, 1, fk, sizeof fk,
                                  (const uint8_t *)raw.data(), raw.size(), &out,
                                  &outLen, &clearFlag);
  check(rc == 0, "the decoy file walks");
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free_secure(out, outLen);
  if (rc != 0) return;
  check(clearFlag == 1, "the stream of object 3 was cleared");
  check(text.size() == raw.size(), "a stream of the same length moves no offset");
  check(has(text, std::string(976, 'A')),
        "object 3 owns the stream, not the literal string");
  check(has(text, "(12 0 obj)"), "the literal string of the dictionary survives");
}

/* lot 390: the fresh table writes a FREE row for every object the scan did
   not find, and the new section wins over /Prev. The veto of the first
   draft refused every file whose /Size overstates the objects, which is
   the common case ( this fixture declares twelve for three ): a ratio
   cannot tell a missed object from a number that is legitimately free, so
   the pass only refuses when the scan found nothing at all. The three
   objects of this file keep a used row, the nine other numbers are free. */
void testOverstatedSize() {
  uint8_t fk[16];
  for (int i = 0; i < 16; i++) fk[i] = (uint8_t)(i + 1);
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  if (pdfc_object_key(3, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                      &kl) != 0) {
    check(false, "pdfc_object_key answers the AES-128 key of object 3");
    return;
  }
  uint8_t iv[16];
  for (int i = 0; i < 16; i++) iv[i] = (uint8_t)(0xA0 + i);
  std::vector<uint8_t> padded(976, 0x41);
  padded.resize(992, 0x10);
  std::vector<uint8_t> ct(padded.size());
  if (pdfc_aes_cbc_encrypt(objKey, 128, iv, padded.data(), padded.size(),
                           ct.data()) != 0) {
    check(false, "pdfc_aes_cbc_encrypt of the shrinking stream");
    return;
  }
  std::string raw;
  raw += "%PDF-1.4\n";
  raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
  raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
  raw += "3 0 obj\n<< /Length 1008 >>\nstream\n";
  raw.append((const char *)iv, 16);
  raw.append((const char *)ct.data(), ct.size());
  raw += "\nendstream\nendobj\n";
  raw += "trailer\n<< /Size 12 /Root 1 0 R /Encrypt 9 0 R >>\n";
  raw += "startxref\n0\n%%EOF\n";
  uint8_t *out = nullptr;
  size_t outLen = 0;
  int clearFlag = 0;
  const int rc = pdfc_decrypt_pdf(3, 16, 1, fk, sizeof fk,
                                  (const uint8_t *)raw.data(), raw.size(), &out,
                                  &outLen, &clearFlag);
  check(rc == 0, "the overstated /Size file walks");
  std::string text;
  if (out != nullptr) text.assign((const char *)out, outLen);
  if (out != nullptr) pdfc_free_secure(out, outLen);
  if (rc != 0) return;
  check(clearFlag == 1, "a /Size past the objects of the file keeps the pass");
  check(text != raw, "the pass answers a decrypted copy");
  check(has(text, "xref\n0 12\n"), "the fresh table covers the declared /Size");
  check(has(text, "/Length  976"), "the /Length token keeps its width");
  int freeRows = 0;
  for (size_t p = text.find("65535 f"); p != std::string::npos;
       p = text.find("65535 f", p + 1))
    freeRows++;
  check(freeRows == 9, "the eight gaps and the head of the table are free");
  check(has(text, " n \n"), "the objects the scan found keep a used row");
}

/* lot 390: the bounds the audit asked for. */
void testLot390Bounds() {
  /* an RC4 key of 3 bytes only comes from a malformed call */
  uint8_t shortKey[3] = {1, 2, 3};
  uint8_t bytes[4] = {9, 8, 7, 6};
  uint8_t *out = nullptr;
  size_t outLen = 0;
  check(pdfc_decrypt_stream(2, shortKey, sizeof shortKey, bytes, sizeof bytes,
                            &out, &outLen) == 1,
        "a 3 byte RC4 key is refused");
  if (out != nullptr) pdfc_free(out);
  /* the empty message hashes like pdfc_md5 does */
  uint8_t d[64];
  check(pdfc_sha256(nullptr, 0, d) == 0,
        "pdfc_sha256 accepts the empty message");
  const uint8_t empty[32] = {0xe3, 0xb0, 0xc4, 0x42, 0x98, 0xfc, 0x1c, 0x14,
                             0x9a, 0xfb, 0xf4, 0xc8, 0x99, 0x6f, 0xb9, 0x24,
                             0x27, 0xae, 0x41, 0xe4, 0x64, 0x9b, 0x93, 0x4c,
                             0xa4, 0x95, 0x99, 0x1b, 0x78, 0x52, 0xb8, 0x55};
  check(std::memcmp(d, empty, 32) == 0,
        "SHA-256 of the empty message is the published one");
  check(pdfc_sha512(nullptr, 0, d) == 0,
        "pdfc_sha512 accepts the empty message");
  /* the secure free of a decrypted document: the wipe happens inside the
     call, the block is useless after it ( the smoke only proves that the
     export walks and answers, the zeroing itself is not readable ) */
  uint8_t *p = (uint8_t *)std::malloc(16);
  check(p != nullptr, "the buffer of the secure free is allocated");
  if (p != nullptr) {
    std::memset(p, 0x5A, 16);
    pdfc_free_secure(p, 16);
  }
  pdfc_free_secure(nullptr, 0);
}

/* lot 411: the SESSION, the file key never in Dart. The fixture builds a
   real R4 /Encrypt dictionary with the exports of the handler ( /O, the
   file key, /U ), so the whole password check walks against a
   construction this test can verify, and the two uses of the handle ( the
   file pass of the lot 405, one stream of the lot 372 ) answer exactly
   what the exports that TAKE the key answer. */
void testSession() {
  /* the padding string of ISO 32000-2, algorithm 2: the core pads a short
     password itself, this test needs the padded form to build /O and /U */
  const uint8_t pad[32] = {0x28, 0xBF, 0x4E, 0x5E, 0x4E, 0x75, 0x8A, 0x41,
                           0x64, 0x00, 0x4E, 0x56, 0xFF, 0xFA, 0x01, 0x08,
                           0x2E, 0x2E, 0x00, 0xB6, 0xD0, 0x68, 0x3E, 0x80,
                           0x2F, 0x0C, 0xA9, 0xFE, 0x64, 0x53, 0x69, 0x7A};
  auto padPw = [&](const char *pw, uint8_t out[32]) {
    const size_t n = std::strlen(pw);
    const size_t k = n < 32 ? n : 32;
    std::memcpy(out, pw, k);
    for (size_t i = k; i < 32; i++) out[i] = pad[i - k];
  };
  uint8_t upw[32];
  uint8_t opw[32];
  padPw("secret", upw);
  padPw("owner", opw);
  const uint8_t id0[16] = {0x30, 0x31, 0x32, 0x33, 0x34, 0x35, 0x36, 0x37,
                           0x38, 0x39, 0x61, 0x62, 0x63, 0x64, 0x65, 0x66};
  const int32_t p4 = -4;
  /* /O is the FULL 32 bytes of the padded user password under the owner
     key of algorithm 3.3, never the 16 bytes of that key alone: the owner
     side of the check decrypts /O and reads the user password back from
     all 32 bytes, so a /O padded with uninitialised bytes opens nothing
     ( the run of the first draft answered exactly that ) */
  uint8_t ok[16];
  check(pdfc_owner_key_2a(opw, 4, 16, ok, sizeof ok) == 0,
        "session: the owner key of algorithm 3.3");
  /* the GENERATION side of /O ( R3/R4 ): the padded user password, RC4 by
     the owner key xored with the round index, ascending, twenty rounds.
     Algorithm 3.5 ( pdfc_decrypt_o ) walks them back down, so a /O built
     with a single RC4 opens nothing past R2 */
  uint8_t O[32];
  std::memcpy(O, upw, sizeof O);
  for (int round = 0; round < 20; round++) {
    uint8_t ki[16];
    for (size_t j = 0; j < sizeof ki; j++)
      ki[j] = (uint8_t)(ok[j] ^ (uint8_t)round);
    uint8_t t[32];
    check(pdfc_rc4(ki, sizeof ki, O, sizeof O, t) == 0,
          "session: a round of /O answers 0");
    std::memcpy(O, t, sizeof t);
    std::memset(ki, 0, sizeof ki);
    std::memset(t, 0, sizeof t);
  }
  /* the owner side of the check must read the user password back */
  uint8_t back[32];
  check(pdfc_decrypt_o(ok, sizeof ok, O, sizeof O, 4, back, sizeof back) == 0 &&
            std::memcmp(back, upw, sizeof upw) == 0,
        "session: /O hands the user password back ( algorithms 3.4/3.5 )");
  std::memset(back, 0, sizeof back);
  uint8_t fk[16];
  check(pdfc_key_2a(upw, O, sizeof O, p4, id0, sizeof id0, 4, 16, 1, fk,
                    sizeof fk) == 0,
        "session: the file key of algorithm 3.2");
  uint8_t U[32];
  size_t uLen = 0;
  check(pdfc_u_2a(upw, id0, sizeof id0, fk, sizeof fk, 4, U, &uLen) == 0 &&
            uLen == 16,
        "session: /U of algorithm 2.A");
  /* a real /U of R3/R4 is 32 bytes: the 16 bytes of the proof and 16 bytes
     of arbitrary padding the reader never looks at ( the check of the core
     refuses a /U under 32 bytes, lot 390 ) */
  for (size_t i = uLen; i < sizeof U; i++) U[i] = 0xAA;
  const size_t uEntryLen = sizeof U;
  /* the wrong string first: nothing opens, no handle, no side reported */
  int userOk = 1;
  int ownerOk = 1;
  check(pdfc_session_open(3, 4, 16, p4, 1, U, uEntryLen, O, sizeof O, nullptr, 0,
                          nullptr, 0, id0, sizeof id0, (const uint8_t *)"wrong",
                          5, &userOk, &ownerOk) == 0,
        "session: a wrong password answers no handle");
  check(userOk == 0 && ownerOk == 0,
        "session: a wrong password reports neither side");
  /* the user password handed RAW: the core pads it ( pdfcPadPw ), so the
     caller never has to */
  const uint64_t sh = pdfc_session_open(
      3, 4, 16, p4, 1, U, uEntryLen, O, sizeof O, nullptr, 0, nullptr, 0, id0,
      sizeof id0, (const uint8_t *)"secret", 6, &userOk, &ownerOk);
  check(sh != 0, "session: the user password opens a handle");
  check(userOk == 1 && ownerOk == 0,
        "session: the user password reports userOk alone");
  /* the same password ALREADY padded by the caller ( what the Dart
     passwordBytesFor hands ): one handle, the same key */
  const uint64_t sh2 =
      pdfc_session_open(3, 4, 16, p4, 1, U, uEntryLen, O, sizeof O, nullptr, 0,
                        nullptr, 0, id0, sizeof id0, upw, sizeof upw, &userOk,
                        &ownerOk);
  check(sh2 != 0 && userOk == 1,
        "session: the padded password opens the same session");
  const uint64_t oh = pdfc_session_open(
      3, 4, 16, p4, 1, U, uEntryLen, O, sizeof O, nullptr, 0, nullptr, 0, id0,
      sizeof id0, (const uint8_t *)"owner", 5, &userOk, &ownerOk);
  check(oh != 0 && ownerOk == 1 && userOk == 0,
        "session: the owner password opens the owner side");
  /* a scheme no walk decrypts would only carry a key nobody can use */
  check(pdfc_session_open(6, 4, 16, p4, 1, U, uEntryLen, O, sizeof O, nullptr, 0,
                          nullptr, 0, id0, sizeof id0,
                          (const uint8_t *)"secret", 6, &userOk,
                          &ownerOk) == 0,
        "session: an unknown scheme opens nothing");
  /* one stream: 64 clear bytes plus a full block of PKCS#7 padding, under
     the object key of algorithm 3.1 of object 3 ( derived by the core ) */
  uint8_t objKey[32] = {0};
  size_t kl = 0;
  check(pdfc_object_key(3, 16, fk, sizeof fk, 3, 0, objKey, sizeof objKey,
                        &kl) == 0,
        "session: the object key of the fixture");
  uint8_t iv[16];
  for (int i = 0; i < 16; i++) iv[i] = (uint8_t)(0xB0 + i);
  std::vector<uint8_t> padded(64, 0x44);
  padded.resize(80, 0x10);
  std::vector<uint8_t> ct(padded.size());
  check(pdfc_aes_cbc_encrypt(objKey, 128, iv, padded.data(), padded.size(),
                             ct.data()) == 0,
        "session: the stream of the fixture encrypts");
  std::vector<uint8_t> payload(iv, iv + 16);
  payload.insert(payload.end(), ct.begin(), ct.end());
  uint8_t *outBuf = nullptr;
  size_t outLen = 0;
  int fallbackUsed = 1;
  int rc = pdfc_session_decrypt_stream(sh, 3, 0, payload.data(),
                                       payload.size(), &outBuf, &outLen,
                                       &fallbackUsed);
  check(rc == 0, "session: the stream decrypts through the handle");
  check(outLen == 64, "session: the padding leaves the 64 clear bytes");
  check(outBuf != nullptr && outLen == 64 &&
            std::memcmp(outBuf, std::string(64, 'D').data(), 64) == 0,
        "session: the stream answers the plaintext");
  check(fallbackUsed == 0, "session: no fallback is ever claimed");
  pdfc_free_secure(outBuf, outLen);
  /* a payload the stream cannot read ( under the 32 bytes of the IV and
     one block ) refuses instead of answering half a string */
  outBuf = nullptr;
  outLen = 0;
  check(pdfc_session_decrypt_stream(sh, 3, 0, payload.data(), 16, &outBuf,
                                    &outLen, &fallbackUsed) == 1,
        "session: a truncated stream answers 1");
  check(outBuf == nullptr && outLen == 0,
        "session: a refusal answers no buffer");
  /* the file pass of the lot 405 through the handle, then the export that
     takes the key: one document, two exits */
  auto build = [&]() {
    std::string raw;
    raw += "%PDF-1.4\n";
    raw += "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n";
    raw += "2 0 obj\n<< /Type /Pages /Kids [ ] /Count 0 >>\nendobj\n";
    raw += "3 0 obj\n<< /Producer (session) /Length 96 >>\nstream\n";
    raw.append((const char *)iv, 16);
    raw.append((const char *)ct.data(), ct.size());
    raw += "\nendstream\nendobj\n";
    raw += "trailer\n<< /Size 4 /Root 1 0 R /Encrypt 9 0 R >>\nstartxref\n0\n";
    raw += "%%EOF\n";
    return raw;
  };
  auto writeFile = [](const std::string &path, const std::string &data) {
    FILE *f = smokeOpen(path, "wb");
    if (f == nullptr) return false;
    const size_t n = std::fwrite(data.data(), 1, data.size(), f);
    std::fclose(f);
    return n == data.size();
  };
  auto readFile = [](const std::string &path) {
    std::string out;
    FILE *f = smokeOpen(path, "rb");
    if (f == nullptr) return out;
    char buf[512];
    size_t n = 0;
    while ((n = std::fread(buf, 1, sizeof buf, f)) > 0) out.append(buf, n);
    std::fclose(f);
    return out;
  };
  const std::string dir = smokeTempDir();
  const std::string inPath = dir + "/pdfc_411_in.pdf";
  const std::string outPath = dir + "/pdfc_411_out.pdf";
  const std::string keyedOut = dir + "/pdfc_411_keyed.pdf";
  check(writeFile(inPath, build()), "session: the file fixture lands");
  int allClear = 0;
  rc = pdfc_session_decrypt_file(sh, (const uint8_t *)inPath.data(),
                                 inPath.size(), (const uint8_t *)outPath.data(),
                                 outPath.size(), &allClear);
  check(rc == 0 && allClear == 1, "session: the file pass writes the copy");
  const std::string viaSession = readFile(outPath);
  check(has(viaSession, std::string(64, 'D')),
        "session: the copy holds the plaintext");
  check(!has(viaSession, "/Encrypt"), "session: the copy blanks /Encrypt");
  allClear = 0;
  check(pdfc_decrypt_pdf_file(3, 16, 1, fk, sizeof fk,
                              (const uint8_t *)inPath.data(), inPath.size(),
                              (const uint8_t *)keyedOut.data(), keyedOut.size(),
                              &allClear) == 0 &&
            allClear == 1,
        "session: the keyed pass writes its copy");
  check(readFile(keyedOut) == viaSession,
        "session: the two exits write the same document");

  outBuf = nullptr;
  outLen = 0;
  size_t outCap = 0;
  allClear = 0;
  rc = pdfc_session_decrypt_pdf_ex(
      sh, (const uint8_t *)inPath.data(), inPath.size(), &outBuf, &outLen,
      &allClear, &outCap);
  check(rc == 0 && allClear == 1 && outCap >= outLen,
        "lot 496: the session _ex pass returns its capacity");
  std::string viaEx;
  if (outBuf != nullptr) viaEx.assign((const char *)outBuf, outLen);
  check(viaEx == viaSession,
        "lot 496: the session _ex pass answers the same clear bytes");
  if (outBuf != nullptr) pdfc_free_secure(outBuf, outCap);
  /* the life of a handle: one close, then a clean refusal, never a walk of
     freed memory */
#if defined(PDFC_TEST_HOOKS)
  check(pdfc_test_session_locked(sh) == 1,
        "session: the key rides on locked pages ( lot 431 )");
  check(pdfc_test_session_locked(0) == -1,
        "session: the lock probe refuses an unknown handle");
#endif
  check(pdfc_session_close(sh) == 0, "session: the close answers 0");
  check(pdfc_session_close(sh) == -3, "session: a second close answers -3");
  check(pdfc_session_decrypt_file(sh, (const uint8_t *)inPath.data(),
                                  inPath.size(),
                                  (const uint8_t *)outPath.data(),
                                  outPath.size(), &allClear) == -2,
        "session: a closed handle answers -2 on a file");
  check(pdfc_session_decrypt_stream(sh, 3, 0, payload.data(), payload.size(),
                                    &outBuf, &outLen, &fallbackUsed) == -2,
        "session: a closed handle answers -2 on a stream");
  check(pdfc_session_close(0) == -3, "session: the handle 0 is unknown");
  check(pdfc_session_close(sh2) == 0 && pdfc_session_close(oh) == 0,
        "session: the two other sessions close");
  smokeRemove(inPath);
  smokeRemove(outPath);
  smokeRemove(keyedOut);
}

}  // namespace

/* lot 431: the message a trapped exception leaves, and the trace of the
   clear. Only the CI job that builds the smoke with -DPDFC_TEST_HOOKS runs
   it: the seam throws on purpose, nothing else can. */
void testFailureMessage() {
#if defined(PDFC_TEST_HOOKS)
  pdfc_last_error_clear();
  check(pdfc_last_error() == nullptr, "diagnostics: the core starts silent");
  check(pdfc_test_throw() == -1,
        "diagnostics: the trapped exception answers -1");
  const char *msg = pdfc_last_error();
  check(msg != nullptr &&
            std::string(msg).find("pdfc_test_throw") != std::string::npos,
        "diagnostics: the message names the export");
  pdfc_last_error_clear();
  check(pdfc_last_error() == nullptr,
        "diagnostics: the clear leaves no message");
#endif
}

/* Lot 604: the RSA door of the signature core, proven on the fixed
   parity vectors of the lot. The 512-bit key signs the digest of the
   signed attributes, the 2048-bit key signs a plain sha256; the door
   must answer 1 on both, and fail closed on everything else. */
static const uint8_t kE[3] = {0x01, 0x00, 0x01};

static const uint8_t kN512[64] = {
    0x92, 0x86, 0x15, 0x5f, 0x94, 0x0e, 0x07, 0x52, 0x8f, 0x19, 0x14, 0x48,
    0x00, 0x23, 0x8f, 0x81, 0xee, 0xd0, 0xa1, 0xbf, 0xfc, 0x2d, 0x36, 0x95,
    0xd6, 0x75, 0x3b, 0x1a, 0x32, 0x0c, 0xdc, 0x5c, 0xe8, 0x80, 0x09, 0x3a,
    0x7d, 0x75, 0x47, 0xc7, 0xd6, 0x44, 0xfb, 0x73, 0xdb, 0x25, 0xd1, 0x17,
    0xe7, 0xcc, 0x6f, 0xa9, 0xf4, 0xb7, 0x95, 0xc0, 0xbd, 0x00, 0xe4, 0xc3,
    0xcd, 0xc7, 0x64, 0x29,
};

static const uint8_t kSig512[64] = {
    0x17, 0x58, 0xd6, 0x78, 0xf8, 0x01, 0x68, 0xd3, 0x9e, 0x7a, 0xea, 0x54,
    0xef, 0x4f, 0x9d, 0x29, 0xc3, 0xd4, 0x1d, 0x7f, 0xd6, 0x11, 0xd3, 0x23,
    0x8c, 0x7f, 0x86, 0xeb, 0xd3, 0x26, 0x0f, 0xcb, 0xa9, 0x27, 0x40, 0x0f,
    0x40, 0xce, 0x7e, 0x88, 0x07, 0x7c, 0x76, 0x06, 0x8e, 0xbd, 0x21, 0xe0,
    0x7a, 0xbe, 0xf8, 0xb1, 0x0d, 0x11, 0x20, 0x79, 0x8d, 0xac, 0xdc, 0x1f,
    0x6f, 0x80, 0xfa, 0x7a,
};

static const uint8_t kDig512[32] = {
    0x8c, 0x87, 0x53, 0xf8, 0x25, 0xe0, 0xd2, 0x0c, 0x9d, 0xf8, 0x03, 0x06,
    0x5e, 0x5e, 0x48, 0x30, 0x91, 0x3f, 0xfb, 0x6b, 0x6a, 0x50, 0xb3, 0xb2,
    0x77, 0xc0, 0x27, 0x92, 0x0b, 0x67, 0x46, 0x4b,
};

static const uint8_t kN2048[256] = {
    0xaa, 0xd3, 0x60, 0x82, 0x4c, 0xa3, 0xbf, 0x65, 0xd3, 0xc1, 0x72, 0xc3,
    0x47, 0xba, 0xea, 0x43, 0xb3, 0x99, 0xf2, 0x08, 0xfc, 0xc6, 0xe8, 0x15,
    0x93, 0x85, 0x2e, 0x3a, 0xf4, 0x08, 0x29, 0x86, 0xa9, 0xfd, 0x92, 0x69,
    0x02, 0xf8, 0x7f, 0x16, 0x0b, 0xe5, 0x07, 0xe4, 0x11, 0xc7, 0x52, 0x01,
    0x30, 0x8d, 0x4b, 0xaf, 0xee, 0xd7, 0x00, 0xf0, 0xd2, 0xbf, 0x58, 0xc3,
    0x05, 0xbb, 0x17, 0x3a, 0x40, 0x59, 0x59, 0x09, 0x22, 0x49, 0x16, 0xbb,
    0x58, 0xd6, 0xc1, 0x9f, 0x64, 0xb7, 0xd0, 0x17, 0x55, 0xc3, 0x02, 0x0c,
    0xfd, 0xbb, 0xda, 0x61, 0xb2, 0xb5, 0x09, 0x28, 0xfb, 0x32, 0x04, 0xee,
    0xbe, 0x4f, 0x38, 0xca, 0x00, 0x1c, 0x22, 0x00, 0xc6, 0xc2, 0x8b, 0xb0,
    0xea, 0x1d, 0x1b, 0xdb, 0xb4, 0x24, 0xe0, 0x0b, 0xaf, 0xae, 0x1a, 0xe5,
    0xb7, 0xd7, 0xc0, 0x1c, 0x4c, 0x22, 0x4c, 0x7c, 0x92, 0x8c, 0x41, 0xf6,
    0x69, 0x0b, 0x7b, 0xad, 0x48, 0x9e, 0x25, 0xd0, 0xeb, 0x66, 0x22, 0x29,
    0xe6, 0x06, 0x77, 0x13, 0xf3, 0xda, 0x44, 0x48, 0x0b, 0xd4, 0xa7, 0x72,
    0x66, 0x75, 0xa0, 0x0b, 0xfe, 0x40, 0xfe, 0x49, 0xdd, 0x84, 0x77, 0xca,
    0x9c, 0xe3, 0x0d, 0xba, 0xdf, 0xf5, 0x3a, 0x8e, 0xbf, 0xcc, 0xc3, 0x25,
    0x61, 0xa5, 0xe2, 0xfb, 0x71, 0xce, 0xb6, 0xb1, 0x7b, 0xa4, 0x7b, 0x5b,
    0x09, 0x61, 0xdf, 0x23, 0xe6, 0x47, 0x53, 0x39, 0xfa, 0x91, 0x45, 0xa9,
    0x88, 0xe0, 0x30, 0x40, 0x35, 0x79, 0x52, 0x21, 0x16, 0x04, 0xbc, 0xf2,
    0xd9, 0xc8, 0x18, 0x84, 0x8a, 0x3d, 0xdf, 0xc4, 0x49, 0x4a, 0xa2, 0x83,
    0x31, 0x75, 0x66, 0x78, 0xc4, 0x22, 0xd6, 0x16, 0x81, 0x4f, 0xe7, 0x30,
    0x24, 0x4f, 0x7a, 0x32, 0xe6, 0xa0, 0x34, 0xa8, 0xaa, 0x55, 0xca, 0xb7,
    0xee, 0xa2, 0x83, 0x39,
};

static const uint8_t kSig2048[256] = {
    0x21, 0xaa, 0x6b, 0xc5, 0x38, 0x55, 0xe9, 0x52, 0xda, 0xce, 0x87, 0x8b,
    0x06, 0x82, 0x5c, 0x9b, 0x8b, 0x45, 0x43, 0xff, 0xb5, 0x65, 0xea, 0xab,
    0x63, 0x62, 0x19, 0xfe, 0x58, 0xe3, 0x2a, 0x27, 0xd8, 0xe0, 0xf8, 0x2a,
    0x12, 0x81, 0x1f, 0x8b, 0x1a, 0x4a, 0xbc, 0x6c, 0xab, 0xc4, 0xbc, 0x36,
    0xc7, 0xa6, 0x51, 0x65, 0x4d, 0xfc, 0x22, 0xd5, 0x1f, 0xe2, 0x9f, 0x45,
    0xd5, 0x9c, 0x46, 0xa9, 0xcd, 0x0f, 0xe4, 0x72, 0x58, 0x0a, 0x49, 0x95,
    0xd0, 0xf2, 0x2e, 0x05, 0x36, 0x35, 0x53, 0xf7, 0xec, 0x54, 0x18, 0x8a,
    0x34, 0x6e, 0xad, 0xbd, 0x83, 0x73, 0x2e, 0x9b, 0x7f, 0xeb, 0x21, 0xe3,
    0x68, 0xf1, 0xed, 0xb4, 0x6f, 0x4c, 0x09, 0x8c, 0x87, 0x33, 0xef, 0xcb,
    0x1d, 0x17, 0xd1, 0xc6, 0x6c, 0xf9, 0x53, 0x85, 0xcb, 0x35, 0xf8, 0x25,
    0x7b, 0x0e, 0x6b, 0x6a, 0x60, 0x3c, 0xfb, 0x66, 0xa4, 0xbc, 0x4e, 0x4c,
    0x30, 0xc7, 0x4f, 0xb9, 0x7f, 0xd4, 0x26, 0x57, 0x26, 0x6d, 0xe8, 0xdd,
    0xac, 0x1a, 0x3a, 0x52, 0x36, 0xc8, 0xb5, 0xab, 0xff, 0xef, 0xf7, 0x54,
    0x9a, 0xd8, 0x2c, 0x87, 0xf7, 0x9c, 0xa2, 0xa9, 0xac, 0xb4, 0x62, 0x54,
    0x18, 0x59, 0x2e, 0x14, 0xfe, 0x00, 0x53, 0x46, 0xce, 0x0d, 0x0e, 0x2d,
    0xfa, 0x40, 0xcf, 0xfa, 0xee, 0x9a, 0xbd, 0x46, 0x92, 0x7b, 0xcc, 0xb0,
    0xc7, 0x4b, 0x55, 0xa2, 0xd8, 0x15, 0x8b, 0x81, 0x7f, 0x79, 0xdf, 0x1c,
    0xf1, 0x95, 0xbf, 0xe7, 0x49, 0x14, 0xc5, 0xc9, 0x81, 0x9d, 0xb3, 0x6b,
    0x3b, 0x44, 0xd9, 0xda, 0x10, 0x72, 0x32, 0x6b, 0xeb, 0xef, 0x43, 0xfb,
    0xef, 0x2a, 0xca, 0xce, 0x3a, 0x0c, 0x9d, 0x89, 0x43, 0xc1, 0x35, 0x5c,
    0x61, 0x9f, 0x4a, 0x59, 0x38, 0x1d, 0x67, 0xe0, 0x79, 0xc6, 0x3d, 0xf4,
    0x69, 0x42, 0xb0, 0x51,
};

static const uint8_t kDig2048[32] = {
    0xc3, 0x71, 0xb9, 0x9f, 0x2d, 0xc6, 0x46, 0x7c, 0x33, 0x4a, 0xde, 0xd8,
    0x40, 0x4e, 0x17, 0x6f, 0x20, 0xff, 0x58, 0xce, 0x2d, 0xd6, 0x6f, 0xc6,
    0x62, 0xc3, 0x53, 0x58, 0x03, 0xf2, 0xc0, 0x4a,
};

void testRsaVerify() {
  /* the two positive walks: the Montgomery mul lifts the signature,
     the EMSA compare walks every byte of the block */
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), kSig512,
                         sizeof(kSig512), 0, kDig512,
                         sizeof(kDig512)) == 1,
        "rsa: the 512-bit vector verifies");
  check(pdfc_rsa_verify(kN2048, sizeof(kN2048), kE, sizeof(kE), kSig2048,
                         sizeof(kSig2048), 0, kDig2048,
                         sizeof(kDig2048)) == 1,
        "rsa: the 2048-bit vector verifies");
  /* a corrupted signature answers 0, never a crash */
  static uint8_t broken[sizeof(kSig512)];
  std::memcpy(broken, kSig512, sizeof(kSig512));
  broken[sizeof(broken) - 1] ^= 0xff;
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), broken,
                        sizeof(broken), 0, kDig512, sizeof(kDig512)) == 0,
        "rsa: a corrupted signature answers 0");
  /* the block carries k bytes: a short signature answers 0 */
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), kSig512,
                        sizeof(kSig512) - 1, 0, kDig512,
                        sizeof(kDig512)) == 0,
        "rsa: a signature of the wrong length answers 0");
  /* a corrupted digest answers 0 too */
  static uint8_t dig[sizeof(kDig512)];
  std::memcpy(dig, kDig512, sizeof(kDig512));
  dig[0] ^= 0xff;
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), kSig512,
                        sizeof(kSig512), 0, dig, sizeof(dig)) == 0,
        "rsa: a corrupted digest answers 0");
  /* the nonsense of a caller: -1, fail closed */
  check(pdfc_rsa_verify(nullptr, 8, kE, 3, kSig512, 64, 0, kDig512, 32) ==
            -1,
        "rsa: a null modulus answers -1");
  check(pdfc_rsa_verify(kN512, sizeof(kN512), nullptr, 3, kSig512, 64, 0,
                        kDig512, 32) == -1,
        "rsa: a null exponent answers -1");
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), nullptr, 64,
                        0, kDig512, 32) == -1,
        "rsa: a null signature answers -1");
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), kSig512,
                        sizeof(kSig512), 0, nullptr, 32) == -1,
        "rsa: a null digest answers -1");
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), kSig512,
                        sizeof(kSig512), 0, kDig512, 31) == -1,
        "rsa: a short digest answers -1");
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kE, sizeof(kE), kSig512,
                        sizeof(kSig512), 7, kDig512, 32) == -1,
        "rsa: an unknown digest algorithm answers -1");
  /* every RSA modulus is odd: an even one answers -1 */
  static uint8_t even[sizeof(kN512)];
  std::memcpy(even, kN512, sizeof(kN512));
  even[sizeof(even) - 1] &= 0xfe;
  check(pdfc_rsa_verify(even, sizeof(even), kE, sizeof(kE), kSig512,
                        sizeof(kSig512), 0, kDig512, 32) == -1,
        "rsa: an even modulus answers -1");
  /* an exponent under 3 answers -1 */
  static const uint8_t kOne[1] = {0x01};
  check(pdfc_rsa_verify(kN512, sizeof(kN512), kOne, 1, kSig512,
                        sizeof(kSig512), 0, kDig512, 32) == -1,
        "rsa: an exponent under 3 answers -1");
}

int main() {
  testHashes();
  testRc4();
  testAes();
  testBounds();
  testHash2bClamp();
  testHash2bVector();
  testObjectKey();
  testGcm();
  testGcmCache();
  testLengthNames();
  testObjectDecoy();
  testOverstatedSize();
  testLot390Bounds();
  testWholeFile(false);
  testWholeFile(true);
  testMetadataDecoy();
  testIndirectLength();
  testObjStm();
  testFilePath();
  testSession();
  testFailureMessage();
  testRsaVerify();
  if (failures != 0) {
    std::printf("%d smoke check(s) failed\n", failures);
    return 1;
  }
  std::printf("pdf_crypt_native: every smoke check passed\n");
  return 0;
}
