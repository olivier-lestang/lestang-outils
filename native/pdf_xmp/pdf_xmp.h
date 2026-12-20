/* Lot 525: the C API of the native XMP update, the metadata flow
   of the catalog the save keeps honest. The rule of Olivier: the
   treatment of the PDF files lives in C++ ( the cryptography of
   the lot 367, the OCR core of the lot 402, the image core of the
   lot 512, the save policy of the lot 524 ), so the words the
   readers display ( the Producer, the ModifyDate, the
   MetadataDate of the XMP flow ) walk here too: the readers that
   prefer the XMP ( Acrobat, the browsers ) must never answer a
   producer the file stopped carrying.
   The core is textual and conservative: it replaces the three
   fields it owns when they exist, inserts them when the rdf
   namespace that carries them is declared, and never touches a
   file whose namespaces it does not know ( the honest answer is
   an untouched flow, not a guessed XML ). No XML library, no
   allocation the caller does not own: the caller hands the input
   flow, the producer and the date, the core answers the needed
   size on the capacity probe, then writes the output in place.
   SPDX-License-Identifier: MIT. */
#ifndef PDF_XMP_H
#define PDF_XMP_H

#include <stddef.h>

/* The exports walk the IMGC_EXPORT of the image core ( see
   native/image_convert/image_convert.h ) and the PDFP_EXPORT of
   the save policy ( see native/pdf_policy/pdf_policy.h ) for the
   same reason: MSVC keeps an extern "C" symbol of an EXECUTABLE
   inside the image, DynamicLibrary.process() answers null and
   the whole update dies on the first save. The MSVC job proves
   the export table with dumpbin on every push. */
#if defined(_WIN32)
#define PDFX_EXPORT extern "C" __declspec(dllexport)
#else
#define PDFX_EXPORT extern "C" __attribute__((visibility("default")))
#endif

/* The answer of the call. */
enum PdfxStatus {
  PDFX_OK = 0,
  PDFX_ERR_ARGS = -1,
  PDFX_ERR_CAPACITY = -2
};

/* The fields the core owns, the bitmask the call answers through
   fieldsOut when it walks them. */
enum PdfxFields {
  PDFX_MODIFYDATE = 1,
  PDFX_METADATADATE = 2,
  PDFX_PRODUCER = 4
};

/* The XMP of a document is UTF-8; the core treats the bytes as
   opaque, the fields it owns answer plain ASCII dates and
   producers. */
PDFX_EXPORT int pdfx_update_metadata(
    const unsigned char* xmp, size_t xmpLen,
    const unsigned char* producer, size_t producerLen,
    const unsigned char* modifyDate, size_t modifyDateLen,
    unsigned char* out, size_t outCap, size_t* outLen, int* fieldsOut);

#endif /* PDF_XMP_H */
