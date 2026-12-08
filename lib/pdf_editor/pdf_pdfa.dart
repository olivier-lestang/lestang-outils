/* PdfaWriter ( lot 226 ): the archival export of the PDF editor.
   A PDF/A-2b file answers the long term: no encryption, no
   JavaScript, every device colour inside one declared sRGB
   profile, the file describes itself in XMP and every byte of
   the output comes from this writer alone. The pages arrive
   already flattened: every kept page renders to its JPEG in
   the sandbox worker ( the marks baked by the stamper ride
   along ), the writer glues the rasters on pages of the size of
   the source, writes the catalog, the XMP metadata, the
   OutputIntent with its ICC profile, the xref and the trailer.
   No engine, no package: pure Dart, the test suite parses the
   bytes back.
   The honest trade: the vectors of the source die in the
   flattening ( pdfium writes no PDF/A and the Dart packages
   embed no ICC profile ), the text walks into the pixels. The
   archive of the industry pays the same price for the same
   guarantee: the file of tomorrow opens on the machine of the
   day after, its colours declared, its reading free of every
   script.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:typed_data';

/// One flattened page of the archive: [jpeg] carries the raster
/// ( DCTDecode, the JPEG of the sandbox render ), [width] and
/// [height] answer the size of the page in points.
class PdfaPage {
  const PdfaPage(
      {required this.jpeg, required this.width, required this.height});

  final Uint8List jpeg;
  final double width;
  final double height;
}

/// The pixel size of a JPEG: the first SOF marker answers its
/// height and its width. Pure bytes, the writer never trusts a
/// scale arithmetic over the raster it embeds: pdfium owns the
/// rounding of the render, the file owns the truth it declares.
({int width, int height})? jpegSize(Uint8List jpeg) {
  if (jpeg.length < 4 || jpeg[0] != 0xff || jpeg[1] != 0xd8) {
    return null;
  }
  var i = 2;
  while (i + 9 < jpeg.length) {
    if (jpeg[i] != 0xff) return null;
    final marker = jpeg[i + 1];
    /* the standalone markers carry no length, the scan walks
       past them */
    if (marker == 0x01 || (marker >= 0xd0 && marker <= 0xd7)) {
      i += 2;
      continue;
    }
    if (marker == 0xd9 || marker == 0xda) return null;
    final sof = marker == 0xc0 || marker == 0xc1 ||
        marker == 0xc2 || marker == 0xc3 ||
        (marker >= 0xc5 && marker <= 0xc7) ||
        (marker >= 0xc9 && marker <= 0xcb) ||
        (marker >= 0xcd && marker <= 0xcf);
    final len = (jpeg[i + 2] << 8) | jpeg[i + 3];
    if (len < 2) return null;
    if (sof) {
      final h = (jpeg[i + 5] << 8) | jpeg[i + 6];
      final w = (jpeg[i + 7] << 8) | jpeg[i + 8];
      return (width: w, height: h);
    }
    i += 2 + len;
  }
  return null;
}

/* The ICC profile of the archive: the version 2.1 format, the
   'mntr' class, the RGB space, the D50 illuminant of the PCS,
   the D50 colourants of sRGB and the 2.2 curves of the three
   channels. PDF/A wants one OutputIntent for every device
   colour of the file: the archive embeds its truth in bytes the
   writer builds, no binary asset rides the repository. */

Uint8List _s15(double v) {
  final n = (v * 65536).round() & 0xffffffff;
  return Uint8List.fromList(
      [n >> 24 & 0xff, n >> 16 & 0xff, n >> 8 & 0xff, n & 0xff]);
}

Uint8List _tag(String sig, Uint8List data) => Uint8List.fromList([
      ...sig.codeUnits,
      0, 0, 0, 0,
      ...data,
    ]);

Uint8List _xyzTag(String sig, double x, double y, double z) =>
    _tag(sig, Uint8List.fromList([..._s15(x), ..._s15(y), ..._s15(z)]));

/// The minimal sRGB ICC profile the OutputIntent embeds: header
/// of 128 bytes, tag table of 9 entries, the description, the
/// media white point, the three colourants, the three curves
/// and the copyright. Deterministic: the same bytes answer
/// every run, the test suite walks the header and the tags.
Uint8List buildIccSRgbProfile() {
  const desc = 'sRGB IEC61966-2.1';
  final ascii = Uint8List.fromList([...desc.codeUnits, 0]);
  final descData = _tag('desc', Uint8List.fromList([
        ...ascii.length.toBytesBigEndian(),
        ...ascii,
        /* the unicode and the macintosh inquiries stay empty,
           the 67 bytes of the macintosh area keep their place */
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
      ]));
  final cprt = Uint8List.fromList([...'Public domain'.codeUnits, 0]);
  final cprtData = _tag('text', cprt);
  final curve = _tag('curv', Uint8List.fromList([
        0, 0, 0, 1,
        ..._s15(2.2).sublist(2),
      ]));
  final entries = <String, Uint8List>{
    'desc': descData,
    'wtpt': _xyzTag('XYZ ', 0.9642, 1.0, 0.8249),
    'rXYZ': _xyzTag('XYZ ', 0.4360, 0.2225, 0.0139),
    'gXYZ': _xyzTag('XYZ ', 0.3851, 0.7169, 0.0971),
    'bXYZ': _xyzTag('XYZ ', 0.1431, 0.0606, 0.7141),
    'rTRC': curve,
    'gTRC': curve,
    'bTRC': curve,
    'cprt': cprtData,
  };
  const order = [
    'desc', 'wtpt', 'rXYZ', 'gXYZ', 'bXYZ',
    'rTRC', 'gTRC', 'bTRC', 'cprt',
  ];
  var cursor = 128 + 4 + order.length * 12;
  final table = <int>[];
  final body = BytesBuilder(copy: false);
  for (final sig in order) {
    final data = entries[sig]!;
    table.addAll([...sig.codeUnits, ...cursor.toBytesBigEndian(),
      ...data.length.toBytesBigEndian()]);
    cursor += data.length;
    body.add(data);
  }
  final head = BytesBuilder(copy: false);
  void h32(int v) => head.add(v.toBytesBigEndian());
  h32(cursor);
  head.add([0, 0, 0, 0]);
  head.add([0x02, 0x10, 0x00, 0x00]);
  head.add('mntr'.codeUnits);
  head.add('RGB '.codeUnits);
  head.add('XYZ '.codeUnits);
  /* the birth date of the profile stays fixed: the archive owns
     its truth, the calendar of the run never touches it */
  head.add([0x07, 0xea, 0x00, 0x01, 0x00, 0x01, 0, 0, 0, 0, 0, 0]);
  head.add('acsp'.codeUnits);
  h32(0);
  h32(0);
  h32(0);
  h32(0);
  head.add([0, 0, 0, 0, 0, 0, 0, 0]);
  h32(0);
  head.add(_s15(0.9642));
  head.add(_s15(1.0));
  head.add(_s15(0.8249));
  h32(0);
  head.add(List<int>.filled(16, 0));
  head.add(List<int>.filled(28, 0));
  h32(order.length);
  head.add(table);
  head.add(body.takeBytes());
  return head.toBytes();
}

extension on int {
  List<int> toBytesBigEndian() =>
      [this >> 24 & 0xff, this >> 16 & 0xff, this >> 8 & 0xff,
       this & 0xff];
}

/* The XMP of the catalog: the pdfaid namespace declares the
   part and the conformance, the archival validators read the
   declaration before the bytes. The Info dictionary stays away:
   a title in two places asks the two to agree, the XMP answers
   alone. */
String _xmlEscape(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

String _xmpOf(String? title, String producer, DateTime created) {
  final y = created.year;
  final mo = created.month.toString().padLeft(2, '0');
  final d = created.day.toString().padLeft(2, '0');
  final h = created.hour.toString().padLeft(2, '0');
  final mi = created.minute.toString().padLeft(2, '0');
  final s = created.second.toString().padLeft(2, '0');
  final name = _xmlEscape(title ?? '');
  return '<?xpacket begin="?" id="W5M0MpCehiHzreSzNTczkc9d"?>\n'
      '<x:xmpmeta xmlns:x="adobe:ns:meta/">\n'
      ' <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">\n'
      '  <rdf:Description rdf:about=""\n'
      '    xmlns:dc="http://purl.org/dc/elements/1.1/"\n'
      '    xmlns:xmp="http://ns.adobe.com/xap/1.0/"\n'
      '    xmlns:pdf="http://ns.adobe.com/pdf/1.3/"\n'
      '    xmlns:pdfaid="http://www.aiim.org/pdfa/ns/id/">\n'
      '   <dc:title><rdf:Alt><rdf:li xml:lang="x-default">$name'
      '</rdf:li></rdf:Alt></dc:title>\n'
      '   <dc:format>application/pdf</dc:format>\n'
      '   <xmp:CreateDate>$y-$mo-${d}T$h:$mi:${s}Z</xmp:CreateDate>\n'
      '   <pdf:Producer>${_xmlEscape(producer)}</pdf:Producer>\n'
      '   <pdfaid:part>2</pdfaid:part>\n'
      '   <pdfaid:conformance>B</pdfaid:conformance>\n'
      '  </rdf:Description>\n'
      ' </rdf:RDF>\n'
      '</x:xmpmeta>\n'
      '<?xpacket end="w"?>';
}

/// A PDF number: two decimals at most, the trailing zeros die,
/// the bytes of the file stay small and the readers of every
/// decade parse the grammar of the spec.
String _num(double v) {
  final r = (v * 100).round();
  if (r % 100 == 0) return '${r ~/ 100}';
  if (r % 10 == 0) return '${r ~/ 100}.${(r % 100) ~/ 10}';
  final frac = r % 100;
  return '${r ~/ 100}.${frac < 10 ? '0' : ''}$frac';
}

String _fnvHex(List<int> bytes, int seed) {
  var h = 0xcbf29ce484222325 ^ seed;
  for (final b in bytes) {
    h ^= b;
    h = (h * 0x100000001b3) & 0xffffffffffffffff;
  }
  var s = h.toRadixString(16);
  while (s.length < 16) {
    s = '0$s';
  }
  return s;
}

/// The whole PDF/A-2b archive: [pages] in their print order, the
/// XMP of the catalog answers [title], [producer] and the
/// [created] stamp. The trailer carries the /ID of the file, the
/// two halves hash the body: the same pages answer the same
/// bytes, the test suite walks the offsets back.
Uint8List buildPdfaArchive(List<PdfaPage> pages,
    {String? title, String producer = 'Lestang Outils',
    required DateTime created}) {
  final objects = <int, List<int>>{};
  void obj(int n, String head, Uint8List? stream) {
    final b = BytesBuilder(copy: false);
    b.add('$n 0 obj\n$head'.codeUnits);
    if (stream != null) {
      b.add('\nstream\n'.codeUnits);
      b.add(stream);
      b.add('\nendstream'.codeUnits);
    }
    b.add('\nendobj\n'.codeUnits);
    objects[n] = b.takeBytes();
  }

  final xmp = _xmpOf(title, producer, created);
  /* the XMP packet is UTF-8 ( ISO 16684-1 ): the wide titles
     travel as their bytes, the /Length counts the bytes */
  final xmpBytes = Uint8List.fromList(utf8.encode(xmp));
  final icc = buildIccSRgbProfile();
  /* 1 the catalog, 2 the page tree, 3 the XMP, 4 the output
     intent, 5 the ICC profile, then three objects per page */
  obj(1,
      '<< /Type /Catalog /Pages 2 0 R /Metadata 3 0 R '
      '/OutputIntents [ 4 0 R ] >>',
      null);
  final kids = <String>[];
  for (var i = 0; i < pages.length; i++) {
    kids.add('${6 + 3 * i} 0 R');
  }
  obj(
      2,
      '<< /Type /Pages /Count ${pages.length} '
      '/Kids [ ${kids.join(' ')} ] >>',
      null);
  obj(
      3,
      '<< /Type /Metadata /Subtype /XML /Length '
      '${xmpBytes.length} >>',
      xmpBytes);
  obj(
      4,
      '<< /Type /OutputIntent /S /GTS_PDFA '
      '/OutputConditionIdentifier (sRGB IEC61966-2.1) '
      '/DestOutputProfile 5 0 R >>',
      null);
  obj(5, '<< /N 3 /Length ${icc.length} >>', icc);
  for (var i = 0; i < pages.length; i++) {
    final p = pages[i];
    final px = jpegSize(p.jpeg);
    /* the raster refuses to lie: a JPEG the parse cannot read
       never walks into an archive that declares the pixels */
    final w = px?.width;
    final h = px?.height;
    if (w == null || h == null || w == 0 || h == 0) {
      throw ArgumentError('page ${i + 1} carries no readable JPEG');
    }
    final page = 6 + 3 * i;
    obj(
        page,
        '<< /Type /Page /Parent 2 0 R '
        '/MediaBox [ 0 0 ${_num(p.width)} ${_num(p.height)} ] '
        '/Resources << /XObject << /Im0 ${page + 1} 0 R >> >> '
        '/Contents ${page + 2} 0 R >>',
        null);
    obj(
        page + 1,
        '<< /Type /XObject /Subtype /Image /Width $w /Height $h '
        '/ColorSpace /DeviceRGB /BitsPerComponent 8 '
        '/Filter /DCTDecode /Length ${p.jpeg.length} >>',
        p.jpeg);
    obj(
        page + 2,
        '<< /Length ${'q ${_num(p.width)} 0 0 ${_num(p.height)} '
            '0 0 cm /Im0 Do Q'.length} >>',
        Uint8List.fromList(
            'q ${_num(p.width)} 0 0 ${_num(p.height)} 0 0 cm '
            '/Im0 Do Q'
                .codeUnits));
  }
  final count = 5 + 3 * pages.length;
  final body = BytesBuilder(copy: false);
  /* the binary comment line keeps the antique readers honest:
     they stop guessing the text encoding of the file here, and
     every offset of the xref counts it: the header rides the
     body, the xref points inside one stream of bytes */
  body.add('%PDF-1.7\n%'.codeUnits);
  body.add([0xe2, 0xe3, 0xcf, 0xd3]);
  body.add('\n'.codeUnits);
  final offsets = <int>[];
  for (var n = 1; n <= count; n++) {
    offsets.add(body.length);
    body.add(objects[n]!);
  }
  final xrefAt = body.length;
  final bodyBytes = body.takeBytes();
  final xref = BytesBuilder(copy: false);
  xref.add('xref\n0 ${count + 1}\n'.codeUnits);
  xref.add('0000000000 65535 f\r\n'.codeUnits);
  for (final o in offsets) {
    xref.add('${o.toString().padLeft(10, '0')} 00000 n\r\n'.codeUnits);
  }
  final id1 = _fnvHex(bodyBytes, 0);
  final id2 = _fnvHex(bodyBytes, 0x5a17);
  xref.add('trailer\n<< /Size ${count + 1} /Root 1 0 R '
      '/ID [ <$id1> <$id2> ] >>\n'.codeUnits);
  xref.add('startxref\n$xrefAt\n%%EOF\n'.codeUnits);
  final out = BytesBuilder(copy: false);
  out.add(bodyBytes);
  out.add(xref.toBytes());
  return out.toBytes();
}
