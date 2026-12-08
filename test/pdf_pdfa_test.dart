/* The tests of the archival writer ( lot 226 ): the bytes of the
   PDF/A-2b archive walk back under the parse of the suite. The
   JPEG reader answers its synthetic rasters, the ICC profile
   answers its header and its tags, the archive answers its
   objects, its xref and its declarations. No engine, no worker,
   everything runs on the VM.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lestang_outils/pdf_editor_v2/export/pdf_pdfa.dart';

/* a tiny honest JPEG: SOI, one SOF0, one SOS, a bite of a scan,
   EOI. The reader of the writer walks the SOF alone, the rasters
   of the render never land here. */
Uint8List _jpeg(int w, int h) {
  final sof = <int>[
    0xff, 0xc0, 0x00, 0x11, 0x08,
    h >> 8, h & 0xff, w >> 8, w & 0xff,
    0x03, 0x01, 0x22, 0x00, 0x02, 0x22, 0x00, 0x03, 0x22, 0x00,
  ];
  final sos = <int>[0xff, 0xda, 0x00, 0x08, 0x01, 0x01, 0x00, 0x3f, 0x00];
  return Uint8List.fromList(
      [0xff, 0xd8, ...sof, ...sos, 0x0a, 0xff, 0xd9]);
}

int _be32(Uint8List b, int i) =>
    (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3];

void main() {
  group('jpegSize', () {
    test('the SOF answers the pixels of the raster', () {
      final px = jpegSize(_jpeg(640, 480));
      expect(px, isNotNull);
      expect(px!.width, 640);
      expect(px.height, 480);
    });

    test('a restart marker walks before the SOF', () {
      final base = _jpeg(320, 200);
      final jpg = Uint8List.fromList(
          [0xff, 0xd8, 0xff, 0xd0, ...base.skip(2)]);
      final px = jpegSize(jpg);
      expect(px, isNotNull);
      expect(px!.width, 320);
    });

    test('everything but a SOF answers null', () {
      expect(jpegSize(Uint8List(0)), isNull);
      expect(
          jpegSize(Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9])), isNull);
      expect(
          jpegSize(Uint8List.fromList(
              [0xff, 0xd8, 0xff, 0xda, 0x00, 0x02])),
          isNull);
      expect(jpegSize(Uint8List.fromList([0x89, 0x50])), isNull);
    });
  });

  group('buildIccSRgbProfile', () {
    test('the header declares its size, its signature, its tags', () {
      final p = buildIccSRgbProfile();
      expect(_be32(p, 0), p.length);
      expect(p.length, greaterThan(128));
      expect(String.fromCharCodes(p, 36, 40), 'acsp');
      expect(_be32(p, 128), 9);
      /* the writer never changes its mind: the same bytes answer
         every run */
      expect(buildIccSRgbProfile(), p);
    });

    test('the tags pack inside the profile without a hole', () {
      final p = buildIccSRgbProfile();
      var cursor = 132;
      var next = 128 + 4 + 9 * 12;
      for (var i = 0; i < 9; i++) {
        final off = _be32(p, cursor + 4);
        final size = _be32(p, cursor + 8);
        expect(off, next);
        expect(size, greaterThan(0));
        next = off + size;
        expect(next, lessThanOrEqualTo(p.length));
        cursor += 12;
      }
      expect(next, p.length);
    });

    test('the description names the sRGB colour space', () {
      final p = buildIccSRgbProfile();
      final text = String.fromCharCodes(p);
      expect(text.contains('sRGB IEC61966-2.1'), isTrue);
      expect(text.contains('Public domain'), isTrue);
    });
  });

  group('buildPdfaArchive', () {
    test('the xref walks every object back', () {
      final a = buildPdfaArchive([
        PdfaPage(jpeg: _jpeg(60, 40), width: 595, height: 842),
        PdfaPage(jpeg: _jpeg(30, 20), width: 100.25, height: 30),
      ], title: 'Fichier', created: DateTime(2026, 12, 5, 10, 30));
      final text = String.fromCharCodes(a);
      expect(text.startsWith('%PDF-1.7\n'), isTrue);
      /* the binary comment line rides the header: the antique
         readers stop guessing the text encoding here */
      expect(text.codeUnitAt(9), 0x25);
      final xi = text.indexOf('\nxref\n') + 1;
      final parts = text.substring(xi + 5).split('\n');
      expect(parts[0].startsWith('0 '), isTrue);
      final entries = int.parse(parts[0].split(' ')[1]);
      expect(entries, 12);
      final table = xi + 5 + parts[0].length + 1;
      for (var n = 1; n < entries; n++) {
        final off = int.parse(
            String.fromCharCodes(a, table + 20 * n, table + 20 * n + 10));
        expect(String.fromCharCodes(a, off, off + 8),
            startsWith('$n 0 obj'));
      }
      expect(
          int.tryParse(text
              .substring(text.lastIndexOf('startxref') + 10)
              .split('\n')
              .first
              .trim()),
          xi);
    });

    test('the archive declares its colour and its identity', () {
      final a = buildPdfaArchive(
          [PdfaPage(jpeg: _jpeg(60, 40), width: 595, height: 842)],
          title: 'A & B <C>',
          created: DateTime(2026, 12, 5, 10, 30));
      final text = String.fromCharCodes(a);
      expect(text.contains('/OutputIntents [ 4 0 R ]'), isTrue);
      expect(text.contains('/S /GTS_PDFA'), isTrue);
      expect(text.contains('sRGB IEC61966-2.1'), isTrue);
      expect(text.contains('DCTDecode'), isTrue);
      expect(text.contains('pdfaid:part>2</pdfaid:part>'), isTrue);
      expect(
          text.contains('pdfaid:conformance>B</pdfaid:conformance>'),
          isTrue);
      expect(text.contains('xmp:CreateDate>2026-12-05T10:30:00Z'), isTrue);
      /* the title walks its entities into the XML */
      expect(text.contains('A &amp; B &lt;C&gt;'), isTrue);
      /* the archival answer of the spec: no encryption ever */
      expect(text.contains('/Encrypt'), isFalse);
      expect(text.contains('/ID [ <'), isTrue);
      /* the numbers of the pages stay short and honest */
      expect(text.contains('/MediaBox [ 0 0 595 842 ]'), isTrue);
    });

    test('the decimals of the media boxes stay honest', () {
      final a = buildPdfaArchive([
        PdfaPage(jpeg: _jpeg(30, 20), width: 100.25, height: 30.5),
      ], title: 'x', created: DateTime(2026, 1, 1));
      final text = String.fromCharCodes(a);
      expect(text.contains('/MediaBox [ 0 0 100.25 30.5 ]'), isTrue);
      final b = buildPdfaArchive([
        PdfaPage(jpeg: _jpeg(30, 20), width: 80.5, height: 60),
      ], title: 'x', created: DateTime(2026, 1, 1));
      expect(String.fromCharCodes(b).contains('/MediaBox [ 0 0 80.5 60 ]'),
          isTrue);
    });

    test('a raster the reader refuses never walks in', () {
      expect(
          () => buildPdfaArchive([
                PdfaPage(
                    jpeg: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
                    width: 10,
                    height: 10)
              ], title: 'x', created: DateTime(2026, 1, 1)),
          throwsArgumentError);
    });

    test('the XMP packet travels as UTF-8 ( ISO 16684-1 )', () {
      final a = buildPdfaArchive(
          [PdfaPage(jpeg: _jpeg(60, 40), width: 595, height: 842)],
          title: 'Été à Paris',
          created: DateTime(2026, 12, 5, 10, 30));
      final needle = utf8.encode('Été à Paris');
      var found = false;
      for (var i = 0; i + needle.length <= a.length && !found; i++) {
        var ok = true;
        for (var j = 0; j < needle.length; j++) {
          if (a[i + j] != needle[j]) {
            ok = false;
            break;
          }
        }
        found = ok;
      }
      expect(found, isTrue);
    });

    test('the same pages answer the same bytes', () {
      final d = DateTime(2026, 12, 5);
      final pages = [
        PdfaPage(jpeg: _jpeg(8, 6), width: 80, height: 60)
      ];
      expect(buildPdfaArchive(pages, title: 'a', created: d),
          buildPdfaArchive(pages, title: 'a', created: d));
    });
  });
}
