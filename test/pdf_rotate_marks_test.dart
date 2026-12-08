/* Lot 302: the marks and the rotation of the pages. The native
   annotations live in the unrotated user space of the file ( the
   dissection of the KIP files: Foxit and PDF-XChange never touch
   /M nor /Rect at a rotation, they only turn /Rotate ), the editor
   works in the turned display frame the worker reports. The turns
   of [turnMark], the /Rotate reader with its inheritance, the
   store walk and the round trips of the conversions prove the
   composition on every quarter. The last test is a diagnostic: it
   asks pdfrx what an assembled plan writes into the file, the
   machine of the author alone answers, the other runners keep
   their silence.
   SPDX-License-Identifier: MIT. */

import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/marks_store.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_mark_annots.dart';
import 'package:lestang_outils/pdf_editor_v2/marks/pdf_marks.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show readPageOrigins, readPageRotations;
import 'package:lestang_outils/pdf_format/pdf_annots.dart'
    show PdfAnnot, PdfAnnotSubtype;
import 'package:lestang_outils/pdf_editor_v2/pages/pages_assemble.dart'
    show assemblePagesTask;
import 'package:pdfrx/pdfrx.dart';

/// One tiny classic PDF ( a catalog, one page ), the offsets of
/// its xref table computed the way the writers do. [rotate] lands
/// on the page leaf, [pagesRotate] on the /Pages node ( the
/// inheritance the readers walk ). Lot 306: [media] writes the
/// /MediaBox of the leaf, [crop] its /CropBox, [pagesMedia] a box
/// on the /Pages node ( the origin walks the tree like /Rotate ).
Uint8List _tinyPdf({
  int rotate = 0,
  int pagesRotate = 0,
  String? media = '[ 0 0 595 842 ]',
  String? crop,
  String pagesMedia = '',
}) {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 $pagesMedia'
        '${pagesRotate != 0 ? '/Rotate $pagesRotate ' : ''}>>',
    '<< /Type /Page /Parent 2 0 R ${media != null ? '/MediaBox $media ' : ''}'
        '${crop != null ? '/CropBox $crop ' : ''}'
        '${rotate != 0 ? '/Rotate $rotate ' : ''}>>',
  ];
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 4\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size 4 /Root 1 0 R >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

void main() {
  test('turnMark turns the box and the points of every quarter', () {
    const m = PdfMarkModel(
      type: PdfMarkType.freehand,
      page: 1,
      x: 100,
      y: 200,
      w: 50,
      h: 30,
      points: [100, 200, 150, 230],
    );
    /* a quarter clockwise in a 842 x 595 space: the sides swap,
       the box lands axis aligned on the other grid */
    final q = turnMark(m, 1, 842, 595);
    expect(q.x, closeTo(365, 0.001));
    expect(q.y, closeTo(100, 0.001));
    expect(q.w, closeTo(30, 0.001));
    expect(q.h, closeTo(50, 0.001));
    expect(q.points[0], closeTo(395, 0.001));
    expect(q.points[1], closeTo(100, 0.001));
    expect(q.points[2], closeTo(365, 0.001));
    expect(q.points[3], closeTo(150, 0.001));
    /* four quarters bring everything home */
    final home = turnMark(
        turnMark(turnMark(q, 1, 595, 842), 1, 842, 595), 1, 595, 842);
    expect(home.x, closeTo(100, 0.001));
    expect(home.y, closeTo(200, 0.001));
    expect(home.w, closeTo(50, 0.001));
    expect(home.h, closeTo(30, 0.001));
    /* the text, the colour and the metadata ride along */
    expect(q.text, m.text);
    expect(q.color, m.color);
    expect(q.author, m.author);
    expect(q.modified, m.modified);
  });

  test('the conversions compose the /Rotate of the page both ways', () {
    /* the display of a /Rotate 90 page: user space 595 x 842,
       display 842 x 595. A mark at display ( 100, 200, 50, 30 ) */
    const m = PdfMarkModel(
      type: PdfMarkType.rect,
      page: 1,
      x: 100,
      y: 200,
      w: 50,
      h: 30,
    );
    for (final r in [90, 180, 270]) {
      final dw = r == 90 || r == 270 ? 842.0 : 595.0;
      final dh = r == 90 || r == 270 ? 595.0 : 842.0;
      final a = annotFromMark(m, pageW: dw, pageH: dh, rotate: r);
      /* the user rect stays inside the user space whatever the
         turn, and the way back lands on the very display box */
      expect(a.rect[0], greaterThanOrEqualTo(0));
      expect(a.rect[2], lessThanOrEqualTo(r == 180 ? 595.0 : 842.0));
      final back =
          markFromAnnot(a, pageH: dh, pageW: dw, rotate: r);
      expect(back, isNotNull);
      expect(back!.x, closeTo(100, 0.001));
      expect(back.y, closeTo(200, 0.001));
      expect(back.w, closeTo(50, 0.001));
      expect(back.h, closeTo(30, 0.001));
    }
    /* the plain pages ( no rotation ) read the same as before */
    final plain = annotFromMark(m, pageW: 595, pageH: 842);
    final back = markFromAnnot(plain, pageH: 842, pageW: 595);
    expect(back!.x, closeTo(100, 0.001));
    expect(back.y, closeTo(200, 0.001));
  });

  test('the geometry of the /Rotate 90 walk is the exact doctrine', () {
    /* display ( 100, 200, 50, 30 ) on a /Rotate 90 page: the
       quarter turn back lands on unrotated display ( 200, 692 )
       with swapped sides, the flip of the axis writes the user
       rect [ 200 100 230 150 ] */
    const m = PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 100, y: 200, w: 50, h: 30);
    final a = annotFromMark(m, pageW: 842, pageH: 595, rotate: 90);
    expect(a.rect[0], closeTo(200, 0.001));
    expect(a.rect[1], closeTo(100, 0.001));
    expect(a.rect[2], closeTo(230, 0.001));
    expect(a.rect[3], closeTo(150, 0.001));
  });

  test('readPageRotations walks the leaf and the inheritance', () {
    expect(readPageRotations(_tinyPdf(rotate: 90)), [90]);
    expect(readPageRotations(_tinyPdf(rotate: 180)), [180]);
    /* the /Pages node carries the turn, the leaf inherits it */
    expect(readPageRotations(_tinyPdf(pagesRotate: 270)), [270]);
    /* no /Rotate answers 0, a broken file answers an empty list */
    expect(readPageRotations(_tinyPdf()), [0]);
    expect(readPageRotations(Uint8List.fromList('junk'.codeUnits)), isEmpty);
  });

  /* Lot 306: the pages drawn off the zero corner ( the scanners
     and friends ) answer the corner their box starts from, the
     marks walk it on every leg of the pipeline */
  test('readPageOrigins walks the crop, the media and the tree',
      () {
    expect(readPageOrigins(_tinyPdf()), [
      [0, 0]
    ]);
    /* a glass bigger than its scan draws the box off the corner */
    expect(readPageOrigins(_tinyPdf(media: '[ 10 20 851 615 ]')), [
      [10, 20]
    ]);
    /* the CropBox wins, the one the viewer shows the size of */
    expect(readPageOrigins(_tinyPdf(
        media: '[ 10 20 851 615 ]',
        crop: '[ 30 40 500 700 ]')), [
      [30, 40]
    ]);
    /* the box inherits like /Rotate: a leaf without its own box
       walks its parents. A leaf that wears one keeps it, the
       explicit box of the page wins over the tree */
    expect(readPageOrigins(_tinyPdf(
        media: null,
        pagesMedia: '/MediaBox [ 5 6 200 300 ] ')), [
      [5, 6]
    ]);
    expect(readPageOrigins(_tinyPdf(
        media: '[ 10 20 851 615 ]',
        pagesMedia: '/MediaBox [ 5 6 200 300 ] ')), [
      [10, 20]
    ]);
    expect(
        readPageOrigins(Uint8List.fromList('junk'.codeUnits)), isEmpty);
  });

  test('the conversions translate the origin of the box', () {
    /* a page of /MediaBox [ 10 20 851 615 ], a display of 841 x
       595: a mark at display ( 50, 30, 100, 40 ) walks to the
       user rect [ 60 545 160 585 ], the x gains the low x of the
       box, the y its low y after the flip */
    const m = PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 50, y: 30, w: 100, h: 40);
    final a = annotFromMark(m,
        pageW: 841, pageH: 595, origin: const [10, 20]);
    expect(a.rect[0], closeTo(60, 0.001));
    expect(a.rect[1], closeTo(545, 0.001));
    expect(a.rect[2], closeTo(160, 0.001));
    expect(a.rect[3], closeTo(585, 0.001));
    /* the way back lands on the very display box */
    final back = markFromAnnot(a,
        pageH: 595, pageW: 841, origin: const [10, 20]);
    expect(back, isNotNull);
    expect(back!.x, closeTo(50, 0.001));
    expect(back.y, closeTo(30, 0.001));
    expect(back.w, closeTo(100, 0.001));
    expect(back.h, closeTo(40, 0.001));
    /* a third party annotation of the same page ( a square the
       readers read at user [ 30 550 130 590 ] ) walks into the
       display frame of the editor at ( 20, 25, 100, 40 ) */
    final guest = markFromAnnot(
        const PdfAnnot(
            subtype: PdfAnnotSubtype.square,
            page: 1,
            rect: [30, 550, 130, 590]),
        pageH: 595,
        pageW: 841,
        origin: const [10, 20]);
    expect(guest, isNotNull);
    expect(guest!.x, closeTo(20, 0.001));
    expect(guest.y, closeTo(25, 0.001));
    expect(guest.w, closeTo(100, 0.001));
    expect(guest.h, closeTo(40, 0.001));
  });

  test('the origin and the /Rotate compose on the same walk', () {
    /* the same cornered page wears /Rotate 90: the user space
       keeps its [ 10 20 851 615 ], the display turns to 595 x 841.
       The mark at display ( 100, 200, 50, 30 ) walks back through
       the inverse quarter turn, then the corner translates it: the
       user rect [ 210 120 240 170 ] */
    const m = PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 100, y: 200, w: 50, h: 30);
    final a = annotFromMark(m,
        pageW: 595, pageH: 841, rotate: 90, origin: const [10, 20]);
    expect(a.rect[0], closeTo(210, 0.001));
    expect(a.rect[1], closeTo(120, 0.001));
    expect(a.rect[2], closeTo(240, 0.001));
    expect(a.rect[3], closeTo(170, 0.001));
    final back = markFromAnnot(a,
        pageH: 841, pageW: 595, rotate: 90, origin: const [10, 20]);
    expect(back, isNotNull);
    expect(back!.x, closeTo(100, 0.001));
    expect(back.y, closeTo(200, 0.001));
    expect(back.w, closeTo(50, 0.001));
    expect(back.h, closeTo(30, 0.001));
    /* without the corner the lot 302 doctrine stands untouched */
    final zero = annotFromMark(m, pageW: 595, pageH: 841, rotate: 90);
    expect(zero.rect[0], closeTo(200, 0.001));
    expect(zero.rect[1], closeTo(100, 0.001));
    expect(zero.rect[2], closeTo(230, 0.001));
    expect(zero.rect[3], closeTo(150, 0.001));
    /* the half turn keeps its corner too: [ 701 220 751 250 ] */
    final d = annotFromMark(m,
        pageW: 841, pageH: 595, rotate: 180, origin: const [10, 20]);
    expect(d.rect[0], closeTo(701, 0.001));
    expect(d.rect[1], closeTo(220, 0.001));
    expect(d.rect[2], closeTo(751, 0.001));
    expect(d.rect[3], closeTo(250, 0.001));
    final backD = markFromAnnot(d,
        pageH: 595, pageW: 841, rotate: 180, origin: const [10, 20]);
    expect(backD, isNotNull);
    expect(backD!.x, closeTo(100, 0.001));
    expect(backD.y, closeTo(200, 0.001));
  });

  test('the store turns the marks of one page, the others stand', () {
    final s = MarksStore();
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 1, x: 100, y: 200, w: 50, h: 30));
    s.add(const PdfMarkModel(
        type: PdfMarkType.rect, page: 2, x: 10, y: 20, w: 5, h: 3));
    s.rotatePageDisplay(1, 90, 842, 595);
    final marks = s.marks;
    expect(marks[0].page, 1);
    expect(marks[0].x, closeTo(365, 0.001));
    expect(marks[0].y, closeTo(100, 0.001));
    expect(marks[0].w, closeTo(30, 0.001));
    expect(marks[0].h, closeTo(50, 0.001));
    /* the page 2 never moved */
    expect(marks[1].x, closeTo(10, 0.001));
    expect(marks[1].y, closeTo(20, 0.001));
  });

  /* Lot 302: the assembler COMPOSES the delta of the plan with
     the native /Rotate of the source page ( pdfrx writes an
     absolute value, the diagnostic of this very test caught the
     straightening of the natively rotated pages, the latent bug
     of the lot 288 ). The machine of the author alone answers. */
  test('diagnostic: what the assembler writes into /Rotate', () async {
    if (!Platform.isWindows) {
      // ignore: avoid_print
      print('rotate diagnostic skipped: pdfium speaks windows');
      return;
    }
    final root = Directory.current.path;
    final tmp = Directory('$root\\build\\pdfium-bisect\\tmp')
      ..createSync(recursive: true);
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => tmp.path);
    final debug = '$root\\build\\windows\\x64\\runner\\Debug';
    try {
      DynamicLibrary.open('$debug\\pdfrx_pdfium_gate.dll');
    } catch (e) {
      // ignore: avoid_print
      print('gate dll: $e');
      return;
    }
    try {
      DynamicLibrary.open('$debug\\pdfium.dll');
    } catch (e) {
      // ignore: avoid_print
      print('pdfium dll: $e');
      return;
    }
    await pdfrxFlutterInitialize();

    Future<void> probe(String label, Uint8List bytes, List<int> wantRotate,
        double wantW, double wantH) async {
      final rots = readPageRotations(bytes);
      // ignore: avoid_print
      print('$label: /Rotate $rots');
      expect(rots, wantRotate);
      final doc = await PdfDocument.openData(bytes);
      // ignore: avoid_print
      print('  pdfium reads it ${doc.pages[0].width} x '
          '${doc.pages[0].height}');
      expect(doc.pages[0].width, closeTo(wantW, 0.01));
      expect(doc.pages[0].height, closeTo(wantH, 0.01));
      await doc.dispose();
    }

    /* a plain page turned by the plan */
    await probe('plan 90 on a plain page',
        await assemblePagesTask(([_tinyPdf()], [
          [0, 1, 90]
        ])),
        [90], 842, 595);
    /* a natively rotated page walked by an identity plan ( the
       shape every screen operation builds ): the turn survives */
    await probe('identity plan on a /Rotate 90 page',
        await assemblePagesTask(([_tinyPdf(rotate: 90)], [
          [0, 1, 0]
        ])),
        [90], 842, 595);
    /* a natively rotated page turned once more: the turns add up */
    await probe('plan 90 on a /Rotate 90 page',
        await assemblePagesTask(([_tinyPdf(rotate: 90)], [
          [0, 1, 90]
        ])),
        [180], 595, 842);
  });
}
