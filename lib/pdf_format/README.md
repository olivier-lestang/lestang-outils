# lib/pdf_format ( the stamper, the lots 172 to 523 )

The file format layer of the PDF editor: the engine of pdfium
reads the pages but never writes them, this module speaks the
file format itself, in plain Dart, no plugin, driven from byte
arrays by the tests.

## Layout

    lib/pdf_format/
      pdf_stamper.dart             the entry point for the parts below
      pdf_stamper_core.dart        public values, xref and page-tree reader
      pdf_stamper_tokenizer.dart   the PDF lexical tokenizer
      pdf_stamper_stamp.dart       page/annotation readers and stamp writers
      pdf_stamper_write.dart       font objects, value writer, isolate tasks
      pdf_stamper_save.dart        Info/XMP save, signatures, full rewrite
      pdf_stamper_realign.dart     scan inspection and JPEG page replacement
      pdf_fonts.dart      the entry point, re-exports the font modules below
      pdf_font_base.dart  the shared font types ( refusal, ANSI page,
                          resource name, embedded subset )
      pdf_ttf_font.dart   the TrueType parser and the sparse subsets
      pdf_text_encoder.dart the text encoder, the bidi walk and the
                          Arabic shaping tables, Type0 fonts
      pdf_annots.dart     the entry point, re-exports the annotation modules
      pdf_annot_model.dart the subtypes, the annotation model, the parsing
                          and the syntax helpers ( numbers, strings )
      pdf_annot_appearance.dart the object body, the appearance streams,
                          the image objects and the free text layout
      pdf_image_page.dart the image pages of the realign and the export
      pdf_names.dart      the name tree of the destinations
      pdf_pages_model.dart the pages as the organiser reads them

## What it does

- **The incremental update ( lot 172, ISO 32000 )**: the
  annotations APPEND their own objects at the end of the file,
  the original bytes never move, a reader that ignores the
  update still opens the original. The fonts of the languages
  land as Type0 subsets ( lot 173 ), the texts answer a standard
  Helvetica ( LsF ) when no reader needs more.
- **The healing copy ( lot 303 )**: a save without marks copies
  the ORIGINAL bytes through `repairPageTypeBytes`, a producer
  that left broken page types does not carry them into the copy.
- **The complete rewrite ( lots 300 and 348 )**: one xref stream
  answers, no /Prev chain, the objects pack inside object
  streams, the second /ID regenerates at every save: the way
  Foxit and PDF-XChange compress, with the orphan sweep of the
  lot 523 that drops the objects no reader can reach.
- **The signatures and the locks**: `readDocMdp`,
  `readSignaturesRaw`, `readPageOrigins` and
  `readPageRotations` answer the state the save policy of the
  lot 524 reads before a single byte is built.
- **The realign ( lots 503 and 523 )**: `inspectPdfRealignPagesTask`
  probes the /DCTDecode span of each page, the direct road of
  the lot 523 slices the JPEG bytes without a re-encode
  ( `realignDirectJpegTask` ), the fallback renders through
  pdfium, and `replacePdfPagesWithJpegTask` writes the deskewed
  image pages back.

## The rewrite pipeline

```mermaid
flowchart TD
    A["original bytes"] --> B["parse: xref tables, xref streams, object streams"]
    B --> C["heal the broken page types ( lot 303 )"]
    C --> D["the marks ride /Contents and /Annots, the fonts ride /Resources"]
    D --> E["sweep the orphans: BFS from /Root and /Info ( lot 523 )"]
    E --> F["pass 1: reserve, pass 2: pack the objects inside object streams"]
    F --> G["pass 3: the filtered xref stream, no /Prev chain"]
    G --> H["pass 4: write, one /ID pair"]
    H --> I["rewritten bytes"]
```

Every task answers the ORIGINAL bytes when the file resists
( encrypted, broken ): the honest fallback never corrupts a
document it cannot rebuild.


