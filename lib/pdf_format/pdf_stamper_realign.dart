part of 'pdf_stamper.dart';

/* Module: Scan inspection, direct JPEG slices and JPEG page replacement.
   This part shares the stamper library so its private implementation
   types remain encapsulated. */

/* Lot 510: conservative inspection and incremental replacement of scanned
   pages by a JPEG quality 90. The inspector accepts one full-page image as
   the last painted content. Text or vectors painted before it are baked into
   the rendered JPEG and require allowCoveredText. Annotations, rotation,
   transparency, multiple images and content after the image are refused.
   The writer appends new objects and never rewrites the source prefix. */
class PdfRealignPageInspection {
  const PdfRealignPageInspection({
    required this.page,
    required this.ok,
    required this.reason,
    required this.coveredText,
    required this.widthPt,
    required this.heightPt,
    this.jpegOffset = 0,
    this.jpegLength = 0,
    this.imageWidth = 0,
    this.imageHeight = 0,
    this.imageHasDecode = false,
  });

  final int page;
  final bool ok;
  final String reason;
  final bool coveredText;
  final double widthPt;
  final double heightPt;

  /* Lot 523: the direct DCT road. A page the inspection proved to be
     exactly one bare /DCTDecode full-page image answers the raw span of
     its embedded JPEG here; every other shape keeps the zeros and the
     ordinary render answers. */
  final int jpegOffset;
  final int jpegLength;
  final int imageWidth;
  final int imageHeight;

  /* Lot 525: the image carries a /Decode table ( the inversion
     array of the scanned negatives ): the direct road of the
     realign refuses the raw slice, the ordinary render answers. */
  final bool imageHasDecode;

  Map<String, dynamic> toMap() => {
        'page': page,
        'ok': ok,
        'reason': reason,
        'coveredText': coveredText,
        'widthPt': widthPt,
        'heightPt': heightPt,
        'jpegOffset': jpegOffset,
        'jpegLength': jpegLength,
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
        'imageHasDecode': imageHasDecode,
      };

  static PdfRealignPageInspection? fromMap(Map<String, dynamic> m) {
    final page = m['page'];
    final ok = m['ok'];
    final reason = m['reason'];
    final covered = m['coveredText'];
    final w = m['widthPt'];
    final h = m['heightPt'];
    if (page is! int || ok is! bool || reason is! String ||
        covered is! bool || w is! num || h is! num) {
      return null;
    }
    final jpegOffset = m['jpegOffset'];
    final jpegLength = m['jpegLength'];
    final imageWidth = m['imageWidth'];
    final imageHeight = m['imageHeight'];
    final imageHasDecode = m['imageHasDecode'];
    return PdfRealignPageInspection(
      page: page,
      ok: ok,
      reason: reason,
      coveredText: covered,
      widthPt: w.toDouble(),
      heightPt: h.toDouble(),
      jpegOffset: jpegOffset is int ? jpegOffset : 0,
      jpegLength: jpegLength is int ? jpegLength : 0,
      imageWidth: imageWidth is int ? imageWidth : 0,
      imageHeight: imageHeight is int ? imageHeight : 0,
      imageHasDecode: imageHasDecode is bool ? imageHasDecode : false,
    );
  }
}

class PdfPageJpegReplacement {
  const PdfPageJpegReplacement({
    required this.page,
    required this.jpeg,
    required this.width,
    required this.height,
    required this.pageWidthPt,
    required this.pageHeightPt,
    required this.sha256,
    this.allowCoveredText = false,
  });

  final int page;
  final Uint8List jpeg;
  final int width;
  final int height;
  final double pageWidthPt;
  final double pageHeightPt;
  final String sha256;
  final bool allowCoveredText;
}

class _RealignToken {
  const _RealignToken(this.text,
      {this.number = false, this.name = false, this.string = false});
  final String text;
  final bool number;
  final bool name;
  final bool string;
}

bool _realignBlank(int c) =>
    c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32;

bool _realignDelimiter(int c) =>
    _realignBlank(c) || c == 0x28 || c == 0x29 || c == 0x3c ||
    c == 0x3e || c == 0x5b || c == 0x5d || c == 0x7b ||
    c == 0x7d || c == 0x2f || c == 0x25;

List<_RealignToken> _realignTokens(String source) {
  final b = source.codeUnits;
  final out = <_RealignToken>[];
  final number = RegExp(r'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)$');
  var i = 0;
  while (i < b.length) {
    final c = b[i];
    if (_realignBlank(c)) {
      i++;
      continue;
    }
    if (c == 0x25) {
      while (i < b.length && b[i] != 10 && b[i] != 13) {
        i++;
      }
      continue;
    }
    if (c == 0x2f) {
      final start = ++i;
      while (i < b.length && !_realignDelimiter(b[i])) {
        i++;
      }
      out.add(_RealignToken(String.fromCharCodes(b, start, i), name: true));
      continue;
    }
    if (c == 0x3c && i + 1 < b.length && b[i + 1] == 0x3c) {
      out.add(const _RealignToken('<<'));
      i += 2;
      continue;
    }
    if (c == 0x3c) {
      i++;
      while (i < b.length && b[i] != 0x3e) {
        i++;
      }
      if (i < b.length) i++;
      out.add(const _RealignToken('string', string: true));
      continue;
    }
    if (c == 0x28) {
      var depth = 1;
      i++;
      while (i < b.length && depth > 0) {
        final d = b[i];
        if (d == 0x5c) {
          i += 2;
          continue;
        }
        if (d == 0x28) depth++;
        if (d == 0x29) depth--;
        i++;
      }
      out.add(const _RealignToken('string', string: true));
      continue;
    }
    if (c == 0x5b || c == 0x5d) {
      out.add(_RealignToken(String.fromCharCode(c)));
      i++;
      continue;
    }
    final start = i;
    while (i < b.length && !_realignDelimiter(b[i])) {
      i++;
    }
    if (i == start) {
      i++;
      continue;
    }
    final text = String.fromCharCodes(b, start, i);
    out.add(_RealignToken(text, number: number.hasMatch(text)));
  }
  return out;
}

Map<String, dynamic>? _realignMap(_Pdf pdf, dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is PdfStampRef) {
    final object = pdf.object(value.num);
    if (object is Map<String, dynamic>) return object;
  }
  return null;
}

List<double>? _realignBox(dynamic raw) {
  if (raw is! List || raw.length < 4) return null;
  final out = <double>[];
  for (var i = 0; i < 4; i++) {
    final value = raw[i];
    if (value is! num || !value.toDouble().isFinite) return null;
    out.add(value.toDouble());
  }
  return out;
}

List<double>? _realignInheritedBox(
    _Pdf pdf, Map<String, dynamic> dict, String key) {
  Map<String, dynamic>? node = dict;
  for (var depth = 0; depth < 32; depth++) {
    final current = node;
    if (current == null) return null;
    final box = _realignBox(current[key]);
    if (box != null) return box;
    final parent = current['Parent'];
    if (parent is! PdfStampRef) return null;
    node = _realignMap(pdf, parent);
  }
  return null;
}

Map<String, dynamic>? _realignResources(
    _Pdf pdf, Map<String, dynamic> dict) {
  Map<String, dynamic>? node = dict;
  for (var depth = 0; depth < 32; depth++) {
    final current = node;
    if (current == null) return null;
    final resources = _realignMap(pdf, current['Resources']);
    if (resources != null) return resources;
    final parent = current['Parent'];
    if (parent is! PdfStampRef) return null;
    node = _realignMap(pdf, parent);
  }
  return null;
}

String? _realignContent(_Pdf pdf, Map<String, dynamic> dict) {
  final raw = dict['Contents'];
  final refs = <PdfStampRef>[];
  if (raw is PdfStampRef) {
    refs.add(raw);
  } else if (raw is List && raw.isNotEmpty) {
    for (final value in raw) {
      if (value is! PdfStampRef) return null;
      refs.add(value);
    }
  } else {
    return null;
  }
  final out = StringBuffer();
  var total = 0;
  for (final ref in refs) {
    final object = pdf.object(ref.num);
    if (object is! _StreamObject) return null;
    total += object.data.length;
    if (total > 8 * 1024 * 1024) return null;
    out.write(latin1.decode(object.data));
    out.write('\n');
  }
  return out.toString();
}

const Set<String> _realignNonPainting = <String>{
  'q', 'Q', 'cm', 'BT', 'ET', 'Tf', 'Td', 'TD', 'Tm', 'T*', 'Tc', 'Tw',
  'Tz', 'TL', 'Ts', 'Tr', 'rg', 'RG', 'g', 'G', 'k', 'K', 'gs', 'cs',
  'CS', 'sc', 'SC', 'scn', 'SCN', 'w', 'J', 'j', 'M', 'd', 'ri', 'i',
  'm', 'l', 'c', 'v', 'y', 'h', 're', 'W', 'W*', 'n',
};

const Set<String> _realignPainting = <String>{
  'Tj', 'TJ', "'", '"', 'S', 's', 'f', 'F', 'f*', 'B', 'B*', 'b', 'b*',
  'sh',
};

PdfRealignPageInspection _realignFailure(int page, String reason,
        {bool coveredText = false, double widthPt = 0, double heightPt = 0}) =>
    PdfRealignPageInspection(
      page: page,
      ok: false,
      reason: reason,
      coveredText: coveredText,
      widthPt: widthPt,
      heightPt: heightPt,
    );

PdfRealignPageInspection _inspectRealignPage(
    _Pdf pdf, int pageNumber, int pageObject) {
  final page = pageNumber;
  try {
    final xrefEntry = pdf.xref[pageObject];
    if (xrefEntry != null && xrefEntry.objstmNum != 0) {
      return _realignFailure(page, 'object stream', widthPt: 0, heightPt: 0);
    }
    final rawDict = pdf.object(pageObject);
    if (rawDict is! Map<String, dynamic>) {
      return _realignFailure(page, 'page object', widthPt: 0, heightPt: 0);
    }
    final dict = rawDict;
    const pageKeys = <String>{
      'Type', 'Parent', 'MediaBox', 'CropBox', 'Resources', 'Contents',
      'Rotate', 'Annots', 'Group',
    };
    for (final key in dict.keys) {
      if (!pageKeys.contains(key)) {
        return _realignFailure(page, 'page key $key',
            widthPt: 0, heightPt: 0);
      }
    }
    final crop = _realignInheritedBox(pdf, dict, 'CropBox') ??
        _realignInheritedBox(pdf, dict, 'MediaBox');
    if (crop == null || crop[2] <= crop[0] || crop[3] <= crop[1]) {
      return _realignFailure(page, 'page box');
    }
    final widthPt = crop[2] - crop[0];
    final heightPt = crop[3] - crop[1];
    var rotationNode = dict;
    var rotation = 0;
    for (var depth = 0; depth < 32; depth++) {
      final rawRotation = rotationNode['Rotate'];
      if (rawRotation is num) {
        rotation = ((rawRotation.toInt() % 360) + 360) % 360;
        break;
      }
      final parent = rotationNode['Parent'];
      if (parent is! PdfStampRef) break;
      final parentDict = _realignMap(pdf, parent);
      if (parentDict == null) break;
      rotationNode = parentDict;
    }
    if (rotation != 0) {
      return _realignFailure(page, 'rotation', widthPt: widthPt, heightPt: heightPt);
    }
    final annots = dict['Annots'];
    if (annots is PdfStampRef || (annots is List && annots.isNotEmpty)) {
      return _realignFailure(page, 'annotations', widthPt: widthPt, heightPt: heightPt);
    }
    /* Lot 522: a page /Group carries transparency, but NAPS2 marks
       every scan with a plain group over DeviceRGB, a group an opaque
       full-page JPEG cannot see: that shape answers inert and the
       writer erases it. Every other group keeps its refusal. */
    if (dict.containsKey('Group')) {
      final group = _realignMap(pdf, dict['Group']);
      final shape = group == null ? null : pdfNameOf(group['S']);
      final cs = group == null ? null : pdfNameOf(group['CS']);
      final inert = group != null &&
          shape == 'Transparency' &&
          (cs == 'DeviceRGB' || cs == 'DeviceGray') &&
          !group.containsKey('I') &&
          !group.containsKey('K');
      if (!inert) {
        return _realignFailure(page, 'transparency group',
            widthPt: widthPt, heightPt: heightPt);
      }
    }
    final content = _realignContent(pdf, dict);
    if (content == null) {
      return _realignFailure(page, 'content', widthPt: widthPt, heightPt: heightPt);
    }
    final tokens = _realignTokens(content);
    if (tokens.any((t) => t.text == 'BI')) {
      return _realignFailure(page, 'inline image', widthPt: widthPt, heightPt: heightPt);
    }
    final resources = _realignResources(pdf, dict);
    if (resources == null) {
      return _realignFailure(page, 'resources', widthPt: widthPt, heightPt: heightPt);
    }
    final xobjects = _realignMap(pdf, resources['XObject']);
    if (xobjects == null || xobjects.length != 1) {
      return _realignFailure(page, 'xobjects', widthPt: widthPt, heightPt: heightPt);
    }
    final extgstates = _realignMap(pdf, resources['ExtGState']);
    if (extgstates != null) {
      for (final value in extgstates.values) {
        final state = _realignMap(pdf, value);
        if (state == null) continue;
        final ca = state['ca'];
        final caStroke = state['CA'];
        final bm = state['BM'];
        if ((ca is num && ca.toDouble() < 0.999) ||
            (caStroke is num && caStroke.toDouble() < 0.999) ||
            (bm is PdfStampName && bm.name != 'Normal')) {
          return _realignFailure(page, 'transparency', widthPt: widthPt, heightPt: heightPt);
        }
      }
    }

    var candidate = -1;
    var jpegOffset = 0;
    var jpegLength = 0;
    var imageWidthPx = 0;
    var imageHeightPx = 0;
    var imageHasDecode = false;
    for (var i = 0; i < tokens.length; i++) {
      if (tokens[i].text != 'Do') continue;
      if (candidate >= 0 || i < 8 || tokens[i - 1].name == false ||
          tokens[i - 2].text != 'cm') {
        return _realignFailure(page, 'multiple images', widthPt: widthPt, heightPt: heightPt);
      }
      final matrix = <double>[];
      for (var k = i - 8; k <= i - 3; k++) {
        if (!tokens[k].number) {
          return _realignFailure(page, 'image matrix', widthPt: widthPt, heightPt: heightPt);
        }
        matrix.add(double.parse(tokens[k].text));
      }
      const tolerance = 0.51;
      if ((matrix[0] - widthPt).abs() > tolerance ||
          (matrix[3] - heightPt).abs() > tolerance ||
          matrix[1].abs() > tolerance || matrix[2].abs() > tolerance ||
          (matrix[4] - crop[0]).abs() > tolerance ||
          (matrix[5] - crop[1]).abs() > tolerance) {
        return _realignFailure(page, 'image not full page', widthPt: widthPt, heightPt: heightPt);
      }
      final imageName = tokens[i - 1].text;
      final imageRef = xobjects[imageName];
      if (imageRef is! PdfStampRef) {
        return _realignFailure(page, 'image resource', widthPt: widthPt, heightPt: heightPt);
      }
      final image = pdf.object(imageRef.num);
      if (image is! _StreamObject) {
        return _realignFailure(page, 'image object',
            widthPt: widthPt, heightPt: heightPt);
      }
      final imageWidth = image.dict['Width'];
      final imageHeight = image.dict['Height'];
      if (pdfNameOf(image.dict['Subtype']) != 'Image' ||
          imageWidth is! int || imageHeight is! int ||
          imageWidth <= 0 || imageHeight <= 0 ||
          image.dict['SMask'] != null || image.dict['Mask'] != null ||
          image.dict['ImageMask'] == true) {
        return _realignFailure(page, 'image object',
            widthPt: widthPt, heightPt: heightPt);
      }
      /* Lot 523: the direct DCT road. The bare /DCTDecode filter
         ( never an array, never decode parms ) with its raw span
         pinned by the parser answers the original bytes of the scan:
         no render, no q80 tile between the scan and the deskew.
         Every other filter keeps the ordinary render. Lot 525:
         the span answers even when the image carries a /Decode
         table ( the inverted scans ), the realign gate reads the
         flag and refuses the slice, the words of the inspection
         stay whole. */
      imageHasDecode = image.dict['Decode'] != null;
      if (pdfNameOf(image.dict['Filter']) == 'DCTDecode' &&
          image.dict['DecodeParms'] == null &&
          image.srcStart >= 0 && image.srcLen > 0) {
        jpegOffset = image.srcStart;
        jpegLength = image.srcLen;
      }
      imageWidthPx = imageWidth;
      imageHeightPx = imageHeight;
      candidate = i;
    }
    if (candidate < 0) {
      return _realignFailure(page, 'no image', widthPt: widthPt, heightPt: heightPt);
    }
    for (var i = candidate + 1; i < tokens.length; i++) {
      final token = tokens[i];
      if (token.number || token.text == 'q' || token.text == 'Q' ||
          token.text == 'cm') {
        continue;
      }
      return _realignFailure(page, 'content after image', widthPt: widthPt, heightPt: heightPt);
    }

    var coveredText = false;
    for (var i = 0; i < candidate; i++) {
      final token = tokens[i];
      if (token.number || token.name || token.string ||
          token.text == '[' || token.text == ']') {
        continue;
      }
      if (token.text == 'W' || token.text == 'W*') {
        return _realignFailure(page, 'clipping',
            widthPt: widthPt, heightPt: heightPt);
      }
      if (_realignNonPainting.contains(token.text)) continue;
      if (_realignPainting.contains(token.text)) {
        coveredText = true;
        continue;
      }
      return _realignFailure(page, 'unsupported operator ${token.text}',
          widthPt: widthPt, heightPt: heightPt);
    }
    return PdfRealignPageInspection(
      page: page,
      ok: true,
      reason: '',
      coveredText: coveredText,
      widthPt: widthPt,
      heightPt: heightPt,
      jpegOffset: jpegOffset,
      jpegLength: jpegLength,
      imageWidth: imageWidthPx,
      imageHeight: imageHeightPx,
      imageHasDecode: imageHasDecode,
    );
  } catch (e) {
    return _realignFailure(page, '$e');
  }
}

List<PdfRealignPageInspection> inspectPdfRealignPages(
    Uint8List src, List<int> pages) {
  final pdf = _Pdf.parse(src);
  if (pdf.encrypted) throw const PdfStampException('encrypted pdf');
  final numbers = pdf._pageNumbers();
  final seen = <int>{};
  for (final page in pages) {
    if (page < 1 || page > numbers.length || !seen.add(page)) {
      throw ArgumentError('invalid realign page $page');
    }
  }
  return [
    for (final page in pages) _inspectRealignPage(pdf, page, numbers[page - 1])
  ];
}

List<Map<String, dynamic>> inspectPdfRealignPagesTask(
    (Uint8List, List<int>) args) {
  return [
    for (final inspection in inspectPdfRealignPages(args.$1, args.$2))
      inspection.toMap(),
  ];
}

/* Lot 523: the probe of the direct DCT road. The slice must open like
   the JPEG the inspection announced: the same SOF walk the writer
   reads, a grayscale or a three-component frame, the exact announced
   size. Anything else answers false and the caller walks the ordinary
   render, never a refusal the user reads. */
bool realignDirectJpegValid(Uint8List bytes, int width, int height) {
  final probe = _jpegProbe(bytes);
  if (probe == null) return false;
  if (probe[0] != width || probe[1] != height) return false;
  return probe[2] == 1 || probe[2] == 3;
}

/* Lot 523: the direct DCT road reads the ORIGINAL embedded bytes of a
   page the inspection proved. The read and the probe walk a compute
   isolate, the UI thread never touches the file. A slice that moved
   ( the file changed under the run ), or that does not open like the
   announced JPEG, answers null: the caller falls back to the ordinary
   render. Top level, the path and the announced span walk in, the JPEG
   bytes walk out. */
Uint8List? realignDirectJpegTask((String, int, int, int, int) args) {
  final path = args.$1;
  final offset = args.$2;
  final length = args.$3;
  final width = args.$4;
  final height = args.$5;
  if (offset < 0 || length <= 0 || width <= 0 || height <= 0) {
    return null;
  }
  try {
    final handle = File(path).openSync();
    try {
      handle.setPositionSync(offset);
      final bytes = handle.readSync(length);
      if (bytes.length != length) return null;
      if (!realignDirectJpegValid(bytes, width, height)) return null;
      return bytes;
    } finally {
      handle.closeSync();
    }
  } catch (_) {
    return null;
  }
}

/* Lot 523: the SOF walk answers the size AND the component count: the
   direct DCT road feeds a grayscale or a three-component frame to the
   shared decoder, anything else falls back to the ordinary render. */
List<int>? _jpegProbe(Uint8List bytes) {
  if (bytes.length < 4 || bytes[0] != 0xff || bytes[1] != 0xd8) return null;
  const sof = <int>{
    0xc0, 0xc1, 0xc2, 0xc3, 0xc5, 0xc6, 0xc7,
    0xc9, 0xca, 0xcb, 0xcd, 0xce, 0xcf,
  };
  var i = 2;
  while (i + 4 <= bytes.length) {
    if (bytes[i] != 0xff) {
      i++;
      continue;
    }
    while (i < bytes.length && bytes[i] == 0xff) {
      i++;
    }
    if (i >= bytes.length) break;
    final marker = bytes[i++];
    if (marker == 0xd9 || marker == 0xda) break;
    if (marker == 0x01 || (marker >= 0xd0 && marker <= 0xd7)) continue;
    if (i + 2 > bytes.length) break;
    final length = (bytes[i] << 8) | bytes[i + 1];
    if (length < 2 || i + length > bytes.length) break;
    if (sof.contains(marker) && length >= 8) {
      final height = (bytes[i + 3] << 8) | bytes[i + 4];
      final width = (bytes[i + 5] << 8) | bytes[i + 6];
      final components = bytes[i + 7];
      if (width > 0 && height > 0) return <int>[width, height, components];
      return null;
    }
    i += length;
  }
  return null;
}

List<int>? _jpegSize(Uint8List bytes) {
  final probe = _jpegProbe(bytes);
  if (probe == null) return null;
  return <int>[probe[0], probe[1]];
}

/// The pixel size of a JPEG, public so the editor can name the
/// replacement dimensions before the task validates them.
List<int>? pdfJpegSize(Uint8List bytes) => _jpegSize(bytes);

Uint8List replacePdfPagesWithJpeg(
    Uint8List src, List<PdfPageJpegReplacement> replacements) {
  if (replacements.isEmpty) return src;
  final pdf = _Pdf.parse(src);
  if (pdf.encrypted) throw const PdfStampException('encrypted pdf');
  final pages = pdf._pageNumbers();
  var next = pdf.size;
  for (final key in pdf.xref.keys) {
    if (key >= next) next = key + 1;
  }
  final inspections = <int, PdfRealignPageInspection>{};
  for (final replacement in replacements) {
    if (replacement.page < 1 || replacement.page > pages.length) {
      throw ArgumentError('invalid realign replacement page ${replacement.page}');
    }
    final pageObject = pages[replacement.page - 1];
    inspections.putIfAbsent(
        pageObject, () => _inspectRealignPage(pdf, replacement.page, pageObject));
  }
  final redefs = <int, Map<String, dynamic>>{};
  final streams = <int, (Map<String, dynamic>, Uint8List)>{};
  final touched = <int>{};
  final seenPages = <int>{};
  for (final replacement in replacements) {
    final page = replacement.page;
    if (page < 1 || page > pages.length || !seenPages.add(page)) {
      throw ArgumentError('invalid realign replacement page $page');
    }
    final inspection = inspections[pages[page - 1]]!;
    if (!inspection.ok) {
      throw PdfStampException('page ${replacement.page}: ${inspection.reason}');
    }
    if (inspection.coveredText && !replacement.allowCoveredText) {
      throw PdfStampException('page ${replacement.page}: covered text');
    }
    final size = _jpegSize(replacement.jpeg);
    if (size == null) {
      throw ArgumentError('JPEG dimensions do not match page ${replacement.page}');
    }
    if (size[0] != replacement.width || size[1] != replacement.height) {
      throw ArgumentError('JPEG dimensions do not match page ${replacement.page}');
    }
    final digest = sha256.convert(replacement.jpeg).toString();
    if (digest.toLowerCase() != replacement.sha256.toLowerCase()) {
      throw ArgumentError('JPEG hash does not match page ${replacement.page}');
    }
    if (!(replacement.pageWidthPt > 0) || !(replacement.pageHeightPt > 0) ||
        !replacement.pageWidthPt.isFinite || !replacement.pageHeightPt.isFinite) {
      throw ArgumentError('invalid realign page size');
    }
    final pixelRatio = replacement.width / replacement.height;
    final pageRatio = replacement.pageWidthPt / replacement.pageHeightPt;
    if ((pixelRatio - pageRatio).abs() > pixelRatio * 0.02) {
      throw ArgumentError('JPEG aspect ratio does not match page ${replacement.page}');
    }

    final pageObject = pages[page - 1];
    final dict = Map<String, dynamic>.from(pdf.pageDict(page));
    final imageNumber = next++;
    final contentNumber = next++;
    final imageRef = PdfStampRef(imageNumber, 0);
    final contentRef = PdfStampRef(contentNumber, 0);
    dict['Contents'] = contentRef;
    dict['MediaBox'] = <num>[0, 0, replacement.pageWidthPt, replacement.pageHeightPt];
    dict['CropBox'] = <num>[0, 0, replacement.pageWidthPt, replacement.pageHeightPt];
    dict['Rotate'] = 0;
    dict.remove('Group');
    dict['Resources'] = <String, dynamic>{
      'ProcSet': <PdfStampName>[
        const PdfStampName('PDF'),
        const PdfStampName('ImageB'),
        const PdfStampName('ImageC'),
      ],
      'XObject': <String, dynamic>{'RealignIm': imageRef},
    };
    redefs[pageObject] = dict;
    streams[imageNumber] = (
      <String, dynamic>{
        'Type': const PdfStampName('XObject'),
        'Subtype': const PdfStampName('Image'),
        'Width': replacement.width,
        'Height': replacement.height,
        'ColorSpace': const PdfStampName('DeviceRGB'),
        'BitsPerComponent': 8,
        'Filter': const PdfStampName('DCTDecode'),
        'Length': replacement.jpeg.length,
      },
      replacement.jpeg,
    );
    final content = utf8.encode(
        'q\n${replacement.pageWidthPt} 0 0 ${replacement.pageHeightPt} 0 0 cm\n'
        '/RealignIm Do\nQ\n');
    streams[contentNumber] = (<String, dynamic>{'Length': content.length}, content);
    touched.add(pageObject);
    touched.add(imageNumber);
    touched.add(contentNumber);
  }

  final out = BytesBuilder(copy: false);
  out.add(src);
  final offsets = <int, int>{};
  for (final entry in streams.entries) {
    offsets[entry.key] = out.length;
    out.add(utf8.encode('${entry.key} 0 obj\n'));
    out.add(utf8.encode('${_writeDict(entry.value.$1)}\nstream\n'));
    out.add(entry.value.$2);
    out.add(utf8.encode('\nendstream\nendobj\n'));
  }
  for (final entry in redefs.entries) {
    offsets[entry.key] = out.length;
    out.add(utf8.encode('${entry.key} 0 obj\n${_writeDict(entry.value)}\nendobj\n'));
  }
  final numbers = touched.toList()..sort();
  final sections = <List<int>>[];
  var start = -2;
  var count = 0;
  for (final number in numbers) {
    if (number != start + count) {
      if (count > 0) sections.add(<int>[start, count]);
      start = number;
      count = 0;
    }
    count++;
  }
  sections.add(<int>[start, count]);
  final xrefAt = out.length;
  final buffer = StringBuffer('xref\n');
  for (final section in sections) {
    buffer.write('${section[0]} ${section[1]}\n');
    for (var n = section[0]; n < section[0] + section[1]; n++) {
      buffer.write('${offsets[n]!.toString().padLeft(10, '0')} 00000 n \n');
    }
  }
  buffer.write('trailer\n<< /Size $next /Root ${_writeValue(pdf.trailer['Root'])}'
      ' /ID ${_trailerId(pdf.trailer, src)} /Prev ${pdf.lastXrefOffset} >>\n');
  buffer.write('startxref\n$xrefAt\n%%EOF\n');
  out.add(utf8.encode(buffer.toString()));
  return out.toBytes();
}

Uint8List replacePdfPagesWithJpegTask(
    (Uint8List, List<List<dynamic>>) args) {
  final replacements = <PdfPageJpegReplacement>[];
  for (final raw in args.$2) {
    if (raw.length != 8 || raw[0] is! int || raw[1] is! Uint8List ||
        raw[2] is! int || raw[3] is! int || raw[4] is! num ||
        raw[5] is! num || raw[6] is! String || raw[7] is! bool) {
      throw ArgumentError('bad realign replacement');
    }
    replacements.add(PdfPageJpegReplacement(
      page: raw[0] as int,
      jpeg: raw[1] as Uint8List,
      width: raw[2] as int,
      height: raw[3] as int,
      pageWidthPt: (raw[4] as num).toDouble(),
      pageHeightPt: (raw[5] as num).toDouble(),
      sha256: raw[6] as String,
      allowCoveredText: raw[7] as bool,
    ));
  }
  return replacePdfPagesWithJpeg(args.$1, replacements);
}
