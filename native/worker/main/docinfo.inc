// Fragment of native/worker/main.cpp: document trust scanning, JSON text escaping, and crypt helpers.
//
// Textually included inside the anonymous namespace; not a standalone translation unit.
// Keep the original statement order when editing this fragment.
/* Lot 603: the trust scan of the document ( docinfo ), the honest C++
   twin of the Dart scan of pdf_docinfo ( doc_info.dart, pdf_skeleton.dart
   and the /Encrypt report of pdf_crypt.dart ): the window of the file (
   its head plus its tail ), the skeleton of the window ( the structural
   text without the content of the streams, the object streams ride
   inflated ), the Info dictionary fields, the markers of the dangerous
   entries and, for an encrypted file, the crypt report through the
   proven primitives of pdf_crypt ( pdfc_check_password with the empty
   password, pdfc_decrypt_perms for the effective /P ). The Dart domain
   reads latin1: every byte of the file walks as one code unit, the
   helpers below keep that spelling ( raw carries the bytes, At() reads
   one as 0...255 ). The regexes of the Dart domain are ECMAScript
   regexes: their \s walks the eight latin1 whitespace codes ( the PDF
   six plus 0x0B, 0x85 and 0xA0 ) while the PDF grammar walks its six
   delimiters alone, the two sets never mix. The helpers stay portable:
   the standalone self-test pins their parity on every platform, and the
   answer keeps the exact key order of the pool shard so the domain
   parse of the facade never sees a moved key. */
// Lot 601: the page text escapes for the JSON answer. The control
// characters walk as their JSON escapes so the selection layer reads
// the character it walks, the quotes and backslashes ride escaped,
// every other byte keeps its UTF-8 shape.
std::string JsonEscapeText(const std::string& value) {
  std::string escaped;
  char unit[8];
  for (char c : value) {
    if (c == '"' || c == '\\') {
      escaped += '\\';
      escaped += c;
    } else if (static_cast<unsigned char>(c) < 0x20) {
      std::snprintf(unit, sizeof(unit), "\\u%04x",
                    static_cast<unsigned>(static_cast<unsigned char>(c)));
      escaped += unit;
    } else {
      escaped += c;
    }
  }
  return escaped;
}

const size_t kScanHeadBytes = 8u * 1024u * 1024u;
const size_t kScanTailBytes = 64u * 1024u;
// The object streams of a hostile file may inflate without end: the
// Dart decoder is unbounded, the native walk refuses past this cap and
// the raw text of the stream answers instead ( the walk never dies ).
const size_t kObjStmInflateCap = 64u * 1024u * 1024u;

unsigned char At(const std::string& s, size_t i) {
  return static_cast<unsigned char>(s[i]);
}

// The PDF whitespace of the keyword grammar ( the _isWs of the domain ).
bool PdfIsSpace(unsigned char c) {
  return c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;
}

// The ECMAScript \s over the latin1 text of a PDF: the PDF six plus
// 0x0B, 0x85 and 0xA0 ( the Dart RegExp of the domain reads these ).
bool PdfIsRegexSpace(unsigned char c) {
  return c == 9 || c == 10 || c == 11 || c == 12 || c == 13 || c == 32 ||
         c == 0x85 || c == 0xA0;
}

bool PdfIsDigit(unsigned char c) { return c >= 48 && c <= 57; }

// The PDF delimiters ( the _isDelim of the domain ).
bool PdfIsDelim(unsigned char c) {
  return PdfIsSpace(c) || c == 40 || c == 41 || c == 60 || c == 62 ||
         c == 91 || c == 93 || c == 47 || c == 37;
}

int PdfHexDigit(unsigned char c) {
  if (c >= 48 && c <= 57) return c - 48;
  if (c >= 65 && c <= 70) return c - 55;
  if (c >= 97 && c <= 102) return c - 87;
  return -1;
}

// The value of one hex pair of the Dart int.tryParse( radix: 16 ): a
// pair of hex digits, or a leading '+' with a single digit behind. A
// '-' pair crashes the Dart scan later ( the pool answers an error
// job ); the native walk refuses it here, the scan stays fail-closed.
int PdfHexPair(unsigned char a, unsigned char b) {
  const int hb = PdfHexDigit(b);
  if (a == 43 && hb >= 0) return hb;
  const int ha = PdfHexDigit(a);
  if (ha < 0 || hb < 0) return -1;
  return ha * 16 + hb;
}

// int.tryParse of a decimal token: a sign then digits, nothing else,
// and the answer must fit the 64-bit range of a Dart int.
bool PdfTryParseInt64(const std::string& token, long long* out) {
  if (token.empty()) return false;
  size_t i = 0;
  bool negative = false;
  if (token[0] == 43 || token[0] == 45) {
    negative = token[0] == 45;
    ++i;
  }
  if (i >= token.size()) return false;
  unsigned long long value = 0;
  for (; i < token.size(); ++i) {
    if (!PdfIsDigit(static_cast<unsigned char>(token[i]))) return false;
    if (value > 0x0FFFFFFFFFFFFFFFull) return false;
    value = value * 10u +
            static_cast<unsigned long long>(token[i] - 48);
  }
  const unsigned long long bound =
      negative ? 0x8000000000000000ull : 0x7FFFFFFFFFFFFFFFull;
  if (value > bound) return false;
  *out = negative ? -static_cast<long long>(value)
                  : static_cast<long long>(value);
  return true;
}

// double.tryParse of a token the grammar built as sign, digits, a dot
// and digits ( the parser never reaches an exponent character ).
bool PdfTryParseDouble(const std::string& token, double* out) {
  if (token.empty()) return false;
  size_t i = 0;
  if (token[0] == 43 || token[0] == 45) ++i;
  bool digits = false;
  for (; i < token.size(); ++i) {
    if (PdfIsDigit(static_cast<unsigned char>(token[i]))) {
      digits = true;
    } else if (token[i] == 46) {
      ++i;
      for (; i < token.size(); ++i) {
        if (!PdfIsDigit(static_cast<unsigned char>(token[i]))) return false;
        digits = true;
      }
      break;
    } else {
      return false;
    }
  }
  if (!digits) return false;
  *out = std::strtod(token.c_str(), nullptr);
  return true;
}

/* The bytes of one literal PDF string ( the shared walk of the Info
   fields and the dictionary parser ): the balanced parentheses, the
   backslash escapes, the octal codes and the line continuations,
   exactly the two Dart copies. */
void AppendLiteralStringBytes(const std::string& raw, size_t i,
                              std::vector<unsigned char>* out) {
  ++i;  // the opening parenthesis
  int depth = 1;
  const size_t n = raw.size();
  while (i < n && depth > 0) {
    const unsigned char c = At(raw, i);
    if (c == 92) {
      if (i + 1 >= n) break;
      const unsigned char e = At(raw, i + 1);
      if (e >= 48 && e <= 55) {
        unsigned int code = e - 48;
        size_t k = i + 2;
        int digits = 1;
        while (k < n && digits < 3) {
          const unsigned char d = At(raw, k);
          if (d < 48 || d > 55) break;
          code = code * 8 + (d - 48);
          ++k;
          ++digits;
        }
        out->push_back(static_cast<unsigned char>(code & 0xFF));
        i = k;
        continue;
      }
      switch (e) {
        case 110:
          out->push_back(10);
          break;
        case 114:
          out->push_back(13);
          break;
        case 116:
          out->push_back(9);
          break;
        case 98:
          out->push_back(8);
          break;
        case 102:
          out->push_back(12);
          break;
        default:
          if (e == 10 || e == 13) {
            i += 2;
            if (i < n && At(raw, i) == 10 && e == 13) ++i;
            continue;
          }
          out->push_back(e);
      }
      i += 2;
      continue;
    }
    if (c == 40) {
      ++depth;
    } else if (c == 41) {
      --depth;
      if (depth == 0) {
        ++i;
        break;
      }
    }
    out->push_back(c);
    ++i;
  }
}

/* The WinAnsi glyphs of the C1 slot ( 0x80-0x9F ): the sanitizer maps
   the slot to its glyph, the unmapped codes stay controls and drop. */
unsigned int C1GlyphOf(unsigned int c) {
  switch (c) {
    case 0x80: return 0x20AC; case 0x82: return 0x201A; case 0x83: return 0x0192;
    case 0x84: return 0x201E; case 0x85: return 0x2026; case 0x86: return 0x2020;
    case 0x87: return 0x2021; case 0x88: return 0x02C6; case 0x89: return 0x2030;
    case 0x8A: return 0x0160; case 0x8B: return 0x2039; case 0x8C: return 0x0152;
    case 0x8E: return 0x017D; case 0x91: return 0x2018; case 0x92: return 0x2019;
    case 0x93: return 0x201C; case 0x94: return 0x201D; case 0x95: return 0x2022;
    case 0x96: return 0x2013; case 0x97: return 0x2014; case 0x98: return 0x02DC;
    case 0x99: return 0x2122; case 0x9A: return 0x0161; case 0x9B: return 0x203A;
    case 0x9C: return 0x0153; case 0x9E: return 0x017E; case 0x9F: return 0x0178;
    default: return 0;
  }
}

// One code point reads printable ( the _printableUnit of the domain on
// code points: a valid pair of the UTF-16 walk arrives combined, the
// astral plane stays ).
bool PrintableCode(unsigned int c) {
  if (c == 9 || c == 10 || c == 13) return true;
  if (c >= 0x20 && c < 0x7F) return true;
  if (c >= 0xA0 && c <= 0xFFFD) return true;
  if (c >= 0x10000) return true;
  return false;
}

// The sanitizer of the domain: the controls and the lone surrogates
// drop, the C1 slot rides its WinAnsi glyphs, the rest stays.
std::vector<unsigned int> SanitizeCodes(
    const std::vector<unsigned int>& codes) {
  bool clean = true;
  for (const unsigned int c : codes) {
    if ((c >= 0xD800 && c <= 0xDFFF) || !PrintableCode(c)) {
      clean = false;
      break;
    }
  }
  if (clean) return codes;
  std::vector<unsigned int> out;
  for (const unsigned int c : codes) {
    if ((c >= 0xD800 && c <= 0xDFFF) || !PrintableCode(c)) {
      const unsigned int glyph = C1GlyphOf(c);
      if (glyph != 0) out.push_back(glyph);
      continue;
    }
    out.push_back(c);
  }
  return out;
}

// The UTF-16 units of [bytes] from [start] as code points: a valid
// surrogate pair combines, a lone unit stays ( the sanitizer drops
// it later, exactly like the Dart walk ).
std::vector<unsigned int> Utf16ToCodes(const std::vector<unsigned char>& b,
                                      size_t start, bool big) {
  std::vector<unsigned int> codes;
  for (size_t k = start; k + 1 < b.size(); k += 2) {
    const unsigned int u =
        big ? b[k] * 256u + b[k + 1] : b[k + 1] * 256u + b[k];
    if (u >= 0xD800 && u <= 0xDBFF && k + 3 < b.size()) {
      const unsigned int lo = big ? b[k + 2] * 256u + b[k + 3]
                                  : b[k + 3] * 256u + b[k + 2];
      if (lo >= 0xDC00 && lo <= 0xDFFF) {
        codes.push_back(0x10000u + ((u - 0xD800u) << 10) + (lo - 0xDC00u));
        k += 2;
        continue;
      }
    }
    codes.push_back(u);
  }
  return codes;
}

// The latin plausibility of the domain ( the high zero bytes of two of
// three units, every unit printable, the pairs whole ).
bool Utf16Plausible(const std::vector<unsigned char>& b, bool big) {
  if (b.size() < 4 || b.size() % 2 != 0) return false;
  const size_t pairs = b.size() / 2;
  size_t zeros_high = 0;
  for (size_t k = 0; k + 1 < b.size(); k += 2) {
    const unsigned int hi = big ? b[k] : b[k + 1];
    if (hi == 0) ++zeros_high;
  }
  if (zeros_high * 3 < pairs * 2) return false;
  for (size_t k = 0; k + 1 < b.size(); k += 2) {
    const unsigned int u =
        big ? b[k] * 256u + b[k + 1] : b[k + 1] * 256u + b[k];
    if (u == 0) return false;
    if (u < 0x20 && u != 9 && u != 10 && u != 13) return false;
    if (u >= 0x7F && u <= 0x9F) return false;
    if (u == 0xFFFE || u == 0xFFFF) return false;
    if (u >= 0xD800 && u <= 0xDFFF) {
      if (u >= 0xDC00) return false;
      if (k + 3 >= b.size()) return false;
      const unsigned int lo = big ? b[k + 2] * 256u + b[k + 3]
                                  : b[k + 3] * 256u + b[k + 2];
      if (lo < 0xDC00 || lo > 0xDFFF) return false;
      k += 2;
    }
  }
  return true;
}

// The known script ranges of the non latin texts.
bool InScriptRange(unsigned int u) {
  return (u >= 0x0370 && u <= 0x03FF) || (u >= 0x0400 && u <= 0x04FF) ||
         (u >= 0x0590 && u <= 0x05FF) || (u >= 0x0600 && u <= 0x06FF) ||
         (u >= 0x0900 && u <= 0x097F) || (u >= 0x0980 && u <= 0x09FF) ||
         (u >= 0x0E00 && u <= 0x0E7F) || (u >= 0x1000 && u <= 0x109F) ||
         (u >= 0x3040 && u <= 0x30FF) || (u >= 0x4E00 && u <= 0x9FFF) ||
         (u >= 0xAC00 && u <= 0xD7AF);
}

// The script plausibility of the domain ( every unit of a known range,
// the ideograph streams ride high bytes ).
bool Utf16ScriptPlausible(const std::vector<unsigned char>& b, bool big) {
  if (b.size() < 4 || b.size() % 2 != 0) return false;
  bool ideographs = false;
  for (size_t k = 0; k + 1 < b.size(); k += 2) {
    const unsigned int u =
        big ? b[k] * 256u + b[k + 1] : b[k + 1] * 256u + b[k];
    if (u == 0) return false;
    if (u < 0x20 && u != 9 && u != 10 && u != 13) return false;
    if (!InScriptRange(u)) return false;
    if (u >= 0x4E00 && u <= 0x9FFF) ideographs = true;
  }
  if (!ideographs) return true;
  for (const unsigned char byte : b) {
    if (byte >= 0x80) return true;
  }
  return false;
}

// The strict UTF-8 pass of the domain ( utf8.decode without
// allowMalformed ): the overlong forms, the surrogate codes and the
// codes past the plane refuse, the latin1 floor answers below.
bool StrictUtf8ToCodes(const std::vector<unsigned char>& b,
                       std::vector<unsigned int>* codes) {
  size_t i = 0;
  while (i < b.size()) {
    const unsigned char c0 = b[i];
    if (c0 < 0x80) {
      codes->push_back(c0);
      ++i;
      continue;
    }
    if ((c0 & 0xE0) == 0xC0 && i + 1 < b.size()) {
      const unsigned char c1 = b[i + 1];
      if ((c1 & 0xC0) != 0x80) return false;
      const unsigned int cp = ((c0 & 0x1Fu) << 6) | (c1 & 0x3Fu);
      if (cp < 0x80) return false;
      codes->push_back(cp);
      i += 2;
      continue;
    }
    if ((c0 & 0xF0) == 0xE0 && i + 2 < b.size()) {
      const unsigned char c1 = b[i + 1];
      const unsigned char c2 = b[i + 2];
      if ((c1 & 0xC0) != 0x80 || (c2 & 0xC0) != 0x80) return false;
      const unsigned int cp =
          ((c0 & 0x0Fu) << 12) | ((c1 & 0x3Fu) << 6) | (c2 & 0x3Fu);
      if (cp < 0x800) return false;
      if (cp >= 0xD800 && cp <= 0xDFFF) return false;
      codes->push_back(cp);
      i += 3;
      continue;
    }
    if ((c0 & 0xF8) == 0xF0 && i + 3 < b.size()) {
      const unsigned char c1 = b[i + 1];
      const unsigned char c2 = b[i + 2];
      const unsigned char c3 = b[i + 3];
      if ((c1 & 0xC0) != 0x80 || (c2 & 0xC0) != 0x80 ||
          (c3 & 0xC0) != 0x80) {
        return false;
      }
      const unsigned int cp = ((c0 & 0x07u) << 18) |
                              ((c1 & 0x3Fu) << 12) | ((c2 & 0x3Fu) << 6) |
                              (c3 & 0x3Fu);
      if (cp < 0x10000 || cp > 0x10FFFF) return false;
      codes->push_back(cp);
      i += 4;
      continue;
    }
    return false;
  }
  return true;
}

std::string CodesToUtf8(const std::vector<unsigned int>& codes) {
  std::string out;
  for (const unsigned int c : codes) {
    if (c < 0x80) {
      out.push_back(static_cast<char>(c));
    } else if (c < 0x800) {
      out.push_back(static_cast<char>(0xC0 | (c >> 6)));
      out.push_back(static_cast<char>(0x80 | (c & 0x3F)));
    } else if (c < 0x10000) {
      out.push_back(static_cast<char>(0xE0 | (c >> 12)));
      out.push_back(static_cast<char>(0x80 | ((c >> 6) & 0x3F)));
      out.push_back(static_cast<char>(0x80 | (c & 0x3F)));
    } else {
      out.push_back(static_cast<char>(0xF0 | (c >> 18)));
      out.push_back(static_cast<char>(0x80 | ((c >> 12) & 0x3F)));
      out.push_back(static_cast<char>(0x80 | ((c >> 6) & 0x3F)));
      out.push_back(static_cast<char>(0x80 | (c & 0x3F)));
    }
  }
  return out;
}

/* The shared decoder of the raw bytes of one PDF text string ( lot 219
   of the domain ): the byte order marks, the plausibility passes of
   the unmarked UTF-16, the strict UTF-8 and the latin1 floor, every
   path sanitized. */
std::string DecodePdfTextBytes(const std::vector<unsigned char>& bytes) {
  if (bytes.empty()) return std::string();
  if (bytes.size() >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 2, true)));
  }
  if (bytes.size() >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 2, false)));
  }
  if (Utf16Plausible(bytes, true)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, true)));
  }
  if (Utf16Plausible(bytes, false)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, false)));
  }
  if (Utf16ScriptPlausible(bytes, true)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, true)));
  }
  if (Utf16ScriptPlausible(bytes, false)) {
    return CodesToUtf8(SanitizeCodes(Utf16ToCodes(bytes, 0, false)));
  }
  std::vector<unsigned int> codes;
  if (StrictUtf8ToCodes(bytes, &codes)) {
    return CodesToUtf8(SanitizeCodes(codes));
  }
  codes.clear();
  for (const unsigned char b : bytes) codes.push_back(b);
  return CodesToUtf8(SanitizeCodes(codes));
}

/* One field of the Info dictionary: the LAST /name of the raw text
   wins ( the saves stack their dictionaries at the end of the file ),
   its literal or hexadecimal bytes walk the shared decoder. */
std::string InfoFieldText(const std::string& raw, const std::string& name) {
  const std::string marker = "/" + name;
  size_t value_at = std::string::npos;
  size_t scan = 0;
  for (;;) {
    const size_t hit = raw.find(marker, scan);
    if (hit == std::string::npos) break;
    size_t i = hit + marker.size();
    while (i < raw.size() && PdfIsRegexSpace(At(raw, i))) ++i;
    value_at = i;
    scan = hit + 1;
  }
  if (value_at == std::string::npos || value_at >= raw.size()) {
    return std::string();
  }
  if (At(raw, value_at) == 40) {
    std::vector<unsigned char> bytes;
    AppendLiteralStringBytes(raw, value_at, &bytes);
    return DecodePdfTextBytes(bytes);
  }
  if (At(raw, value_at) == 60) {
    const size_t e = raw.find('>', value_at);
    if (e == std::string::npos) return std::string();
    std::string hex;
    for (size_t k = value_at + 1; k < e; ++k) {
      if (!PdfIsRegexSpace(At(raw, k))) hex.push_back(raw[k]);
    }
    if (hex.empty() || hex.size() % 2 == 1) return std::string();
    std::vector<unsigned char> bytes;
    for (size_t k = 0; k + 1 < hex.size(); k += 2) {
      const int value =
          PdfHexPair(static_cast<unsigned char>(hex[k]),
                     static_cast<unsigned char>(hex[k + 1]));
      if (value < 0) return std::string();
      bytes.push_back(static_cast<unsigned char>(value));
    }
    return DecodePdfTextBytes(bytes);
  }
  return std::string();
}

/* The open actions of the skeleton ( lot 221 of the domain ): every
   /OpenAction must resolve to a plain destination, one unresolved or
   foreign value keeps the warning. The answer is true only when at
   least one marker rides and every one of them navigates. */
bool RefIsDestination(const std::string& raw, const std::string& n,
                      const std::string& g) {
  const std::string header = n + " " + g + " obj";
  size_t i = raw.find(header);
  while (i != std::string::npos) {
    if (i == 0 || !PdfIsDigit(At(raw, i - 1))) {
      const size_t after = i + header.size();
      size_t end = raw.find("endobj", after);
      if (end == std::string::npos || end > after + 512) {
        end = raw.size() < after + 512 ? raw.size() : after + 512;
      }
      const std::string win = raw.substr(after, end - after);
      return win.find("/GoTo") != std::string::npos ||
             win.find('[') != std::string::npos;
    }
    i = raw.find(header, i + 1);
  }
  return false;
}

bool IsDestinationValue(const std::string& raw, size_t start) {
  size_t i = start;
  while (i < raw.size() && PdfIsSpace(At(raw, i))) ++i;
  if (i >= raw.size()) return false;
  const unsigned char c = At(raw, i);
  if (c == 91) return true;
  if (c == 60) {
    size_t end = raw.find(">>", i);
    if (end == std::string::npos || end > i + 512) {
      end = raw.size() < i + 512 ? raw.size() : i + 512;
    } else {
      end += 2;
    }
    return raw.substr(i, end - i).find("/GoTo") != std::string::npos;
  }
  // The reference grammar N G R ( the ECMAScript \s of the Dart regex ).
  size_t q = i;
  while (q < raw.size() && PdfIsDigit(At(raw, q))) ++q;
  if (q == i) return false;
  size_t w = q;
  while (w < raw.size() && PdfIsRegexSpace(At(raw, w))) ++w;
  if (w == q) return false;
  const size_t gs = w;
  while (w < raw.size() && PdfIsDigit(At(raw, w))) ++w;
  if (w == gs) return false;
  size_t r = w;
  while (r < raw.size() && PdfIsRegexSpace(At(raw, r))) ++r;
  if (r == w || r >= raw.size() || At(raw, r) != 82) return false;
  return RefIsDestination(raw, raw.substr(i, q - i), raw.substr(gs, w - gs));
}

bool OpenActionsAreDestinations(const std::string& raw) {
  const std::string marker = "/OpenAction";
  bool seen = false;
  size_t i = raw.find(marker);
  while (i != std::string::npos) {
    seen = true;
    if (!IsDestinationValue(raw, i + marker.size())) return false;
    i = raw.find(marker, i + 1);
  }
  return seen;
}

/* The skeleton of the scan window ( lot 217 R2 of the domain ): every
   stream content dies at its declared boundary, the object streams
   ride inflated, everything else stays as it lies. */
bool SkeletonOpensStream(const std::string& raw, size_t k) {
  if (k == 0) return true;
  const unsigned char c = At(raw, k - 1);
  return PdfIsSpace(c) || c == 62;
}

size_t SkeletonObjectStart(const std::string& raw, size_t k) {
  size_t obj_k = std::string::npos;
  if (raw.size() >= 3) {
    const size_t top = k < raw.size() - 3 ? k : raw.size() - 3;
    for (size_t p = top + 1; p-- > 0;) {
      if (raw.compare(p, 3, "obj") == 0) {
        obj_k = p;
        break;
      }
    }
  }
  if (obj_k != std::string::npos && k - obj_k < 4096) return obj_k + 3;
  return k > 2048 ? k - 2048 : 0;
}

// 0 none, 1 direct ( *length ), 2 an indirect reference vetoes.
int SkeletonDeclaredLength(const std::string& w, long long* length) {
  bool found = false;
  size_t scan = 0;
  for (;;) {
    const size_t hit = w.find("/Length", scan);
    if (hit == std::string::npos) break;
    size_t i = hit + 7;
    size_t q = i;
    while (q < w.size() && PdfIsRegexSpace(At(w, q))) ++q;
    if (q == i || q >= w.size() || !PdfIsDigit(At(w, q))) {
      scan = hit + 1;
      continue;
    }
    const size_t ds = q;
    while (q < w.size() && PdfIsDigit(At(w, q))) ++q;
    // The optional reference group vetoes the walk, any match.
    size_t r = q;
    while (r < w.size() && PdfIsRegexSpace(At(w, r))) ++r;
    if (r > q && r < w.size() && PdfIsDigit(At(w, r))) {
      size_t r2 = r;
      while (r2 < w.size() && PdfIsDigit(At(w, r2))) ++r2;
      size_t r3 = r2;
      while (r3 < w.size() && PdfIsRegexSpace(At(w, r3))) ++r3;
      if (r3 < w.size() && At(w, r3) == 82) return 2;
    }
    if (!PdfTryParseInt64(w.substr(ds, q - ds), length)) return 2;
    found = true;
    scan = q;
  }
  return found ? 1 : 0;
}

std::string PdfSkeletonOf(const std::string& raw) {
  std::string out;
  size_t pos = 0;
  for (;;) {
    const size_t k = raw.find("stream", pos);
    if (k == std::string::npos) {
      out.append(raw, pos, std::string::npos);
      break;
    }
    if (!SkeletonOpensStream(raw, k)) {
      out.append(raw, pos, k + 6 - pos);
      pos = k + 6;
      continue;
    }
    size_t a = k + 6;
    if (a < raw.size() && At(raw, a) == 13) ++a;
    if (a < raw.size() && At(raw, a) == 10) ++a;
    out.append(raw, pos, k + 6 - pos);
    const size_t window_start = SkeletonObjectStart(raw, k);
    const std::string window(raw, window_start, k - window_start);
    long long declared = 0;
    const int length_kind = SkeletonDeclaredLength(window, &declared);
    size_t content_end = 0;
    if (length_kind == 1 &&
        static_cast<unsigned long long>(a) +
                static_cast<unsigned long long>(declared) <=
            static_cast<unsigned long long>(raw.size())) {
      content_end = a + static_cast<size_t>(declared);
      pos = content_end;
    } else {
      const size_t word = raw.find("endstream", a);
      if (word == std::string::npos) {
        pos = raw.size();
        break;
      }
      content_end = word;
      pos = word + 9;
    }
    if (window.find("/ObjStm") != std::string::npos && a <= content_end) {
      uint8_t* inflated = nullptr;
      size_t inflated_len = 0;
      if (pdfc_inflate(reinterpret_cast<const uint8_t*>(raw.data() + a),
                       content_end - a, &inflated, &inflated_len,
                       kObjStmInflateCap) == 0) {
        out.append(reinterpret_cast<const char*>(inflated), inflated_len);
      } else {
        out.append(raw, a, content_end - a);
      }
      pdfc_free(inflated);
    }
  }
  return out;
}

/* The first element of the /ID array of the skeleton, the salt of the
   old algorithms ( empty when the trailer carries none ). */
std::vector<unsigned char> Id0Of(const std::string& raw) {
  size_t scan = 0;
  for (;;) {
    const size_t hit = raw.find("/ID", scan);
    if (hit == std::string::npos) return std::vector<unsigned char>();
    size_t i = hit + 3;
    while (i < raw.size() && PdfIsRegexSpace(At(raw, i))) ++i;
    if (i >= raw.size() || At(raw, i) != 91) {
      scan = hit + 1;
      continue;
    }
    ++i;
    while (i < raw.size() && PdfIsRegexSpace(At(raw, i))) ++i;
    if (i >= raw.size() || At(raw, i) != 60) {
      scan = hit + 1;
      continue;
    }
    ++i;
    const size_t cs = i;
    while (i < raw.size() &&
           (PdfHexDigit(At(raw, i)) >= 0 || PdfIsRegexSpace(At(raw, i)))) {
      ++i;
    }
    if (i == cs || i >= raw.size() || At(raw, i) != 62) {
      scan = hit + 1;
      continue;
    }
    std::string clean;
    for (size_t k = cs; k < i; ++k) {
      if (!PdfIsRegexSpace(At(raw, k))) clean.push_back(raw[k]);
    }
    if (clean.empty()) return std::vector<unsigned char>();
    if (clean.size() % 2 == 1) clean.push_back('0');
    std::vector<unsigned char> bytes;
    for (size_t k = 0; k + 1 < clean.size(); k += 2) {
      const int value =
          PdfHexPair(static_cast<unsigned char>(clean[k]),
                     static_cast<unsigned char>(clean[k + 1]));
      if (value < 0) return std::vector<unsigned char>();
      bytes.push_back(static_cast<unsigned char>(value));
    }
    return bytes;
  }
}

