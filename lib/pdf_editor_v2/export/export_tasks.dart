/* Lot 289: the export tasks of the v2 editor. The raster exports
   ( compressed PDF, PDF/A, JPEG series ) render their pages as
   JPEGs through the sandbox worker, then these top level tasks
   assemble or re-encode the bytes in a background isolate: a
   compute call carries only sendable values, so every message is
   a record of plain lists.
   SPDX-License-Identifier: MIT. */

import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' as pdfx;
import 'package:pdf/widgets.dart' as pw;

import '../../pdf_editor/pdf_pdfa.dart';

/// Re-encodes the JPEGs of the worker at [quality]: the worker
/// encodes its renders at 80, a quality of 80 keeps the bytes as
/// they are. [args] = ( the JPEGs, the quality 10..100 ).
Future<List<Uint8List>> qualityTask((List<Uint8List>, int) args) async {
  final (jpegs, quality) = args;
  if (quality == 80) return jpegs;
  return [
    for (final j in jpegs)
      Uint8List.fromList(
          img.encodeJpg(img.decodeJpg(j)!, quality: quality)),
  ];
}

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
/// writer of lib/pdf_editor/pdf_pdfa.dart: [args] = ( the JPEG of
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
