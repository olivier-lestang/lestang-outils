/* Lot 523: the sharp, lean realign. The inspection answers the raw
   DCT span of a page it proved to be one bare /DCTDecode image, the
   slice task validates the announced JPEG before the walk feeds the
   deskew worker with the ORIGINAL bytes ( no render, no q80 tile
   between the scan and the redressement ), the eligibility gate
   mirrors the worker budgets, the deskew cache resamples through the
   lanczos3 window of the shared kernel, the rewrite drops the objects
   its reachability walk never meets and the final JPEG answers the
   quality of the fold-out menu of the screen.
   SPDX-License-Identifier: MIT. */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor/ocr/ocr_realign_plan.dart';
import 'package:lestang_outils/pdf_editor/ui/dialogs/realign_options_dialog.dart';
import 'package:lestang_outils/pdf_format/pdf_stamper.dart';

/// A minimal JPEG marker sequence with a SOF0 header; the component
/// count of the frame answers the [components] argument.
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

/// One scanned page whose single full-page image may carry an array
/// filter; the optional orphan and info objects answer the rewrite
/// tests.
Uint8List _scanPdf(
    {bool arrayFilter = false, bool orphan = false, bool info = false}) {
  final jpeg = _jpeg(4, 2);
  final filter = arrayFilter ? '/Filter [/DCTDecode]' : '/Filter /DCTDecode';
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
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 $filter '
      '/Length ${jpeg.length} >>', jpeg);
  if (orphan) {
    object(6, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
        '/OrphanMarker (ORPHANSCAN) /ColorSpace /DeviceRGB '
        '/BitsPerComponent 8 $filter /Length ${jpeg.length} >>', jpeg);
  }
  if (info) {
    object(7, '<< /Producer (KeepMeProducer) >>');
  }
  /* the xref rows cover every seat up to the highest number written
     ( a gap answers a free row, the walk of the rewrite never
     guesses ); the no-root test writes the orphan without the info
     object, the seat 7 stays free */
  final top = info ? 8 : (orphan ? 7 : 6);
  final xrefAt = out.length;
  ascii('xref\n0 $top\n0000000000 65535 f \n');
  for (var number = 1; number < top; number++) {
    final at = offsets[number];
    ascii(at == null
        ? '0000000000 65535 f \n'
        : '${at.toString().padLeft(10, '0')} 00000 n \n');
  }
  final trailerDict = info
      ? '<< /Size $top /Root 1 0 R /Info 7 0 R >>'
      : '<< /Size $top /Root 1 0 R >>';
  ascii('trailer\n$trailerDict\n');
  ascii('startxref\n$xrefAt\n%%EOF\n');
  return out.toBytes();
}

void main() {
  test('the inspection answers the raw DCT span of a bare full-page image',
      () {
    final src = _scanPdf();
    final inspection = inspectPdfRealignPages(src, const <int>[1]).single;
    expect(inspection.ok, isTrue);
    expect(inspection.imageWidth, 4);
    expect(inspection.imageHeight, 2);
    expect(inspection.jpegLength, _jpeg(4, 2).length);
    expect(inspection.jpegOffset, greaterThan(0));
    final slice = Uint8List.sublistView(src, inspection.jpegOffset,
        inspection.jpegOffset + inspection.jpegLength);
    expect(realignDirectJpegValid(slice, 4, 2), isTrue);
  });

  test('an array filter keeps the ordinary render', () {
    final inspection =
        inspectPdfRealignPages(_scanPdf(arrayFilter: true), const <int>[1])
            .single;
    expect(inspection.ok, isTrue);
    expect(inspection.jpegOffset, 0);
    expect(inspection.jpegLength, 0);
  });

  test('the probe refuses a slice that does not open like the announced jpeg',
      () {
    expect(realignDirectJpegValid(_jpeg(4, 2), 4, 2), isTrue);
    expect(realignDirectJpegValid(_jpeg(4, 2), 4, 3), isFalse);
    expect(
        realignDirectJpegValid(_jpeg(4, 2, components: 4), 4, 2), isFalse);
    expect(
        realignDirectJpegValid(
            Uint8List.fromList(<int>[1, 2, 3, 4]), 4, 2),
        isFalse);
  });

  test('the eligibility gate mirrors the worker budgets', () {
    expect(ocrRealignDirectEligible(2480, 3507, 595.28, 841.89), isTrue);
    /* the aspect of the image must read like the page */
    expect(ocrRealignDirectEligible(2480, 2000, 595.28, 841.89), isFalse);
    /* the worst-case expanded cache of a 3999 square leaves the
       4000 side budget: the ordinary render answers */
    expect(ocrRealignDirectEligible(3999, 3999, 2880, 2880), isFalse);
    expect(ocrRealignDirectEligible(0, 100, 200, 100), isFalse);
  });

  test('the rewrite drops the orphan objects and keeps the drawn pages', () {
    final src = _scanPdf(orphan: true, info: true);
    expect(latin1.decode(src).contains('ORPHANSCAN'), isTrue);
    final rewritten = compressPdfTask(src);
    final text = latin1.decode(rewritten);
    expect(text.contains('ORPHANSCAN'), isFalse);
    /* the drawn page and the info of the trailer keep their seats */
    expect(text.contains('/Im1 Do'), isTrue);
    expect(text.contains('KeepMeProducer'), isTrue);
    /* the rewritten file still parses: the inspection of the same
       page answers ok on the answer of the rewrite */
    expect(
        inspectPdfRealignPages(rewritten, const <int>[1]).single.ok, isTrue);
  });

  test('a file without a root keeps every object ( the walk never guesses )',
      () {
    final src = _scanPdf(orphan: true);
    /* a trailer without /Root: the sweep answers null and the copy
       of the lot 300 answers, orphan included */
    final broken = Uint8List.fromList(
        latin1.encode(latin1.decode(src).replaceFirst('/Root 1 0 R ', '')));
    final rewritten = compressPdfTask(broken);
    expect(latin1.decode(rewritten).contains('ORPHANSCAN'), isTrue);
  });

  test('the sources keep the contract of the lot', () {
    final stamper = File('lib/pdf_format/pdf_stamper.dart').readAsStringSync();
    expect(stamper, contains('Uint8List? realignDirectJpegTask('));
    expect(stamper, contains('bool realignDirectJpegValid('));
    expect(stamper, contains('Set<int>? _rewriteReachable(_Pdf pdf)'));
    expect(stamper,
        contains(r"pdfNameOf(image.dict['Filter']) == 'DCTDecode'"));
    final screen = File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
    expect(screen, contains('realignDirectJpegTask'));
    expect(screen, contains('quality: _realignQuality,'));
    expect(screen, contains('RealignOptionsDialog'));
    final cache =
        File('native/pdf_ocr/pdf_ocr_deskew_cache.cpp').readAsStringSync();
    expect(cache, contains('double deskewLanczos3(double x)'));
    expect(cache, contains('const int kDeskewLanczosTaps = 6;'));
    expect(cache, contains('const double* deskewLanczosLut()'));
    final header = File('native/pdf_ocr/pdf_ocr_deskew.h').readAsStringSync();
    expect(header, contains('lanczos3 resampling into an expanded white'));
    final worker =
        File('lib/pdf_editor/ocr/ocr_worker_main.dart').readAsStringSync();
    expect(worker, contains('ImageConvertRequest(quality: quality)'));
    final protocol =
        File('lib/pdf_editor/ocr/ocr_worker_protocol.dart').readAsStringSync();
    expect(protocol, contains("'quality': quality"));
    final dialog = File(
            'lib/pdf_editor/ui/dialogs/realign_options_dialog.dart')
        .readAsStringSync();
    expect(dialog, contains('const List<int> kRealignQualityChoices ='));
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    expect(ci, contains('lot-523-realign-sharp-lean'));
    /* the lot 526 moved the comment of the branch list to its own
       ceiling, the pin walks with the living comment, the lot 531
       moved it the same way, the lot 533 moved it once more, the
       lot 534 moves it again */
    expect(ci, contains('311-553'));
  });

  testWidgets('the options dialog answers the chosen quality',
      (tester) async {
    int? answered;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            answered = await showDialog<int>(
              context: context,
              builder: (dialog) => const RealignOptionsDialog(
                  t: _Echo.t, initialQuality: 90),
            );
          },
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('pdf-quality'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('60').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(answered, 60);
  });
}

/// The echo translator of the widget test: every key answers itself.
class _Echo {
  static String t(String key) => key;
}

