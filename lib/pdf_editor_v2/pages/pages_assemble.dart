/* Lot 288: the assembler of the page plans: pdfrx turns a plan of
   page references into the bytes of a new PDF ( the open document,
   the pages of an inserted file, the blank page ), the screen
   reopens the result in the worker. Lot 307: the task answers on
   the stage isolate of the screen, never inside compute: the
   engine of pdfrx 3.2 owns a worker isolate for its pdfium calls
   ( the heavy work never blocks the stage ), and the Flutter init
   below touches root isolate services ( the binding, the asset
   bundle, the platform channels ): a compute isolate refused it
   with 'UI actions are only available on root isolate', the
   regression the pdfrx 3.2.0 upgrade brought over the lot 288
   design.
   SPDX-License-Identifier: MIT. */

import 'dart:io';
import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show readPageRotations, PdfStampException;

import 'package:lestang_outils/render_worker/page_type_repair.dart'
    show repairPageTypeBytes;

import '../backstage/new/new_document.dart' show blankPdfBytes;
import 'pages_store.dart';

/// The pdfrx rotation of an angle in degrees ( 0, 90, 180, 270 ),
/// the enum walks the quarter turns in order.
PdfPageRotation pdfrxRotationOf(int degrees) =>
    PdfPageRotation.values[(degrees ~/ 90) % 4];

/// Assembles [rawPlan] over the source documents [srcs] ( index 0
/// the open document ) into new PDF bytes. A plan entry is
/// [ doc, page, rotation ]: doc -1 the blank page, page 0 of an
/// inserted document every page of it. Lot 307: the task walks the
/// stage isolate ( see the header ), never a compute isolate.
Future<Uint8List> assemblePagesTask(
    (List<Uint8List>, List<List<int>>) args) async {
  final (srcs, rawPlan) = args;
  await pdfrxFlutterInitialize();
  final dir = Directory.systemTemp.createTempSync('lestang-v2-asm');
  final docs = <PdfDocument>[];
  try {
    /* lot 303: pdfrx reads the SOURCE bytes, and a producer may
       string the /Type of a page ( XChange does, our own save of
       the lot 302 did ): pdfium would refuse the whole page
       dictionary, the pasted or the turned page would answer
       white. The repair cleans the bytes before the engine
       reads them, the same walk the worker owns at its open. */
    final files = <File>[];
    for (final b in [...srcs, blankPdfBytes()]) {
      final f = File('${dir.path}/s${files.length}.pdf');
      await f.writeAsBytes(repairPageTypeBytes(b), flush: true);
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
    /* Lot 302: pdfrx writes an ABSOLUTE /Rotate ( the diagnostic
       of pdf_rotate_marks_test: an identity entry straightens back
       a page a foreign file carries natively rotated, the latent
       bug of the lot 288 ). The entries of the plan carry the
       DELTA the user asked against the display of the source
       page, so the composition native + delta lands in the file.
       A broken source reads 0, the plain behaviour of before. */
    final natives = [for (final b in srcs) readPageRotations(b)];
    final out = await PdfDocument.createNew(sourceName: 'lestang-v2.pdf');
    try {
      final pages = <PdfPage>[];
      for (final e in plan) {
        final native = e.doc >= 0 &&
                e.doc < natives.length &&
                e.page - 1 < natives[e.doc].length
            ? natives[e.doc][e.page - 1]
            : 0;
        final total = pdfrxRotationOf(normRotation(native + e.rotation));
        pages.add(e.doc < 0
            ? blank.pages[0].rotatedTo(total)
            : docs[e.doc].pages[e.page - 1].rotatedTo(total));
      }
      out.pages = pages;
      final bytes = await out.encodePdf();
      /* lot 305: a failed native encode answers partial bytes
         on some engines ( the pdfrx pull 875 named it ): the
         tail asks its %%EOF, a truncated answer never reaches
         the worker, the caller logs a clear refusal instead of
         a white page */
      final tail = String.fromCharCodes(
          bytes, bytes.length > 32 ? bytes.length - 32 : 0);
      if (bytes.length < 32 || !tail.contains('%%EOF')) {
        throw const PdfStampException('encode truncated');
      }
      return bytes;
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
