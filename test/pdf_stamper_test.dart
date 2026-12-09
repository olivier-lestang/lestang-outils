/* The tests of the stamper of the PDF editor ( lot 172, the
   fonts of the lot 173 ): the
   fixtures write themselves by hand ( a two page file with a
   classic cross reference, a one page file with a cross
   reference stream ), the tests check the law of the incremental
   update: the original bytes never move, the stamped pages grow
   their contents into an array, the resources arrive through
   the parent, and the stranger pages answer with an error.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_fonts.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

import 'pdf_fonts_test.dart' show buildTtf;

/* A two page file with a classic cross reference: the resources
   live on the parent node ( the pages keep none ), the contents
   answer one stream each. The builder computes the offsets of the
   classic table itself. */
Uint8List _classic({bool encrypted = false, bool withId = false}) {
  final bodies = <int, String>{
    1: '<< /Type /Catalog /Pages 2 0 R >>',
    2: '<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 /Resources '
        '<< /Font << /F1 5 0 R >> >> >>',
    3: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 6 0 R >>',
    4: '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
        '/Contents 7 0 R >>',
    5: '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    6: '<< /Length 3 >>\nstream\nBT\nendstream',
    7: '<< /Length 2 >>\nstream\nET\nendstream',
  };
  if (encrypted) bodies[8] = '<< /Filter /Standard /V 1 >>';
  const out0 = '%PDF-1.4\n';
  var out = out0;
  final offsets = <int, int>{};
  for (final e in bodies.entries) {
    offsets[e.key] = out.length;
    out += '${e.key} 0 obj\n${e.value}\nendobj\n';
  }
  final xrefAt = out.length;
  final size = (encrypted ? 9 : 8);
  out += 'xref\n0 $size\n0000000000 65535 f \n';
  for (var n = 1; n <= bodies.length; n++) {
    out += '${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n';
  }
  out += 'trailer\n<< /Size $size /Root 1 0 R'
      '${encrypted ? ' /Encrypt 8 0 R' : ''}'
      '${withId ? ' /ID [ <00112233445566778899aabbccddeeff> '
          '<cafebabecafebabecafebabecafebabe> ]' : ''} >>\n';
  out += 'startxref\n$xrefAt\n%%EOF\n';
  return Uint8List.fromList(latin1.encode(out));
}

/* A one page file with a cross reference stream ( the modern
   layout, the entries cut from the /W widths, no compression ):
   the stamper reads it and stamps it the same. */
Uint8List _xrefStream() {
  const header = '%PDF-1.5\n';
  final bodies = <int, String>{
    2: '<< /Type /Catalog /Pages 3 0 R >>',
    3: '<< /Type /Pages /Kids [4 0 R] /Count 1 >>',
    4: '<< /Type /Page /Parent 3 0 R /MediaBox [0 0 612 792] '
        '/Contents 5 0 R >>',
    5: '<< /Length 3 >>\nstream\nBT\nendstream',
  };
  /* the entry width: one byte of type, two of offset, one of
     generation, six objects of four bytes ( the free seat and the
     five live ones ) */
  const w = 4, count = 6;
  const obj1Head =
      '1 0 obj\n<< /Type /XRef /Size 6 /W [1 2 1] /Root 2 0 R '
      '/Length ${w * count} >>\nstream\n';
  const obj1Tail = '\nendstream\nendobj\n';
  const obj1Len = obj1Head.length + w * count + obj1Tail.length;
  const at1 = header.length;
  final offsets = <int, int>{};
  var at = at1 + obj1Len;
  for (final e in bodies.entries) {
    offsets[e.key] = at;
    at += '${e.key} 0 obj\n${e.value}\nendobj\n'.length;
  }
  final data = BytesBuilder();
  void entry(int type, int f2, int f3) {
    data.addByte(type);
    data.addByte((f2 >> 8) & 0xff);
    data.addByte(f2 & 0xff);
    data.addByte(f3);
  }

  entry(0, 0, 0);
  entry(1, at1, 0);
  entry(1, offsets[2]!, 0);
  entry(1, offsets[3]!, 0);
  entry(1, offsets[4]!, 0);
  entry(1, offsets[5]!, 0);
  final out = StringBuffer(header);
  out.write(obj1Head);
  final bytes = data.toBytes();
  for (final b in bytes) {
    out.writeCharCode(b);
  }

  out.write(obj1Tail);
  for (final e in bodies.entries) {
    out.write('${e.key} 0 obj\n${e.value}\nendobj\n');
  }
  out.write('startxref\n$at1\n%%EOF\n');
  return Uint8List.fromList(latin1.encode(out.toString()));
}

void main() {
  test('the update never touches the original bytes', () {
    final src = _classic();
    final out = stampPdf(src, const [PdfStamp(1, '1 0 0 RG 10 10 5 5 re S')]);
    expect(out.length, greaterThan(src.length));
    expect(out.sublist(0, src.length), src);
    /* the new cross reference chains to the old one */
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail.contains('startxref'), true);
    expect(tail.contains('%%EOF'), true);
  });

  test('an empty stamp answers the file untouched', () {
    final src = _classic();
    expect(stampPdf(src, const []), same(src));
  });

  test('the stamped page grows its contents into an array', () {
    final src = _classic();
    final out = stampPdf(src, const [PdfStamp(1, 'q Q')]);
    final info = readPdfStampInfo(out);
    expect(info.encrypted, false);
    expect(info.pageObjects, [3, 4]);
    /* page one keeps its original stream under the new one */
    expect(info.contentObjects[3]!.length, 2);
    expect(info.contentObjects[3]![0], 6);
    /* page two never moved */
    expect(info.contentObjects[4]!.length, 1);
    expect(info.contentObjects[4]![0], 7);
    /* the stream of the mark sits in the update */
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail.contains('stream\nq Q\nendstream'), true);
  });

  test('two pages stamp together, the stranger answers', () {
    final src = _classic();
    final out = stampPdf(src, const [
      PdfStamp(1, 'q Q'),
      PdfStamp(2, 'q Q'),
    ]);
    final info = readPdfStampInfo(out);
    expect(info.contentObjects[3]!.length, 2);
    expect(info.contentObjects[4]!.length, 2);
    expect(() => stampPdf(src, const [PdfStamp(3, 'q Q')]),
        throwsA(isA<PdfStampException>()));
    expect(() => stampPdf(src, const [PdfStamp(0, 'q Q')]),
        throwsA(isA<PdfStampException>()));
  });

  test('the resources inherit from the parent and gain the font', () {
    final src = _classic();
    final out = stampPdf(src, const [PdfStamp(2, 'BT /LsF 14 Tf ET')]);
    final tail = latin1.decode(out.sublist(src.length));
    /* the redefined page carries its own resources now, the
       inherited font stays, the new ones join */
    expect(tail.contains('/LsF'), true);
    expect(tail.contains('/LsGs'), true);
    expect(tail.contains('/F1'), true);
    expect(tail.contains('/Type /Font /Subtype /Type1 '
        '/BaseFont /Helvetica'), true);
    expect(tail.contains('/BM /Multiply'), true);
    expect(tail.contains('/Contents [ 7 0 R'), true);
  });

  test('the encrypted files answer with an error', () {
    final src = _classic(encrypted: true);
    expect(() => stampPdf(src, const [PdfStamp(1, 'q Q')]),
        throwsA(isA<PdfStampException>()));
  });

  test('the cross reference streams read the same', () {
    final src = _xrefStream();
    final before = readPdfStampInfo(src);
    expect(before.pageObjects, [4]);
    expect(before.contentObjects[4]!, [5]);
    final out = stampPdf(src, const [PdfStamp(1, 'q Q')]);
    expect(out.sublist(0, src.length), src);
    final info = readPdfStampInfo(out);
    expect(info.pageObjects, [4]);
    expect(info.contentObjects[4]!.length, 2);
    expect(info.contentObjects[4]![0], 5);
  });

  test('the embedded fonts land in the update as the Type0 of the glyphs',
      () {
    final src = _classic();
    /* the subset of the fixture: one glyph of the width of 500 */
    final embed = PdfFontEmbed('NotoSans', Uint8List(64), [2],
        {2: 500}, 800, -200, [0, -200, 1000, 800]);
    final out = stampPdf(src, const [PdfStamp(1, 'q Q')],
        embeds: [embed]);
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    /* the Type0, its descendant and its descriptor sit in the
       update */
    expect(tail.contains('/Subtype /Type0'), true);
    expect(tail.contains('/Subtype /CIDFontType2'), true);
    expect(tail.contains('/Type /FontDescriptor'), true);
    expect(tail.contains('/FontFile2'), true);
    expect(tail.contains('/Encoding /Identity-H'), true);
    expect(tail.contains('/CIDToGIDMap /Identity'), true);
    /* the widths of the used glyphs walk in the /W array */
    expect(tail.contains('/W [2 500 ]'), true);
    /* the resources of the page reference the font by its name */
    expect(tail.contains('/LsUNotoSans'), true);
    /* the structure of the pages keeps its law */
    final info = readPdfStampInfo(out);
    expect(info.contentObjects[3]!.length, 2);
  });

  test('the embeds ride the task of the background isolate', () {
    final src = _classic();
    final embed = PdfFontEmbed('Amiri', Uint8List(32), [1], {1: 500},
        800, -200, [0, -200, 1000, 800]);
    final out = stampPdfTask((src, const [PdfStamp(1, 'q Q')], [embed]));
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail.contains('/LsUAmiri'), true);
  });

  /* lot 313: the annotations of the wide runs share the objects
     of the embedded fonts, the appearances reference the family,
     the /ToUnicode maps the ids back to the characters */
  test('the wide words of the annotations paint in the embedded fonts',
      () {
    final src = _classic();
    final embed = PdfFontEmbed('NotoSansSC', Uint8List(64), [77, 78],
        {77: 500, 78: 500}, 800, -200, [0, -200, 1000, 800],
        {77: 0x4f60, 78: 0x597d});
    const annot = PdfAnnot(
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
    );
    final out = stampAnnots(src, [annot], embeds: [embed]);
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    /* the family lands once, every appearance shares it */
    expect(tail.contains('/Subtype /Type0'), true);
    expect(tail.contains('/FontFile2'), true);
    expect(tail.contains('/Encoding /Identity-H'), true);
    /* the map of the text the readers search and copy */
    expect(tail.contains('/ToUnicode'), true);
    expect(tail.contains('<004d> <4f60>'), true);
    /* the appearance paints the glyphs and names the font */
    expect(tail.contains('0 0.1412 0.3725 rg BT /LsUNotoSansSC 14 '
        'Tf 12 36.2000 Td <004d004e> Tj ET '), true);
    /* the fixture keeps its objects under 8: the seats of the
       fonts grow from 8 ( the code allocates them at pdf.size,
       the xref holds no seat 8 ) */
    expect(tail.contains('/LsUNotoSansSC 8 0 R'), true);
  });

  /* lot 313: the save task shapes the wide runs itself, the
     pieces of every run read in the TrueType bytes of the
     assets, the subset of the fixture embeds once */
  test('the save task shapes the wide runs and embeds the subsets',
      () {
    final src = _classic();
    final ttf = buildTtf({0x4f60: 77, 0x597d: 78});
    /* the save task writes in the runs of the annot while it
       shapes them: a const shape would freeze the inner maps
       and lists, the walk would crash, final stays and the
       ignore keeps the analyzer from asking again */
    final annot = PdfAnnot( // ignore: prefer_const_constructors
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 20, 210, 60],
      contents: '你好',
      /* the typewriter tells its words to the readers twice,
         /RC rides with the runs of the save */
      richContents: '<?xml version="1.0"?><body '
          'xmlns="http://www.w3.org/1999/xhtml"><p dir="ltr">'
          '<span style="font-size:14pt;color:#00245f">你好</span>'
          '</p></body>',
      runs: [
        {'tx': '你好', 'fs': 14, 'c': 0x00245F},
      ],
    );
    final out = stampAnnotsSaveTask((
      src,
      [annot.toMap()],
      {'NotoSansSC': ttf},
    ));
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    /* the run read its pieces, the glyphs paint in the subset */
    expect(tail.contains('0 0.1412 0.3725 rg BT /LsUNotoSansSC 14 '
        'Tf 12 36.2000 Td <004d004e> Tj ET '), true);
    /* the subset of the fixture embeds once, its text maps back */
    expect(tail.contains('/Subtype /Type0'), true);
    expect(tail.contains('/FontFile2'), true);
    expect(tail.contains('<004d> <4f60>'), true);
    /* the truth of the words stays in the object */
    expect(tail.contains('/RC'), true);
  });

  /* lot 315: the runs the assets never dressed paint through the
     referenced face of the reader ( the model of Foxit ): the
     file names the face and its Unicode CMap, the codepoints ride
     the stream as UTF-16BE, no byte of any font rides */
  test('the wide words paint in the referenced face of the reader',
      () {
    final src = _classic();
    const annot = PdfAnnot(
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
              {'k': 'NotoSansSC', 'g': [0x4f60, 0x597d], 'w': 2.0},
            ],
          ],
        },
      ],
    );
    final out = stampAnnots(src, [annot],
        refs: {'NotoSansSC': {0x4f60, 0x597d}});
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    /* the face lands once: the name, the predefined CMap, the
       CID collection, no font file */
    expect(tail.contains('/Subtype /Type0'), true);
    expect(tail.contains('/BaseFont /SimSun'), true);
    expect(tail.contains('/Encoding /UniGB-UCS2-H'), true);
    expect(tail.contains('/Ordering (GB1)'), true);
    expect(tail.contains('/FontFile2'), false);
    /* the map of the text keeps the search and the copy whole */
    expect(tail.contains('/ToUnicode'), true);
    expect(tail.contains('<4f60> <4f60>'), true);
    /* the appearance paints the codepoints as UTF-16BE and
       names the face at its seat 8 ( the embeds stay home, the
       reference takes their seats ) */
    expect(tail.contains('0 0.1412 0.3725 rg BT /LsUNotoSansSC 14 '
        'Tf 12 36.2000 Td <4f60597d> Tj ET '), true);
    expect(tail.contains('/LsUNotoSansSC 8 0 R'), true);
  });

  /* lot 315: a font the license refuses still paints: the task
     rides the referenced face, the gap of always dies for the
     CJK, no byte of the refused font rides the update */
  test('the save task rides the referenced face of the refused font',
      () {
    final src = _classic();
    final ttf = buildTtf({0x4f60: 77, 0x597d: 78}, fsType: 0x0002);
    /* same guard as the wide runs above: the save task writes
       in the runs, a const shape would freeze them */
    final annot = PdfAnnot( // ignore: prefer_const_constructors
      subtype: PdfAnnotSubtype.freeText,
      page: 1,
      rect: [10, 20, 210, 60],
      contents: '你好',
      runs: [
        {'tx': '你好', 'fs': 14, 'c': 0x00245F},
      ],
    );
    final out = stampAnnotsSaveTask((
      src,
      [annot.toMap()],
      {'NotoSansSC': ttf},
    ));
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    /* the run painted its codepoints through the face */
    expect(tail.contains('0 0.1412 0.3725 rg BT /LsUNotoSansSC 14 '
        'Tf 12 36.2000 Td <4f60597d> Tj ET '), true);
    expect(tail.contains('/BaseFont /SimSun'), true);
    expect(tail.contains('/Encoding /UniGB-UCS2-H'), true);
    /* the license kept its word: nothing of the font rides */
    expect(tail.contains('/FontFile2'), false);
    expect(tail.contains('<4f60> <4f60>'), true);
  });

  test('a stamp twice chains three cross references', () {
    final src = _classic();
    final once = stampPdf(src, const [PdfStamp(1, 'q Q')]);
    final twice = stampPdf(once, const [PdfStamp(1, 'q Q')]);
    expect(twice.sublist(0, once.length), once);
    final info = readPdfStampInfo(twice);
    expect(info.contentObjects[3]!.length, 3);
    expect(info.contentObjects[3]![0], 6);
    /* the trailer of the second update points at the first one */
    final tail = latin1.decode(twice.sublist(once.length));
    expect(tail.contains('/Prev'), true);
  });

  test('the update trailer carries the /ID ( ISO 32000-1 7.5.5 )', () {
    final plain = _classic();
    final out = stampPdf(plain, const [PdfStamp(1, 'q Q')]);
    final tail = latin1.decode(out.sublist(plain.length));
    /* a file without an /ID gets a fresh pair in its update */
    expect(tail.contains('/ID [ <'), true);
    /* the identity of the original file rides the update along */
    final withId = _classic(withId: true);
    final out2 = stampPdf(withId, const [PdfStamp(1, 'q Q')]);
    final tail2 = latin1.decode(out2.sublist(withId.length));
    expect(
        tail2.contains('/ID [ <00112233445566778899aabbccddeeff> '
            '<cafebabecafebabecafebabecafebabe> ]'),
        true);
  });
}
