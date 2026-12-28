// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: PDF token readers, object keys, and stream decryption.
//
// Textually included inside the second anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.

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

/* lot 407: an INDIRECT /Length ( '/Length 12 0 R' ) is legal, and the
   walk used to veto the WHOLE file on it ( no direct /Length in the
   header meant allClear = false, the reader fell back on the password ).
   Real producers write it, and the value is two steps away: this helper
   reads the LAST reference of the window, [refStart] and [refEnd] being
   the exact bytes of the target token ( '12 0 R' ). */
static bool pdfcIndirectRefIn(const std::string &raw, size_t from, size_t to,
                              size_t *refStart, size_t *refEnd, long long *num,
                              long long *gen) {
  size_t p = from;
  bool found = false;
  while (p < to) {
    const size_t hit = raw.find("/Length", p);
    if (hit == std::string::npos || hit + 7 > to) break;
    if (pdfcNameEndsIn(raw, to, hit + 7)) {
      size_t q = hit + 7;
      while (q < to && pdfcIsWs((uint8_t)raw[q])) q++;
      const size_t d1 = q;
      while (q < to && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d1) {
        size_t r = q;
        while (r < to && pdfcIsWs((uint8_t)raw[r])) r++;
        const size_t d2 = r;
        while (r < to && pdfcIsDig((uint8_t)raw[r])) r++;
        if (r > d2) {
          size_t r3 = r;
          while (r3 < to && pdfcIsWs((uint8_t)raw[r3])) r3++;
          if (r3 < to && (raw[r3] == 'R' || raw[r3] == 'r')) {
            found = true;
            *refStart = d1;
            *refEnd = r3 + 1;
            *num = pdfcAtollRange(raw, d1, q - d1);
            *gen = pdfcAtollRange(raw, d2, r - d2);
          }
        }
      }
    }
    p = hit + 7;
  }
  return found;
}

/* The integer of the object [num] [gen] ( '/Length 12 0 R' ->
   '12 0 obj 96 endobj' ). The LAST header wins, like the fresh table
   ( an incremental update may override the length ). */
static bool pdfcIndirectLengthValue(const std::string &raw, long long num,
                                    long long gen, size_t *out) {
  if (num < 0) return false;
  size_t p = 0;
  bool found = false;
  size_t value = 0;
  while (true) {
    const size_t i = raw.find("obj", p);
    if (i == std::string::npos) break;
    p = i + 3;
    PdfcObjHeader h;
    if (!pdfcMatchObjHeader(raw, i, raw.size(), &h)) continue;
    if (h.num != num || h.gen != gen) continue;
    size_t q = i + 3;
    while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
    const size_t de = q;
    while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
    if (q == de) continue;
    const long long v = pdfcAtollRange(raw, de, q - de);
    if (v < 0) continue;
    found = true;
    value = (size_t)v;
  }
  if (!found) return false;
  *out = value;
  return true;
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
                      std::vector<uint8_t> &out,
                      GhashCache *gcmTable = nullptr) {
  if (pdfcSchemeGcm(scheme)) {
    /* lot 382: IV 12 bytes || ciphertext || tag 16, no padding, and the
       tag is the only proof the key is the right one */
    if (keyLen != 32 || n < 28) return 0;
    AesKey ak;
    if (!aesExpand(ak, key, 256)) return 0;
    /* lot 469: the caller's cache answers the table of the key, a caller
       without one pays the build and wipes it */
    const GhashTable *gt =
        gcmTable == nullptr ? nullptr : &ghashTableOf(*gcmTable, ak);
    std::vector<uint8_t> d(n - 28);
    int ok = d.empty() ? 1 : 0;
    if (!d.empty()) {
      ok = gt != nullptr ? aesGcmDecrypt(ak, *gt, raw, raw + 12, d.size(),
                                          raw + n - 16, d.data())
                         : aesGcmDecryptOnce(ak, raw, raw + 12, d.size(),
                                             raw + n - 16, d.data());
    } else {
      /* an empty content still carries a tag over nothing */
      uint8_t none[1] = {0};
      ok = gt != nullptr ? aesGcmDecrypt(ak, *gt, raw, none, 0, raw + n - 16, none)
                         : aesGcmDecryptOnce(ak, raw, none, 0, raw + n - 16, none);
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
                    std::vector<uint8_t> &out,
                    GhashCache *gcmTable = nullptr) {
  uint8_t key[32];
  size_t keyLen = 0;
  pdfcObjectKey(scheme, lengthBytes, fk, fkLen, obj, gen, key, &keyLen);
  int ok = pdfcDecryptStream(scheme, key, keyLen, raw, n, out, gcmTable);
  pdfcZero(key, sizeof key);
  return ok;
}

