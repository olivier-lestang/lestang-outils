/* Lot 324: the signature of the save. The stamper writes the
   Producer and the ModDate of the editor into the /Info of the
   file ( the market convention of Acrobat, Foxit and
   PDF-XChange: the tool that wrote the last bytes answers for
   them ), everything else crosses untouched. The update rides
   the incremental append, the original bytes never move, the
   readers walk the chain. Pure Dart, no engine.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart'
    show scanDocInfo;
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show compressPdfTask, kSaveProducer, readAnnotSeats, readAnnots,
    readInfoDict, stampAnnots, stampSaveInfo;

/// One tiny classic PDF ( a catalog, one page ) whose /Info
/// carries the words of another producer, the offsets of its
/// xref table computed the way the writers do.
Uint8List _infoPdf() {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
    '<< /Title (KIP Air-Fry) /Author (Olivier) /Subject (Recette) '
        '/Creator (Foxit PDF Editor 9.0) '
        '/Producer (Foxit PDF Editor 9.0) '
        "/CreationDate (D:20230101090000+01'00') "
        "/ModDate (D:20230601090000+01'00') >>",
  ];
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 5\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size 5 /Root 1 0 R /Info 4 0 R >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

/// The same tiny PDF without any /Info: a scanner export, the
/// plain words of nobody.
Uint8List _plainPdf() {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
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
  const saved =
      "D:20261209120000+01'00'";

  test('the save signs the producer and the moment, the author '
      'keeps his words', () {
    final out = stampSaveInfo(_infoPdf(), saved);
    /* the two fields of the save */
    final info = readInfoDict(out);
    expect(info, isNotNull);
    expect(info!['Producer'], kSaveProducer);
    expect(info['ModDate'], saved);
    expect(kSaveProducer, 'Lestang PDF Editor 1.7.26');
    /* everything else crosses untouched */
    expect(info['Title'], 'KIP Air-Fry');
    expect(info['Author'], 'Olivier');
    expect(info['Subject'], 'Recette');
    expect(info['Creator'], 'Foxit PDF Editor 9.0');
    expect(info['CreationDate'], "D:20230101090000+01'00'");
    /* the original bytes never move: the update appends */
    final text = latin1.decode(out);
    expect(text.indexOf('Foxit PDF Editor 9.0'), lessThan(
        text.lastIndexOf('Foxit PDF Editor 9.0')));
    expect(text.lastIndexOf('(Lestang PDF Editor 1.7.26)'), greaterThan(
        text.indexOf('%%EOF')));
  });

  test('a file without /Info grows one', () {
    expect(readInfoDict(_plainPdf()), isNull);
    final info = readInfoDict(stampSaveInfo(_plainPdf(), saved))!;
    expect(info.length, 2);
    expect(info['Producer'], kSaveProducer);
    expect(info['ModDate'], saved);
  });

  test('the annots update keeps the signature of the save', () {
    /* the annots trailer drops the /Info key: the chain walks to
       the signature of the save, a saved file never loses its
       producer under an annotation */
    final infoSaved = stampSaveInfo(_infoPdf(), saved);
    final stamped = stampAnnots(infoSaved, [
      const PdfAnnot(
          subtype: PdfAnnotSubtype.square,
          page: 1,
          rect: [10, 40, 40, 80],
          author: 'Test',
          modified: "D:20261209120100+01'00'"),
    ]);
    expect(readAnnots(stamped).length, 1);
    final info = readInfoDict(stamped);
    expect(info, isNotNull);
    expect(info!['Producer'], kSaveProducer);
    expect(info['ModDate'], saved);
    /* the seats of a new save ride behind: save on save, the
       values never move */
    final again = stampSaveInfo(stamped, saved);
    final second = readInfoDict(again)!;
    expect(second['Producer'], kSaveProducer);
    expect(second['ModDate'], saved);
    expect(readAnnots(again).length, 1);
  });

  test('the panel reads the producer of TODAY, never the replaced '
      'one', () {
    /* the display walks the skeleton text: the saves stack their
       dictionaries at the end, the newest wins ( lot 324 ) */
    final raw = latin1.decode(stampSaveInfo(_infoPdf(), saved));
    final doc = scanDocInfo(raw);
    expect(doc.producer, 'Lestang PDF Editor 1.7.26');
    expect(doc.modDate, saved);
    expect(doc.title, 'KIP Air-Fry');
    expect(doc.creator, 'Foxit PDF Editor 9.0');
    expect(doc.creationDate, "D:20230101090000+01'00'");
  });

  test('a wild file answers its own bytes', () {
    final broken = Uint8List.fromList('not a pdf at all'.codeUnits);
    expect(stampSaveInfo(broken, saved), same(broken));
  });

  test('the signature rides on a compressed file ( the /Info '
      'lives inside an object stream )', () {
    /* the export of the annotated copy signs BEHIND the compress:
       the xref stream files of Foxit and PDF-XChange answer the
       same walk, the dictionary of their /Info sits compressed */
    final compressed = compressPdfTask(_infoPdf());
    expect(latin1.decode(compressed).contains('/Type /XRef'), isTrue);
    final signed = stampSaveInfo(compressed, saved);
    final info = readInfoDict(signed);
    expect(info, isNotNull);
    expect(info!['Producer'], kSaveProducer);
    expect(info['ModDate'], saved);
    expect(info['Title'], 'KIP Air-Fry');
    /* the pages of the compressed file still answer */
    expect(readAnnotSeats(signed).length, 0);
  });
}
