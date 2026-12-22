/* Lot 348: the complete rewrite of the save. The choice of the
   10/12: no incremental layer rides the saved file, the bytes
   hold ONE xref stream and no /Prev chain, the second /ID
   regenerates at every save ( the rule of Acrobat and Foxit ),
   the first keeps the identity of the original. The write of
   the destination lands atomic: a temporary sibling, then one
   rename, the target never holds half of the bytes. Pure Dart,
   no engine.
   SPDX-License-Identifier: MIT. */

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/core/backup.dart'
    show writeFileAtomic;
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show kSaveProducer, readInfoDict, saveRewriteTask;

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
}
