/* Lot 304: the text strings of the annotations. The question of
   the accents and the foreign words named three bugs: the
   metadata ( /Contents /T /Subj /RC ) wrote its plain UTF-8,
   the strict readers decode as the PDFDocEncoding and answer
   mojibake ( the spec asks the UTF-16BE with its BOM, 7.9.2.2 );
   our own reader read the bytes as they lie, the round trip of a
   save broke the accents of a comment; the appearance of the
   free text drew the UTF-8 bytes in a base font that reads one
   byte per glyph. The three answers: the metadata writes its
   BOM when the words leave the ASCII, the reader decodes the BOM
   and heals the plain UTF-8 of the wild producers, the content
   streams write the Windows ANSI bytes of the base fonts.
   Pure Dart, no engine.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

/// One tiny classic PDF ( a catalog, one page ), the offsets of
/// its xref table computed the way the writers do. [contents]
/// writes the raw snippet of the /Contents of one annotation:
/// the literal of a wild producer, the hex of Acrobat. Null
/// answers a page without any annotation.
Uint8List _tinyPdf({String? contents}) {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ]'
        '${contents == null ? '' : ' /Annots [ 4 0 R ]'} >>',
    if (contents != null)
      '<< /Type /Annot /Subtype /FreeText '
          '/Rect [ 0 0 200 40 ] /T (Olivier) /F 4 '
          '/Contents $contents >>',
  ];
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 ${objs.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size ${objs.length + 1} /Root 1 0 R >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

void main() {
  group('pdfMetadataString', () {
    test('the plain ASCII keeps its literal of always', () {
      expect(pdfMetadataString('Bonjour'), '(Bonjour)');
      expect(pdfMetadataString('worth (reading)'),
          r'(worth \(reading\))');
    });

    test('the accents travel as the UTF-16BE of the spec', () {
      /* the BOM first, then every UTF-16 unit as its two octal
         bytes: the strict readers ( Acrobat ) answer the words,
         no PDFDocEncoding mojibake again */
      expect(pdfMetadataString('Réponse'),
          r'(\376\377\000\122\000\351\000\160\000\157'
          r'\000\156\000\163\000\145)');
    });
  });

  group('pdfDecodedTextString', () {
    test('the BOM of the UTF-16BE pairs back', () {
      final raw = String.fromCharCodes(
          [0xfe, 0xff, 0x00, 0x52, 0x00, 0xe9, 0x00, 0x70]);
      expect(pdfDecodedTextString(raw), 'Rép');
    });

    test('the plain UTF-8 of the wild producers heals', () {
      final raw = String.fromCharCodes(utf8.encode('Réponse'));
      expect(pdfDecodedTextString(raw), 'Réponse');
    });

    test('the broken sequence keeps its PDFDocEncoding bytes', () {
      /* 0xe9 alone never opens a valid UTF-8 run, the latin
         accents of the old files answer as they lie */
      final raw = String.fromCharCodes([0xe9, 0x31]);
      expect(pdfDecodedTextString(raw), 'é1');
    });

    test('the plain ASCII stays', () {
      expect(pdfDecodedTextString('old note'), 'old note');
    });
  });

  group('pdfWinAnsiString', () {
    test('the accents read one byte per glyph', () {
      expect(pdfWinAnsiString('Réponse'), r'(R\351ponse)');
    });

    test('the letters the page holds nothing for drop', () {
      expect(pdfWinAnsiString('你ok'), '(ok)');
    });
  });

  group('the round trip of the save', () {
    test('the accented words of a free text answer whole', () {
      const text = 'Réponse déjà à Paris 你好';
      final stamped = stampAnnots(_tinyPdf(), [
        const PdfAnnot(
            subtype: PdfAnnotSubtype.freeText,
            page: 1,
            rect: [10, 40, 190, 80],
            contents: text,
            author: 'Olivíá'),
      ]);
      final raw = String.fromCharCodes(stamped);
      /* the metadata rides its BOM, the operand of the
         appearance reads the Windows ANSI bytes of the base
         font, no UTF-8 pair anywhere */
      expect(raw, contains(r'/Contents (\376\377'));
      expect(raw, contains(r'(R\351ponse d\351j\340 \340 Paris )'));
      expect(raw, isNot(contains(r'\303\251')));
      /* the words read back whole, the accents and the Chinese
         of the round trip survive */
      final back = readAnnots(stamped);
      expect(back.length, 1);
      expect(back.first.contents, text);
      expect(back.first.author, 'Olivíá');
    });
  });

  group('the foreign files read back', () {
    test('the hex UTF-16BE of Acrobat answers its words', () {
      final seats = readAnnotSeats(_tinyPdf(contents: '<FEFF005200E900E9>'));
      expect(seats.length, 1);
      expect(seats.first.value.contents, 'Réé');
      expect(seats.first.value.author, 'Olivier');
    });

    test('the plain UTF-8 of our old saves heals', () {
      final seats =
          readAnnotSeats(_tinyPdf(contents: r'(R\303\251ponse)'));
      expect(seats.first.value.contents, 'Réponse');
    });

    test('the plain PDFDocEncoding answers as it lies', () {
      final seats =
          readAnnotSeats(_tinyPdf(contents: r'(R\351ponse)'));
      expect(seats.first.value.contents, 'Réponse');
    });
  });
}
