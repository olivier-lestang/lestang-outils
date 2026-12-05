/* The shared names of the PDF files ( lot 215 ): every label and
   every suggested save name of the PDF features reads its base
   name here, one expression in one place. Pure Dart, the test
   suite walks it without any engine.
   SPDX-License-Identifier: MIT. */

/// The file name without its folder and without ONE trailing
/// ".pdf": the tab labels and the suggested names of the saves
/// build on it. A file really named "a.pdf.pdf" keeps one ".pdf"
/// of its own, the label never lies about the file on disk, and a
/// name with no extension stays whole.
///
/// The lot 215 fixes the editor tab: its own strip had a doubled
/// backslash inside the raw string ( a literal backslash before
/// the dot, never a match ), the suffix never stripped and the
/// tab showed the extension twice.
String pdfFileBaseName(String path) => path
    .split(RegExp(r'[\\/]'))
    .last
    .replaceFirst(RegExp(r'\.pdf$', caseSensitive: false), '');
