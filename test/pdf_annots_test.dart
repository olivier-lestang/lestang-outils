/* The tests of the native annotations ( lot 236 ): the fixture is a
   one page file with a classic cross reference and one sticky note
   already in the /Annots array, the tests check the read back, the
   incremental write ( the original bytes never move, the update
   chains through /Prev ), the appearance streams and the removal.
    */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

/* A one page file with one sticky note ( object 5 ) in the /Annots
   array of the page. */
Uint8List _onePage() {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 4 0 R /Annots [5 0 R] >>',
    4: '<< /Length 3 >>\nstream\nBT\nendstream',
    5: '<< /Type /Annot /Subtype /Text /Rect [10 10 50 30] '
        '/Contents (old note) /T (Olivier) /F 4 >>',
  };
  var out = '%PDF-1.4\n';
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  out += 'xref\n0 6\n0000000000 65535 f \n';
  for (var n = 1; n <= 5; n++) {
    out += '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n';
  }
  out += 'trailer\n<< /Size 6 /Root 1 0 R >>\n';
  out += 'startxref\n$xrefAt\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

void main() {
  test('the subtype names round trip', () {
    for (final s in PdfAnnotSubtype.values) {
      expect(pdfAnnotSubtypeOf(pdfAnnotSubtypeName(s)), s);
    }
    expect(pdfAnnotSubtypeOf('TrapNet'), isNull);
  });

  test('the sticky note of the fixture reads back', () {
    final annots = readAnnots(_onePage());
    expect(annots.length, 1);
    expect(annots[0].subtype, PdfAnnotSubtype.text);
    expect(annots[0].page, 1);
    expect(annots[0].rect, [10, 10, 50, 30]);
    expect(annots[0].contents, 'old note');
    expect(annots[0].author, 'Olivier');
    expect(annots[0].flags, 4);
  });

  test('a highlight lands as an object with its appearance', () {
    final src = _onePage();
    final out = stampAnnots(src, [
      const PdfAnnot(
        subtype: PdfAnnotSubtype.highlight,
        page: 1,
        rect: [20, 40, 90, 50],
        contents: 'worth reading',
        author: 'Olivier',
        modified: 'D:20260206120000Z',
      ),
    ]);
    /* the original bytes never move, the update chains */
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail.contains('/Subtype /Highlight'), true);
    expect(tail.contains('/Annots [ 5 0 R'), true);
    expect(tail.contains('/Subtype /Form'), true);
    expect(tail.contains('/BBox [ 20 40 90 50 ]'), true);
    expect(tail.contains('/Prev'), true);
    expect(tail.contains('/ID'), true);
    /* the read back sees the two annotations */
    final annots = readAnnots(out);
    expect(annots.length, 2);
    final hl = annots[1];
    expect(hl.subtype, PdfAnnotSubtype.highlight);
    expect(hl.rect, [20, 40, 90, 50]);
    expect(hl.contents, 'worth reading');
    expect(hl.author, 'Olivier');
    expect(hl.modified, 'D:20260206120000Z');
  });

  test('stamping twice chains the cross references', () {
    final src = _onePage();
    final once = stampAnnots(src, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [0, 0, 30, 30]),
    ]);
    final twice = stampAnnots(once, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.circle,
          page: 1,
          rect: [40, 40, 80, 80]),
    ]);
    expect(twice.sublist(0, once.length), once);
    expect(readAnnots(twice).length, 3);
    final tail = latin1.decode(twice.sublist(once.length));
    expect(tail.contains('/Prev'), true);
  });

  test('the removal rewrites the array without the seat', () {
    final src = _onePage();
    final out = stampAnnots(src, const [], removeNums: [5]);
    expect(readAnnots(out), isEmpty);
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail.contains('/Annots [ ]'), true);
  });

  test('the empty update answers the file untouched', () {
    final src = _onePage();
    expect(stampAnnots(src, const []), same(src));
  });

  test('a stranger page answers with an error', () {
    final src = _onePage();
    expect(
      () => stampAnnots(src, [
        const PdfAnnot(
            subtype: PdfAnnotSubtype.text,
            page: 2,
            rect: [0, 0, 1, 1]),
      ]),
      throwsA(isA<PdfStampException>()),
    );
  });

  test('the object body keeps the names and the literals apart', () {
    final body = annotObjectToPdf(
      const PdfAnnot(
        subtype: PdfAnnotSubtype.highlight,
        page: 1,
        rect: [20, 40, 90, 50],
        contents: 'worth (reading)',
        author: 'Olivier',
      ),
      pageNum: 3,
      apNum: 7,
    );
    expect(body.contains('/Subtype /Highlight'), true);
    expect(body.contains('/Rect [ 20 40 90 50 ]'), true);
    expect(body.contains('/AP << /N 7 0 R >>'), true);
    expect(body.contains('/P 3 0 R'), true);
    expect(body.contains(r'/Contents (worth \(reading\))'), true);
  });

  test('the literal strings escape and travel as UTF-8', () {
    expect(pdfTextString('a(b)c\\d'), '(a\\(b\\)c\\\\d)');
    expect(pdfTextString('x\ny'), '(x\\ny)');
    expect(pdfTextString('hé'), '(h\\303\\251)');
  });

  test('the appearance stream carries its length and its bbox', () {
    final ap = buildAppearanceObject(const PdfAnnot(
      subtype: PdfAnnotSubtype.highlight,
      page: 1,
      rect: [10, 20, 110, 30],
      color: [1, 0.5, 0],
    ));
    expect(ap.contains('/Subtype /Form'), true);
    expect(ap.contains('/BBox [ 10 20 110 30 ]'), true);
    expect(ap.contains('re f'), true);
    final m = RegExp(r'/Length (\d+)').firstMatch(ap);
    expect(m, isNotNull);
    final body = ap.split('stream\n')[1].split('\nendstream')[0];
    expect(int.parse(m![1]!), utf8.encode(body).length);
  });

  /* lot 309: the free text paints its words only, the saved file
     never carries the zone background or the border */
  test('the free text appearance paints its words and no zone', () {
    final ap = buildAppearanceObject(const PdfAnnot(
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 20, 210, 60],
      contents: 'Bonjour',
    ));
    expect(ap.contains('(Bonjour) Tj'), true);
    expect(ap.contains('re f'), false);
    expect(ap.contains('re S'), false);
  });

  /* lot 313: the words outside the single byte page paint their
     glyphs in the embedded font of the save, the resources
     reference the family beside the faces of the base font */
  test('the free text paints the glyphs of the embedded fonts', () {
    final ap = buildAppearanceObject(
      const PdfAnnot(
        subtype: PdfAnnotSubtype.freeText,
        page: 1,
        rect: [10, 20, 210, 60],
        contents: '你好',
        runs: [
          {
            'tx': '你好',
            'fs': 14,
            'c': 0x00245F,
            'pc': [
              [
                {'k': 'NotoSansSC', 'g': [77, 78], 'w': 1.0},
              ],
            ],
          },
        ],
      ),
      fontNums: {'NotoSansSC': 42},
    );
    /* the glyphs read as their four hex digits, the cursor and
       the rules walk the width of the pieces */
    expect(ap.contains('0 0.1412 0.3725 rg BT /LsUNotoSansSC 14 '
        'Tf 12 36.2000 Td <004d004e> Tj ET '), true);
    /* the resources reference the embedded family of the save */
    expect(ap.contains('/LsUNotoSansSC 42 0 R'), true);
  });

  test('the map round trips', () {
    const a = PdfAnnot(
      subtype: PdfAnnotSubtype.freeText,
      page: 3,
      rect: [1, 2, 3, 4],
      contents: 'note',
      color: [0.1, 0.2, 0.3],
      url: 'https://example.com',
    );
    final back = PdfAnnot.fromMap(a.toMap());
    expect(back, isNotNull);
    expect(back!.subtype, PdfAnnotSubtype.freeText);
    expect(back.page, 3);
    expect(back.rect, [1, 2, 3, 4]);
    expect(back.color, [0.1, 0.2, 0.3]);
    expect(back.url, 'https://example.com');
    expect(
      PdfAnnot.fromMap(
          {'subtype': 'TrapNet', 'page': 1, 'rect': [0, 0, 1, 1]}),
      isNull,
    );
  });


  test('the private layer name and flags ride the annotation object', () {
    final body = annotObjectToPdf(
      const PdfAnnot(
        subtype: PdfAnnotSubtype.square,
        page: 1,
        rect: [0, 0, 30, 30],
        layerName: 'Calque A',
        flags: 0x22,
      ),
      pageNum: 3,
      apNum: 7,
    );
    expect(body.contains('/F 34'), true);
    expect(body.contains('/LLayer << /Name (Calque A) >>'), true);
  });

  test('the Annots array keeps the drawing order', () {
    final src = _onePage();
    final out = stampAnnots(src, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [0, 0, 30, 30],
          contents: 'bottom'),
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 10, 40, 40],
          contents: 'top'),
    ], removeNums: [5]);
    expect(readAnnots(out).map((a) => a.contents), ['bottom', 'top']);
  });
}
