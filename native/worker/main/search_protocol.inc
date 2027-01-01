// Shared native search helpers for the headless worker and the portable read adapter.
// Textually included inside the anonymous namespace; not a standalone translation unit.
/* Lot 602: the search fold of the reader domain ( text_search.dart ),
   the honest C++ twin of the Dart fold so the native channel answers
   the same hits the confined pool answers: lower case, base letters
   for the accented Latin letters, one space for every run of
   whitespace. The map keeps the original code unit index of every
   folded unit, a hit of the folded text walks back to the exact code
   units of the page. The helpers stay portable: the standalone
   self-test pins their parity on every platform. */
struct FoldedText {
  std::vector<unsigned int> text;
  std::vector<int> map;
};

// The fold map of the precomposed Latin letters ( the twin of
// _foldAccents of the domain ): every accented letter of the Latin-1
// supplement and of the Latin extended-A block walks to its base
// letter, one code unit for one code unit, the index map stays exact.
unsigned int FoldAccentForSearch(unsigned int cu) {
  switch (cu) {
    case 0xC0: case 0xC1: case 0xC2: case 0xC3: case 0xC4: case 0xC5:
    case 0xE0: case 0xE1: case 0xE2: case 0xE3: case 0xE4: case 0xE5:
    case 0xC6: case 0xE6: case 0x105:
      return 0x61;
    case 0xC7: case 0xE7: case 0x107: case 0x10D:
      return 0x63;
    case 0xC8: case 0xC9: case 0xCA: case 0xCB:
    case 0xE8: case 0xE9: case 0xEA: case 0xEB: case 0x119: case 0x11B:
      return 0x65;
    case 0xCC: case 0xCD: case 0xCE: case 0xCF:
    case 0xEC: case 0xED: case 0xEE: case 0xEF: case 0x131:
      return 0x69;
    case 0xD1: case 0xF1: case 0x144: case 0x148:
      return 0x6E;
    case 0xD2: case 0xD3: case 0xD4: case 0xD5: case 0xD6: case 0xD8:
    case 0xF2: case 0xF3: case 0xF4: case 0xF5: case 0xF6: case 0xF8:
    case 0x14D: case 0x151:
      return 0x6F;
    case 0xD9: case 0xDA: case 0xDB: case 0xDC:
    case 0xF9: case 0xFA: case 0xFB: case 0xFC: case 0x173:
      return 0x75;
    case 0xDD: case 0xFD: case 0xFF:
      return 0x79;
    case 0xDE: case 0xFE: case 0x165: case 0x163:
      return 0x74;
    case 0xDF: case 0x15A: case 0x15B: case 0x15F:
      return 0x73;
    case 0x141: case 0x142:
      return 0x6C;
    case 0x179: case 0x17A: case 0x17B: case 0x17C:
      return 0x7A;
    case 0x111:
      return 0x64;
    case 0x159:
      return 0x72;
    case 0x175:
      return 0x77;
    default:
      return 0;
  }
}

// Folds the code units of one page text for the search ( the twin of
// foldForSearch of the domain ): a surrogate pair leaves the fold
// untouched, the map keeps its two code units.
FoldedText FoldForSearch(const std::vector<unsigned int>& units) {
  FoldedText out;
  for (size_t i = 0; i < units.size(); ++i) {
    const unsigned int cu = units[i];
    if (cu >= 0xD800 && cu <= 0xDBFF && i + 1 < units.size()) {
      out.text.push_back(cu);
      out.text.push_back(units[i + 1]);
      out.map.push_back(static_cast<int>(i));
      out.map.push_back(static_cast<int>(i + 1));
      ++i;
      continue;
    }
    unsigned int f = cu;
    if (cu >= 0x41 && cu <= 0x5A) {
      f = cu + 32;
    } else {
      const unsigned int m = FoldAccentForSearch(cu);
      if (m != 0) f = m;
    }
    if (f == 0x20 || f == 0x09 || f == 0x0A || f == 0x0D || f == 0xA0) {
      if (!out.text.empty() && out.text.back() == 0x20) {
        continue;
      }
      f = 0x20;
    }
    out.text.push_back(f);
    out.map.push_back(static_cast<int>(i));
  }
  return out;
}

// One hit in the original page text: [start] and [length] are code
// unit indices of the page text ( the twin of SearchHitRaw ).
struct SearchHitRange {
  int start;
  int length;
};

// Every hit of the folded query in the folded page text ( the twin of
// findHits of the domain ): the folded query trims its ends, a hit of
// the folded text walks back through the map.
std::vector<SearchHitRange> FindHits(const FoldedText& page,
                                     const FoldedText& query) {
  size_t b = 0;
  size_t e = query.text.size();
  while (b < e && query.text[b] == 0x20) ++b;
  while (e > b && query.text[e - 1] == 0x20) --e;
  std::vector<SearchHitRange> out;
  if (b >= e) return out;
  const size_t qlen = e - b;
  size_t i = 0;
  for (;;) {
    size_t j = i;
    bool found = false;
    while (j + qlen <= page.text.size()) {
      size_t k = 0;
      while (k < qlen && page.text[j + k] == query.text[b + k]) ++k;
      if (k == qlen) {
        found = true;
        break;
      }
      ++j;
    }
    if (!found) break;
    const int first = page.map[j];
    const int last = page.map[j + qlen - 1];
    out.push_back(SearchHitRange{first, last - first + 1});
    i = j + qlen;
  }
  return out;
}

// One merged rect of a hit, [ left, top, right, bottom ] in PDF page
// coordinates ( y up ).
struct SearchRect {
  double left;
  double top;
  double right;
  double bottom;
};

// Merges the character rects of one hit ( the twin of mergeRects of
// the domain ): the characters of one line share their band, the
// rects of the band that overlap or touch merge into one.
std::vector<SearchRect> MergeRects(std::vector<SearchRect> rects) {
  if (rects.empty()) return {};
  std::sort(rects.begin(), rects.end(),
            [](const SearchRect& a, const SearchRect& b) {
              if (a.top != b.top) return a.top < b.top;
              return a.left < b.left;
            });
  std::vector<SearchRect> out;
  constexpr double kGap = 2.0;
  for (const SearchRect& r : rects) {
    if (!out.empty() &&
        r.top <= out.back().top + (out.back().bottom - out.back().top) * 0.6 &&
        r.left <= out.back().right + kGap) {
      SearchRect& last = out.back();
      last.right = r.right > last.right ? r.right : last.right;
      last.bottom = r.bottom > last.bottom ? r.bottom : last.bottom;
      if (r.top < last.top) last.top = r.top;
    } else {
      out.push_back(r);
    }
  }
  return out;
}

// Lot 602: the query of the search arrives as UTF-8 ( the role params
// JSON ), the fold of the search walks the UTF-16 code units of the
// domain: the conversion keeps the surrogate pairs, an invalid byte
// answers the replacement character instead of running past the
// buffer. The helper stays portable: the standalone self-test pins
// the parity of the fold on every platform.
std::vector<unsigned int> Utf8ToUnits(const std::string& value) {
  std::vector<unsigned int> out;
  const auto push = [&](unsigned int code) {
    if (code >= 0x10000) {
      out.push_back(0xD800 + ((code - 0x10000) >> 10));
      out.push_back(0xDC00 + ((code - 0x10000) & 0x3FF));
    } else {
      out.push_back(code);
    }
  };
  size_t i = 0;
  while (i < value.size()) {
    const unsigned char b0 = static_cast<unsigned char>(value[i]);
    if (b0 < 0x80) {
      push(b0);
      ++i;
    } else if ((b0 & 0xE0) == 0xC0 && i + 1 < value.size()) {
      const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
      push(((b0 & 0x1F) << 6) | (b1 & 0x3F));
      i += 2;
    } else if ((b0 & 0xF0) == 0xE0 && i + 2 < value.size()) {
      const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
      const unsigned char b2 = static_cast<unsigned char>(value[i + 2]);
      push(((b0 & 0x0F) << 12) | ((b1 & 0x3F) << 6) | (b2 & 0x3F));
      i += 3;
    } else if ((b0 & 0xF8) == 0xF0 && i + 3 < value.size()) {
      const unsigned char b1 = static_cast<unsigned char>(value[i + 1]);
      const unsigned char b2 = static_cast<unsigned char>(value[i + 2]);
      const unsigned char b3 = static_cast<unsigned char>(value[i + 3]);
      push(((b0 & 0x07) << 18) | ((b1 & 0x3F) << 12) | ((b2 & 0x3F) << 6) |
           (b3 & 0x3F));
      i += 4;
    } else {
      push(0xFFFD);
      ++i;
    }
  }
  return out;
}
