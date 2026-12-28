// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: RSA verification and conditional test hooks.
//
// Textually included at global scope; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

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

