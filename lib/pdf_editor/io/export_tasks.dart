/* Lot 289: the export tasks of the v2 editor. The raster exports
   ( compressed PDF, PDF/A, JPEG series ) render their pages as
   JPEGs through the sandbox worker, then these top level tasks
   assemble the bytes in a background isolate: a compute call
   carries only sendable values, so every message is a record of
   plain lists. Lot 517: the re-encode at the chosen quality left
   for the confined image worker of the shared module, the pure
   Dart qualityTask of the lot 289 is gone, these tasks assemble
   their inputs only.
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';

import 'package:pdf/pdf.dart' as pdfx;
import 'package:pdf/widgets.dart' as pw;

import 'pdf_pdfa.dart';

/// Assembles one raster page per source page into a compressed PDF:
/// [args] = ( the JPEG of every page, the [ width, height ] in points
/// of every page ). The pages keep their point size, the JPEG of the
/// worker carries the pixels.
Future<Uint8List> compressTask(
    (List<Uint8List>, List<List<double>>) args) async {
  final (jpegs, sizes) = args;
  final doc = pw.Document();
  for (var i = 0; i < jpegs.length; i++) {
    final size = i < sizes.length ? sizes[i] : [595.0, 842.0];
    doc.addPage(pw.Page(
      pageFormat: pdfx.PdfPageFormat(size[0], size[1]),
      margin: pw.EdgeInsets.zero,
      build: (c) => pw.Center(
          child: pw.Image(pw.MemoryImage(jpegs[i]), fit: pw.BoxFit.cover)),
    ));
  }
  return doc.save();
}

/// Assembles the PDF/A archive of the flattened pages through the
/// writer of lib/pdf_editor/io/pdf_pdfa.dart: [args] = ( the JPEG of
/// every page, the point sizes, the title of the archive ).
Future<Uint8List> pdfaTask(
    (List<Uint8List>, List<List<double>>, String) args) async {
  final (jpegs, sizes, title) = args;
  final pages = <PdfaPage>[
    for (var i = 0; i < jpegs.length; i++)
      PdfaPage(
        jpeg: jpegs[i],
        width: i < sizes.length ? sizes[i][0] : 595.0,
        height: i < sizes.length ? sizes[i][1] : 842.0,
      ),
  ];
  return buildPdfaArchive(pages, title: title, created: DateTime.now());
}
