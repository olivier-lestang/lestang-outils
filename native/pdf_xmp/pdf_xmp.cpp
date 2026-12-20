/* Lot 525: the native XMP update, the metadata flow of the
   catalog the save keeps honest. The save of the editor writes
   its Producer and its ModDate into the /Info dictionary since
   the lot 324, but the XMP flow of the catalog ( the flow the
   readers that prefer it display, Acrobat first ) kept the words
   of the last tool that wrote it: a file saved by the editor
   answered two producers, the honest one in /Info, the stale one
   in the XMP. This core owns the three fields of the honesty:
   pdf:Producer, xmp:ModifyDate and xmp:MetadataDate.
   The walk is textual and conservative, no XML library: the
   fields exist -> their inner text answers the new value; the
   fields miss but the rdf namespace that carries them is
   declared -> the fields walk in right after the opening tag of
   the description; the namespace itself misses -> the field
   stays untouched ( the honest answer is an untouched flow, not
   a guessed XML ). The first occurrence answers, a machine
   wrote the flow and one field per document is the law of the
   format. The Dart side ( lib/pdf_format/pdf_xmp.dart ) resolves
   the export on DynamicLibrary.process() and falls back on the
   pure Dart twin when the symbol is absent: same walk, same
   fixtures, the contract test proves the two agree.
   SPDX-License-Identifier: MIT. */
#include "pdf_xmp.h"

#include <cstring>
#include <string>

namespace {

const char* const kModifyOpen = "<xmp:ModifyDate>";
const char* const kModifyEnd = "</xmp:ModifyDate>";
const char* const kMetadataOpen = "<xmp:MetadataDate>";
const char* const kMetadataEnd = "</xmp:MetadataDate>";
const char* const kProducerOpen = "<pdf:Producer>";
const char* const kProducerEnd = "</pdf:Producer>";
const char* const kXmpNs = "xmlns:xmp=\"http://ns.adobe.com/xap/1.0/\"";
const char* const kPdfNs = "xmlns:pdf=\"http://ns.adobe.com/pdf/1.3/\"";
const char* const kDescOpen = "<rdf:Description";

/* the XML entities of a value ( & first, the classic order, the
   escaped text never walks a second pass ) */
std::string escape(const unsigned char* v, size_t len) {
  std::string out;
  out.reserve(len + 8);
  for (size_t i = 0; i < len; i++) {
    const char c = static_cast<char>(v[i]);
    if (c == '&') {
      out += "&amp;";
    } else if (c == '<') {
      out += "&lt;";
    } else if (c == '>') {
      out += "&gt;";
    } else {
      out += c;
    }
  }
  return out;
}

/* walks the FIRST element when both tags answer: 1 the inner text
   answered its new value, 0 the open tag misses ( the caller
   inserts it ), -1 the open tag sits there without its close, a
   malformed flow the core never guesses a second element of */
int replaceInner(std::string* s, const char* open, const char* end,
                 const std::string& value) {
  const size_t o = s->find(open);
  if (o == std::string::npos) return 0;
  const size_t inner = o + std::strlen(open);
  const size_t e = s->find(end, inner);
  if (e == std::string::npos) return -1;
  s->replace(inner, e - inner, value);
  return 1;
}

/* the offset just after the '>' of the first rdf:Description whose
   opening tag declares the namespace, npos when none does: the
   insertions ride behind the tag of the description that owns the
   field */
size_t descriptionAfter(const std::string& s, const char* nsDecl) {
  size_t from = 0;
  for (;;) {
    const size_t d = s.find(kDescOpen, from);
    if (d == std::string::npos) return std::string::npos;
    const size_t g = s.find('>', d);
    if (g == std::string::npos) return std::string::npos;
    const size_t ns = s.find(nsDecl, d);
    if (ns != std::string::npos && ns < g) return g + 1;
    from = g + 1;
  }
}

/* inserts one element right after the opening tag of the
   description that declares its namespace, false when the
   namespace misses */
bool insertField(std::string* s, const char* nsDecl, const char* open,
                 const char* end, const std::string& value) {
  const size_t at = descriptionAfter(*s, nsDecl);
  if (at == std::string::npos) return false;
  std::string elem;
  elem += open;
  elem += value;
  elem += end;
  s->insert(at, elem);
  return true;
}

}  // namespace

PDFX_EXPORT int pdfx_update_metadata(
    const unsigned char* xmp, size_t xmpLen,
    const unsigned char* producer, size_t producerLen,
    const unsigned char* modifyDate, size_t modifyDateLen,
    unsigned char* out, size_t outCap, size_t* outLen, int* fieldsOut) {
  if (outLen == nullptr || fieldsOut == nullptr) return PDFX_ERR_ARGS;
  if ((xmp == nullptr && xmpLen > 0) ||
      (producer == nullptr && producerLen > 0) ||
      (modifyDate == nullptr && modifyDateLen > 0)) {
    return PDFX_ERR_ARGS;
  }
  std::string s;
  if (xmpLen > 0) {
    s.assign(reinterpret_cast<const char*>(xmp), xmpLen);
  }
  const std::string date(reinterpret_cast<const char*>(modifyDate),
                         modifyDateLen);
  const std::string prod = escape(producer, producerLen);
  const bool wantDate = modifyDateLen > 0;
  const bool wantProducer = producerLen > 0;
  int fields = 0;
  /* the fields that exist answer their new text in place; an open
     tag without its close is a malformed flow, its field stays
     alone ( no duplicate element, no guess ) */
  if (wantDate) {
    const int r = replaceInner(&s, kModifyOpen, kModifyEnd, date);
    if (r == 1) fields |= PDFX_MODIFYDATE;
    if (r == 0 && insertField(&s, kXmpNs, kModifyOpen, kModifyEnd, date)) {
      fields |= PDFX_MODIFYDATE;
    }
  }
  if (wantDate) {
    const int r = replaceInner(&s, kMetadataOpen, kMetadataEnd, date);
    if (r == 1) fields |= PDFX_METADATADATE;
    if (r == 0 &&
        insertField(&s, kXmpNs, kMetadataOpen, kMetadataEnd, date)) {
      fields |= PDFX_METADATADATE;
    }
  }
  if (wantProducer) {
    const int r = replaceInner(&s, kProducerOpen, kProducerEnd, prod);
    if (r == 1) fields |= PDFX_PRODUCER;
    if (r == 0 && insertField(&s, kPdfNs, kProducerOpen, kProducerEnd, prod)) {
      fields |= PDFX_PRODUCER;
    }
  }
  *outLen = s.size();
  *fieldsOut = fields;
  if (out == nullptr || outCap < s.size()) return PDFX_ERR_CAPACITY;
  if (!s.empty()) std::memcpy(out, s.data(), s.size());
  return PDFX_OK;
}
