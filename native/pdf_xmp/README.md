# native/pdf_xmp ( lot 525 )

The native XMP update: the metadata flow of the catalog the save
keeps honest. The save writes its Producer and its ModDate into
the /Info dictionary since the lot 324, but the readers that
prefer the XMP flow ( Acrobat, the browsers ) kept answering the
words of the last tool: this core owns the three fields of the
honesty, `pdf:Producer`, `xmp:ModifyDate` and `xmp:MetadataDate`.

## Layout

    native/pdf_xmp/
      pdf_xmp.h           the public C ABI ( PDFX_EXPORT ), the codes
      pdf_xmp.cpp         the textual walk, no XML library
      pdf_xmp_smoke.cpp   the deterministic smoke, synthetic XMP flows

## The contract

One export: `pdfx_update_metadata` walks the XMP bytes in, the
producer and the ISO date, and answers the updated flow plus a
bitmask of the fields it touched. The walk is conservative:

- a field that exists answers its new text in place ( first
  occurrence, one field per document is the law of the format );
- a field that misses walks in right after the opening tag of
  the `rdf:Description` that declares its namespace;
- a namespace nobody declares leaves the field alone, the
  honest answer is an untouched flow, never a guessed XML;
- an open tag without its close is a malformed flow, the core
  never guesses a duplicate element;
- the producer escapes its XML entities on the way in.

The capacity probe answers the needed size ( out null, outCap 0,
`PDFX_ERR_CAPACITY` ), the second call writes in place. No
allocation the caller does not own, no buffer of secrets: the
XMP is public text.

## The wiring

The Dart facade of `lib/pdf_format/pdf_xmp.dart` resolves the
export on `DynamicLibrary.process()` ( the app links the core
into its runner, see both `runner/CMakeLists.txt` ), falls back
on the pure Dart twin when the symbol is absent, and hands the
answer to the incremental /Info save of the stamper ( the lot
324, extended by this lot ): the updated flow lands as a new
/Metadata object, the catalog copy points at it, the old flow
drops away with the orphan sweep of the lot 523 at the next
rewrite. The CI builds the core as a shared library ( `PDFX_LIB`
) for the contract test, runs the smoke with g++ and with MSVC
`cl /W4 /WX`, and proves the export table with dumpbin.

SPDX-License-Identifier: MIT
