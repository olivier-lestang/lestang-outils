// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: the opaque session registry and secure key storage.
//
// Textually included inside the session anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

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

