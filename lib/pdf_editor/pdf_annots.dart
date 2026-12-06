/* The native annotations of the PDF editor ( lot 236 ): the
   objects of the /Annots arrays of the pages, the true annotations
   of ISO 32000. Every reader lists them in its comment panel, they
   edit, they move, they carry an author and a date, they copy from
   one file to another. The model, the appearance streams and the
   small syntax helpers live here, pure and tested; the stamper
   writes them into the file ( stampAnnots in pdf_stamper.dart )
   with the same incremental update as its marks: the original bytes
   never move. The rects are in PDF page coordinates ( y up ), the
   /Rect order [ left bottom right top ].
   SPDX-License-Identifier: MIT. */
import 'dart:convert';

/// The subtypes the editor writes ( ISO 32000-1, table 170 ).
enum PdfAnnotSubtype {
  text,
  freeText,
  highlight,
  square,
  circle,
  line,
  underline,
  strikeOut,
  link,
}

/// The /Subtype name of the file for one subtype.
String pdfAnnotSubtypeName(PdfAnnotSubtype s) {
  switch (s) {
    case PdfAnnotSubtype.text:
      return 'Text';
    case PdfAnnotSubtype.freeText:
      return 'FreeText';
    case PdfAnnotSubtype.highlight:
      return 'Highlight';
    case PdfAnnotSubtype.square:
      return 'Square';
    case PdfAnnotSubtype.circle:
      return 'Circle';
    case PdfAnnotSubtype.line:
      return 'Line';
    case PdfAnnotSubtype.underline:
      return 'Underline';
    case PdfAnnotSubtype.strikeOut:
      return 'StrikeOut';
    case PdfAnnotSubtype.link:
      return 'Link';
  }
}

/// The subtype back from its /Subtype name, null when the file
/// carries another one ( Ink, Stamp, Polygon... ).
PdfAnnotSubtype? pdfAnnotSubtypeOf(String name) {
  switch (name) {
    case 'Text':
      return PdfAnnotSubtype.text;
    case 'FreeText':
      return PdfAnnotSubtype.freeText;
    case 'Highlight':
      return PdfAnnotSubtype.highlight;
    case 'Square':
      return PdfAnnotSubtype.square;
    case 'Circle':
      return PdfAnnotSubtype.circle;
    case 'Line':
      return PdfAnnotSubtype.line;
    case 'Underline':
      return PdfAnnotSubtype.underline;
    case 'StrikeOut':
      return PdfAnnotSubtype.strikeOut;
    case 'Link':
      return PdfAnnotSubtype.link;
    default:
      return null;
  }
}

/// One native annotation. [page] is 1-based, [rect] the /Rect
/// [ left bottom right top ] in PDF page coordinates ( y up ).
class PdfAnnot {
  final PdfAnnotSubtype subtype;
  final int page;
  final List<double> rect;
  final String contents;
  final String? author;
  final String? modified;
  final List<double>? color;
  final int flags;
  final String? url;
  final int? destPage;

  const PdfAnnot({
    required this.subtype,
    required this.page,
    required this.rect,
    this.contents = '',
    this.author,
    this.modified,
    this.color,
    this.flags = 4,
    this.url,
    this.destPage,
  });

  /// The JSON map of the annotation ( the session of the editor,
  /// the tests ).
  Map<String, dynamic> toMap() => {
        'subtype': pdfAnnotSubtypeName(subtype),
        'page': page,
        'rect': rect,
        'contents': contents,
        'author': author,
        'modified': modified,
        'color': color,
        'flags': flags,
        'url': url,
        'destPage': destPage,
      };

  /// The annotation back from its map, null when the subtype or the
  /// rect is broken.
  static PdfAnnot? fromMap(Map<String, dynamic> m) {
    final sub = m['subtype'];
    final st = sub is String ? pdfAnnotSubtypeOf(sub) : null;
    if (st == null) return null;
    final page = m['page'];
    if (page is! int) return null;
    final rawRect = m['rect'];
    if (rawRect is! List || rawRect.length != 4) return null;
    final rect = <double>[];
    for (final x in rawRect) {
      if (x is! num) return null;
      rect.add(x.toDouble());
    }
    final contents = m['contents'];
    final author = m['author'];
    final modified = m['modified'];
    var color = <double>[];
    var hasColor = false;
    final rawColor = m['color'];
    if (rawColor is List && rawColor.length == 3) {
      for (final x in rawColor) {
        if (x is! num) return null;
        color.add(x.toDouble());
      }
      hasColor = true;
    }
    final flags = m['flags'];
    final url = m['url'];
    final dest = m['destPage'];
    return PdfAnnot(
      subtype: st,
      page: page,
      rect: rect,
      contents: contents is String ? contents : '',
      author: author is String ? author : null,
      modified: modified is String ? modified : null,
      color: hasColor ? color : null,
      flags: flags is int ? flags : 4,
      url: url is String ? url : null,
      destPage: dest is int ? dest : null,
    );
  }
}

/// One annotation back from its parsed dictionary ( the values of
/// the parser of the stamper ): null when the dictionary is not an
/// annotation of a known subtype.
PdfAnnot? annotFromParsedDict(Map<String, dynamic> d,
    {required int page}) {
  final sub = d['Subtype'];
  if (sub is! String) return null;
  final st = pdfAnnotSubtypeOf(sub);
  if (st == null) return null;
  final rawRect = d['Rect'];
  if (rawRect is! List || rawRect.length != 4) return null;
  final rect = <double>[];
  for (final x in rawRect) {
    if (x is! num) return null;
    rect.add(x.toDouble());
  }
  final contents = d['Contents'];
  final author = d['T'];
  final modified = d['M'];
  final flags = d['F'];
  final rawColor = d['C'];
  List<double>? color;
  if (rawColor is List && rawColor.length == 3) {
    final c = <double>[];
    var ok = true;
    for (final x in rawColor) {
      if (x is! num) {
        ok = false;
        break;
      }
      c.add(x.toDouble());
    }
    if (ok) color = c;
  }
  String? url;
  final action = d['A'];
  if (action is Map<String, dynamic> &&
      action['S'] == 'URI' &&
      action['URI'] is String) {
    url = action['URI'] as String;
  }
  return PdfAnnot(
    subtype: st,
    page: page,
    rect: rect,
    contents: contents is String ? contents : '',
    author: author is String ? author : null,
    modified: modified is String ? modified : null,
    color: color,
    flags: flags is num ? flags.toInt() : 4,
    url: url,
  );
}

/// One number of the file: the integers drop their tail, the others
/// keep four decimals.
String pdfNum(num v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(4);

/// One literal string of the file: the parentheses and the backslash
/// escape, the controls go octal, the wide characters travel as
/// their UTF-8 bytes ( the parser of the stamper reads them back ).
String pdfTextString(String s) {
  final bs = String.fromCharCode(92);
  final out = StringBuffer('(');
  for (final c in s.runes) {
    if (c == 0x28 || c == 0x29 || c == 0x5c) {
      out.write(bs + String.fromCharCode(c));
    } else if (c == 0x0a) {
      out.write('${bs}n');
    } else if (c == 0x0d) {
      out.write('${bs}r');
    } else if (c == 0x09) {
      out.write('${bs}t');
    } else if (c < 0x20) {
      out.write(bs + c.toRadixString(8).padLeft(3, '0'));
    } else if (c <= 0x7e) {
      out.writeCharCode(c);
    } else {
      for (final byte in utf8.encode(String.fromCharCode(c))) {
        out.write(bs + byte.toRadixString(8).padLeft(3, '0'));
      }
    }
  }
  out.write(')');
  return out.toString();
}

/// The whole object body of one annotation ( the stamper writes it
/// under its object number ): the names with their slash, the
/// strings as literals, the appearance and the page as references.
String annotObjectToPdf(PdfAnnot a,
    {required int pageNum, int? apNum}) {
  final r = a.rect;
  final l = r[0] < r[2] ? r[0] : r[2];
  final b = r[1] < r[3] ? r[1] : r[3];
  final rr = r[0] > r[2] ? r[0] : r[2];
  final t = r[1] > r[3] ? r[1] : r[3];
  final buf = StringBuffer('<< /Type /Annot /Subtype /'
      '${pdfAnnotSubtypeName(a.subtype)} '
      '/Rect [ ${pdfNum(l)} ${pdfNum(b)} ${pdfNum(rr)} ${pdfNum(t)} ] '
      '/F ${a.flags} /P $pageNum 0 R');
  if (a.contents.isNotEmpty) {
    buf.write(' /Contents ${pdfTextString(a.contents)}');
  }
  if (a.author != null && a.author!.isNotEmpty) {
    buf.write(' /T ${pdfTextString(a.author!)}');
  }
  if (a.modified != null && a.modified!.isNotEmpty) {
    buf.write(' /M ${pdfTextString(a.modified!)}');
  }
  if (a.color != null && a.color!.length == 3) {
    buf.write(' /C [ ${pdfNum(a.color![0])} ${pdfNum(a.color![1])} '
        '${pdfNum(a.color![2])} ]');
  }
  if (apNum != null) buf.write(' /AP << /N $apNum 0 R >>');
  if (a.subtype == PdfAnnotSubtype.link) {
    buf.write(' /Border [ 0 0 0 ]');
    if (a.url != null && a.url!.isNotEmpty) {
      buf.write(' /A << /S /URI /URI ${pdfTextString(a.url!)} >>');
    }
  }
  buf.write(' >>');
  return buf.toString();
}

/// The colour of the appearance when the annotation carries none.
List<double> _defaultColor(PdfAnnotSubtype s) {
  switch (s) {
    case PdfAnnotSubtype.highlight:
      return [1, 1, 0];
    case PdfAnnotSubtype.square:
    case PdfAnnotSubtype.circle:
    case PdfAnnotSubtype.line:
      return [0.85, 0.1, 0.1];
    case PdfAnnotSubtype.text:
      return [1, 0.83, 0.05];
    default:
      return [0, 0, 0];
  }
}

/// The whole appearance object ( the /AP /N form XObject ) of one
/// annotation: every subtype the editor writes gets one, so every
/// reader renders the annotation the same even when it never
/// generates appearances itself ( PDF/A asks for it ). The stream
/// draws inside the /Rect frame, PDF page coordinates ( y up ).
/// The link annotations carry none ( an invisible hot zone ).
String buildAppearanceObject(PdfAnnot a) {
  final r = a.rect;
  final l = r[0] < r[2] ? r[0] : r[2];
  final b = r[1] < r[3] ? r[1] : r[3];
  final rr = r[0] > r[2] ? r[0] : r[2];
  final t = r[1] > r[3] ? r[1] : r[3];
  final w = rr - l;
  final h = t - b;
  final c = a.color ?? _defaultColor(a.subtype);
  final cr = pdfNum(c[0]);
  final cg = pdfNum(c[1]);
  final cb = pdfNum(c[2]);
  String body;
  var resources = '<< >>';
  switch (a.subtype) {
    case PdfAnnotSubtype.highlight:
      resources = '<< /ExtGState << /GS0 << /Type /ExtGState '
          '/ca 0.45 >> >> >>';
      body = 'q $cr $cg $cb rg /GS0 gs $l $b $w $h re f Q';
      break;
    case PdfAnnotSubtype.underline:
      final uy = b + h * 0.12;
      final lw = h * 0.06 < 1 ? 1 : h * 0.06;
      body = 'q $cr $cg $cb RG ${pdfNum(lw)} w $l $uy $rr $uy l S Q';
      break;
    case PdfAnnotSubtype.strikeOut:
      final sy = b + h * 0.5;
      final lw = h * 0.06 < 1 ? 1 : h * 0.06;
      body = 'q $cr $cg $cb RG ${pdfNum(lw)} w $l $sy $rr $sy l S Q';
      break;
    case PdfAnnotSubtype.square:
      body = 'q $cr $cg $cb RG 1 w $l $b $w $h re S Q';
      break;
    case PdfAnnotSubtype.circle:
      const k = 0.5523;
      final cx = l + w / 2;
      final cy = b + h / 2;
      final rx = w / 2;
      final ry = h / 2;
      body = 'q $cr $cg $cb RG 1 w '
          '${pdfNum(cx + rx)} ${pdfNum(cy)} m '
          '${pdfNum(cx + rx)} ${pdfNum(cy + k * ry)} '
          '${pdfNum(cx + k * rx)} ${pdfNum(cy + ry)} '
          '${pdfNum(cx)} ${pdfNum(cy + ry)} c '
          '${pdfNum(cx - k * rx)} ${pdfNum(cy + ry)} '
          '${pdfNum(cx - rx)} ${pdfNum(cy + k * ry)} '
          '${pdfNum(cx - rx)} ${pdfNum(cy)} c '
          '${pdfNum(cx - rx)} ${pdfNum(cy - k * ry)} '
          '${pdfNum(cx - k * rx)} ${pdfNum(cy - ry)} '
          '${pdfNum(cx)} ${pdfNum(cy - ry)} c '
          '${pdfNum(cx + k * rx)} ${pdfNum(cy - ry)} '
          '${pdfNum(cx + rx)} ${pdfNum(cy - k * ry)} '
          '${pdfNum(cx + rx)} ${pdfNum(cy)} c h S Q';
      break;
    case PdfAnnotSubtype.line:
      body = 'q $cr $cg $cb RG 1.5 w $l $b $rr $t l S Q';
      break;
    case PdfAnnotSubtype.text:
      final side = w < h ? w : h;
      body = 'q 1 0.83 0.05 rg $l $b $side $side re f '
          '0 0 0 RG 0.5 w $l $b $side $side re S Q';
      break;
    case PdfAnnotSubtype.freeText:
      resources = '<< /Font << /Helv << /Type /Font '
          '/Subtype /Type1 /BaseFont /Helvetica >> >> >>';
      final fs = h * 0.7 < 6 ? 6 : h * 0.7;
      var line = a.contents.split('\n').first;
      if (line.length > 200) line = line.substring(0, 200);
      body = 'q 1 1 0.6 rg $l $b $w $h re f '
          '0 0 0 RG 0.5 w $l $b $w $h re S '
          'BT /Helv ${pdfNum(fs)} Tf 2 ${pdfNum(h * 0.2)} Td '
          '${pdfTextString(line)} Tj ET Q';
      break;
    case PdfAnnotSubtype.link:
      body = '';
      break;
  }
  final data = utf8.encode(body);
  final head = '<< /Type /XObject /Subtype /Form '
      '/BBox [ ${pdfNum(l)} ${pdfNum(b)} ${pdfNum(rr)} ${pdfNum(t)} ] '
      '/Resources $resources /Length ${data.length} >>'
      '\nstream\n';
  return '$head$body\nendstream';
}
