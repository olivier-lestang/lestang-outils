#ifndef LESTANG_NATIVE_PDF_WORKER_PAGE_TYPE_REPAIR_H
#define LESTANG_NATIVE_PDF_WORKER_PAGE_TYPE_REPAIR_H

#include "../pdf_crypt/pdf_crypt_native.h"

#include <algorithm>
#include <cerrno>
#include <cctype>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <limits>
#include <map>
#include <string>
#include <utility>
#include <vector>

namespace lestang::pdf_worker::page_repair {

inline bool IsPdfWhitespace(unsigned char c) {
  return c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;
}

// Dart RegExp \s and String.trimRight do not use the PDF whitespace set.
// The repair input is latin1, so these are the complete relevant subsets.
inline bool IsDartRegexWhitespace(unsigned char c) {
  return (c >= 9 && c <= 13) || c == 32 || c == 0xA0;
}

inline bool IsDartTrimWhitespace(unsigned char c) {
  return IsDartRegexWhitespace(c) || c == 0x85;
}

inline bool IsAsciiDigit(unsigned char c) {
  return c >= '0' && c <= '9';
}

inline bool SkipDartRegexWhitespace(const std::string& text,
                                    std::size_t* position) {
  if (position == nullptr) return false;
  const std::size_t start = *position;
  while (*position < text.size() &&
         IsDartRegexWhitespace(
             static_cast<unsigned char>(text[*position]))) {
    ++*position;
  }
  return *position != start;
}

inline bool ScanDigits(const std::string& text, std::size_t* position,
                       std::size_t* begin) {
  if (position == nullptr || begin == nullptr) return false;
  *begin = *position;
  while (*position < text.size() &&
         IsAsciiDigit(static_cast<unsigned char>(text[*position]))) {
    ++*position;
  }
  return *position != *begin;
}

struct UnsignedMatch {
  std::size_t start = 0;
  std::size_t digits_begin = 0;
  std::size_t digits_end = 0;
  std::size_t end = 0;
};

inline bool MatchUnsignedAt(const std::string& text, std::size_t start,
                            const std::string& prefix,
                            UnsignedMatch* match) {
  if (match == nullptr || start > text.size() ||
      prefix.size() > text.size() - start ||
      text.compare(start, prefix.size(), prefix) != 0) {
    return false;
  }
  std::size_t position = start + prefix.size();
  std::size_t digits_begin = 0;
  if (!SkipDartRegexWhitespace(text, &position) ||
      !ScanDigits(text, &position, &digits_begin)) {
    return false;
  }
  *match = UnsignedMatch{start, digits_begin, position, position};
  return true;
}

inline bool FindUnsigned(const std::string& text, const std::string& prefix,
                         std::size_t from, UnsignedMatch* match) {
  if (match == nullptr) return false;
  std::size_t position = from;
  while (position <= text.size() &&
         (position = text.find(prefix, position)) != std::string::npos) {
    if (MatchUnsignedAt(text, position, prefix, match)) return true;
    ++position;
  }
  return false;
}

inline bool Contains(const std::string& raw, const std::string& needle) {
  return raw.find(needle) != std::string::npos;
}

inline void ReplaceAllSameLength(const std::string& needle,
                                 const std::string& replacement,
                                 std::string* text) {
  if (text == nullptr || needle.size() != replacement.size() ||
      needle.empty()) {
    return;
  }
  std::size_t pos = 0;
  while ((pos = text->find(needle, pos)) != std::string::npos) {
    text->replace(pos, needle.size(), replacement);
    pos += replacement.size();
  }
}

inline std::string RepairText(const std::string& text) {
  static const char* const kTypes[] = {"Page", "Pages", "Annot",
                                       "Catalog", "XRef"};
  std::string out = text;
  for (const char* name : kTypes) {
    ReplaceAllSameLength("/Type (" + std::string(name) + ")",
                         "/Type /" + std::string(name) + " ", &out);
  }
  static const char* const kProcNames[] = {"PDF", "Text", "ImageB",
                                           "ImageC", "ImageI"};
  std::size_t pos = 0;
  while ((pos = out.find("/ProcSet", pos)) != std::string::npos) {
    std::size_t open = pos + 8;
    while (open < out.size() &&
           IsDartRegexWhitespace(static_cast<unsigned char>(out[open]))) {
      ++open;
    }
    if (open >= out.size() || out[open] != '[') {
      pos += 8;
      continue;
    }
    const std::size_t close = out.find(']', open + 1);
    if (close == std::string::npos) break;
    for (const char* name : kProcNames) {
      const std::string needle = "(" + std::string(name) + ")";
      const std::string replacement = "/" + std::string(name) + " ";
      std::size_t at = open + 1;
      while ((at = out.find(needle, at)) != std::string::npos &&
             at < close) {
        out.replace(at, needle.size(), replacement);
        at += replacement.size();
      }
    }
    pos = close + 1;
  }
  return out;
}

inline bool CarriesBrokenType(const std::string& text) {
  static const char* const kTypes[] = {"Page", "Pages", "Annot",
                                       "Catalog", "XRef"};
  for (const char* name : kTypes) {
    if (Contains(text, "/Type (" + std::string(name) + ")")) return true;
  }
  std::size_t pos = 0;
  while ((pos = text.find("/ProcSet", pos)) != std::string::npos) {
    std::size_t open = pos + 8;
    while (open < text.size() &&
           IsDartRegexWhitespace(static_cast<unsigned char>(text[open]))) {
      ++open;
    }
    if (open >= text.size() || text[open] != '[') {
      pos += 8;
      continue;
    }
    const std::size_t close = text.find(']', open + 1);
    if (close == std::string::npos) break;
    const std::size_t parenthesis = text.find('(', open + 1);
    if (parenthesis != std::string::npos && parenthesis < close) return true;
    pos = close + 1;
  }
  return false;
}

inline bool OpensStream(const std::string& raw, std::size_t at) {
  if (at == 0) return true;
  const unsigned char previous = static_cast<unsigned char>(raw[at - 1]);
  return IsPdfWhitespace(previous) || previous == 62;
}

inline std::size_t ObjectStart(const std::string& raw, std::size_t at) {
  const std::size_t object = raw.rfind("obj", at);
  if (object != std::string::npos && at - object < 4096) return object + 3;
  return at > 2048 ? at - 2048 : 0;
}

inline bool ParseSize(const std::string& text, std::size_t* value) {
  if (value == nullptr || text.empty()) return false;
  errno = 0;
  char* end = nullptr;
  const unsigned long long parsed = std::strtoull(text.c_str(), &end, 10);
  if (errno == ERANGE || end != text.c_str() + text.size() ||
      parsed > static_cast<unsigned long long>(
                   std::numeric_limits<std::size_t>::max())) {
    return false;
  }
  *value = static_cast<std::size_t>(parsed);
  return true;
}

inline bool ParseRange(const std::string& text, std::size_t begin,
                       std::size_t end, std::size_t* value) {
  if (begin > end || end > text.size()) return false;
  return ParseSize(text.substr(begin, end - begin), value);
}

inline bool ParseMatchSize(const std::string& text,
                           const UnsignedMatch& match, std::size_t* value) {
  return ParseRange(text, match.digits_begin, match.digits_end, value);
}

inline bool DirectLength(const std::string& window, std::size_t* length) {
  bool found = false;
  std::size_t parsed = 0;
  std::size_t from = 0;
  UnsignedMatch match;
  while (FindUnsigned(window, "/Length", from, &match)) {
    std::size_t position = match.end;
    if (SkipDartRegexWhitespace(window, &position)) {
      std::size_t indirect_begin = 0;
      if (ScanDigits(window, &position, &indirect_begin) &&
          SkipDartRegexWhitespace(window, &position) &&
          position < window.size() && window[position] == 'R') {
        return false;
      }
    }
    if (!ParseMatchSize(window, match, &parsed)) return false;
    found = true;
    from = match.end;
  }
  if (found && length != nullptr) *length = parsed;
  return found;
}

inline bool FirstUnsigned(const std::string& window, const std::string& name,
                          std::size_t* value) {
  UnsignedMatch match;
  return FindUnsigned(window, "/" + name, 0, &match) &&
         ParseMatchSize(window, match, value);
}

inline std::string TrimRight(std::string text) {
  while (!text.empty() &&
         IsDartTrimWhitespace(static_cast<unsigned char>(text.back()))) {
    text.pop_back();
  }
  return text;
}

struct NumberPairMatch {
  std::size_t start = 0;
  std::size_t first_begin = 0;
  std::size_t first_end = 0;
  std::size_t second_begin = 0;
  std::size_t second_end = 0;
  std::size_t end = 0;
};

inline bool FindNumberPair(const std::string& text, std::size_t from,
                           NumberPairMatch* match) {
  if (match == nullptr) return false;
  std::size_t position = from;
  while (position < text.size()) {
    if (!IsAsciiDigit(static_cast<unsigned char>(text[position]))) {
      ++position;
      continue;
    }
    const std::size_t start = position;
    std::size_t first_begin = 0;
    if (!ScanDigits(text, &position, &first_begin)) return false;
    const std::size_t first_end = position;
    if (!SkipDartRegexWhitespace(text, &position)) {
      position = start + 1;
      continue;
    }
    std::size_t second_begin = 0;
    if (!ScanDigits(text, &position, &second_begin)) {
      position = start + 1;
      continue;
    }
    *match = NumberPairMatch{start, first_begin, first_end, second_begin,
                             position, position};
    return true;
  }
  return false;
}

inline std::map<int, std::string> LiftBrokenBodies(const std::string& text,
                                                    std::size_t count,
                                                    std::size_t first) {
  std::vector<std::pair<int, std::size_t>> pairs;
  std::size_t from = 0;
  NumberPairMatch match;
  while (FindNumberPair(text, from, &match)) {
    if (pairs.size() >= count || match.start >= first) break;
    std::size_t number = 0;
    std::size_t offset = 0;
    if (!ParseRange(text, match.first_begin, match.first_end, &number) ||
        !ParseRange(text, match.second_begin, match.second_end, &offset) ||
        number > static_cast<std::size_t>(std::numeric_limits<int>::max())) {
      return {};
    }
    pairs.emplace_back(static_cast<int>(number), offset);
    from = match.end;
  }
  std::map<int, std::string> lifted;
  if (pairs.size() != count) return lifted;
  for (std::size_t i = 0; i < pairs.size(); ++i) {
    if (pairs[i].second > std::numeric_limits<std::size_t>::max() - first) {
      continue;
    }
    const std::size_t start = first + pairs[i].second;
    const std::size_t end =
        i + 1 < pairs.size() && pairs[i + 1].second <=
                                    std::numeric_limits<std::size_t>::max() -
                                        first
            ? first + pairs[i + 1].second
            : text.size();
    if (start < first || end < start || end > text.size()) continue;
    const std::string body = TrimRight(text.substr(start, end - start));
    if (CarriesBrokenType(body)) {
      lifted[pairs[i].first] = RepairText(body);
    }
  }
  return lifted;
}

struct XrefTail {
  std::size_t size = 0;
  std::string root;
  std::size_t previous = 0;
};

inline bool LastXref(const std::string& raw, XrefTail* tail) {
  if (tail == nullptr) return false;
  bool found = false;
  std::size_t offset = 0;
  std::size_t from = 0;
  UnsignedMatch match;
  while (FindUnsigned(raw, "startxref", from, &match)) {
    if (!ParseMatchSize(raw, match, &offset)) return false;
    found = true;
    from = match.end;
  }
  if (!found || offset >= raw.size()) return false;
  const std::string window = raw.substr(offset);
  UnsignedMatch size_match;
  std::size_t size = 0;
  if (!FindUnsigned(window, "/Size", 0, &size_match) ||
      !ParseMatchSize(window, size_match, &size)) {
    return false;
  }
  bool root_found = false;
  std::size_t root_end = 0;
  UnsignedMatch root_match;
  from = 0;
  while (FindUnsigned(window, "/Root", from, &root_match)) {
    std::size_t position = root_match.end;
    if (SkipDartRegexWhitespace(window, &position) &&
        position < window.size() && window[position] == '0') {
      ++position;
      if (SkipDartRegexWhitespace(window, &position) &&
          position < window.size() && window[position] == 'R') {
        root_end = position + 1;
        root_found = true;
        break;
      }
    }
    from = root_match.end;
  }
  if (!root_found) return false;
  tail->size = size;
  tail->root = window.substr(root_match.digits_begin,
                             root_end - root_match.digits_begin);
  tail->previous = offset;
  return true;
}

inline std::string PadOffset(std::size_t offset) {
  char buffer[32];
  std::snprintf(buffer, sizeof buffer, "%010llu",
                static_cast<unsigned long long>(offset));
  return buffer;
}

inline bool RepairInsideObjectStreams(const std::string& raw,
                                      const std::string& base,
                                      std::string* out) {
  // The loose repair is same-length, so every offset below is valid in both
  // strings. The Dart original inflates the current base, not the stale raw
  // bytes, when a plain marker and an object stream occur in the same file.
  if (out == nullptr || base.size() != raw.size()) return false;
  std::map<int, std::string> lifted;
  std::size_t pos = 0;
  while (pos < raw.size()) {
    const std::size_t stream = raw.find("stream", pos);
    if (stream == std::string::npos) break;
    if (!OpensStream(raw, stream)) {
      pos = stream + 6;
      continue;
    }
    std::size_t content = stream + 6;
    if (content < raw.size() && raw[content] == '\r') ++content;
    if (content < raw.size() && raw[content] == '\n') ++content;
    const std::size_t start = ObjectStart(raw, stream);
    const std::string window = raw.substr(start, stream - start);
    std::size_t declared = 0;
    std::size_t content_end = 0;
    if (DirectLength(window, &declared) && declared <= raw.size() &&
        content <= raw.size() - declared) {
      content_end = content + declared;
      pos = content_end;
    } else {
      const std::size_t word = raw.find("endstream", content);
      if (word == std::string::npos) break;
      content_end = word;
      pos = word + 9;
    }
    if (!Contains(window, "/ObjStm")) continue;
    std::size_t count = 0;
    std::size_t first = 0;
    if (!FirstUnsigned(window, "N", &count) ||
        !FirstUnsigned(window, "First", &first) || content_end < content) {
      continue;
    }
    uint8_t* inflated = nullptr;
    std::size_t inflated_size = 0;
    const std::string compressed = base.substr(content, content_end - content);
    const int inflated_status = pdfc_inflate(
        reinterpret_cast<const uint8_t*>(compressed.data()), compressed.size(),
        &inflated, &inflated_size, 64u * 1024u * 1024u);
    if (inflated_status != 0 || inflated == nullptr) {
      pdfc_free(inflated);
      continue;
    }
    const std::string plain(reinterpret_cast<const char*>(inflated),
                            inflated_size);
    pdfc_free(inflated);
    auto bodies = LiftBrokenBodies(plain, count, first);
    for (auto& entry : bodies) lifted[entry.first] = std::move(entry.second);
  }
  XrefTail tail;
  if (lifted.empty() || !LastXref(raw, &tail) || out == nullptr) return false;
  std::string updated = base;
  updated.push_back('\n');
  std::map<int, std::size_t> offsets;
  for (const auto& entry : lifted) {
    offsets[entry.first] = updated.size();
    updated += std::to_string(entry.first) + " 0 obj\n" + entry.second +
               "\nendobj\n";
  }
  const std::size_t start_xref = updated.size();
  updated += "xref\n";
  for (const auto& entry : offsets) {
    updated += std::to_string(entry.first) + " 1\n" +
               PadOffset(entry.second) + " 00000 n \n";
  }
  updated += "trailer\n<< /Size " + std::to_string(tail.size) + " /Root " +
             tail.root + " /Prev " + std::to_string(tail.previous) +
             " >>\nstartxref\n" + std::to_string(start_xref) + "\n%%EOF";
  *out = std::move(updated);
  return true;
}

inline bool RepairPageTypeStrings(const std::string& bytes, std::string* out) {
  if (out == nullptr) return false;
  out->clear();
  static const char* const kPlainNeedles[] = {
      "/Type (Page", "/Type (Pages", "/Type (Annot", "/Type (Catalog",
      "/Type (XRef", "/ProcSet [ (", "/ProcSet[("};
  bool plain_hit = false;
  for (const char* needle : kPlainNeedles) {
    plain_hit = plain_hit || Contains(bytes, needle);
  }
  const bool stream_hit = Contains(bytes, "/ObjStm");
  if (!plain_hit && !stream_hit) return false;
  std::string current = bytes;
  bool changed = false;
  if (plain_hit && CarriesBrokenType(bytes)) {
    // The Dart original reports a repair for every recognized ProcSet array
    // carrying a parenthesis, even when no known name changes its bytes.
    current = RepairText(bytes);
    changed = true;
  }
  if (stream_hit) {
    std::string lifted;
    if (RepairInsideObjectStreams(bytes, current, &lifted)) {
      *out = std::move(lifted);
      return true;
    }
  }
  if (changed) *out = std::move(current);
  return changed;
}

inline int RunSelfTest() {
  int failures = 0;
  const auto expect = [&failures](bool condition, const char* name) {
    if (!condition) {
      ++failures;
      std::fprintf(stderr, "page type repair self-test failed: %s\n", name);
    }
  };
  std::string out;
  const std::string healthy = "1 0 obj\n<< /Type /Catalog >>\nendobj\n";
  expect(!RepairPageTypeStrings(healthy, &out), "healthy file");
  const std::string loose =
      "9 0 obj\n<< /Parent 6 0 R /MediaBox [0 0 200 300] /Type (Page) "
      "/ProcSet [ (PDF) (Text) (ImageC) ] >>\nendobj\n";
  expect(RepairPageTypeStrings(loose, &out) && out.size() == loose.size() &&
             Contains(out, "/Type /Page ") && Contains(out, "/PDF ") &&
             Contains(out, "/Text ") && Contains(out, "/ImageC ") &&
             !Contains(out, "(Page)"),
         "same-length loose patch");
  const std::string bare =
      "5 0 obj\n<< /Length 46 >>\nstream\n"
      "BT (/Type \\(Page\\) inside a Tj) Tj ET\nendstream\nendobj\n";
  expect(!RepairPageTypeStrings(bare, &out), "bare string");
  const std::string titled =
      "1 0 obj\n<< /Type /Page /T (Page) /ProcSet [ (PDF) ] >>\nendobj\n";
  expect(RepairPageTypeStrings(titled, &out) && Contains(out, "/T (Page)") &&
             Contains(out, "/ProcSet [ /PDF "),
         "unrelated string");
  std::string unicode_loose =
      "1 0 obj\n<< /Type (Page) /ProcSet";
  unicode_loose.push_back(static_cast<char>(0xA0));
  unicode_loose += "[(PDF)] >>\nendobj\n";
  std::string unicode_expected = " /ProcSet";
  unicode_expected.push_back(static_cast<char>(0xA0));
  unicode_expected += "[/PDF ]";
  expect(RepairPageTypeStrings(unicode_loose, &out) &&
             Contains(out, unicode_expected),
         "Dart RegExp whitespace");
  const std::string unknown_procset =
      "1 0 obj\n<< /Type /Page /ProcSet [ (Unknown) ] >>\nendobj\n";
  expect(RepairPageTypeStrings(unknown_procset, &out) &&
             out == unknown_procset,
         "unrecognized ProcSet parity");
  std::size_t parsed = 0;
  expect(DirectLength("/Length 12", &parsed) && parsed == 12,
         "direct stream length");
  expect(DirectLength("/Length 12 /Length 7", &parsed) && parsed == 7,
         "last direct stream length");
  expect(DirectLength("/Length 12 0", &parsed) && parsed == 12,
         "incomplete indirect length stays direct");
  expect(!DirectLength("/Length 12 0 R", &parsed),
         "indirect stream length refusal");
  XrefTail parsed_tail;
  std::string unicode_xref = "startxref\n0\n<< /Size 10 /Root";
  unicode_xref.push_back(static_cast<char>(0xA0));
  unicode_xref += "2";
  unicode_xref.push_back(static_cast<char>(0xA0));
  unicode_xref += "0\nR >>";
  expect(LastXref(unicode_xref, &parsed_tail) && parsed_tail.size == 10 &&
             parsed_tail.previous == 0 && parsed_tail.root.size() == 5 &&
             parsed_tail.root[0] == '2' &&
             static_cast<unsigned char>(parsed_tail.root[1]) == 0xA0 &&
             parsed_tail.root[2] == '0' && parsed_tail.root[3] == '\n' &&
             parsed_tail.root[4] == 'R',
         "Dart whitespace in the xref trailer");

  static const unsigned char kBrokenCompressed[] = {
      0x78, 0x9c, 0xb3, 0x54, 0x30, 0x50, 0xb0, 0xb1, 0x51, 0xd0,
      0x0f, 0x48, 0x2c, 0x4a, 0xcd, 0x2b, 0x51, 0x30, 0x03, 0x72,
      0x83, 0x14, 0xf4, 0x43, 0x2a, 0x0b, 0x52, 0x15, 0x34, 0x02,
      0x12, 0xd3, 0x53, 0x35, 0x15, 0xec, 0xec, 0x00, 0xa7, 0xfc,
      0x09, 0x6e};
  const std::string header = "%PDF-1.7\n";
  const std::string object =
      "3 0 obj\n<< /Type /ObjStm /Length 42 /N 1 /First 4 "
      "/Filter /FlateDecode >>\nstream\n";
  const std::string compressed(
      reinterpret_cast<const char*>(kBrokenCompressed),
      sizeof kBrokenCompressed);
  const std::size_t previous =
      header.size() + object.size() + compressed.size() + 18;
  const std::string broken_stream =
      header + object + compressed + "\nendstream\nendobj\n" + "xref\n3 1\n" +
      PadOffset(header.size()) +
      " 00000 n \ntrailer\n<< /Size 10 /Root 2 0 R >>\nstartxref\n" +
      std::to_string(previous) + "\n%%EOF";
  expect(RepairPageTypeStrings(broken_stream, &out) &&
             out.size() > broken_stream.size() &&
             Contains(out, "9 0 obj\n<< /Parent 6 0 R /Type /Page ") &&
             Contains(out, "/Prev " + std::to_string(previous)) &&
             out.find("xref\n9 1\n", broken_stream.size()) !=
                 std::string::npos,
         "object-stream incremental update");

  static const unsigned char kUnicodeCompressed[] = {
      0x78, 0x9c, 0xb3, 0x5c, 0x60, 0xa0, 0x60, 0x63, 0xa3, 0xa0,
      0x1f, 0x50, 0x94, 0x9f, 0x1c, 0x9c, 0x5a, 0xa2, 0x10, 0xad,
      0xa0, 0x11, 0x9a, 0x97, 0x9d, 0x97, 0x5f, 0x9e, 0xa7, 0xa9,
      0x10, 0xab, 0x60, 0x67, 0xd7, 0xba, 0x00, 0x00, 0xb4, 0x1e,
      0x0a, 0xcb};
  const std::string unicode_compressed(
      reinterpret_cast<const char*>(kUnicodeCompressed),
      sizeof kUnicodeCompressed);
  const std::string unicode_object =
      "3 0 obj\n<< /Type /ObjStm /Length " +
      std::to_string(unicode_compressed.size()) +
      " /N 1 /First 4 /Filter /FlateDecode >>\nstream\n";
  const std::size_t unicode_previous = header.size() +
      unicode_object.size() + unicode_compressed.size() + 18;
  const std::string unicode_stream =
      header + unicode_object + unicode_compressed +
      "\nendstream\nendobj\n" + "xref\n3 1\n" + PadOffset(header.size()) +
      " 00000 n \ntrailer\n<< /Size 10 /Root 2 0 R >>\nstartxref\n" +
      std::to_string(unicode_previous) + "\n%%EOF";
  expect(RepairPageTypeStrings(unicode_stream, &out) &&
             Contains(out,
                      "9 0 obj\n<< /ProcSet [ (Unknown) ] >>\nendobj\n") &&
             out.find("xref\n9 1\n", unicode_stream.size()) !=
                 std::string::npos,
         "Dart trim and object-header whitespace");
  return failures;
}

}  // namespace lestang::pdf_worker::page_repair

#endif  // LESTANG_NATIVE_PDF_WORKER_PAGE_TYPE_REPAIR_H
