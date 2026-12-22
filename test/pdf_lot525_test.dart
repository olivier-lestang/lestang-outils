/* Lot 525: the native XMP update, the /Decode guard of the direct
   road and the bare render of the realign. The save keeps the
   metadata honest: the words the readers that prefer the XMP flow
   display ( Acrobat first ) answer the same producer and the same
   moment as /Info, through the native core the rule of Olivier
   owns ( every treatment of the PDF files lives in C++ ). The gate
   of the direct DCT road walks the native policy core too ( the
   /Decode array of an inverted scan never answers a negative
   slice ), the render of the realign asks the bare page ( the live
   annotations of the replaced pages never cook twice ) and the
   source pins keep the wiring in one place.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart'
    show ocrRealignDirectEligible, realignDirectRoadEligible;
import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show inspectPdfRealignPages, kSaveProducer, readInfoDict, stampSaveInfo;
import 'package:lestang_outils/pdf_format/pdf_xmp.dart';

const String _saved = "D:20261220150405+01'00'";
const String _iso = '2026-12-20T15:04:05+01:00';

/// One synthetic XMP flow: the description declares the namespaces
/// the core owns and carries the three fields, every piece may
/// miss.
String _description({
  bool withModify = true,
  bool withMetadata = true,
  bool withProducer = true,
  bool withXmpNs = true,
  bool withPdfNs = true,
}) {
  final b = StringBuffer('<rdf:RDF '
      'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
      '<rdf:Description rdf:about=""');
  if (withXmpNs) b.write(' xmlns:xmp="http://ns.adobe.com/xap/1.0/"');
  if (withPdfNs) b.write(' xmlns:pdf="http://ns.adobe.com/pdf/1.3/"');
  b.write('>\n');
  if (withModify) b.write('<xmp:ModifyDate>1111</xmp:ModifyDate>\n');
  if (withMetadata) b.write('<xmp:MetadataDate>1111</xmp:MetadataDate>\n');
  if (withProducer) b.write('<pdf:Producer>Old Tool</pdf:Producer>\n');
  b.write('</rdf:Description>\n</rdf:RDF>');
  return b.toString();
}

Uint8List _flow(String s) => Uint8List.fromList(utf8.encode(s));

/// A minimal JPEG marker sequence with a SOF0 header, the same
/// synthetic frame the lot 523 walks.
Uint8List _jpeg(int width, int height, {int components = 3}) =>
    Uint8List.fromList(<int>[
      0xff, 0xd8,
      0xff, 0xc0, 0x00, 0x11, 0x08,
      (height >> 8) & 0xff, height & 0xff,
      (width >> 8) & 0xff, width & 0xff,
      components,
      0x01, 0x11, 0x00,
      0x02, 0x11, 0x00,
      0x03, 0x11, 0x00,
      0xff, 0xd9,
    ]);

/// One scanned page whose single full-page image may carry the
/// /Decode table of the inverted scans, the plain DCT span of the
/// lot 523 answers the inspection.
Uint8List _scanPagePdf({bool decode = false, bool arrayFilter = false}) {
  final jpeg = _jpeg(4, 2);
  final filter = arrayFilter ? '/Filter [/DCTDecode]' : '/Filter /DCTDecode';
  final decodeWords = decode ? '/Decode [1 0 1 0 1 0] ' : '';
  final out = BytesBuilder();
  void ascii(String value) => out.add(latin1.encode(value));
  final offsets = <int, int>{};
  void object(int number, String dictionary, [Uint8List? data]) {
    offsets[number] = out.length;
    ascii('$number 0 obj\n');
    if (data == null) {
      ascii('$dictionary\nendobj\n');
    } else {
      ascii('$dictionary\nstream\n');
      out.add(data);
      ascii('\nendstream\nendobj\n');
    }
  }
  ascii('%PDF-1.4\n');
  object(1, '<< /Type /Catalog /Pages 2 0 R >>');
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
      '/Resources << /XObject << /Im1 5 0 R >> >> /Contents 4 0 R >>');
  const content = 'q\n200 0 0 100 0 0 cm\n/Im1 Do\nQ\n';
  object(4, '<< /Length ${latin1.encode(content).length} >>',
      Uint8List.fromList(latin1.encode(content)));
  object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 $decodeWords$filter '
      '/Length ${jpeg.length} >>', jpeg);
  final xrefAt = out.length;
  ascii('xref\n0 6\n0000000000 65535 f \n');
  for (var number = 1; number <= 5; number++) {
    ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
  }
  ascii('trailer << /Size 6 /Root 1 0 R >>\n');
  ascii('startxref\n$xrefAt\n%%EOF\n');
  return out.toBytes();
}

/// One tiny PDF whose catalog owns a /Metadata stream: the XMP flow
/// carries the words of a stale producer, plain or flate.
Uint8List _xmpPdf({bool flate = false}) {
  const xmp = '<?xpacket begin="" id="W5M0MpCehiHzreSzNTczkc9d"?>\n'
      '<x:xmpmeta xmlns:x="adobe:ns:meta/">\n'
      '<rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
      '<rdf:Description rdf:about="" '
      'xmlns:xmp="http://ns.adobe.com/xap/1.0/" '
      'xmlns:pdf="http://ns.adobe.com/pdf/1.3/">\n'
      '<xmp:ModifyDate>2023-06-01T09:00:00+02:00</xmp:ModifyDate>\n'
      '<xmp:MetadataDate>2023-06-01T09:00:00+02:00</xmp:MetadataDate>\n'
      '<pdf:Producer>Stale Producer 9.0</pdf:Producer>\n'
      '</rdf:Description>\n'
      '</rdf:RDF>\n'
      '</x:xmpmeta>\n'
      '<?xpacket end="w"?>\n';
  final flow = flate
      ? Uint8List.fromList(ZLibCodec(level: 9).encode(utf8.encode(xmp)))
      : Uint8List.fromList(utf8.encode(xmp));
  final filter = flate ? '/Filter /FlateDecode ' : '';
  final out = BytesBuilder();
  void ascii(String value) => out.add(latin1.encode(value));
  final offsets = <int, int>{};
  void object(int number, String dictionary, [Uint8List? data]) {
    offsets[number] = out.length;
    ascii('$number 0 obj\n');
    if (data == null) {
      ascii('$dictionary\nendobj\n');
    } else {
      ascii('$dictionary\nstream\n');
      out.add(data);
      ascii('\nendstream\nendobj\n');
    }
  }
  ascii('%PDF-1.4\n');
  object(1, '<< /Type /Catalog /Pages 2 0 R /Metadata 5 0 R >>');
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] >>');
  object(4, '<< /Producer (Stale Producer 9.0) >>');
  object(5,
      '<< /Type /Metadata /Subtype /XML $filter/Length ${flow.length} >>',
      flow);
  final xrefAt = out.length;
  ascii('xref\n0 6\n0000000000 65535 f \n');
  for (var number = 1; number <= 5; number++) {
    ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
  }
  ascii('trailer << /Size 6 /Root 1 0 R /Info 4 0 R >>\n');
  ascii('startxref\n$xrefAt\n%%EOF\n');
  return out.toBytes();
}

/// The same tiny PDF without any XMP: the bytes of always.
Uint8List _plainPdf() {
  final out = BytesBuilder();
  void ascii(String value) => out.add(latin1.encode(value));
  final offsets = <int>[];
  final objs = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [ 3 0 R ] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [ 0 0 612 792 ] >>',
  ];
  ascii('%PDF-1.4\n');
  for (final o in objs) {
    offsets.add(out.length);
    ascii('${offsets.length} 0 obj $o endobj\n');
  }
  final xrefAt = out.length;
  ascii('xref\n0 4\n0000000000 65535 f \n');
  for (final o in offsets) {
    ascii('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  ascii('trailer << /Size 4 /Root 1 0 R >>\n');
  ascii('startxref\n$xrefAt\n%%EOF\n');
  return out.toBytes();
}

void main() {
  test('the twin updates the three fields of the honesty', () {
    final out =
        pdfXmpUpdateTwin(_flow(_description()), producer: kSaveProducer,
            modifyDate: _iso);
    expect(out, isNotNull);
    final s = utf8.decode(out!);
    expect(s, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
    expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
    expect(s, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
    expect(s.contains('1111'), isFalse);
    expect(s.contains('Old Tool'), isFalse);
  });

  test('the missing fields walk in behind their description', () {
    final out = pdfXmpUpdateTwin(
        _flow(_description(
            withModify: false, withMetadata: false, withProducer: false)),
        producer: kSaveProducer,
        modifyDate: _iso);
    expect(out, isNotNull);
    final s = utf8.decode(out!);
    expect(s, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
    expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
    expect(s, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
  });

  test('a namespace nobody declares leaves its field alone', () {
    final out = pdfXmpUpdateTwin(
        _flow(_description(
            withModify: false, withMetadata: false, withProducer: false,
            withPdfNs: false)),
        producer: kSaveProducer,
        modifyDate: _iso);
    expect(out, isNotNull);
    final s = utf8.decode(out!);
    expect(s, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
    expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
    expect(s.contains('<pdf:Producer>'), isFalse);
  });

  test('a flow without the namespaces answers null, nothing walks', () {
    final flow = _flow('<rdf:RDF '
        'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
        '<rdf:Description rdf:about="" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/">\n'
        '<dc:title>KeepMe</dc:title>\n</rdf:Description>\n</rdf:RDF>');
    expect(pdfXmpUpdateTwin(flow, producer: kSaveProducer, modifyDate: _iso),
        isNull);
  });

  test('the producer escapes its entities on the way in', () {
    final out = pdfXmpUpdateTwin(_flow(_description()),
        producer: 'A&B<C>', modifyDate: _iso);
    expect(out, isNotNull);
    expect(utf8.decode(out!),
        contains('<pdf:Producer>A&amp;B&lt;C&gt;</pdf:Producer>'));
  });

  test('an open element without its close never walks twice', () {
    final flow = _flow('<rdf:RDF '
        'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
        '<rdf:Description rdf:about="" '
        'xmlns:xmp="http://ns.adobe.com/xap/1.0/">\n'
        '<xmp:ModifyDate>1111\n</rdf:Description>\n</rdf:RDF>');
    final out =
        pdfXmpUpdateTwin(flow, producer: kSaveProducer, modifyDate: _iso);
    expect(out, isNotNull);
    final s = utf8.decode(out!);
    expect(s, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
    expect(s, contains('<xmp:ModifyDate>1111'));
    expect(s.contains('<xmp:ModifyDate>$_iso'), isFalse);
  });

  test('the contract walks the fixtures on both roads', () {
    /* pdfXmpUpdate rides the native core when the symbol resolves
       ( the PDFX_LIB of the CI ) and the twin otherwise, the loop
       proves the two roads answer the same bytes on every fixture,
       so the fallback never changes a word. */
    final fixtures = <Uint8List>[
      _flow(_description()),
      _flow(_description(withModify: false, withMetadata: false)),
      _flow(_description(withProducer: false, withPdfNs: false)),
      _flow(_description(withXmpNs: false, withPdfNs: false)),
      _flow('<rdf:RDF '
          'xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
          '<rdf:Description rdf:about="" '
          'xmlns:dc="http://purl.org/dc/elements/1.1/">\n'
          '<dc:title>KeepMe</dc:title>\n</rdf:Description>\n</rdf:RDF>'),
      Uint8List(0),
    ];
    for (final flow in fixtures) {
      for (final producer in ['', kSaveProducer, 'A&B<C>']) {
        for (final date in ['', _iso]) {
          final native = pdfXmpUpdate(flow,
              producer: producer, modifyDate: date);
          final twin = pdfXmpUpdateTwin(flow,
              producer: producer, modifyDate: date);
          if (native == null || twin == null) {
            expect(native, isNull, reason: 'the roads disagree on null');
            expect(twin, isNull, reason: 'the roads disagree on null');
          } else {
            expect(utf8.decode(native), utf8.decode(twin),
                reason: 'the roads disagree on the bytes');
          }
        }
      }
    }
  });

  test('the pdf date answers its iso twin', () {
    expect(xmpIsoDateOfPdfDate(_saved), _iso);
    expect(xmpIsoDateOfPdfDate('D:20261220150405Z'),
        '2026-12-20T15:04:05Z');
    expect(xmpIsoDateOfPdfDate("D:20261220150405+01'00'"),
        '2026-12-20T15:04:05+01:00');
    expect(xmpIsoDateOfPdfDate('20261220150405'), '2026-12-20T15:04:05Z');
    expect(xmpIsoDateOfPdfDate('D:202612'), isNull);
    expect(xmpIsoDateOfPdfDate('wild'), isNull);
  });

  test('the realign contract: the native gate and the twin agree', () {
    /* realignDirectRoadEligible rides the native policy core when
       the export resolves ( the PDFP_LIB of the CI ) and the pure
       gate of the lot 523 otherwise, the grid proves the two roads
       answer the same word on every shape, decode table included. */
    final sizes = <List<int>>[
      [2480, 3507],
      [4, 2],
      [4000, 4000],
      [1024, 0],
      [0, 768],
    ];
    final pages = <List<double>>[
      [595.0, 842.0],
      [200.0, 100.0],
      [400.0, 400.0],
      [0.0, 842.0],
    ];
    for (final img in sizes) {
      for (final page in pages) {
        for (final hasDecode in [false, true]) {
          final road = realignDirectRoadEligible(
              imageHasDecode: hasDecode,
              imageWidth: img[0],
              imageHeight: img[1],
              pageWidthPt: page[0],
              pageHeightPt: page[1]);
          final twin = !hasDecode &&
              ocrRealignDirectEligible(img[0], img[1], page[0], page[1]);
          expect(road, twin,
              reason: 'the roads disagree on ${img[0]}x${img[1]} '
                  'on ${page[0]}x${page[1]} decode=$hasDecode');
          if (hasDecode) expect(road, isFalse);
        }
      }
    }
  });

  test('the inspection reports the /Decode table of the image', () {
    final plain = inspectPdfRealignPages(_scanPagePdf(), const <int>[1])
        .single;
    expect(plain.ok, isTrue);
    expect(plain.imageHasDecode, isFalse);
    expect(plain.jpegOffset, greaterThan(0));
    /* the small scan reads like its page: the direct road answers */
    expect(
        realignDirectRoadEligible(
            imageHasDecode: plain.imageHasDecode,
            imageWidth: plain.imageWidth,
            imageHeight: plain.imageHeight,
            pageWidthPt: plain.widthPt,
            pageHeightPt: plain.heightPt),
        isTrue);
    final inverted = inspectPdfRealignPages(
        _scanPagePdf(decode: true), const <int>[1]).single;
    expect(inverted.ok, isTrue);
    /* the span answers even with the table: the gate refuses it */
    expect(inverted.imageHasDecode, isTrue);
    expect(inverted.jpegOffset, greaterThan(0));
    expect(
        realignDirectRoadEligible(
            imageHasDecode: inverted.imageHasDecode,
            imageWidth: inverted.imageWidth,
            imageHeight: inverted.imageHeight,
            pageWidthPt: inverted.widthPt,
            pageHeightPt: inverted.heightPt),
        isFalse);
    final array = inspectPdfRealignPages(
        _scanPagePdf(arrayFilter: true), const <int>[1]).single;
    expect(array.ok, isTrue);
    expect(array.imageHasDecode, isFalse);
    expect(array.jpegOffset, 0);
  });

  test('the save keeps the xmp flow honest, plain or flate', () {
    for (final flate in [false, true]) {
      final src = _xmpPdf(flate: flate);
      final out = stampSaveInfo(src, _saved);
      /* the info keeps its honesty */
      final info = readInfoDict(out);
      expect(info!['Producer'], kSaveProducer);
      expect(info['ModDate'], _saved);
      final text = latin1.decode(out);
      /* the update rides three rows: the info, the new metadata
         stream, the catalog copy that points at it */
      expect(text, contains('xref\n6 3\n'));
      expect(text, contains('/Root 8 0 R'));
      expect(text, contains('/Info 6 0 R'));
      expect(text, contains('/Metadata 7 0 R'));
      /* the new metadata stream answers the words of the save */
      final objAt = text.indexOf('7 0 obj');
      expect(objAt, greaterThan(0));
      final streamAt = text.indexOf('stream\n', objAt);
      final endAt = text.indexOf('\nendstream', streamAt);
      final packed = out.sublist(streamAt + 'stream\n'.length, endAt);
      final flow = utf8.decode(ZLibCodec().decode(packed));
      expect(flow, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
      expect(flow, contains('<xmp:ModifyDate>$_iso</xmp:ModifyDate>'));
      expect(flow, contains('<xmp:MetadataDate>$_iso</xmp:MetadataDate>'));
      expect(flow.contains('Stale Producer 9.0'), isFalse);
      /* the original bytes never move: the info of the fixture and
         its old flow stay, the update adds no stale word ( the
         flate of the fixture keeps its old flow compressed, only
         the plain words of the info answer the count ) */
      expect('Stale Producer 9.0'.allMatches(text).length, flate ? 1 : 2);
      /* the second save walks the chain: the catalog of the update
         answers and its metadata updates again */
      const second = "D:20261221090000+01'00'";
      final again = stampSaveInfo(out, second);
      final text2 = latin1.decode(again);
      expect(text2, contains('xref\n9 3\n'));
      expect(text2, contains('/Root 11 0 R'));
      final objAt2 = text2.indexOf('10 0 obj');
      expect(objAt2, greaterThan(0));
      final streamAt2 = text2.indexOf('stream\n', objAt2);
      final endAt2 = text2.indexOf('\nendstream', streamAt2);
      final packed2 =
          again.sublist(streamAt2 + 'stream\n'.length, endAt2);
      final flow2 = utf8.decode(ZLibCodec().decode(packed2));
      expect(flow2,
          contains('<xmp:ModifyDate>2026-12-21T09:00:00+01:00'
              '</xmp:ModifyDate>'));
      expect(flow2, contains('<pdf:Producer>$kSaveProducer</pdf:Producer>'));
    }
  });

  test('a file without xmp answers the bytes of always', () {
    final out = stampSaveInfo(_plainPdf(), _saved);
    final info = readInfoDict(out);
    expect(info!['Producer'], kSaveProducer);
    expect(info['ModDate'], _saved);
    final text = latin1.decode(out);
    expect(text, contains('xref\n4 1\n'));
    expect(text, contains('/Root 1 0 R'));
    expect(text, contains('/Info 4 0 R'));
    expect(text.contains('/Type /Metadata'), isFalse);
  });

  test('the sources pin the native walk and the wiring', () {
    final header = File('native/pdf_xmp/pdf_xmp.h').readAsStringSync();
    expect(header, contains('PDFX_EXPORT int pdfx_update_metadata('));
    expect(header, contains('PDFX_ERR_CAPACITY = -2'));
    final core = File('native/pdf_xmp/pdf_xmp.cpp').readAsStringSync();
    expect(core,
        contains('int replaceInner(std::string* s, const char* open,'));
    final policy = File('native/pdf_policy/pdf_policy.h').readAsStringSync();
    expect(policy,
        contains('PDFP_EXPORT int pdfp_realign_direct_eligible('));
    final policyCore =
        File('native/pdf_policy/pdf_policy.cpp').readAsStringSync();
    expect(policyCore, contains('hasDecodeArray != 0'));
    final dart = File('lib/pdf_format/pdf_xmp.dart').readAsStringSync();
    expect(dart, contains('typedef _UpdateD = int Function('));
    final plan =
        File('lib/pdf_editor/ocr/ocr_realign_plan.dart').readAsStringSync();
    expect(plan, contains('bool realignDirectRoadEligible('));
    expect(plan,
        contains("lib.lookupFunction<_EligC, _EligD>("));
    expect(plan, contains("'pdfp_realign_direct_eligible'"));
    final screen = File('lib/pdf_editor/screen.dart').readAsStringSync();
    expect(screen,
        contains('show kRealignJpegQuality, realignDirectRoadEligible;'));
    final screenOcr =
        File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
    expect(screenOcr, contains('annotations: false'));
    expect(screenOcr,
        contains("imageHasDecode: raw['imageHasDecode'] == true,"));
    final stamper =
        File('lib/pdf_format/pdf_stamper.dart').readAsStringSync();
    expect(stamper,
        contains("imageHasDecode = image.dict['Decode'] != null;"));
    /* the flow the reader hands over is already decoded: the flate
       of the filter never cooks twice */
    expect(stamper, contains('final flow = meta.data;'));
    expect(stamper,
        contains("import 'package:lestang_outils/pdf_format/pdf_xmp.dart'"));
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    /* the lot 534 moved the path to GITHUB_ENV, the compiles and
       the tests answer separate steps */
    expect(ci, contains(r'"PDFX_LIB=$RUNNER_TEMP/libpdfx.so" >> "$GITHUB_ENV"'));
    expect(ci, contains('native/pdf_xmp/pdf_xmp_smoke.cpp'));
    expect(ci, contains('lot-525-xmp-native-decode-guard'));
    expect(ci, contains('311-552'));
    final win = File('windows/runner/CMakeLists.txt').readAsStringSync();
    expect(win,
        contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_xmp/pdf_xmp.cpp"'));
    final linux = File('linux/runner/CMakeLists.txt').readAsStringSync();
    expect(linux,
        contains(r'"${CMAKE_SOURCE_DIR}/../native/pdf_xmp/pdf_xmp.cpp"'));
  });
}

