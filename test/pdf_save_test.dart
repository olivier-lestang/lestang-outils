/* Lot 582: the pdf_save family walks one file. Every original
   file keeps its header, its tests and its assertions
   verbatim below; its top-level declarations walk the
   top level of this file ( the lesson of the lot 581: a
   const demoted to a local of a closure reddens the
   analyze ), a colliding name walks the prefix of the
   original lot of its file. The ceiling pin of the
   living comment walks here too (3 sources, 311-582).
   SPDX-License-Identifier: MIT. */

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/screen.dart' show isUncPath, strandedFromOf;
import 'dart:convert';
import 'dart:typed_data';
import 'package:lestang_outils/features/pdf_docinfo/pdf_docinfo.dart' show scanDocInfo;
import 'package:lestang_outils/pdf_format/pdf_annots.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart' show compressPdfTask, kSaveProducer, readAnnotSeats, readAnnots, readInfoDict, stampAnnots, stampSaveInfo, saveRewriteTask;
import 'dart:io';
import 'package:lestang_outils/core/backup.dart' show writeFileAtomic;

// original file: pdf_save_info_test.dart ( declarations hoisted, lot 582 )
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

// original file: pdf_save_rewrite_test.dart ( declarations hoisted, lot 582 )
/// One tiny classic PDF ( a catalog, one page ) whose /Info
/// carries the words of another producer and whose trailer walks
/// an /ID pair, the offsets of its xref table computed the way
/// the writers do.
Uint8List _idPdf() {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
    '<< /Title (KIP Air-Fry) /Creator (Foxit PDF Editor 9.0) '
        '/Producer (Foxit PDF Editor 9.0) >>',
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
  body.write('trailer << /Size 5 /Root 1 0 R /Info 4 0 R /ID [ '
      '<00112233445566778899aabbccddeeff> '
      '<ffeeddccbbaa99887766554433221100> ] >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

/// One tiny ENCRYPTED classic PDF ( a catalog, one page, a
/// /Standard filter the app never recalculates ): the save of
/// the lot 348 answers the file it cannot rewrite verbatim (
/// lot 355 ).
Uint8List _encPdf() {
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
    '<< /Title (Locked) >>',
    '<< /Filter /Standard /V 1 /R 2 '
        '/O (0123456789abcdef01234567) '
        '/U (fedcba9876543210fedcba98) /P -1 >>',
  ];
  final body = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objs.length; i++) {
    offsets.add(body.length);
    body.write('${i + 1} 0 obj ${objs[i]} endobj\n');
  }
  final xrefAt = body.length;
  body.write('xref\n0 6\n0000000000 65535 f \n');
  for (final o in offsets) {
    body.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  body.write('trailer << /Size 6 /Root 1 0 R /Encrypt 5 0 R >>\n'
      'startxref\n$xrefAt\n%%EOF\n');
  return Uint8List.fromList(body.toString().codeUnits);
}

void main() {
  group('pdf save follow', () {
    // original file: pdf_save_follow_test.dart
    /* The follow of the lot 363: the file the user chose becomes the
       file of the tab, the memory of the home left behind arms only
       when the old home answered unreachable.
       SPDX-License-Identifier: MIT. */
    test('a UNC path answers true', () {
      expect(isUncPath('\\\\FREEBOX\\Partage\\doc.pdf'), isTrue);
      expect(isUncPath('//FREEBOX/Partage/doc.pdf'), isTrue);
    });

    test('a local drive answers false', () {
      expect(isUncPath('C:\\Users\\olivl\\doc.pdf'), isFalse);
      expect(isUncPath('doc.pdf'), isFalse);
    });

    test('the memory arms only for an unreachable network home', () {
      expect(
          strandedFromOf(
              '\\\\FREEBOX\\p\\doc.pdf', 'C:\\d\\doc.pdf', false),
          '\\\\FREEBOX\\p\\doc.pdf');
      expect(
          strandedFromOf(
              '\\\\FREEBOX\\p\\doc.pdf', 'C:\\d\\doc.pdf', true),
          isNull);
      expect(strandedFromOf('C:\\old\\doc.pdf', 'C:\\d\\doc.pdf', false),
          isNull);
      expect(strandedFromOf('C:\\doc.pdf', 'C:\\doc.pdf', false), isNull);
    });
  });

  group('pdf save info', () {
    // original file: pdf_save_info_test.dart
    /* Lot 324: the signature of the save. The stamper writes the
       Producer and the ModDate of the editor into the /Info of the
       file ( the market convention of Acrobat, Foxit and
       PDF-XChange: the tool that wrote the last bytes answers for
       them ), everything else crosses untouched. The update rides
       the incremental append, the original bytes never move, the
       readers walk the chain. Pure Dart, no engine.
       SPDX-License-Identifier: MIT. */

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
  });

  group('pdf save rewrite', () {
    // original file: pdf_save_rewrite_test.dart
    /* Lot 348: the complete rewrite of the save. The choice of the
       10/12: no incremental layer rides the saved file, the bytes
       hold ONE xref stream and no /Prev chain, the second /ID
       regenerates at every save ( the rule of Acrobat and Foxit ),
       the first keeps the identity of the original. The write of
       the destination lands atomic: a temporary sibling, then one
       rename, the target never holds half of the bytes. Pure Dart,
       no engine.
       SPDX-License-Identifier: MIT. */

    test('the save of an encrypted file answers its own bytes', () {
      final src = _encPdf();
      final out = saveRewriteTask((src, "D:20261210220300+01'00'"));
      expect(out.length, src.length);
      expect(String.fromCharCodes(out), String.fromCharCodes(src));
    });

    test('the save rewrites completely, the second id regenerates', () {
      final src = _idPdf();
      final out1 = saveRewriteTask((src, "D:20261210220000+01'00'"));
      final out2 = saveRewriteTask((src, "D:20261210220100+01'00'"));
      /* the shape of the choice of the 10/12: ONE cross reference
         stream, no /Prev chain, one %%EOF, the layers of the
         source and of the signature drop away */
      final t1 = String.fromCharCodes(out1);
      expect(t1.contains('/Type /XRef'), isTrue);
      expect(t1.contains('/Prev'), isFalse);
      expect('%%EOF'.allMatches(t1).length, 1);
      /* the words of the lot 324 crossed the rewrite: the stamper
         reads its own answer back */
      final info = readInfoDict(out1);
      expect(info, isNotNull);
      expect(info!['Producer'], kSaveProducer);
      expect(info['ModDate'], "D:20261210220000+01'00'");
      expect(info['Title'], 'KIP Air-Fry');
      /* the /ID of the trailer: the first string keeps the
         identity of the original, the second regenerates at every
         save */
      RegExpMatch idOf(Uint8List b) => RegExp(
              r'/ID \[ <([0-9a-f]+)> <([0-9a-f]+)> \]')
          .firstMatch(String.fromCharCodes(b))!;
      expect(idOf(out1).group(1), '00112233445566778899aabbccddeeff');
      final second1 = idOf(out1).group(2)!;
      final second2 = idOf(out2).group(2)!;
      expect(second1, isNot(second2));
      expect(second1.length, 32);
      expect(second2.length, 32);
    });

    test('the atomic write replaces the target, no sibling stays', () async {
      final dir = await Directory.systemTemp.createTemp('lestang-348-');
      addTearDown(() => dir.delete(recursive: true));
      final target = File('${dir.path}/out.pdf');
      await target.writeAsBytes(const [1, 2, 3], flush: true);
      await writeFileAtomic(
        target.path, const [4, 5, 6, 7],
        temporaryDirectory: () async => dir);
      expect(await target.readAsBytes(), const [4, 5, 6, 7]);
      final siblings = <String>[];
      await for (final e in dir.list()) {
        siblings.add(e.uri.pathSegments.last);
      }
      expect(siblings, ['out.pdf']);
    });

    test('a wild file answers its own bytes', () {
      final wild = Uint8List.fromList('not a pdf at all'.codeUnits);
      final out = saveRewriteTask((wild, "D:20261210220200+01'00'"));
      expect(out, wild);
    });
  });
}
