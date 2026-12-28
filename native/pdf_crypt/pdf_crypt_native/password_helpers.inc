// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: standard-security-handler password and permission helpers.
//
// Textually included inside the third anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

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

