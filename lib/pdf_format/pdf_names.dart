/* Lot 303: the names of the PDF syntax, first class at last. The
   parser of the stamper read every name token as a plain Dart
   String, and the writer could not tell a name from a literal
   string: the page dictionaries the incremental update rewrote
   ( the annots of a save, the stamps of a watermark ) came back
   with /Type ( Page ) and /ProcSet [ ( PDF ) ( Text ) ( ImageC ) ]
   instead of the names. Foxit and PDF-XChange shrug, pdfium
   refuses the WHOLE page dictionary: the pages the update
   touched answered white, the overlay marks alone stayed ( the
   KIP save of the lot 302 ). The names answer their own type
   now, the writer returns them to their slash, and the readers
   walk through [pdfNameOf].
   SPDX-License-Identifier: MIT. */

/// One name token of the file ( /Page, /FlateDecode ): the parser
/// answers it for every name a dictionary VALUE wears, the writer
/// writes it back with its slash. The keys of the dictionaries
/// stay plain Strings, a key is a name by grammar.
class PdfStampName {
  const PdfStampName(this.name);

  /// The text of the name without its slash ( the #XX escapes of
  /// the file already decoded by the parser ).
  final String name;

  @override
  String toString() => '/$name';
}

/// The text of a parsed name, null when the value wears none: a
/// literal string answers its own text ( the tolerance of the
/// foreign writers, the repair of lot 255 reads them back ), the
/// readers keep their one-line comparisons.
String? pdfNameOf(dynamic v) =>
    v is PdfStampName ? v.name : (v is String ? v : null);
