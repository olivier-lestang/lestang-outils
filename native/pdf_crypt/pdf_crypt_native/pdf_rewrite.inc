// Fragment of native/pdf_crypt/pdf_crypt_native.cpp: fresh cross-reference emitters and the whole-file decryption walk.
//
// Textually included inside the second anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
static bool pdfcTablePlan(const std::string &raw, const std::string &sizeS,
                          const std::vector<PdfcRep> &reps,
                          const std::vector<std::pair<size_t, size_t>> &regs,
                          PdfcTablePlan &p) {
  /* lot 379: strtoll, not atol: long is 32 bits on Windows and a huge
     /Size clamped to 2 GiB there.
     lot 372: an absurd /Size would write 20 bytes per entry; past 2M
     entries the pass vetoes itself, the reader retries with the
     password. lot 375: a /Size of 0 would append a degenerate xref ( the
     entry loop never runs ), veto it too */
  const long long size64 = pdfcAtoll(sizeS);
  if (size64 < 1 || size64 > 2000000) return false;
  p.size = size64;
  /* lot 469: an object header can only open on an 'obj', so the scan
     jumps from one 'obj' to the next instead of asking the matcher at
     every byte of the file ( 8.4 M calls on 8 MiB, 173 M on 173 MB:
     the fixed cost the profile blamed ). The window opens 64 bytes
     before the 'obj', which covers '12 0 obj' many times over, the
     order stays growing, so the LAST header still wins and the answer
     is the one of the byte by byte scan. */
  size_t o = 0;
  size_t lastSeen = 0;
  bool seen = false;
  for (;;) {
    const size_t objAt = raw.find("obj", o);
    if (objAt == std::string::npos) break;
    const size_t winFrom = objAt > 64 ? objAt - 64 : 0;
    size_t i = winFrom;
    while (i + 3 <= raw.size()) {
      PdfcObjHeader h;
      const bool hit = pdfcMatchObjHeader(raw, i, raw.size(), &h);
      /* a header an earlier window already read is not read twice, so a
         redeclaration can never be undone by the header it replaces */
      if (hit && h.start >= winFrom && (!seen || h.start > lastSeen)) {
        lastSeen = h.start;
        seen = true;
        if (!pdfcInRegions(h.start, regs)) {
          const bool before =
              h.start == 0 || pdfcIsWs((uint8_t)raw[h.start - 1]) ||
              raw[h.start - 1] == 62;
          if (before) p.objOld[h.num] = {h.start, h.gen}; /* LAST wins */
        }
      }
      const size_t step = hit && h.start >= i ? h.start + 1 : i + 1;
      if (step > objAt) break;
      i = step;
    }
    o = objAt + 3;
  }
  /* lot 390: the fresh table writes a FREE row for every object number
     it did not find, and the new section wins over /Prev: an object the
     scan missed ( a header the token rules reject, a region it skips )
     would be DELETED from the copy instead of kept. The veto of the
     first draft compared the /Size declared and the objects found, and
     it refused every file whose /Size overstates the objects, which is
     the common case ( the fixtures of the suite declare twelve objects
     for two ). A ratio cannot tell a missed object from a number that
     is legitimately free, so the pass only refuses when the scan found
     NOTHING at all; the limit stays: a file whose headers all escape the
     token rules answers a copy with free rows. */
  long long found = 0;
  for (const auto &it : p.objOld) {
    if (it.first >= 1 && it.first < p.size) found++;
  }
  if (found == 0) return false;
  /* lot 391: the cumulative deltas, computed ONCE. The old probe walked
     every replacement for every object of the table ( a 100 000 object
     file with 50 000 streams spent five billion steps in it ). The walk
     appends its replacements in increasing [a], so the starts are sorted
     and a lower_bound answers the sum of the deltas of the streams that
     begin before [x]. */
  p.repStarts.reserve(reps.size());
  p.repCum.reserve(reps.size() + 1);
  p.repCum.push_back(0);
  for (const auto &r : reps) {
    p.repStarts.push_back(r.a);
    p.repCum.push_back(p.repCum.back() + r.delta);
  }
  return true;
}

/* Appends the incremental update: a fresh classic xref table over
   0..Size-1 with the recalculated offsets ( and the real generation
   of each object ), a trailer without /Encrypt but WITH the /Info
   of the last revision, a new startxref and %%EOF. Answers false
   when the /Size is absurd ( the table would eat 20 bytes per entry
   ): the caller then vetoes the pass, the reader retries with the
   password. */
bool pdfcAppendFreshXref(const std::string &raw, std::string &text,
                         const std::vector<PdfcRep> &reps,
                         const std::vector<std::pair<size_t, size_t>> &regs) {
  PdfcTrailerKeys keys;
  if (!pdfcTrailerKeys(raw, regs, keys)) return false;
  const std::string &root = keys.root;
  const std::string &sizeS = keys.size;
  const std::string &id = keys.id;
  const std::string &prev = keys.prev;
  const std::string &xrefStm = keys.xrefStm;
  const std::string &info = keys.info;
  /* lot 409: the plan ( real /Size, objects found, cumulative deltas )
     is shared with the xref stream emitter below */
  PdfcTablePlan plan;
  if (!pdfcTablePlan(raw, sizeS, reps, regs, plan)) return false;
  const long long size = plan.size;
  const auto &objOld = plan.objOld;
  /* when the previous revision is an xref STREAM ( not a classic
     table ) the new trailer carries /XRefStm so the hybrid readers
     keep the compressed objects; an original /XRefStm of a hybrid
     trailer is copied too */
  std::string xrefStmPart;
  if (!prev.empty()) {
    long long pp64 = pdfcAtoll(prev);
    size_t pp = pp64 < 0 ? 0 : (size_t)pp64;
    while (pp < raw.size() && pdfcIsWs((uint8_t)raw[pp])) pp++;
    if (pp < raw.size() && raw.compare(pp, 4, "xref") != 0) xrefStmPart = " /XRefStm " + prev;
  }
  if (xrefStmPart.empty() && !xrefStm.empty())
    xrefStmPart = " /XRefStm " + xrefStm;
  /* lot 391: the offsets are validated BEFORE a byte is written ( the old
     draft answered false in the middle of the entry loop, the caller's
     buffer half built ), and the table is appended to [text] IN PLACE:
     the lot 389 version assigned a COPY of the whole document into a
     second string, so the peak of a pass held two full copies of the
     file until the swap. The tail is built apart ( twenty bytes per
     object, small ) and one append hands it over: when the room the walk
     already took covers it, not a byte is reallocated. */
  const size_t xrefPos = text.size();
  /* the rows the table will carry ( 1..Size-1 ), the very set the entry
     loop writes: an object numbered past /Size never got a row and never
     vetoed, before or after this lot */
  for (const auto &it : objOld) {
    if (it.first < 1 || it.first >= size) continue;
    const long long off =
        (long long)it.second.first + (long long)plan.deltaBefore(it.second.first);
    if (off < 0 || off > 9999999999LL) return false;
  }
  std::string tail;
  tail.reserve(128 + (size_t)size * 20);
  tail += "xref\n0 " + sizeS + "\n";
  tail += "0000000000 65535 f \n";
  char entry[32];
  for (long long i = 1; i < size; i++) {
    auto it = objOld.find(i);
    if (it == objOld.end()) {
      tail += "0000000000 65535 f \n";
    } else {
      /* lot 372: the real generation of the object rides in the
         entry ( 00000 was wrong for a gen > 0 object ).
         lot 380: the offset is 64-bit ( long is 32 bits on Windows, so
         a file past 2 GiB went negative and broke the 20 byte rows ),
         the generation is clamped to the 0..65535 the field carries ( a
         malformed header wrote a 21 byte row ), and an offset the ten
         digits cannot hold vetoes the pass instead of writing a table
         the reader misreads */
      const long long off = (long long)it->second.first +
                            (long long)plan.deltaBefore(it->second.first);
      long long gen = it->second.second;
      if (gen < 0) gen = 0;
      if (gen > 65535) gen = 65535;
      snprintf(entry, sizeof entry, "%010lld %05lld n \n", off, gen);
      tail += entry;
    }
  }
  tail += "trailer\n<< /Size " + sizeS + " /Root " + root;
  /* lot 372: the /Info of the last revision rides too, the fresh
     trailer must not drop the metadata pointer */
  if (!info.empty()) tail += " /Info " + info;
  if (!id.empty()) tail += " /ID " + id;
  if (!prev.empty()) tail += " /Prev " + prev;
  tail += xrefStmPart;
  tail += " >>\n";
  char sx[48];
  snprintf(sx, sizeof sx, "startxref\n%zu\n%%%%EOF\n", xrefPos);
  tail += sx;
  if (text.capacity() < text.size() + tail.size()) {
    text.reserve(text.size() + tail.size() + 64);
  }
  text += tail;
  return true;
}

/* lot 409: the fresh table of a file whose objects live in /ObjStm
   streams. A CLASSIC table cannot describe them: a row says only 'in
   use at offset N' or 'free', a compressed object has no offset of its
   own, and the free row the classic emitter writes for every number the
   scan did not find would DELETE it. Type 2 exists only in a
   cross-reference STREAM ( /Type /XRef, binary rows, /W widths ): the
   row ( 2, stream, index ) reads 'this object is the entry [index] of
   the object stream [stream]'. So the pass appends one, with
   /W [1 5 3]: one byte of type, five of field 2 ( the offset of a type 1
   object, the number of the stream of a type 2, the next free object of
   a type 0 ), three of field 3 ( the generation, the index in the
   stream, 0 ). The rows keep the rule of the classic table: a number the
   scan did not find is free. Answers false on anything it cannot
   describe ( a number past /Size, a number both compressed and top
   level, an offset past the five bytes of the field ): the caller vetoes
   the pass and the reader retries with its password. */
bool pdfcAppendFreshXrefStream(
    const std::string &raw, std::string &text,
    const std::vector<PdfcRep> &reps,
    const std::vector<std::pair<size_t, size_t>> &regs,
    const std::map<long long, std::pair<long long, long long>> &comp) {
  if (comp.empty()) return false;
  PdfcTrailerKeys keys;
  if (!pdfcTrailerKeys(raw, regs, keys)) return false;
  PdfcTablePlan plan;
  if (!pdfcTablePlan(raw, keys.size, reps, regs, plan)) return false;
  const long long size = plan.size;
  const long long selfNum = size; /* the first number past the objects */
  const long long newSize = size + 1;
  for (const auto &it : comp) {
    if (it.first < 1 || it.first >= size) return false;
    if (it.second.first < 1 || it.second.first >= size) return false;
    if (it.second.second < 0 || it.second.second > 16777215LL) return false;
    if (plan.objOld.find(it.first) != plan.objOld.end()) return false;
    if (plan.objOld.find(it.second.first) == plan.objOld.end()) return false;
  }
  if ((size_t)newSize > (size_t)-1 / 9) return false;
  std::string rows;
  rows.reserve((size_t)newSize * 9);
  auto put = [](std::string &s, unsigned long long v, int width) {
    for (int b = width - 1; b >= 0; b--) {
      s.push_back((char)(unsigned char)((v >> (8 * b)) & 0xFFu));
    }
  };
  /* object 0: the head of the free list, generation 65535 */
  put(rows, 0, 1);
  put(rows, 0, 5);
  put(rows, 65535, 3);
  for (long long i = 1; i < newSize; i++) {
    if (i == selfNum) {
      /* the xref stream itself: its offset is known once the tail is
         complete, the row is rewritten below */
      put(rows, 1, 1);
      put(rows, 0, 5);
      put(rows, 0, 3);
      continue;
    }
    const auto c = comp.find(i);
    if (c != comp.end()) {
      put(rows, 2, 1);
      put(rows, (unsigned long long)c->second.first, 5);
      put(rows, (unsigned long long)c->second.second, 3);
      continue;
    }
    const auto o = plan.objOld.find(i);
    if (o == plan.objOld.end()) {
      put(rows, 0, 1);
      put(rows, 0, 5);
      put(rows, 0, 3);
      continue;
    }
    /* lot 391: the delta of the streams before the object */
    const long long off =
        (long long)o->second.first + plan.deltaBefore(o->second.first);
    if (off < 0 || off > 999999999999LL) return false;
    long long gen = o->second.second;
    if (gen < 0) gen = 0;
    if (gen > 16777215LL) gen = 16777215LL;
    put(rows, 1, 1);
    put(rows, (unsigned long long)off, 5);
    put(rows, (unsigned long long)gen, 3);
  }
  /* the header of the stream: everything but its own offset, which its
     row carries. No /Prev and no /XRefStm: the rows cover 0..Size, a
     chain to the previous revision would only offer a second, still
     encrypted answer */
  /* one line break then the header, always: the walk may end the copy on
     any byte, and a blank line before an object is legal PDF whitespace
     ( the Dart twin writes the very same byte, a pass and its twin
     answer the same document ) */
  const size_t selfPos = text.size() + 1;
  if (selfPos > 999999999999ULL) return false;
  rows[(size_t)selfNum * 9] = (char)1;
  for (int b = 0; b < 5; b++) {
    rows[(size_t)selfNum * 9 + 1 + (size_t)b] =
        (char)(unsigned char)((selfPos >> (8 * (4 - b))) & 0xFFu);
  }
  rows[(size_t)selfNum * 9 + 6] = 0;
  rows[(size_t)selfNum * 9 + 7] = 0;
  rows[(size_t)selfNum * 9 + 8] = 0;
  std::string tail;
  tail += '\n';
  char head[160];
  snprintf(head, sizeof head, "%lld 0 obj\n", selfNum);
  tail += head;
  tail += "<< /Type /XRef /Size ";
  tail += std::to_string(newSize);
  tail += " /W [1 5 3] /Root " + keys.root;
  if (!keys.info.empty()) tail += " /Info " + keys.info;
  if (!keys.id.empty()) tail += " /ID " + keys.id;
  tail += " /Length " + std::to_string(rows.size()) + " >>\nstream\n";
  tail += rows;
  tail += "\nendstream\nendobj\n";
  char sx[64];
  snprintf(sx, sizeof sx, "startxref\n%zu\n%%%%EOF\n", selfPos);
  tail += sx;
  if (text.capacity() < text.size() + tail.size()) {
    text.reserve(text.size() + tail.size() + 64);
  }
  text += tail;
  return true;
}

/* The balanced << ... >> dictionary starting at or after [from]
   ( angle brackets nest, a first-">>" scan would truncate ). */
static std::string pdfcDictAt(const std::string &s, size_t from) {
  if (from == std::string::npos || from >= s.size()) return std::string();
  size_t q = from;
  while (q < s.size() && pdfcIsWs((uint8_t)s[q])) q++;
  if (q + 1 >= s.size() || s[q] != '<' || s[q + 1] != '<')
    return std::string();
  int depth = 0;
  for (size_t i = q; i + 1 < s.size(); i++) {
    if (s[i] == '<' && s[i + 1] == '<') {
      depth++;
      i++;
    } else if (s[i] == '>' && s[i + 1] == '>') {
      depth--;
      i++;
      if (depth == 0) return s.substr(q, i + 1 - q);
    }
  }
  return std::string();
}

/* The position of the PDF name [key] used as a whole name ( /CF
   must not match /CFM, /Encrypt must not match /EncryptMetadata ). */
static size_t pdfcKeyPos(const std::string &s, const std::string &key) {
  size_t p = 0;
  while ((p = s.find(key, p)) != std::string::npos) {
    size_t e = p + key.size();
    if (e >= s.size()) return p;
    uint8_t c = (uint8_t)s[e];
    bool nameChar = pdfcIsDig(c) || (c >= 'a' && c <= 'z') ||
                    (c >= 'A' && c <= 'Z') || c == '_' || c == '#';
    if (!nameChar) return p;
    p = e;
  }
  return std::string::npos;
}

static std::string pdfcDictAfterKey(const std::string &s,
                                    const std::string &key) {
  size_t p = pdfcKeyPos(s, key);
  if (p == std::string::npos) return std::string();
  return pdfcDictAt(s, p + key.size());
}

/* lot 368: true when the /Encrypt dictionary routes the streams
   through a crypt filter whose /CFM is /None or /Identity ( or a
   /StmF /Identity ): the streams are then PLAIN in an encrypted
   file ( decrypting them would corrupt them ). lot 372: the scan
   skips the stream contents [regs], a binary stream must not be
   read as a dictionary. */
bool pdfcStreamsPlain(
    const std::string &raw,
    const std::vector<std::pair<size_t, size_t>> &regs) {
  std::string encDict;
  /* lot 390: a whole PDF name, like every other scan of the file ( a
     /CFM must not match /CFMxxx, a /StmF not /StmFxxx ): pdfcKeyPos
     carries the rule, the bare find used to answer the prefix */
  auto nameOf = [](const std::string &s, const std::string &key) {
    size_t p = pdfcKeyPos(s, key);
    if (p == std::string::npos) return std::string();
    size_t q = p + key.size();
    while (q < s.size() && pdfcIsWs((uint8_t)s[q])) q++;
    if (q < s.size() && s[q] == '/') {
      q++;
      size_t e = q;
      while (e < s.size()) {
        uint8_t c = (uint8_t)s[e];
        bool ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
                  pdfcIsDig(c) || c == '_';
        if (!ok) break;
        e++;
      }
      return s.substr(q, e - q);
    }
    return std::string();
  };
  {
    bool found = false;
    size_t objNum = 0;
    size_t p = 0;
    while ((p = pdfcFindOutside(raw, "/Encrypt", p, regs)) !=
           std::string::npos) {
      size_t q = p + 8;
      while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
      size_t d = q;
      while (q < raw.size() && pdfcIsDig((uint8_t)raw[q])) q++;
      if (q > d) {
        size_t r = q;
        while (r < raw.size() && pdfcIsWs((uint8_t)raw[r])) r++;
        size_t d2 = r;
        while (r < raw.size() && pdfcIsDig((uint8_t)raw[r])) r++;
        if (r > d2) {
          size_t r2 = r;
          while (r2 < raw.size() && pdfcIsWs((uint8_t)raw[r2])) r2++;
          if (r2 < raw.size() && raw[r2] == 'R') {
            found = true;
            long long on = pdfcAtollRange(raw, d, q - d);
            objNum = on < 0 ? 0 : (size_t)on;
          }
        }
      }
      p += 8;
    }
    if (found) {
      std::string head = std::to_string(objNum) + " 0 obj";
      size_t hp = 0, lastH = std::string::npos;
      while ((hp = pdfcFindOutside(raw, head, hp, regs)) !=
             std::string::npos) {
        lastH = hp;
        hp += head.size();
      }
      if (lastH != std::string::npos)
        encDict = pdfcDictAt(raw, lastH + head.size());
    } else {
      /* lot 382: MSVC C4456, an inner 'p' would shadow the scan index
         of the indirect-reference loop above; this second pass hunts
         the INLINE /Encrypt dictionary, its cursor is 'ip' */
      size_t ip = 0, lastP = std::string::npos;
      while ((ip = pdfcFindOutside(raw, "/Encrypt", ip, regs)) !=
             std::string::npos) {
        size_t q = ip + 8;
        while (q < raw.size() && pdfcIsWs((uint8_t)raw[q])) q++;
        if (q < raw.size() && raw[q] == '<') lastP = ip;
        ip += 8;
      }
      if (lastP != std::string::npos)
        encDict = pdfcDictAt(raw, lastP + 8);
    }
  }
  if (encDict.empty()) return false;
  std::string stmF = nameOf(encDict, "/StmF");
  if (stmF.empty()) stmF = "StdCF";
  if (stmF == "Identity" || stmF == "None") return true;
  std::string cfDict = pdfcDictAfterKey(encDict, "/CF");
  if (cfDict.empty()) return false;
  std::string entry = pdfcDictAfterKey(cfDict, "/" + stmF);
  if (entry.empty()) return false;
  std::string cfm = nameOf(entry, "/CFM");
  return cfm == "None" || cfm == "Identity";
}

void pdfcDecryptPdfWalk(int scheme, int lengthBytes, int encryptMetadata,
                        const uint8_t *fk, size_t fkLen,
                        const std::string &raw, std::string &out,
                        bool &allClear) {
  std::vector<PdfcRep> reps;
  allClear = true;
  /* lot 469: one table of the GHASH for the whole pass, the key never
     changes inside a file */
  GhashCache gcmTable;
  /* lot 389: the copy starts empty ( the walk only appends ) and its
     capacity is taken once, not grown by the growth policy on every
     segment of a 5000 stream file */
  out.clear();
  out.reserve(raw.size() + 128);
  /* lot 372: the stream regions first, every structural scan skips
     them ( a binary stream can spell '/ObjStm' or '/Encrypt' by
     chance ) */
  std::vector<std::pair<size_t, size_t>> regs;
  pdfcStreamRegions(raw, regs);
  /* lot 409: the objects the /ObjStm streams carry, their number, the
     number of the stream that holds each one and its index in it. A
     classic table cannot point at them, the fresh table of such a file
     is an xref STREAM with type 2 rows ( see pdfcAppendFreshXrefStream ).
     lot 368 vetoed the pass on the FIRST /ObjStm it met; the guard is
     gone, and what the walk cannot read is what vetoes now ( an unknown
     filter, a pair table that does not parse, an object stream nobody
     collected: see the test after the loop ). */
  std::map<long long, std::pair<long long, long long>> comp;
  bool streamsArePlain = pdfcStreamsPlain(raw, regs);
  /* lot 391: one plaintext buffer for the whole walk, its room reused by
     every stream and its bytes wiped after each one: the old declaration
     allocated ( and freed, UNSSCRUBBED ) a fresh vector per stream, on
     top of the buffer pdfcDecryptStream allocates for itself */
  std::vector<uint8_t> content;
  size_t pos = 0;
  while (true) {
    size_t k = raw.find("stream", pos);
    if (k == std::string::npos) {
      pdfcBlankEncryptInto(raw, pos, raw.size(), out);
      break;
    }
    if (!pdfcOpensStream(raw, k)) {
      pdfcBlankEncryptInto(raw, pos, k + 6, out);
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
    size_t ws = pdfcObjectStart(raw, k);
    /* lot 404: the header is read IN PLACE ( the /Length scan and the
       /Type /Metadata test ), the substr of the window is gone */
    PdfcLen lm = pdfcLastDirectLengthIn(raw, ws, k, raw.size() - a);
    /* lot 407: an INDIRECT /Length ( '/Length 12 0 R' ) is legal. The walk
       used to veto the whole file on it. The value is resolved here ( the
       object it names ), and the reference token is rewritten as a direct
       number of the SAME width after the decryption, so no offset moves. */
    bool indirectLen = false;
    size_t refStart = 0;
    size_t refEnd = 0;
    if (!lm.found) {
      long long rn = 0, rg = 0;
      if (pdfcIndirectRefIn(raw, ws, k, &refStart, &refEnd, &rn, &rg)) {
        size_t v = 0;
        if (pdfcIndirectLengthValue(raw, rn, rg, &v) && v <= raw.size() - a) {
          lm.found = true;
          lm.value = v;
          lm.digits = 0;
          indirectLen = true;
        }
      }
    }
    bool isMeta = !encryptMetadata && pdfcHeaderIsMetadata(raw, ws, k);
    size_t contentEnd = 0;
    bool lenUsable = false;
    if (lm.found && hadEol) {
      lenUsable = true;
      size_t cand = a + lm.value;
      if (cand <= raw.size() && pdfcAtEndstream(raw, cand)) {
        contentEnd = cand;
      } else {
        size_t w = raw.find("endstream", a);
        if (w == std::string::npos) {
          /* lot 389: the rest of the file still holds this stream's
             CIPHERTEXT; copying it and answering a clear pass handed
             the reader a file full of garbage */
          allClear = false;
          pdfcBlankEncryptInto(raw, pos, raw.size(), out);
          pos = raw.size();
          break;
        }
        contentEnd = w;
      }
    } else if (!lm.found && hadEol) {
      size_t w = raw.find("endstream", a);
      if (w == std::string::npos) {
        allClear = false;
        pdfcBlankEncryptInto(raw, pos, raw.size(), out);
        pos = raw.size();
        break;
      }
      contentEnd = w;
      allClear = false;
    } else {
      /* a fake 'stream' inside a plain string: not a keyword */
      pdfcBlankEncryptInto(raw, pos, k + 6, out);
      pos = k + 6;
      continue;
    }
    if (isMeta) {
      pdfcBlankEncryptInto(raw, pos, contentEnd, out);
      pos = contentEnd;
      continue;
    }
    size_t clen = contentEnd - a;
    /* lot 368: a /CFM /None ( or /StmF /Identity ) routes the streams
       through a PLAIN crypt filter: like an empty stream, copied
       verbatim, never a veto */
    if (streamsArePlain || clen == 0 ||
        (pdfcSchemeAes(scheme) && clen < 32) ||
        (pdfcSchemeGcm(scheme) && clen < 28)) {
      /* an empty stream ( or too short for an AES one ) is plain:
         copied verbatim, it never vetoes the whole file */
      pdfcBlankEncryptInto(raw, pos, contentEnd, out);
      pos = contentEnd;
      continue;
    }
    std::string header = raw.substr(pos, a - pos);
    long long obj, gen;
    pdfcObjRefOf(raw, k, &obj, &gen);
    size_t end = contentEnd;
    int ok = pdfcDecryptAuto(scheme, lengthBytes, fk, fkLen, obj, gen,
                             (const uint8_t *)raw.data() + a, clen, content,
                             &gcmTable);
    /* lot 368: some producers count the EOL before endstream in the
       /Length: when the decryption refuses, retry without the one or
       two trailing EOL bytes */
    if (!ok && lenUsable) {
      for (int trim = 1; trim <= 2; trim++) {
        size_t ce = contentEnd - (size_t)trim;
        if (ce <= a) break;
        uint8_t cu = (uint8_t)raw[ce];
        if (cu != 10 && cu != 13) break;
        if (pdfcDecryptAuto(scheme, lengthBytes, fk, fkLen, obj, gen,
                            (const uint8_t *)raw.data() + a, ce - a, content,
                            &gcmTable)) {
          ok = 1;
          end = ce;
          break;
        }
      }
    }
    clen = end - a;
    if (ok) {
      /* lot 409: the objects of an /ObjStm, so the fresh table can point
         at them with type 2 rows. No window copy for the common stream:
         the name test runs on the raw bytes, the substring is built
         only when the header window can hold an object stream */
      const size_t hit = raw.find("/ObjStm", ws);
      if (hit < k) {
        const std::string window = raw.substr(ws, k - ws);
        if (pdfcHeaderIsObjStm(window) &&
            !pdfcCollectObjStm(window, obj, (const uint8_t *)content.data(),
                               content.size(), comp))
          allClear = false;
      }
    }
    if (ok && lenUsable) {
      std::string newLen = std::to_string(content.size());
      /* lot 372: rewrite the LAST direct /Length of the header, the
         same entry the value was computed from ( the first one of
         the window may be a decoy ).
         lot 380: the separator of the ORIGINAL token is kept as it
         lies and the digits keep their exact width ( '/Length  976'
         for '/Length 1008' ), so the token never changes length and
         the delta of the segment stays the delta of the content. The
         old line assumed one space and a shorter value: the token
         grew or shrank by the difference and every offset after it
         pointed one or two bytes off. */
      long long headerDelta = 0;
      int ldigits = 0;
      size_t hp = pdfcLastDirectLengthPos(header, &ldigits);
      if (hp == std::string::npos && indirectLen && refEnd > refStart &&
          refEnd <= pos + header.size() && refStart >= pos) {
        /* lot 407: the reference becomes a DIRECT number padded with
           spaces to the exact width of the token ( '12 0 R' -> '64    ' ),
           so the header keeps its size and the offsets after it stay what
           the content moved. A value with more digits than the token had
           room for cannot be written without moving everything: the pass
           vetoes itself, all or nothing. */
        const size_t room = refEnd - refStart;
        if (newLen.size() <= room) {
          std::string repl = newLen;
          repl.append(room - repl.size(), ' ');
          header.replace(refStart - pos, room, repl);
        } else {
          allClear = false;
        }
      }
      if (hp != std::string::npos) {
        size_t q = hp + 7;
        while (q < header.size() && pdfcIsWs((uint8_t)header[q])) q++;
        size_t de = q;
        while (q < header.size() && pdfcIsDig((uint8_t)header[q])) q++;
        if (q > de) {
          size_t digits = q - de;
          std::string repl = header.substr(hp, de - hp);
          if (newLen.size() < digits) repl.append(digits - newLen.size(), ' ');
          repl += newLen;
          headerDelta = (long long)repl.size() - (long long)(q - hp);
          header.replace(hp, q - hp, repl);
        }
      }
      PdfcRep r;
      r.a = a;
      r.end = end;
      r.delta = (long long)content.size() - (long long)clen + headerDelta;
      reps.push_back(r);
      pdfcBlankEncryptInto(header, 0, header.size(), out);
      /* lot 389: an empty decrypted stream has a null data() and
         append( nullptr, 0 ) is undefined behaviour */
      if (!content.empty())
        out.append((const char *)content.data(), content.size());
    } else {
      if (lenUsable) allClear = false;
      pdfcBlankEncryptInto(raw, pos, contentEnd, out);
    }
    /* lot 391: the plaintext of this stream leaves the buffer before the
       next one takes its room, and the room itself STAYS: the biggest
       stream of the file allocates once, not once per stream */
    if (!content.empty()) {
      pdfcZero(content.data(), content.size());
      content.clear();
    }
    pos = end;
  }
  if (!allClear) {
    out.assign(raw);
    ghashCacheClear(gcmTable);
    return;
  }
  /* lot 409: an /ObjStm the walk did not read ( a plain crypt filter, a
     filter that is not Flate, a header that does not parse ) would get a
     FREE row from the fresh table and be deleted from the copy: the
     whole pass vetoes instead, like lot 368 did */
  if (comp.empty() && pdfcFindOutside(raw, "/ObjStm", 0, regs) !=
                           std::string::npos) {
    allClear = false;
    out.assign(raw);
    ghashCacheClear(gcmTable);
    return;
  }
  /* lot 389: the criterion is 'an object moved', not 'the deltas do not
     cancel'. A copy whose streams shrank by 16 bytes and whose /Length
     token grew by a byte adds no delta to the other, and the old test
     only saw a non-zero SUM: every offset past a replacement pointed
     elsewhere while the copy went out without a table, and the reader
     resolved the objects at the ciphertext offsets. */
  bool moved = false;
  for (const auto &r : reps)
    if (r.delta != 0) moved = true;
  /* lot 372: an absurd /Size vetoes the pass ( the fresh xref would
     eat 20 bytes per entry ), the original bytes come back and the
     reader retries with the password */
  if (moved) {
    /* lot 409: a file whose objects are compressed needs the type 2 rows
       of an xref stream, the classic table would delete them */
    const bool tableOk =
        comp.empty() ? pdfcAppendFreshXref(raw, out, reps, regs)
                     : pdfcAppendFreshXrefStream(raw, out, reps, regs, comp);
    if (!tableOk) {
      allClear = false;
      out.assign(raw);
      ghashCacheClear(gcmTable);
      return;
    }
  }
}

