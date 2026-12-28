// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: password, primitive, whole-file, and memory-management exports.
//
// Textually included at global scope; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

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

