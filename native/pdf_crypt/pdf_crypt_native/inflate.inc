// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: Flate decoding, object streams, regions, and table-plan data.
//
// Textually included inside the second anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
/* ---------------------------------------------------------------- */
/*  Lot 409: the inflate and the /ObjStm reader of the pass.           */
/*  A compressed object lives inside an object stream: the fresh       */
/*  table has to name the stream and the index of the object, and the  */
/*  walk only knows them once the /ObjStm decodes, which is Flate.     */
/* ---------------------------------------------------------------- */

/* A little endian bit reader over a deflate stream ( the format packs
   its codes starting at the low bit of each byte ). */
struct PdfcBits {
  const uint8_t *p;
  size_t n;
  size_t pos;
  uint32_t buf;
  int cnt;
  bool bad;
};

/* The low [need] bits of the stream, LSB first. [bad] says the input
   ran out: the caller then refuses the whole inflate ( a truncated
   stream must never answer half a document ). */
static uint32_t pdfcTake(PdfcBits &b, int need) {
  while (b.cnt < need) {
    if (b.pos >= b.n) {
      b.bad = true;
      return 0;
    }
    b.buf |= (uint32_t)b.p[b.pos++] << b.cnt;
    b.cnt += 8;
  }
  const uint32_t v = b.buf & ((1u << need) - 1u);
  b.buf >>= need;
  b.cnt -= need;
  return v;
}

/* The canonical Huffman table of one block: how many codes of each
   length, then the symbols in code order ( RFC 1951 3.2.2 ). */
struct PdfcHuffman {
  uint16_t count[16];
  uint16_t sym[288];
};

static bool pdfcHuffmanBuild(PdfcHuffman &h, const uint8_t *len, int n) {
  for (int i = 0; i < 16; i++) h.count[i] = 0;
  for (int i = 0; i < n; i++) {
    /* a length of 16 or more is not a deflate code, and the count
       array has sixteen entries: refuse before it writes outside */
    if (len[i] > 15) return false;
    h.count[len[i]]++;
  }
  if (h.count[0] == n) return true; /* no code at all ( empty table ) */
  int left = 1;
  for (int i = 1; i < 16; i++) {
    left <<= 1;
    left -= (int)h.count[i];
    if (left < 0) return false; /* over subscribed, the stream lies */
  }
  uint16_t offs[16];
  offs[1] = 0;
  for (int i = 1; i < 15; i++) {
    offs[i + 1] = (uint16_t)(offs[i] + h.count[i]);
  }
  for (int i = 0; i < n; i++) {
    if (len[i] != 0) h.sym[offs[len[i]]++] = (uint16_t)i;
  }
  return true;
}

/* The symbol [b] reads with the table [h], -1 when no code of the
   table matches ( a corrupt block ). */
static int pdfcHuffmanDecode(PdfcBits &b, const PdfcHuffman &h) {
  int code = 0;
  int first = 0;
  int index = 0;
  for (int len = 1; len < 16; len++) {
    code |= (int)pdfcTake(b, 1);
    if (b.bad) return -1;
    const int count = (int)h.count[len];
    if (code - first < count) return (int)h.sym[index + (code - first)];
    index += count;
    first = (first + count) << 1;
    code <<= 1;
  }
  return -1;
}

/* the length and distance codes of RFC 1951 3.2.5 */
static const uint16_t pdfcLenBase[29] = {
    3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51,
    59, 67, 83, 99, 115, 131, 163, 195, 227, 258};
static const uint8_t pdfcLenExtra[29] = {0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1,
                                         1, 2, 2, 2, 2, 3, 3, 3, 3, 4,
                                         4, 4, 4, 5, 5, 5, 5, 0};
static const uint16_t pdfcDistBase[30] = {
    1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385,
    513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385,
    24577};
static const uint8_t pdfcDistExtra[30] = {0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4,
                                          4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9,
                                          10, 10, 11, 11, 12, 12, 13, 13};

/* the lengths of the fixed Huffman block, RFC 1951 3.2.6 */
static void pdfcFixedLengths(uint8_t *lens) {
  int i = 0;
  for (; i < 144; i++) lens[i] = 8;
  for (; i < 256; i++) lens[i] = 9;
  for (; i < 280; i++) lens[i] = 7;
  for (; i < 288; i++) lens[i] = 8;
  for (i = 0; i < 30; i++) lens[i + 288] = 5;
}

/* The clear bytes of a raw deflate stream ( RFC 1951: stored, fixed and
   dynamic blocks, the 32 KiB sliding window ). [cap] bounds the output:
   a stream that inflates past it is refused, not truncated. Answers
   false on anything it cannot read exactly, the caller vetoes. */
static bool pdfcInflateRaw(const uint8_t *in, size_t n, std::string &out,
                           size_t cap) {
  out.clear();
  PdfcBits b;
  b.p = in;
  b.n = n;
  b.pos = 0;
  b.buf = 0;
  b.cnt = 0;
  b.bad = false;
  int last = 0;
  while (!last) {
    last = (int)pdfcTake(b, 1);
    const int type = (int)pdfcTake(b, 2);
    if (b.bad) return false;
    if (type == 0) {
      /* stored: the rest of the current byte is skipped, then the
         length, its complement, and the bytes as they lie */
      b.buf = 0;
      b.cnt = 0;
      if (b.pos + 4 > b.n) return false;
      const unsigned blen =
          (unsigned)b.p[b.pos] | ((unsigned)b.p[b.pos + 1] << 8);
      const unsigned blen2 =
          (unsigned)b.p[b.pos + 2] | ((unsigned)b.p[b.pos + 3] << 8);
      b.pos += 4;
      if ((blen ^ 0xFFFFu) != blen2) return false;
      if (b.pos + blen > b.n) return false;
      if (out.size() + blen > cap) return false;
      out.append((const char *)b.p + b.pos, blen);
      b.pos += blen;
      continue;
    }
    if (type == 3) return false; /* reserved, a stream that lies */
    PdfcHuffman lit;
    PdfcHuffman dist;
    uint8_t lens[320];
    if (type == 1) {
      pdfcFixedLengths(lens);
      if (!pdfcHuffmanBuild(lit, lens, 288)) return false;
      if (!pdfcHuffmanBuild(dist, lens + 288, 30)) return false;
    } else {
      const int nlen = (int)pdfcTake(b, 5) + 257;
      const int ndist = (int)pdfcTake(b, 5) + 1;
      const int ncode = (int)pdfcTake(b, 4) + 4;
      if (b.bad) return false;
      if (nlen > 286 || ndist > 30) return false;
      static const uint8_t order[19] = {16, 17, 18, 0, 8,  7, 9,  6, 10, 5,
                                        11, 4,  12, 3, 13, 2, 14, 1, 15};
      uint8_t clen[19];
      for (int i = 0; i < 19; i++) clen[i] = 0;
      for (int i = 0; i < ncode; i++) clen[order[i]] = (uint8_t)pdfcTake(b, 3);
      if (b.bad) return false;
      PdfcHuffman ch;
      if (!pdfcHuffmanBuild(ch, clen, 19)) return false;
      int i = 0;
      const int total = nlen + ndist;
      while (i < total) {
        const int sym = pdfcHuffmanDecode(b, ch);
        if (sym < 0) return false;
        if (sym < 16) {
          lens[i++] = (uint8_t)sym;
          continue;
        }
        int rep = 0;
        uint8_t val = 0;
        if (sym == 16) {
          if (i == 0) return false; /* nothing to repeat */
          val = lens[i - 1];
          rep = 3 + (int)pdfcTake(b, 2);
        } else if (sym == 17) {
          rep = 3 + (int)pdfcTake(b, 3);
        } else {
          rep = 11 + (int)pdfcTake(b, 7);
        }
        if (b.bad) return false;
        if (i + rep > total) return false;
        while (rep-- > 0) lens[i++] = val;
      }
      if (lens[256] == 0) return false; /* no end of block code */
      if (!pdfcHuffmanBuild(lit, lens, nlen)) return false;
      if (!pdfcHuffmanBuild(dist, lens + nlen, ndist)) return false;
    }
    /* the symbols of the block: literal bytes, then a match of
       [length] bytes taken [d] bytes back in the output itself */
    while (true) {
      const int sym = pdfcHuffmanDecode(b, lit);
      if (sym < 0) return false;
      if (sym < 256) {
        if (out.size() + 1 > cap) return false;
        out.push_back((char)(unsigned char)sym);
        continue;
      }
      if (sym == 256) break;
      const int li = sym - 257;
      if (li >= 29) return false;
      int len = (int)pdfcLenBase[li];
      const int lex = (int)pdfcLenExtra[li];
      if (lex != 0) len += (int)pdfcTake(b, lex);
      const int ds = pdfcHuffmanDecode(b, dist);
      if (ds < 0 || ds >= 30) return false;
      int d = (int)pdfcDistBase[ds];
      const int dex = (int)pdfcDistExtra[ds];
      if (dex != 0) d += (int)pdfcTake(b, dex);
      if (b.bad) return false;
      if ((size_t)d > out.size()) return false; /* before the start */
      if (out.size() + (size_t)len > cap) return false;
      for (int k = 0; k < len; k++) {
        /* the byte is copied OUT of the buffer first: push_back of a
           reference into the very string may reallocate it */
        const char ch = out[out.size() - (size_t)d];
        out.push_back(ch);
      }
    }
  }
  if (b.bad) return false;
  return true;
}

/* A /FlateDecode stream of a PDF is the zlib data format ( RFC 1950 ):
   two header bytes, the deflate blocks, then the Adler-32 of the clear
   bytes. Some producers write the raw deflate instead: the header is
   recognised and skipped when it is there. The checksum is NOT
   verified: a wrong Adler costs nothing here, the pass vetoes on what
   it cannot decode, never on the honesty of a checksum. */
static bool pdfcInflate(const uint8_t *in, size_t n, std::string &out,
                        size_t cap) {
  size_t start = 0;
  if (n >= 2) {
    const unsigned b0 = in[0];
    const unsigned b1 = in[1];
    if ((b0 & 0x0Fu) == 8u && (((b0 << 8) | b1) % 31u) == 0u) start = 2;
  }
  return pdfcInflateRaw(in + start, n - start, out, cap);
}

/* The position of the whole name [key] in [s] ( '/N' must not match
   '/Name' ), or npos. */
static size_t pdfcWholeName(const std::string &s, const std::string &key) {
  size_t p = 0;
  while ((p = s.find(key, p)) != std::string::npos) {
    if (pdfcNameEndsIn(s, s.size(), p + key.size())) return p;
    p += key.size();
  }
  return std::string::npos;
}

/* The value of the LAST direct integer after [key] in [s] ( a decoy may
   come first, like every other scan of this file ). */
static bool pdfcLastIntAfter(const std::string &s, const std::string &key,
                             long long &out) {
  bool found = false;
  size_t p = 0;
  while (p < s.size()) {
    const size_t hit = s.find(key, p);
    if (hit == std::string::npos) break;
    p = hit + key.size();
    if (!pdfcNameEndsIn(s, s.size(), p)) continue;
    size_t q = p;
    while (q < s.size() && pdfcIsWs((uint8_t)s[q])) q++;
    const size_t ds = q;
    while (q < s.size() && pdfcIsDig((uint8_t)s[q])) q++;
    if (q == ds) continue;
    out = pdfcAtollRange(s, ds, q - ds);
    found = true;
  }
  return found;
}

/* Is the stream of the header window [w] an /ObjStm? The PAIR of names
   (/Type /ObjStm), never the bare word: a /Producer string that spells
   '/ObjStm' would make the pass read a stream that is not one. */
static bool pdfcHeaderIsObjStm(const std::string &w) {
  size_t p = 0;
  while (p < w.size()) {
    const size_t hit = w.find("/Type", p);
    if (hit == std::string::npos) return false;
    p = hit + 5;
    if (!pdfcNameEndsIn(w, w.size(), p)) continue;
    size_t q = p;
    while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
    if (q < w.size() && w[q] == '/' && q + 7 <= w.size() &&
        w.compare(q, 7, "/ObjStm") == 0 &&
        pdfcNameEndsIn(w, w.size(), q + 7))
      return true;
  }
  return false;
}

/* The filter chain of an /ObjStm: Flate ( [flate] true ) or no filter
   at all ( false ). Anything else, a second filter of the array or a
   /DecodeParms ( a predictor, which the xref streams carry and the
   object streams do not ) is refused: the caller vetoes the pass
   instead of reading garbage as object numbers. */
static bool pdfcObjStmFilter(const std::string &w, bool &flate) {
  flate = false;
  const size_t f = pdfcWholeName(w, "/Filter");
  const bool params = pdfcWholeName(w, "/DecodeParms") != std::string::npos;
  if (f == std::string::npos) return !params;
  if (params) return false;
  size_t q = f + 7;
  while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
  bool bracketed = false;
  if (q < w.size() && w[q] == '[') {
    bracketed = true;
    q++;
    while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
  }
  if (q + 12 > w.size() || w.compare(q, 12, "/FlateDecode") != 0) return false;
  q += 12;
  while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
  if (bracketed) {
    if (q >= w.size() || w[q] != ']') return false;
    q++;
    while (q < w.size() && pdfcIsWs((uint8_t)w[q])) q++;
    if (q < w.size() && w[q] == '/') return false; /* a second filter */
  }
  flate = true;
  return true;
}

/* The objects an /ObjStm carries, added to [comp] as
   number -> ( number of the stream, index in the stream ). The decoded
   data is '/N' pairs 'num offset' up to /First, then the objects; the
   offsets are relative to /First, and the /Crypt layer runs BEFORE
   Flate, so they describe the plaintext layout exactly. Answers false
   on anything it cannot read: the caller vetoes the pass instead of
   writing a table whose row points nowhere. */
static bool pdfcCollectObjStm(
    const std::string &w, long long objNum, const uint8_t *dec,
    size_t decLen, std::map<long long, std::pair<long long, long long>> &comp) {
  bool flate = false;
  if (!pdfcObjStmFilter(w, flate)) return false;
  long long n = 0;
  long long first = 0;
  if (!pdfcLastIntAfter(w, "/N", n)) return false;
  if (!pdfcLastIntAfter(w, "/First", first)) return false;
  if (n < 0 || n > 2000000) return false;
  if (first < 0) return false;
  std::string plain;
  if (flate) {
    /* the decoded objects are smaller than the file: the stream plus a
       megabyte of slack is the bound of one that inflates sanely */
    const size_t cap = decLen + (size_t)(1u << 20);
    if (!pdfcInflate(dec, decLen, plain, cap)) return false;
  } else {
    plain.assign((const char *)dec, decLen);
  }
  if ((size_t)first > plain.size()) return false;
  const size_t head = (size_t)first;
  size_t p = 0;
  for (long long i = 0; i < n; i++) {
    while (p < head && pdfcIsWs((uint8_t)plain[p])) p++;
    const size_t ds = p;
    while (p < head && pdfcIsDig((uint8_t)plain[p])) p++;
    if (p == ds) return false;
    const long long num = pdfcAtollRange(plain, ds, p - ds);
    while (p < head && pdfcIsWs((uint8_t)plain[p])) p++;
    const size_t os = p;
    while (p < head && pdfcIsDig((uint8_t)plain[p])) p++;
    if (p == os) return false;
    const long long off = pdfcAtollRange(plain, os, p - os);
    if (num < 1) return false;
    if (off < 0 || (size_t)off >= plain.size() - head) return false;
    if (comp.find(num) != comp.end()) return false; /* two streams claim it */
    comp[num] = {objNum, i};
  }
  return true;
}

struct PdfcRep {
  size_t a;
  size_t end;
  /* lot 390: long long, like every other offset of the pass ( long is 32
     bits on Windows, so a stream past 2 GiB truncated its delta ) */
  long long delta;
};

/* lot 372: the [from..to[ regions of the stream CONTENTS of [raw]
   ( the same detection the walk runs: a real 'stream' keyword, its
   EOL, then the declared /Length or the next 'endstream' ). The
   structural scans ( /ObjStm, /Encrypt, /Root, /Size, /Info, /ID,
   /XRefStm, startxref ) must skip them: a binary stream can spell
   any of those words by chance. */
static void pdfcStreamRegions(
    const std::string &raw, std::vector<std::pair<size_t, size_t>> &regs) {
  size_t pos = 0;
  while (true) {
    size_t k = raw.find("stream", pos);
    if (k == std::string::npos) break;
    if (!pdfcOpensStream(raw, k)) {
      pos = k + 6;
      continue;
    }
    size_t a = k + 6;
    bool hadEol = false;
    if (a < raw.size() && raw[a] == 13) {
      a++;
      hadEol = true;
    }
    if (a < raw.size() && raw[a] == 10) {
      a++;
      hadEol = true;
    }
    if (!hadEol) {
      pos = k + 6;
      continue;
    }
    size_t ws = pdfcObjectStart(raw, k);
    /* lot 404: the header is read IN PLACE, no substr per stream */
    PdfcLen lm = pdfcLastDirectLengthIn(raw, ws, k, raw.size() - a);
    /* lot 407: an indirect /Length is resolved here too ( the value of the
       object it names ), a binary stream must not make the region scan
       read its own 'endstream' bytes */
    if (!lm.found) {
      long long rn = 0, rg = 0;
      size_t rs = 0, re = 0;
      if (pdfcIndirectRefIn(raw, ws, k, &rs, &re, &rn, &rg)) {
        size_t v = 0;
        if (pdfcIndirectLengthValue(raw, rn, rg, &v) && v <= raw.size() - a) {
          lm.found = true;
          lm.value = v;
          lm.digits = 0;
        }
      }
    }
    size_t contentEnd;
    if (lm.found) {
      /* lot 382: lm.value is bounded by raw.size() - a, the sum cannot
         wrap ( the old long was 32 bits on Windows ) */
      size_t cand = a + lm.value;
      if (cand <= raw.size() && pdfcAtEndstream(raw, cand)) {
        contentEnd = cand;
      } else {
        size_t w = raw.find("endstream", a);
        if (w == std::string::npos) {
          /* lot 389: without its endstream the stream runs to the end of
             the file; registering it keeps the structural scans out of
             the binary that follows instead of leaving them free */
          regs.push_back({a, raw.size()});
          break;
        }
        contentEnd = w;
      }
    } else {
      size_t w = raw.find("endstream", a);
      if (w == std::string::npos) {
        regs.push_back({a, raw.size()});
        break;
      }
      contentEnd = w;
    }
    regs.push_back({a, contentEnd});
    pos = contentEnd;
  }
}

/* lot 404: is [i] inside one of the stream content regions? The regions
   come out of pdfcStreamRegions sorted and disjoint, so a binary search
   answers where the old linear walk compared every region of the file.
   The structural scans ( /ObjStm, /Encrypt, /Root, /Size, /Info, /ID,
   /XRefStm, startxref ) called it once per occurrence and the fresh
   table once per object header: on a 100 000 object file with 50 000
   streams that was billions of comparisons, all of them for nothing. */
static bool pdfcInRegions(
    size_t i, const std::vector<std::pair<size_t, size_t>> &regs) {
  size_t lo = 0;
  size_t hi = regs.size();
  while (lo < hi) {
    const size_t mid = lo + (hi - lo) / 2;
    if (regs[mid].second <= i) {
      lo = mid + 1;
    } else {
      hi = mid;
    }
  }
  return lo < regs.size() && i >= regs[lo].first;
}

/* The next [needle] at or after [from] that lies OUTSIDE the stream
   regions ( lot 372 ). */
static size_t pdfcFindOutside(
    const std::string &raw, const std::string &needle, size_t from,
    const std::vector<std::pair<size_t, size_t>> &regs) {
  size_t p = from;
  while (true) {
    size_t k = raw.find(needle, p);
    if (k == std::string::npos) return k;
    /* lot 404: binary search over the sorted regions */
    if (!pdfcInRegions(k, regs)) return k;
    p = k + needle.size();
  }
}

/* lot 409: the trailer keys of the last revision, read once for the two
   emitters of the pass ( the classic table and the xref stream that
   carries the compressed objects ). Every structural scan skips the
   stream contents [regs]: a binary stream can spell '/Root' by chance. */
struct PdfcTrailerKeys {
  std::string root;
  std::string size;
  std::string info;
  std::string id;
  std::string prev;
  std::string xrefStm;
};

static bool pdfcTrailerKeys(const std::string &raw,
                            const std::vector<std::pair<size_t, size_t>> &regs,
                            PdfcTrailerKeys &k) {
  auto scanRef = [&](const std::string &needle, std::string &outVal) {
    size_t p = 0;
    bool found = false;
    while ((p = pdfcFindOutside(raw, needle, p, regs)) != std::string::npos) {
      size_t q = p + needle.size();
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      size_t d1 = q;
      while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d1) {
        size_t r = q;
        while (r < raw.size() && pdfcIsWs((uint8_t)raw[r])) r++;
        size_t d2 = r;
        while (r < raw.size() && pdfcIsDig((uint8_t)raw[r])) r++;
        if (r > d2) {
          size_t r2 = r;
          while (r2 < raw.size() && pdfcIsWs((uint8_t)raw[r2])) r2++;
          if (r2 < raw.size() && raw[r2] == 'R') {
            outVal = raw.substr(d1, r2 + 1 - d1);
            found = true;
          }
        }
      }
      p = q > p ? q : p + needle.size();
    }
    return found;
  };
  auto scanNum = [&](const std::string &needle, std::string &outVal) {
    size_t p = 0;
    bool found = false;
    while ((p = pdfcFindOutside(raw, needle, p, regs)) != std::string::npos) {
      size_t q = p + needle.size();
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      size_t d = q;
      while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d) {
        outVal = raw.substr(d, q - d);
        found = true;
      }
      p = q > p ? q : p + needle.size();
    }
    return found;
  };
  scanRef("/Root", k.root);
  scanNum("/Size", k.size);
  scanRef("/Info", k.info);
  scanNum("startxref", k.prev);
  scanNum("/XRefStm", k.xrefStm);
  {
    size_t p = 0;
    while ((p = pdfcFindOutside(raw, "/ID", p, regs)) != std::string::npos) {
      size_t q = p + 3;
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      /* lot 368: the /ID rides as hex strings [<..> <..>] or as
         literal strings (..)(..); lot 372: a literal string parses
         its escapes and nesting, a bare find(')') truncated an
         escaped '\\)' */
      if (q < raw.size() && (raw[q] == '[' || raw[q] == '(')) {
        char open = raw[q];
        size_t c1 =
            open == '[' ? raw.find(']', q + 1) : pdfcLitStringEnd(raw, q);
        if (c1 != std::string::npos) {
          size_t r = c1 + 1;
          while (r < raw.size() && pdfcIsWs((uint8_t)raw[r])) r++;
          if (r < raw.size() && raw[r] == open) {
            size_t c2 =
                open == '[' ? raw.find(']', r + 1) : pdfcLitStringEnd(raw, r);
            if (c2 != std::string::npos) k.id = raw.substr(q, c2 + 1 - q);
          }
        }
      }
      p += 3;
    }
  }
  return !k.root.empty() && !k.size.empty();
}

/* lot 409: what both emitters of the pass need from the document: the
   real /Size, the objects the scan found ( with their offset and their
   generation ) and the cumulative deltas of the replacements. Read
   once, shared by the classic table and the xref stream. */
struct PdfcTablePlan {
  long long size;
  std::map<long long, std::pair<size_t, long long>> objOld;
  std::vector<size_t> repStarts;
  std::vector<long long> repCum;
  /* lot 391: the sum of the deltas of the streams that begin before
     [x], by bisection over the sorted starts of the walk */
  long long deltaBefore(size_t x) const {
    const size_t i = (size_t)(std::lower_bound(repStarts.begin(),
                                               repStarts.end(), x) -
                              repStarts.begin());
    return repCum[i];
  }
};

