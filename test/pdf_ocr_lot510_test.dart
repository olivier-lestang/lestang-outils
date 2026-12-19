/* Lot 510: pixel realign planning, protocol and incremental PDF writing.
   The fixtures are deliberately small and use a classic xref table, so the
   tests exercise the writer without a native worker or a PDF plugin. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_worker_protocol.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

/// A minimal JPEG marker sequence with a SOF0 header. The writer checks the
/// dimensions and hash, not the entropy-coded scan, so this is a valid fixture
/// for the byte-level contract.
Uint8List _jpeg(int width, int height) => Uint8List.fromList([
      0xff, 0xd8,
      0xff, 0xc0, 0x00, 0x11, 0x08,
      (height >> 8) & 0xff, height & 0xff,
      (width >> 8) & 0xff, width & 0xff,
      0x03,
      0x01, 0x11, 0x00,
      0x02, 0x11, 0x00,
      0x03, 0x11, 0x00,
      0xff, 0xd9,
    ]);

/// One scanned page: a full MediaBox image is the last painted content. The
/// optional covered text and RG operator exercise the conservative lexer.
Uint8List _scanPdf(
    {bool coveredText = false,
    bool group = false,
    bool unknownKey = false,
    bool clipping = false}) {
  final jpeg = _jpeg(4, 2);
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
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 '
      '/Resources << /XObject << /Im1 5 0 R >> >> >>');
  final groupDict = group ? ' /Group << /S /Transparency >>' : '';
  final extra = unknownKey ? ' /Unexpected true' : '';
  object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
      '/Contents 4 0 R$groupDict$extra >>');
  final before = coveredText ? 'BT /F1 12 Tf (covered) Tj ET\n' : '';
  final clip = clipping ? 'q\n0 0 200 100 re W n\nQ\n' : '';
  final content = '${before}${clip}0 0 0 RG\n'
      'q\n200 0 0 100 0 0 cm\n/Im1 Do\nQ\n';
  final contentBytes = Uint8List.fromList(latin1.encode(content));
  object(4, '<< /Length ${contentBytes.length} >>', contentBytes);
  object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode '
      '/Length ${jpeg.length} >>', jpeg);

  final xrefAt = out.length;
  ascii('xref\n0 6\n0000000000 65535 f \n');
  for (var number = 1; number <= 5; number++) {
    ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
  }
  ascii('trailer\n<< /Size 6 /Root 1 0 R >>\n');
  ascii('startxref\n$xrefAt\n%%EOF\n');
  return out.toBytes();
}

PdfPageJpegReplacement _replacement(Uint8List src,
    {bool allowCoveredText = false}) {
  final jpeg = _jpeg(4, 2);
  return PdfPageJpegReplacement(
    page: 1,
    jpeg: jpeg,
    width: 4,
    height: 2,
    pageWidthPt: 200,
    pageHeightPt: 100,
    sha256: sha256.convert(jpeg).toString(),
    allowCoveredText: allowCoveredText,
  );
}

void main() {
  test('A4 keeps the 300 dpi plan and the machine profile stays outside',
      () {
    final a4 = ocrRealignPlanOf(595, 842);
    expect(a4.askedScale, closeTo(300 / 72, 1e-9));
    final small = ocrRealignPlanOf(1000, 1000, renderScaleFactor: 0.75);
    expect(small.askedScale, lessThan(300 / 72));
    expect(kRealignJpegQuality, 90);
    expect(kRealignMaxNativeCalls, 4);
  });

  test('expanded dimensions and byte budgets are checked before native work',
      () {
    expect(deskewExpandedDimensions(100, 200, 0), [100, 200]);
    final expanded = deskewExpandedDimensions(100, 200, 5);
    expect(expanded[0], greaterThan(100));
    expect(expanded[1], greaterThan(200));
    expect(validateOcrRealignMetrics(
      sourceWidth: 100,
      sourceHeight: 200,
      outputWidth: 101,
      outputHeight: 201,
      sourcePageWidthPt: 100,
      sourcePageHeightPt: 200,
      outputPageWidthPt: 101,
      outputPageHeightPt: 201,
      dpi: 72,
    ), isEmpty);
    expect(validateOcrRealignMetrics(
      sourceWidth: 100,
      sourceHeight: 200,
      outputWidth: 4001,
      outputHeight: 201,
      sourcePageWidthPt: 100,
      sourcePageHeightPt: 200,
      outputPageWidthPt: 4001,
      outputPageHeightPt: 201,
      dpi: 72,
    ), isNotEmpty);
  });

  test('the v2 result refuses missing JPEG bytes and OCR fields', () {
    final result = OcrRealignResult(
      applied: true,
      status: 0,
      angleDeg: 1,
      correctionDeg: -1,
      validZones: 6,
      inlierZones: 6,
      dispersionDeg: 0,
      inlierWeightRatio: 1,
      sourceWidth: 4,
      sourceHeight: 2,
      outputWidth: 4,
      outputHeight: 2,
      sourcePageWidthPt: 200,
      sourcePageHeightPt: 100,
      outputPageWidthPt: 200,
      outputPageHeightPt: 100,
      dpi: 72,
      jpegBytes: _jpeg(4, 2),
    );
    final map = result.toMap();
    expect(OcrRealignResult.fromMap(map), isNull);
    map['jpegBytes'] = result.jpegBytes;
    expect(OcrRealignResult.fromMap(map)!.applied, isTrue);
    expect(map.containsKey('words'), isFalse);
    expect(map.containsKey('text'), isFalse);
  });

  test('inspection accepts a full page image and reads the RG operator', () {
    final inspection = inspectPdfRealignPages(_scanPdf(), [1]).single;
    expect(inspection.ok, isTrue);
    expect(inspection.coveredText, isFalse);
    expect(inspection.widthPt, 200);
    expect(inspection.heightPt, 100);
    final clipped = inspectPdfRealignPages(_scanPdf(clipping: true), [1]).single;
    expect(clipped.ok, isFalse);
    expect(clipped.reason, contains('clipping'));
  });

  test('covered text requires confirmation and unknown page keys are refused',
      () {
    final covered = _scanPdf(coveredText: true);
    expect(inspectPdfRealignPages(covered, [1]).single.coveredText, isTrue);
    expect(() => replacePdfPagesWithJpeg(covered, [_replacement(covered)]),
        throwsA(isA<PdfStampException>()));
    expect(
        replacePdfPagesWithJpeg(
            covered, [_replacement(covered, allowCoveredText: true)])
            .length,
        greaterThan(covered.length));
    final unknown = inspectPdfRealignPages(_scanPdf(unknownKey: true), [1]).single;
    expect(unknown.ok, isFalse);
    expect(unknown.reason, contains('page key'));
    final grouped = inspectPdfRealignPages(_scanPdf(group: true), [1]).single;
    expect(grouped.ok, isFalse);
    expect(grouped.reason, contains('transparency group'));
  });

  test('the writer keeps the source prefix and appends a DCT page and xref',
      () {
    final src = _scanPdf();
    final out = replacePdfPagesWithJpeg(src, [_replacement(src)]);
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail, contains('/DCTDecode'));
    expect(tail, contains('/RealignIm Do'));
    expect(tail, contains('/Prev'));
    expect(tail, contains('startxref'));
    final info = readPdfStampInfo(out);
    expect(info.pageObjects, [3]);
    expect(info.contentObjects[3]!.length, 1);
  });

  test('a second incremental replacement preserves the first update', () {
    final src = _scanPdf();
    final first = replacePdfPagesWithJpeg(src, [_replacement(src)]);
    final second = replacePdfPagesWithJpeg(
        first, [_replacement(first)]);
    expect(second.sublist(0, first.length), first);
    expect(second.length, greaterThan(first.length));
    expect(readPdfStampInfo(second).pageObjects, [3]);
  });

  test('the writer validates hash and dimensions and its task sends simple values',
      () {
    final src = _scanPdf();
    final replacement = _replacement(src);
    final badHash = PdfPageJpegReplacement(
      page: replacement.page,
      jpeg: replacement.jpeg,
      width: replacement.width,
      height: replacement.height,
      pageWidthPt: replacement.pageWidthPt,
      pageHeightPt: replacement.pageHeightPt,
      sha256: '0' * 64,
    );
    expect(() => replacePdfPagesWithJpeg(src, [badHash]), throwsArgumentError);
    final wrongSize = PdfPageJpegReplacement(
      page: replacement.page,
      jpeg: replacement.jpeg,
      width: 3,
      height: 2,
      pageWidthPt: replacement.pageWidthPt,
      pageHeightPt: replacement.pageHeightPt,
      sha256: replacement.sha256,
    );
    expect(() => replacePdfPagesWithJpeg(src, [wrongSize]), throwsArgumentError);
    final raw = <dynamic>[
      1,
      replacement.jpeg,
      replacement.width,
      replacement.height,
      replacement.pageWidthPt,
      replacement.pageHeightPt,
      replacement.sha256,
      false,
    ];
    final out = replacePdfPagesWithJpegTask((src, [raw]));
    expect(out.sublist(0, src.length), src);
  });
}
