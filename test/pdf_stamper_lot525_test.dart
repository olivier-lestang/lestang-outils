/* The tests of the lot 525: the honest guards of the realign and
   the XMP of the save. A /Decode array on the embedded scan never
   rides the direct slice ( the raw JPEG answers the pixels before
   the remap, the ordinary render applies it ), the page of the
   realign renders bare ( its /Annots stay live in the replaced
   page, a cooked layer would answer twice ) and the save patches
   the three tags of the tool inside the XMP of the catalog ( the
   producer, the ModifyDate and the MetadataDate ) while the words
   of the author never move.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:lestang_outils/pdf_format/pdf_stamper.dart'
    show inspectPdfRealignPages, saveRewriteTask, stampSaveInfo;

/// The words of the author of the fixture: they cross every save
/// untouched.
const String _authorWords =
    '<dc:title><rdf:Alt><rdf:li xml:lang="x-default">'
    'Facture Lapeyre</rdf:li></rdf:Alt></dc:title>';

/// The XMP packet of the fixture, the shape the dissected writers
/// answer: the wrapper, one description, the tags of the tool and
/// the words of the author.
String _xmp() =>
    '<?xpacket begin="" id="W5M0MpCehiHzreSz"?>\n'
    '<x:xmpmeta xmlns:x="adobe:ns:meta/">\n'
    ' <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
    '  <rdf:Description rdf:about=""\n'
    '   xmlns:dc="http://purl.org/dc/elements/1.1/"\n'
    '   xmlns:xmp="http://ns.adobe.com/xap/1.0/"\n'
    '   xmlns:pdf="http://ns.adobe.com/pdf/1.3/">\n'
    '   $_authorWords\n'
    '   <dc:creator>Olivier</dc:creator>\n'
    '   <xmp:CreateDate>2020-01-01T10:00:00Z</xmp:CreateDate>\n'
    '   <xmp:ModifyDate>2020-01-01T10:00:00Z</xmp:ModifyDate>\n'
    '   <xmp:MetadataDate>2020-01-01T10:00:00Z</xmp:MetadataDate>\n'
    '   <pdf:Producer>OldScanner Producer</pdf:Producer>\n'
    '  </rdf:Description>\n'
    ' </rdf:RDF>\n'
    '</x:xmpmeta>\n'
    '<?xpacket end="w"?>\n';

/// One tiny classic PDF whose catalog may carry an XMP packet, the
/// /Info of the author rides every variant and one bare full-page
/// scan answers the inspection; the image may carry the /Decode
/// array of the inverted greys.
Uint8List _xmpPdf({bool decode = false, bool metadata = true}) {
  final xmp = ascii.encode(_xmp());
  final jpeg = Uint8List.fromList(<int>[
    0xff, 0xd8,
    0xff, 0xc0, 0x00, 0x11, 0x08,
    0x00, 0x02, 0x00, 0x04, 0x03,
    0x01, 0x11, 0x00,
    0x02, 0x11, 0x00,
    0x03, 0x11, 0x00,
    0xff, 0xd9,
  ]);
  final decodeTag = decode ? ' /Decode [1 0]' : '';
  final catalog = metadata
      ? '<< /Type /Catalog /Pages 2 0 R /Metadata 6 0 R >>'
      : '<< /Type /Catalog /Pages 2 0 R >>';
  final out = BytesBuilder();
  final offsets = <int, int>{};
  void object(int number, String dictionary, [Uint8List? data]) {
    offsets[number] = out.length;
    out.add(latin1.encode('$number 0 obj\n'));
    if (data == null) {
      out.add(latin1.encode('$dictionary\nendobj\n'));
    } else {
      out.add(latin1.encode('$dictionary\nstream\n'));
      out.add(data);
      out.add(latin1.encode('\nendstream\nendobj\n'));
    }
  }

  out.add(latin1.encode('%PDF-1.4\n'));
  object(1, catalog);
  object(2, '<< /Type /Pages /Kids [3 0 R] /Count 1 >>');
  object(3, '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] '
      '/Resources << /XObject << /Im1 5 0 R >> >> /Contents 4 0 R >>');
  const content = 'q\n200 0 0 100 0 0 cm\n/Im1 Do\nQ\n';
  object(4, '<< /Length ${latin1.encode(content).length} >>',
      Uint8List.fromList(latin1.encode(content)));
  object(5, '<< /Type /XObject /Subtype /Image /Width 4 /Height 2 '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode'
      '$decodeTag /Length ${jpeg.length} >>', jpeg);
  if (metadata) {
    object(6, '<< /Type /Metadata /Subtype /XML /Length ${xmp.length} >>',
        Uint8List.fromList(xmp));
  }
  object(7, '<< /Producer (OldScanner Producer) /Title (Facture) '
      '/CreationDate (D:20200101100000Z) >>');
  final xrefAt = out.length;
  out.add(latin1.encode('xref\n0 8\n0000000000 65535 f \n'));
  for (var number = 1; number < 8; number++) {
    final at = offsets[number];
    out.add(latin1.encode(at == null
        ? '0000000000 65535 f \n'
        : '${at.toString().padLeft(10, '0')} 00000 n \n'));
  }
  out.add(latin1.encode(
      'trailer\n<< /Size 8 /Root 1 0 R /Info 7 0 R >>\n'));
  out.add(latin1.encode('startxref\n$xrefAt\n%%EOF\n'));
  return out.toBytes();
}

void main() {
  const saved = "D:20261220143312+01'00'";

  test('a /Decode array keeps the ordinary render ( lot 525 )', () {
    final guarded =
        inspectPdfRealignPages(_xmpPdf(decode: true), const <int>[1]).single;
    /* the page stays realignable, only the direct road closes: the
       raw JPEG answers the pixels before the remap */
    expect(guarded.ok, isTrue);
    expect(guarded.jpegOffset, 0);
    expect(guarded.jpegLength, 0);
    final bare =
        inspectPdfRealignPages(_xmpPdf(), const <int>[1]).single;
    expect(bare.ok, isTrue);
    expect(bare.jpegLength, greaterThan(0));
  });

  test('the save patches the three tags of the XMP, the words of '
      'the author never move', () {
    final out = stampSaveInfo(_xmpPdf(), saved);
    final text = utf8.decode(out, allowMalformed: true);
    /* the appended packet answers the producer of the save, the
       moment of the save in the W3C form, both dates of the
       metadata */
    expect(
        text,
        contains(
            '<pdf:Producer>Lestang PDF Editor 1.7.26</pdf:Producer>'));
    expect(
        text,
        contains(
            '<xmp:ModifyDate>2026-12-20T14:33:12+01:00</xmp:ModifyDate>'));
    expect(
        text,
        contains(
            '<xmp:MetadataDate>2026-12-20T14:33:12+01:00'
            '</xmp:MetadataDate>'));
    /* the words of the author and its CreateDate cross untouched */
    expect(text, contains(_authorWords));
    expect(text, contains('<xmp:CreateDate>2020-01-01T10:00:00Z'));
    /* the original bytes never move: the update appends */
    expect(text.indexOf('OldScanner Producer'),
        lessThan(text.lastIndexOf('OldScanner Producer')));
  });

  test('the rewrite carries the patched XMP and drops the old packet '
      'as an orphan', () {
    final out = saveRewriteTask((_xmpPdf(), saved));
    final text = utf8.decode(out, allowMalformed: true);
    expect(
        text,
        contains(
            '<pdf:Producer>Lestang PDF Editor 1.7.26</pdf:Producer>'));
    /* the words of the author cross the flatten too */
    expect(text, contains(_authorWords));
    expect(text, contains('<xmp:CreateDate>2020-01-01T10:00:00Z'));
    /* the old packet rode the overridden catalog, nothing names it
       anymore: the sweep of the lot 523 drops it */
    expect(text, isNot(contains('OldScanner Producer')));
    /* one xref stream answers, no /Prev chain rides the save */
    expect(text, contains('/Type /XRef'));
    expect(text, isNot(contains('/Prev')));
  });

  test('a file without an XMP keeps the plain info save', () {
    /* the catalog of a file without /Metadata answers no append:
       the save of the lot 324 stays the single object it was */
    final out = stampSaveInfo(_xmpPdf(metadata: false), saved);
    final text = utf8.decode(out, allowMalformed: true);
    expect(text, contains('Lestang PDF Editor 1.7.26'));
    expect(text, isNot(contains('x:xmpmeta')));
  });

  test('the sources pin the guards of the lot', () {
    final stamper =
        File('lib/pdf_format/pdf_stamper.dart').readAsStringSync();
    expect(stamper, contains("image.dict['Decode'] == null &&"));
    expect(stamper, contains('final xmp = _xmpSaveAppend(pdf, modDate);'));
    expect(stamper,
        contains("cat['Metadata'] = PdfStampRef(metaNum, 0);"));
    final screenOcr =
        File('lib/pdf_editor/screen_ocr.dart').readAsStringSync();
    expect(
        screenOcr,
        contains(
            'client.renderJpeg(d.path, page, asked, annotations: false);'));
    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    expect(ci, contains('lot-525-realign-guards-xmp'));
  });
}
