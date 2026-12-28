// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: session lifecycle, decryption, and inflate exports.
//
// Textually included at global scope; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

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
