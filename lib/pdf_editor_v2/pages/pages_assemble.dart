/* Lot 288: the assembler of the page plans: pdfrx turns a plan of
   page references into the bytes of a new PDF ( the open document,
   the pages of an inserted file, the blank page ), the screen
   reopens the result in the worker. Runs in a background isolate
   through compute, the top level task carries only sendable values.
   SPDX-License-Identifier: MIT. */

import 'dart:io';
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import '../backstage/new/new_document.dart' show blankPdfBytes;
import 'pages_store.dart';

/// The pdfrx rotation of an angle in degrees ( 0, 90, 180, 270 ),
/// the enum walks the quarter turns in order.
PdfPageRotation pdfrxRotationOf(int degrees) =>
    PdfPageRotation.values[(degrees ~/ 90) % 4];

/// Assembles [rawPlan] over the source documents [srcs] ( index 0
/// the open document ) into new PDF bytes. A plan entry is
/// [ doc, page, rotation ]: doc -1 the blank page, page 0 of an
/// inserted document every page of it. Top level: the message of a
/// compute call carries only sendable values.
Future<Uint8List> assemblePagesTask(
    (List<Uint8List>, List<List<int>>) args) async {
  final (srcs, rawPlan) = args;
  await pdfrxFlutterInitialize();
  final dir = Directory.systemTemp.createTempSync('lestang-v2-asm');
  final docs = <PdfDocument>[];
  try {
    final files = <File>[];
    for (final b in [...srcs, blankPdfBytes()]) {
      final f = File('${dir.path}/s${files.length}.pdf');
      await f.writeAsBytes(b, flush: true);
      files.add(f);
    }
    for (final f in files) {
      docs.add(await PdfDocument.openFile(f.path));
    }
    final blank = docs.last;
    final counts = [
      for (var i = 0; i < docs.length - 1; i++) docs[i].pages.length,
    ];
    final plan = expandPlan([
      for (final e in rawPlan) PageRef(e[0], e[1], e[2]),
    ], counts);
    final out = await PdfDocument.createNew(sourceName: 'lestang-v2.pdf');
    try {
      out.pages = [
        for (final e in plan)
          e.doc < 0
              ? blank.pages[0].rotatedTo(pdfrxRotationOf(e.rotation))
              : docs[e.doc]
                  .pages[e.page - 1]
                  .rotatedTo(pdfrxRotationOf(e.rotation)),
      ];
      return await out.encodePdf();
    } finally {
      await out.dispose();
    }
  } finally {
    for (final d in docs) {
      await d.dispose();
    }
    dir.deleteSync(recursive: true);
  }
}
