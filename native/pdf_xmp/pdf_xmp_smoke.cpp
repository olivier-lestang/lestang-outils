/* Lot 525: deterministic native smoke for the XMP update, the
   truth table of the metadata honesty. The fixtures are synthetic
   XMP flows, no file of the repository: the three fields answer
   their new text in place, the missing ones walk in behind the
   description that declares their namespace, a namespace nobody
   declares leaves the flow untouched, the producer escapes its
   entities and the capacity probe answers the needed size. The
   pins answer on stderr, no failure stays mute.
   SPDX-License-Identifier: MIT. */
#include "pdf_xmp.h"

#include <cstdio>
#include <cstring>
#include <string>

namespace {

int g_fail = 0;

void pin(const char* name, bool ok) {
  if (ok) {
    std::fprintf(stderr, "OK %s\n", name);
  } else {
    std::fprintf(stderr, "NOT OK %s\n", name);
    g_fail = 1;
  }
}

bool run(const std::string& xmp, const char* producer,
         const char* date, int* fields, std::string* out) {
  size_t need = 0;
  int f = 0;
  int rc = pdfx_update_metadata(
      reinterpret_cast<const unsigned char*>(xmp.data()), xmp.size(),
      reinterpret_cast<const unsigned char*>(producer),
      std::strlen(producer),
      reinterpret_cast<const unsigned char*>(date), std::strlen(date),
      nullptr, 0, &need, &f);
  if (rc != PDFX_ERR_CAPACITY) return false;
  std::string buf(need, '\0');
  rc = pdfx_update_metadata(
      reinterpret_cast<const unsigned char*>(xmp.data()), xmp.size(),
      reinterpret_cast<const unsigned char*>(producer),
      std::strlen(producer),
      reinterpret_cast<const unsigned char*>(date), std::strlen(date),
      need > 0 ? reinterpret_cast<unsigned char*>(&buf[0]) : nullptr,
      buf.size(), &need, &f);
  if (rc != PDFX_OK) return false;
  *fields = f;
  *out = buf;
  return true;
}

bool has(const std::string& s, const char* needle) {
  return s.find(needle) != std::string::npos;
}

}  // namespace

int main() {
  const char* kDate = "2026-12-20T15:04:05Z";
  const char* kProd = "Lestang PDF Editor 1.7.26";

  /* the three fields exist: all three answer their new text */
  {
    std::string xmp =
        "<?xpacket begin=\"\"?><x:xmpmeta xmlns:x=\"adobe:ns:meta/\">"
        "<rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\">"
        "<rdf:Description rdf:about=\"\" "
        "xmlns:xmp=\"http://ns.adobe.com/xap/1.0/\" "
        "xmlns:pdf=\"http://ns.adobe.com/pdf/1.3/\">"
        "<xmp:CreateDate>2000-01-01T00:00:00Z</xmp:CreateDate>"
        "<xmp:ModifyDate>1999-01-01T00:00:00Z</xmp:ModifyDate>"
        "<xmp:MetadataDate>1999-01-01T00:00:00Z</xmp:MetadataDate>"
        "<pdf:Producer>Old Tool 1.0</pdf:Producer>"
        "</rdf:Description></rdf:RDF></x:xmpmeta>";
    int fields = 0;
    std::string out;
    pin("the three fields answer in place",
        run(xmp, kProd, kDate, &fields, &out) &&
            fields == (PDFX_MODIFYDATE | PDFX_METADATADATE | PDFX_PRODUCER) &&
            has(out, "<xmp:ModifyDate>2026-12-20T15:04:05Z"
                     "</xmp:ModifyDate>") &&
            has(out, "<xmp:MetadataDate>2026-12-20T15:04:05Z"
                     "</xmp:MetadataDate>") &&
            has(out, "<pdf:Producer>Lestang PDF Editor 1.7.26"
                     "</pdf:Producer>") &&
            !has(out, "1999-01-01") && !has(out, "Old Tool"));
  }
  /* the xmp namespace is declared but the fields miss: the two
     dates walk in, the producer namespace misses and stays */
  {
    std::string xmp =
        "<rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\">"
        "<rdf:Description rdf:about=\"\" "
        "xmlns:xmp=\"http://ns.adobe.com/xap/1.0/\">"
        "<xmp:CreateDate>2000-01-01T00:00:00Z</xmp:CreateDate>"
        "</rdf:Description></rdf:RDF>";
    int fields = 0;
    std::string out;
    pin("the missing dates walk in behind their description",
        run(xmp, kProd, kDate, &fields, &out) &&
            fields == (PDFX_MODIFYDATE | PDFX_METADATADATE) &&
            has(out, "<xmp:ModifyDate>2026-12-20T15:04:05Z"
                     "</xmp:ModifyDate>") &&
            has(out, "<xmp:MetadataDate>2026-12-20T15:04:05Z"
                     "</xmp:MetadataDate>") &&
            !has(out, "<pdf:Producer>"));
  }
  /* the pdf namespace rides its own description: the producer
     walks in there, the first description keeps its fields */
  {
    std::string xmp =
        "<rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\">"
        "<rdf:Description rdf:about=\" "
        "xmlns:dc=\"http://purl.org/dc/elements/1.1/\">"
        "<dc:title>hello</dc:title>"
        "</rdf:Description>"
        "<rdf:Description rdf:about=\"\" "
        "xmlns:pdf=\"http://ns.adobe.com/pdf/1.3/\">"
        "<pdf:Keywords>scan</pdf:Keywords>"
        "</rdf:Description></rdf:RDF>";
    int fields = 0;
    std::string out;
    pin("the producer walks into its own description",
        run(xmp, kProd, kDate, &fields, &out) &&
            fields == PDFX_PRODUCER &&
            has(out, "<pdf:Producer>Lestang PDF Editor 1.7.26"
                     "</pdf:Producer>") &&
            has(out, "<pdf:Keywords>scan</pdf:Keywords>"));
  }
  /* no namespace the core owns: the flow answers untouched */
  {
    std::string xmp =
        "<rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\">"
        "<rdf:Description rdf:about=\"\" "
        "xmlns:dc=\"http://purl.org/dc/elements/1.1/\">"
        "<dc:title>hello</dc:title>"
        "</rdf:Description></rdf:RDF>";
    int fields = -1;
    std::string out;
    pin("the unknown namespaces answer an untouched flow",
        run(xmp, kProd, kDate, &fields, &out) && fields == 0 &&
            out == xmp);
  }
  /* the entities of the producer escape on the way in */
  {
    std::string xmp =
        "<rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\">"
        "<rdf:Description rdf:about=\"\" "
        "xmlns:pdf=\"http://ns.adobe.com/pdf/1.3/\">"
        "<pdf:Producer>old</pdf:Producer>"
        "</rdf:Description></rdf:RDF>";
    int fields = 0;
    std::string out;
    pin("the producer escapes its entities",
        run(xmp, "A&B<C>", kDate, &fields, &out) &&
            fields == PDFX_PRODUCER &&
            has(out, "<pdf:Producer>A&amp;B&lt;C&gt;</pdf:Producer>"));
  }
  /* an open tag without its close never guesses: the field stays */
  {
    std::string xmp =
        "<rdf:RDF xmlns:rdf=\"http://www.w3.org/1999/02/22-rdf-syntax-ns#\">"
        "<rdf:Description rdf:about=\"\" "
        "xmlns:xmp=\"http://ns.adobe.com/xap/1.0/\">"
        "<xmp:ModifyDate>1999-01-01T00:00:00Z"
        "</rdf:Description></rdf:RDF>";
    int fields = -1;
    std::string out;
    pin("an open element without its close stays alone",
        run(xmp, kProd, kDate, &fields, &out) &&
            fields == PDFX_METADATADATE &&
            !has(out, "2026-12-20T15:04:05Z</xmp:ModifyDate>"));
  }
  /* the null answers of the caller never reach the walk */
  {
    size_t len = 0;
    int f = 0;
    pin("the null sizes answer the args refusal",
        pdfx_update_metadata(nullptr, 5, nullptr, 0, nullptr, 0,
                             nullptr, 0, &len, &f) == PDFX_ERR_ARGS &&
            pdfx_update_metadata(nullptr, 0, nullptr, 0, nullptr, 0,
                                 nullptr, 0, nullptr, &f) ==
                PDFX_ERR_ARGS);
  }
  if (g_fail != 0) {
    std::fprintf(stderr, "NOT OK the xmp smoke failed\n");
    return 1;
  }
  std::fprintf(stderr, "the xmp smoke answered all its pins\n");
  return 0;
}
