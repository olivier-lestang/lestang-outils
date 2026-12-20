/* Lot 522: the inert transparency group of the NAPS2 scans. The
 * inspection of the realignment refused every page NAPS2 writes:
 * PDFsharp marks each page with a plain /Group over DeviceRGB and
 * the guard of the lot 510 read it as live transparency, so no
 * NAPS2 scan ever answered. An opaque full-page JPEG cannot
 * interact with that group: the inspection answers inert now and
 * keeps the refusal for the groups that carry a real blend space.
 * The screen logs the reason of every refused page.
 *
 * SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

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

/// One NAPS2 scan: an invisible text layer under one full-page
/// JPEG, an inert ExtGState and the plain /Group PDFsharp writes
/// on every page. The group parameter answers the guards below.
Uint8List _naps2Pdf(
    {String group = '/Group << /CS /DeviceRGB /S /Transparency >>'}) {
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
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
      '/Contents [6 0 R 4 0 R] /Resources << /ProcSet [/PDF /Text] '
      '/ExtGState << /GS0 7 0 R >> /XObject << /I0 5 0 R >> '
      '/Font << /F0 8 0 R >> >> $group >>');
  final draw = Uint8List.fromList(
      latin1.encode('q\n200 0 0 100 0 0 cm\n/I0 Do\nQ\n'));
  object(4, '<< /Length ${draw.length} >>', draw);
  object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode '
      '/Length ${jpeg.length} >>', jpeg);
  final text = Uint8List.fromList(
      latin1.encode('BT\n/F0 12 Tf\n3 Ts\n(facture) Tj\nET\n'));
  object(6, '<< /Length ${text.length} >>', text);
  object(7, '<< /Type /ExtGState /ca 1 >>');
  object(8, '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');

  final xrefAt = out.length;
  ascii('xref\n0 9\n0000000000 65535 f \n');
  for (var number = 1; number <= 8; number++) {
    ascii('${offsets[number]!.toString().padLeft(10, '0')} 00000 n \n');
  }
  ascii('trailer\n<< /Size 9 /Root 1 0 R >>\n');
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
  test('the inert group of NAPS2 passes the inspection', () {
    final naps2 = inspectPdfRealignPages(_naps2Pdf(), [1]).single;
    expect(naps2.ok, isTrue);
    expect(naps2.reason, '');
    expect(naps2.coveredText, isTrue);
    expect(naps2.widthPt, 200);
    expect(naps2.heightPt, 100);
  });

  test('the guards keep their refusal', () {
    final bare = inspectPdfRealignPages(
        _naps2Pdf(group: '/Group << /S /Transparency >>'), [1]).single;
    expect(bare.ok, isFalse);
    expect(bare.reason, contains('transparency group'));
    final isolated = inspectPdfRealignPages(
        _naps2Pdf(
            group: '/Group << /CS /DeviceRGB /S /Transparency /I true >>'),
        [1]).single;
    expect(isolated.ok, isFalse);
    expect(isolated.reason, contains('transparency group'));
    final cmyk = inspectPdfRealignPages(
        _naps2Pdf(group: '/Group << /CS /DeviceCMYK /S /Transparency >>'),
        [1]).single;
    expect(cmyk.ok, isFalse);
    expect(cmyk.reason, contains('transparency group'));
  });

  test('the NAPS2 page answers the JPEG replacement', () {
    final src = _naps2Pdf();
    expect(() => replacePdfPagesWithJpeg(src, [_replacement(src)]),
        throwsA(isA<PdfStampException>()));
    final out = replacePdfPagesWithJpeg(
        src, [_replacement(src, allowCoveredText: true)]);
    expect(out.length, greaterThan(src.length));
    expect(out.sublist(0, src.length), src);
    final tail = latin1.decode(out.sublist(src.length));
    expect(tail, contains('/DCTDecode'));
    expect(tail, isNot(contains('/Group')));
  });

  test('the screen logs the reason of every refused page', () {
    final screen =
        File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
    expect(screen,
        contains('final unsupportedReasons = <int, String>{};'));
    expect(screen,
        contains(r"unsupportedReasons[page] = '${raw['reason']}'.trim();"));
    expect(screen, contains(r"'reasons: $unsupportedReasons');"));
  });
}
