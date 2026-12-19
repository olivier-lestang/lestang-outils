/* The native annotations of PDF files ( lot 236 ), shared by the
   render worker and the editor: the
   objects of the /Annots arrays of the pages, the true annotations
   of ISO 32000. Every reader lists them in its comment panel, they
   edit, they move, they carry an author and a date, they copy from
   one file to another. The model, the appearance streams and the
   small syntax helpers live here, pure and tested; the stamper
   writes them into the file ( stampAnnots in pdf_stamper.dart )
   with the same incremental update as its marks: the original bytes
   never move. The rects are in PDF page coordinates ( y up ), the
   /Rect order [ left bottom right top ].
   Standard(s): ISO 32000 (PDF), the /Annots arrays of pages.
   SPDX-License-Identifier: MIT. */
import 'dart:convert';
import 'dart:math' as math;
import 'dart:math' show Random;

import 'package:lestang_outils/pdf_format/pdf_fonts.dart'
    show pdfCp1252, pdfFontResourceName;
import 'package:lestang_outils/pdf_format/pdf_names.dart';

/// The subtypes the editor writes ( ISO 32000-1, table 170 ).
/// Lot 287 adds the drawing subtypes: ink, polygon, polyLine,
/// squiggly, caret, stamp and redact.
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
  ink,
  polygon,
  polyLine,
  squiggly,
  caret,
  stamp,
  redact,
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
    case PdfAnnotSubtype.ink:
      return 'Ink';
    case PdfAnnotSubtype.polygon:
      return 'Polygon';
    case PdfAnnotSubtype.polyLine:
      return 'PolyLine';
    case PdfAnnotSubtype.squiggly:
      return 'Squiggly';
    case PdfAnnotSubtype.caret:
      return 'Caret';
    case PdfAnnotSubtype.stamp:
      return 'Stamp';
    case PdfAnnotSubtype.redact:
      return 'Redact';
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
    case 'Ink':
      return PdfAnnotSubtype.ink;
    case 'Polygon':
      return PdfAnnotSubtype.polygon;
    case 'PolyLine':
      return PdfAnnotSubtype.polyLine;
    case 'Squiggly':
      return PdfAnnotSubtype.squiggly;
    case 'Caret':
      return PdfAnnotSubtype.caret;
    case 'Stamp':
      return PdfAnnotSubtype.stamp;
    case 'Redact':
      return PdfAnnotSubtype.redact;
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

  /* lot 287: the rest of the standard entries ( ISO 32000-1,
     table 169 ): the creation date /CreationDate, the unique name
     /NM, the subject /Subj, the opacity /CA, the interior colour
     /IC, the quad points of the text markups /QuadPoints, the
     vertices of the polygons /Vertices, the ink lists /InkList,
     the line array and its ends /L and /LE, the intent /IT.
     Lot 300: the rich text of the viewers /RC ( the words again
     as the XHTML the readers of Foxit and PDF-XChange expect )
     and its default style /DS. */
  final String? created;
  final String? nm;
  final String? subj;
  final String? richContents;
  final String? defaultStyle;
  final double? opacity;
  final List<double>? interior;
  /* lot 358: the justification of the free text ( /Q, ISO
     32000-1 ): 0 left, 1 centre, 2 right, null answers the
     plain left of the old saves */
  final int? align;
  final List<double>? quadPoints;
  final List<double>? vertices;
  final List<List<double>>? inkList;
  final List<double>? line;
  final List<String>? lineEnds;
  final String? intent;

  /* lot 312: the styled fragments of the free text, plain maps
     ( the pdf_format layer never imports the mark model, the
     keys walk the shape of PdfMarkRun.toMap ). The runs own the
     styles of the words, the appearance draws them run by run,
     /Contents and /RC tell the same words to the readers. */
  final List<Map<String, dynamic>>? runs;

  /* lot 340: /Rotation of the framed annotations ( the key Foxit
     and PDF-XChange write, Adobe answers /Rotate on its
     squares ), whole degrees clockwise on the rendered page.
     Zero writes nothing: the readers draw the appearance stream
     as it lies, the stamper bakes the angle into the /AP, the
     key only tells the other editors the angle their handles
     read back. */
  final int rotation;

  /* lot 352: the review states of the third parties ( ISO
     32000-1, 12.5.6 ): /StateModel answers Marked or Review,
     /State the word of the verdict ( Marked, Accepted,
     Rejected ... ). The state annots never become marks, they
     stay third party and the save keeps them alive. */
  final String? stateModel;
  final String? state;

  /* lot 420: the comment threads of the file. /IRT points at the
     object of the parent message ( ISO 32000-1, 12.5.6.2 ), /RT
     names the relation ( R for a reply, Group for a bundle ),
     /StateModel and /State carry the review state of one message
     ( 12.5.6.5 ), and the private /LThread marks the annotation
     that carries the ROOT of a thread: its words when the
     /Contents slot already holds the words of its object ( a text
     box, whose own text IS its comment ), and its marking. The
     other editors ignore /LThread and read the standard keys, the
     round trip of the app reads both. */
  final String? parentNm;
  final String? replyType;
  final bool hasThread;
  final String? threadRoot;
  final bool threadMarked;

  /* lot 500: the JPEG of an image Stamp. The bytes live in a single
     image XObject; /LImageRef lets the reader rebuild the mark without
     decoding the appearance stream. */
  final List<int>? imageBytes;
  final int imageWidth;
  final int imageHeight;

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
    this.created,
    this.nm,
    this.subj,
    this.richContents,
    this.defaultStyle,
    this.opacity,
    this.interior,
    this.align,
    this.quadPoints,
    this.vertices,
    this.inkList,
    this.line,
    this.lineEnds,
    this.intent,
    this.runs,
    this.rotation = 0,
    this.stateModel,
    this.state,
    this.parentNm,
    this.replyType,
    this.hasThread = false,
    this.threadRoot,
    this.threadMarked = false,
    this.imageBytes,
    this.imageWidth = 0,
    this.imageHeight = 0,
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
        'created': created,
        'nm': nm,
        'subj': subj,
        'rc': richContents,
        'ds': defaultStyle,
        'opacity': opacity,
        'interior': interior,
        'align': align,
        'quadPoints': quadPoints,
        'vertices': vertices,
        'inkList': inkList,
        'line': line,
        'lineEnds': lineEnds,
        'intent': intent,
        'runs': runs,
        'rotation': rotation,
        'stateModel': stateModel,
        'state': state,
        'parentNm': parentNm,
        'rt': replyType,
        'hasThread': hasThread,
        'troot': threadRoot,
        'tmarked': threadMarked,
        'imageBytes': imageBytes,
        'imageWidth': imageWidth,
        'imageHeight': imageHeight,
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
    List<double>? nums(dynamic raw) {
      if (raw is! List) return null;
      final out = <double>[];
      for (final x in raw) {
        if (x is! num) return null;
        out.add(x.toDouble());
      }
      return out;
    }
    List<List<double>>? numLists(dynamic raw) {
      if (raw is! List) return null;
      final out = <List<double>>[];
      for (final e in raw) {
        final l = nums(e);
        if (l == null) return null;
        out.add(l);
      }
      return out;
    }
    List<String>? strs(dynamic raw) {
      if (raw is! List) return null;
      final out = <String>[];
      for (final e in raw) {
        if (e is! String) return null;
        out.add(e);
      }
      return out;
    }
    /* lot 312: the styled fragments of the free text, plain maps
       ( the bridge of the editor and the isolates keep them JSON
       shaped ), null when the list is empty or broken */
    List<Map<String, dynamic>>? runMaps(dynamic raw) {
      if (raw is! List) return null;
      final out = <Map<String, dynamic>>[];
      for (final e in raw) {
        if (e is Map<String, dynamic>) {
          out.add(e);
        } else if (e is Map) {
          out.add(Map<String, dynamic>.from(e));
        }
      }
      return out.isEmpty ? null : out;
    }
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
      created: m['created'] is String ? m['created'] as String : null,
      nm: m['nm'] is String ? m['nm'] as String : null,
      subj: m['subj'] is String ? m['subj'] as String : null,
      richContents: m['rc'] is String ? m['rc'] as String : null,
      defaultStyle: m['ds'] is String ? m['ds'] as String : null,
      opacity:
          m['opacity'] is num ? (m['opacity'] as num).toDouble() : null,
      interior: nums(m['interior']),
      align: m['align'] is int ? m['align'] as int : null,
      quadPoints: nums(m['quadPoints']),
      vertices: nums(m['vertices']),
      inkList: numLists(m['inkList']),
      line: nums(m['line']),
      lineEnds: strs(m['lineEnds']),
      intent: m['intent'] is String ? m['intent'] as String : null,
      runs: runMaps(m['runs']),
      rotation:
          m['rotation'] is num ? _normDeg(m['rotation'] as num) : 0,
      stateModel: m['stateModel'] is String ? m['stateModel'] as String : null,
      state: m['state'] is String ? m['state'] as String : null,
      parentNm: m['parentNm'] is String ? m['parentNm'] as String : null,
      replyType: m['rt'] is String ? m['rt'] as String : null,
      hasThread: m['hasThread'] == true,
      threadRoot: m['troot'] is String ? m['troot'] as String : null,
      threadMarked: m['tmarked'] == true,
      imageBytes: _imageBytesFromMap(m['imageBytes']),
      imageWidth: m['imageWidth'] is int ? m['imageWidth'] as int : 0,
      imageHeight: m['imageHeight'] is int ? m['imageHeight'] as int : 0,
    );
  }
}

/// Lot 303: the names of a parsed list ( the /LE line ends of an
/// annotation, /OpenArrow and friends ): every element answers
/// its text, a list that holds anything else answers null.
List<int>? _imageBytesFromMap(dynamic raw) {
  if (raw is! List) return null;
  final out = <int>[];
  for (final x in raw) {
    if (x is! int || x < 0 || x > 255) return null;
    out.add(x);
  }
  return out;
}

List<String>? _namesOf(dynamic raw) {
  if (raw is! List) return null;
  final out = <String>[];
  for (final e in raw) {
    final n = pdfNameOf(e);
    if (n == null) return null;
    out.add(n);
  }
  return out;
}

/// One annotation back from its parsed dictionary ( the values of
/// the parser of the stamper ): null when the dictionary is not an
/// annotation of a known subtype.
PdfAnnot? annotFromParsedDict(Map<String, dynamic> d,
    {required int page, List<int>? Function(dynamic)? imageLoader}) {
  final sub = pdfNameOf(d['Subtype']);
  if (sub == null) return null;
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
      pdfNameOf(action['S']) == 'URI' &&
      action['URI'] is String) {
    url = action['URI'] as String;
  }
  List<double>? nums(dynamic raw) {
    if (raw is! List) return null;
    final out = <double>[];
    for (final x in raw) {
      if (x is! num) return null;
      out.add(x.toDouble());
    }
    return out;
  }
  List<List<double>>? numLists(dynamic raw) {
    if (raw is! List) return null;
    final out = <List<double>>[];
    for (final e in raw) {
      final l = nums(e);
      if (l == null) return null;
      out.add(l);
    }
    return out;
  }
  final created = d['CreationDate'];
  final nm = d['NM'];
  final subj = d['Subj'];
  /* lot 420: the root of a thread tells its words ( when the
     /Contents slot already holds the words of its object ) and
     its marking through the private /LThread the save writes */
  final lthread = d['LThread'];
  final isRoot = lthread is Map<String, dynamic>;
  final Map<String, dynamic> rootDict =
      isRoot ? lthread : const <String, dynamic>{};
  String? threadRoot;
  if (rootDict['Root'] is String) {
    threadRoot = pdfDecodedTextString(rootDict['Root'] as String);
  }
  final imageWidth = d['LImageW'] is num ? (d['LImageW'] as num).toInt() : 0;
  final imageHeight =
      d['LImageH'] is num ? (d['LImageH'] as num).toInt() : 0;
  final imageStamp = st == PdfAnnotSubtype.stamp &&
      imageWidth > 0 &&
      imageHeight > 0 &&
      d['LImageRef'] != null;
  return PdfAnnot(
    subtype: st,
    page: page,
    rect: rect,
    /* lot 304: the text fields read back through the decoder,
       the BOM of the UTF-16BE and the plain UTF-8 of the wild
       producers answer their words */
    contents: contents is String ? pdfDecodedTextString(contents) : '',
    author: author is String ? pdfDecodedTextString(author) : null,
    modified: modified is String ? modified : null,
    color: color,
    flags: flags is num ? flags.toInt() : 4,
    url: url,
    created: created is String ? created : null,
    nm: nm is String ? nm : null,
    subj: subj is String ? pdfDecodedTextString(subj) : null,
    opacity: d['CA'] is num ? (d['CA'] as num).toDouble() : null,    /* lot 358: the justification /Q of the free text and the
       /DS of the readers ride back ( the line height of the
       paragraph reads the style ) */
    align: d['Q'] is num ? (d['Q'] as num).toInt() : null,
    defaultStyle:
        d['DS'] is String ? pdfDecodedTextString(d['DS'] as String) : null,

    interior: nums(d['IC']),
    quadPoints: nums(d['QuadPoints']),
    vertices: nums(d['Vertices']),
    inkList: numLists(d['InkList']),
    line: nums(d['L']),
    lineEnds: _namesOf(d['LE']),
    intent: pdfNameOf(d['IT'])?.replaceFirst('/', ''),
    /* lot 340: /Rotation ( Foxit, PDF-XChange ) comes first, the
       /Rotate Adobe stamps on its squares answers when it is
       absent, the fractionary angles of PXC round to the degree */
    rotation: d['Rotation'] is num
        ? _normDeg(d['Rotation'] as num)
        : (d['Rotate'] is num ? _normDeg(d['Rotate'] as num) : 0),
    /* lot 352: the review states of the third parties ride
       along, the markFromAnnot refuses them */
    stateModel: pdfNameOf(d['StateModel'])?.replaceFirst('/', ''),
    state: pdfNameOf(d['State'])?.replaceFirst('/', ''),
    /* lot 420: the relation of a reply and the private root of a
       thread ride along, the editor rebuilds its threads on them */
    replyType: pdfNameOf(d['RT']),
    hasThread: isRoot,
    threadRoot: threadRoot,
    threadMarked: rootDict['Marked'] == true,
    imageBytes: imageStamp && imageLoader != null
        ? imageLoader(d['LImageRef'])
        : null,
    imageWidth: imageStamp ? imageWidth : 0,
    imageHeight: imageStamp ? imageHeight : 0,
  );
}

/// One number of the file: the integers drop their tail, the others
/// keep four decimals.
String pdfNum(num v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(4);

/* Lot 340: any angle to its whole degrees 0..359, the fractionary
   /Rotation of the wild writers rounds to the nearest degree, the
   file never carries a negative nor a 360. */
int _normDeg(num v) => ((v.round() % 360) + 360) % 360;

/* Lot 340: the upright frame centred on the axis aligned box of a
   turned object. The widths solve the two equations of the turn
   ( the sides of the bounding box of a rotation read the cosines
   and the sines of the angle ), the corners stay on the centre.
   The 45 degree turns own one degree of freedom ( the cosines and
   the sines weigh the same, every pair of widths answers ), the
   square takes the place; a broken box falls back on the axis
   aligned one, the object never dies. The frame is agnostic of
   the axis direction, the display ( y down ) and the user space
   ( y up ) read the same numbers. */
List<double> unrotatedFrameOf(List<double> aabb, int rotation) {
  final w1 = aabb[2] - aabb[0];
  final h1 = aabb[3] - aabb[1];
  final cx = (aabb[0] + aabb[2]) / 2;
  final cy = (aabb[1] + aabb[3]) / 2;
  final r = _normDeg(rotation);
  if (r == 0 || w1 <= 0 || h1 <= 0) {
    return [aabb[0], aabb[1], w1, h1];
  }
  final a = r * math.pi / 180;
  final c = math.cos(a).abs();
  final s = math.sin(a).abs();
  final d = c * c - s * s;
  double w0;
  double h0;
  if (d.abs() < 0.02) {
    w0 = h0 = (w1 + h1) / (2 * (c + s));
  } else {
    w0 = (w1 * c - h1 * s) / d;
    h0 = (h1 * c - w1 * s) / d;
  }
  if (w0 <= 0 || h0 <= 0) {
    w0 = w1;
    h0 = h1;
  }
  /* the numbers cut at six decimals: the floats of the turns
     never leak their dust into the stream of the file */
  double cut(double v) => (v * 1000000).round() / 1000000;
  w0 = cut(w0);
  h0 = cut(h0);
  return [cut(cx - w0 / 2), cut(cy - h0 / 2), w0, h0];
}

/* Lot 340: the cm that turns the upright frame back around the
   centre ( cx, cy ) of its axis aligned box: the whole degrees
   walk clockwise on the rendered page, the y up frame of the
   file reads them as the negative trigonometric angle. The six
   coefficients cut at six decimals: the quarter turns answer
   the plain integers of the editors, pdfNum never writes a
   minus zero. */
List<double> bakedRotationMatrix(int rotation, double cx, double cy) {
  final r = _normDeg(rotation);
  final a = r * math.pi / 180;
  double cut(double v) => (v * 1000000).round() / 1000000;
  final A = cut(math.cos(a));
  final B = cut(-math.sin(a));
  final C = cut(math.sin(a));
  final D = cut(math.cos(a));
  final e = cut(cx - (A * cx + C * cy));
  final f = cut(cy - (B * cx + D * cy));
  return [A, B, C, D, e, f];
}

/// One unique annotation name ( /NM ): a random UUID v4, the
/// 8-4-4-4-12 hex form the readers expect.
String newAnnotNm() {
  final r = Random.secure();
  String hex(int bits) =>
      r.nextInt(1 << bits).toRadixString(16).padLeft(bits ~/ 4, '0');
  /* nextInt stops at 2^32: the 48 bits of the last group walk
     in two 24 bit chunks, the 32 bits of the first in two 16 */
  final a = hex(16) + hex(16), b = hex(16), c = hex(16), d = hex(16);
  final e = hex(24) + hex(24);
  return '${a.substring(0, 8)}-$b-4${c.substring(1)}'
      '-${'89ab'[r.nextInt(4)]}${d.substring(1)}-$e';
}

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

/// One PDF text string of the metadata ( lot 304 ): the plain
/// ASCII keeps the literal of always, everything else travels as
/// the UTF-16BE with its BOM the spec asks ( 7.9.2.2, the
/// /Contents /T /Subj /RC of the annotations ). The strict
/// readers ( Acrobat ) decode a plain UTF-8 as the
/// PDFDocEncoding and answer mojibake, the engines and the wild
/// writers read both: the accented and the foreign words of the
/// comments stay readable everywhere.
String pdfMetadataString(String s) {
  var plain = true;
  for (final c in s.runes) {
    if (c > 0x7e) {
      plain = false;
      break;
    }
  }
  if (plain) return pdfTextString(s);
  final out = StringBuffer('(');
  void byte(int v) =>
      out.write('\\${v.toRadixString(8).padLeft(3, '0')}');
  /* the BOM first, then every UTF-16 unit as its two bytes: the
     wide runes ride as their surrogate pairs, the reader pairs
     them back */
  byte(0xfe);
  byte(0xff);
  for (final u in s.codeUnits) {
    byte((u >> 8) & 0xff);
    byte(u & 0xff);
  }
  out.write(')');
  return out.toString();
}

/// One parsed string back to its text ( lot 304 ): the BOM of
/// the UTF-16BE rides first, the plain UTF-8 of the wild
/// producers ( and our own saves of before this lot ) heals
/// through the validity of its bytes, the plain PDFDocEncoding
/// answers as it lies. The engines run the same walk.
String pdfDecodedTextString(String raw) {
  final u = raw.codeUnits;
  if (u.length >= 2 && u[0] == 0xfe && u[1] == 0xff) {
    final units = <int>[];
    for (var i = 2; i + 1 < u.length; i += 2) {
      units.add(u[i] * 256 + u[i + 1]);
    }
    return String.fromCharCodes(units);
  }
  if (u.any((c) => c >= 0x80) && !u.any((c) => c > 0xff)) {
    try {
      return utf8.decode(u);
    } catch (_) {
      /* the broken sequence stays as it lies, the PDFDocEncoding
         keeps its bytes */
    }
  }
  return raw;
}

/// One literal string of a CONTENT stream ( lot 304 ): the
/// operands of the base fonts read one byte per glyph, the
/// accents travel as their Windows ANSI byte, the letters the
/// page holds nothing for drop. The appearance of the free text
/// drew the UTF-8 bytes of before: the base fonts answered
/// mojibake.
String pdfWinAnsiString(String s) {
  final out = StringBuffer('(');
  for (final code in s.runes) {
    if (code == 0x28 || code == 0x29 || code == 0x5c) {
      out.write('\\${String.fromCharCode(code)}');
    } else if (code >= 0x20 && code <= 0x7e) {
      out.write(String.fromCharCode(code));
    } else {
      final byte = pdfCp1252(code);
      if (byte >= 0) {
        out.write('\\${byte.toRadixString(8).padLeft(3, '0')}');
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
    {required int pageNum, int? apNum, int? irtNum, int? imageNum}) {
  final r = a.rect;
  final l = r[0] < r[2] ? r[0] : r[2];
  final b = r[1] < r[3] ? r[1] : r[3];
  final rr = r[0] > r[2] ? r[0] : r[2];
  final t = r[1] > r[3] ? r[1] : r[3];
  final buf = StringBuffer('<< /Type /Annot /Subtype /'
      '${pdfAnnotSubtypeName(a.subtype)} '
      '/Rect [ ${pdfNum(l)} ${pdfNum(b)} ${pdfNum(rr)} ${pdfNum(t)} ] '
      '/F ${a.flags} /P $pageNum 0 R');
  if (a.rotation != 0) {
    /* lot 340: the angle of the rotation handle rides as
       /Rotation, the other editors read it back */
    buf.write(' /Rotation ${_normDeg(a.rotation)}');
  }
  if (a.contents.isNotEmpty) {
    /* lot 304: the PDF text strings travel as the spec asks,
       the UTF-16BE with its BOM when the words leave the ASCII */
    buf.write(' /Contents ${pdfMetadataString(a.contents)}');
  }
  if (a.author != null && a.author!.isNotEmpty) {
    buf.write(' /T ${pdfMetadataString(a.author!)}');
  }
  if (a.modified != null && a.modified!.isNotEmpty) {
    buf.write(' /M ${pdfTextString(a.modified!)}');
  }
  if (a.color != null && a.color!.length == 3) {
    buf.write(' /C [ ${pdfNum(a.color![0])} ${pdfNum(a.color![1])} '
        '${pdfNum(a.color![2])} ]');
  }
  String arr(List<double> v) => '[ ${v.map(pdfNum).join(' ')} ]';
  if (a.created != null && a.created!.isNotEmpty) {
    buf.write(' /CreationDate ${pdfTextString(a.created!)}');
  }
  if (a.nm != null && a.nm!.isNotEmpty) {
    buf.write(' /NM ${pdfTextString(a.nm!)}');
  }
  if (a.subj != null && a.subj!.isNotEmpty) {
    buf.write(' /Subj ${pdfMetadataString(a.subj!)}');
  }
  /* lot 420: a reply points at the object of its parent through
     /IRT and names the relation with /RT ( R, ISO 32000-1,
     12.5.6.2 ), the review state of one message rides as the
     standard pair /StateModel /Review and /State ( 12.5.6.5 ),
     and the root of a thread tells the app which annotation it is
     through the private /LThread ( the other editors ignore it,
     the standard keys carry the meaning they read ) */
  if (irtNum != null) {
    buf.write(' /IRT $irtNum 0 R /RT /${a.replyType ?? 'R'}');
  }
  if (a.stateModel != null && a.stateModel!.isNotEmpty) {
    buf.write(' /StateModel /${a.stateModel}');
    if (a.state != null && a.state!.isNotEmpty) {
      buf.write(' /State /${a.state}');
    }
  }
  if (a.hasThread) {
    buf.write(' /LThread <<');
    if (a.threadRoot != null && a.threadRoot!.isNotEmpty) {
      buf.write(' /Root ${pdfMetadataString(a.threadRoot!)}');
    }
    if (a.threadMarked) buf.write(' /Marked true');
    buf.write(' >>');
  }
  if (a.richContents != null && a.richContents!.isNotEmpty) {
    buf.write(' /RC ${pdfMetadataString(a.richContents!)}');
  }
  if (a.defaultStyle != null && a.defaultStyle!.isNotEmpty) {
    buf.write(' /DS ${pdfTextString(a.defaultStyle!)}');
  }
  /* lot 358: the justification of the free text ( /Q, ISO
     32000-1: 0 left, 1 centre, 2 right ) */
  if (a.align != null && a.align! >= 0 && a.align! <= 2) {
    buf.write(' /Q ${a.align}');
  }
  if (a.opacity != null) buf.write(' /CA ${pdfNum(a.opacity!)}');
  if (a.interior != null && a.interior!.length == 3) {
    buf.write(' /IC ${arr(a.interior!)}');
  }
  if (a.quadPoints != null && a.quadPoints!.length >= 8) {
    buf.write(' /QuadPoints ${arr(a.quadPoints!)}');
  }
  if (a.vertices != null && a.vertices!.isNotEmpty) {
    buf.write(' /Vertices ${arr(a.vertices!)}');
  }
  if (a.inkList != null && a.inkList!.isNotEmpty) {
    final lists = a.inkList!.map((e) => arr(e)).join(' ');
    buf.write(' /InkList [ $lists ]');
  }
  if (a.line != null && a.line!.length == 4) {
    buf.write(' /L ${arr(a.line!)}');
  }
  if (a.lineEnds != null && a.lineEnds!.isNotEmpty) {
    final ends = a.lineEnds!.map((e) => '/$e').join(' ');
    buf.write(' /LE [ $ends ]');
  }
  if (a.intent != null && a.intent!.isNotEmpty) {
    buf.write(' /IT /${a.intent}');
  }
  /* lot 310: the typewriter answers the readers: the border
     carries no width, Foxit and PDF-XChange stamp the same /BS */
  if (a.subtype == PdfAnnotSubtype.freeText) {
    buf.write(' /BS << /W 0 >>');
  }
  if (imageNum != null &&
      a.subtype == PdfAnnotSubtype.stamp &&
      a.imageBytes != null &&
      a.imageBytes!.isNotEmpty &&
      a.imageWidth > 0 &&
      a.imageHeight > 0) {
    /* private keys of our own writer: the other readers ignore them,
       the image bytes stay in the single XObject they reference */
    buf.write(' /LImageRef $imageNum 0 R');
    buf.write(' /LImageW ${a.imageWidth} /LImageH ${a.imageHeight}');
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
    case PdfAnnotSubtype.ink:
    case PdfAnnotSubtype.polygon:
    case PdfAnnotSubtype.polyLine:
    case PdfAnnotSubtype.squiggly:
    case PdfAnnotSubtype.caret:
    case PdfAnnotSubtype.stamp:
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
/// Lot 313: the wide runs ( the words outside the single byte
/// page ) paint their glyphs in the embedded fonts, [fontNums]
/// carries the object number of every family of the save, the
/// resources of the appearance reference them beside the faces
/// of the base font.
String buildAppearanceObject(PdfAnnot a,
    {Map<String, int> fontNums = const {}, int? imageNum}) {
  final r = a.rect;
  final bl = r[0] < r[2] ? r[0] : r[2];
  final bb = r[1] < r[3] ? r[1] : r[3];
  final brr = r[0] > r[2] ? r[0] : r[2];
  final bt = r[1] > r[3] ? r[1] : r[3];
  /* lot 340: the angle of the handle bakes into the stream. The
     body below draws in the upright frame of the object ( the
     solved frame of [unrotatedFrameOf], centred on the axis
     aligned /Rect ), the cm turns it around the centre: the
     quarter turns answer the integer coefficients of the
     editors, the other angles keep their four decimals. Without
     an angle the body draws exactly as before, the readers never
     applied /Rotation to a rendered appearance. */
  final rot = _normDeg(a.rotation);
  final u = rot == 0 ? null : unrotatedFrameOf([bl, bb, brr, bt], rot);
  var l = bl, b = bb, rr = brr, t = bt;
  var w = rr - l;
  var h = t - b;
  if (u != null) {
    l = u[0];
    b = u[1];
    w = u[2];
    h = u[3];
    rr = l + w;
    t = b + h;
  }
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
      /* lot 358: the interior colour of /IC fills under the
         stroke the way the readers paint it */
      if (a.interior != null && a.interior!.length == 3) {
        body =
            'q ${pdfNum(a.interior![0])} ${pdfNum(a.interior![1])} '
            '${pdfNum(a.interior![2])} rg $l $b $w $h re f '
            '$body Q';
      }
      break;
    case PdfAnnotSubtype.circle:
      const k = 0.5523;
      final cx = l + w / 2;
      final cy = b + h / 2;
      final rx = w / 2;
      final ry = h / 2;
      final path =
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
          '${pdfNum(cx + rx)} ${pdfNum(cy)} c';
      body = 'q $cr $cg $cb RG 1 w $path h S Q';
      /* lot 358: the interior colour of /IC fills under the
         stroke, the path stays the one of the stroke */
      if (a.interior != null && a.interior!.length == 3) {
        body =
            'q ${pdfNum(a.interior![0])} ${pdfNum(a.interior![1])} '
            '${pdfNum(a.interior![2])} rg $path h f Q $body';
      }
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
      /* lot 312: the four faces of the base font answer the runs
         ( bold, oblique, both ), every reader owns them without
         an embed. Lot 313: the fonts of the wide runs join them,
         every appearance of the save shares the same objects */
      final embedsRes = StringBuffer();
      for (final e in fontNums.entries) {
        embedsRes
            .write('/${pdfFontResourceName(e.key)} ${e.value} 0 R ');
      }
      resources = '<< /Font << '
          '/Helv << /Type /Font /Subtype /Type1 '
          '/BaseFont /Helvetica >> '
          '/Helv-Bold << /Type /Font /Subtype /Type1 '
          '/BaseFont /Helvetica-Bold >> '
          '/Helv-Oblique << /Type /Font /Subtype /Type1 '
          '/BaseFont /Helvetica-Oblique >> '
          '/Helv-BoldOblique << /Type /Font /Subtype /Type1 '
          '/BaseFont /Helvetica-BoldOblique >> '
          '$embedsRes>> >>';
      body = _freeTextBody(a, l, t, w, h, c);
      break;
    case PdfAnnotSubtype.ink:
      final sb = StringBuffer('q $cr $cg $cb RG 1.5 w 1 J 1 j ');
      for (final list in a.inkList ?? const []) {
        if (list.length < 4) continue;
        sb.write('${pdfNum(list[0])} ${pdfNum(list[1])} m ');
        for (var i = 2; i + 1 < list.length; i += 2) {
          sb.write('${pdfNum(list[i])} ${pdfNum(list[i + 1])} l ');
        }
        sb.write('S ');
      }
      sb.write('Q');
      body = sb.toString();
      break;
    case PdfAnnotSubtype.polygon:
    case PdfAnnotSubtype.polyLine:
      final pts = a.vertices ?? [l, b, rr, t];
      final sb = StringBuffer('q $cr $cg $cb RG 1.5 w 1 J 1 j ');
      if (pts.length >= 2) {
        sb.write('${pdfNum(pts[0])} ${pdfNum(pts[1])} m ');
        for (var i = 2; i + 1 < pts.length; i += 2) {
          sb.write('${pdfNum(pts[i])} ${pdfNum(pts[i + 1])} l ');
        }
      }
      if (a.subtype == PdfAnnotSubtype.polygon) sb.write('h ');
      sb.write('S Q');
      body = sb.toString();
      break;
    case PdfAnnotSubtype.squiggly:
      final mid = b + h / 2;
      final amp = h * 0.06 < 1 ? 1 : h * 0.06;
      final n = w / 6 < 8 ? 8 : (w / 6).round();
      final sb = StringBuffer('q $cr $cg $cb RG 1 w ');
      sb.write('${pdfNum(l)} ${pdfNum(mid)} m ');
      for (var i = 1; i <= n; i++) {
        final x = l + w * i / n;
        final y = mid + amp * (i.isOdd ? 1 : -1);
        sb.write('${pdfNum(x)} ${pdfNum(y)} l ');
      }
      sb.write('S Q');
      body = sb.toString();
      break;
    case PdfAnnotSubtype.caret:
      final cx = l + w / 2;
      body = 'q $cr $cg $cb RG 1 w $l $t m $cx $b l $rr $t l S Q';
      break;
    case PdfAnnotSubtype.stamp:
      if (imageNum != null && a.imageBytes != null &&
          a.imageBytes!.isNotEmpty && a.imageWidth > 0 && a.imageHeight > 0) {
        resources = '<< /XObject << /Im0 $imageNum 0 R >> >>';
        body = 'q ${pdfNum(w)} 0 0 ${pdfNum(h)} ${pdfNum(l)} ${pdfNum(b)} cm /Im0 Do Q';
        break;
      }
      resources = '<< /Font << /Helv << /Type /Font '
          '/Subtype /Type1 /BaseFont /Helvetica >> >> >>';
      final fs2 = h * 0.5 < 6 ? 6 : h * 0.5;
      var line2 = a.contents.split('\n').first;
      if (line2.length > 200) line2 = line2.substring(0, 200);
      body = 'q $cr $cg $cb RG 1 w $l $b $w $h re S '
          'BT /Helv ${pdfNum(fs2)} Tf 0 0 0 rg '
          /* lot 304: the operand reads the Windows ANSI bytes of
             the base font, never the UTF-8 of the metadata */
          '2 ${pdfNum(h * 0.25)} Td ${pdfWinAnsiString(line2)} Tj '
          'ET Q';
      break;
    case PdfAnnotSubtype.redact:
      body = 'q 0 0 0 rg $l $b $w $h re f Q';
      break;
    case PdfAnnotSubtype.link:
      body = '';
      break;
  }
  /* lot 351: the opacity of the annot writes as an ExtGState
     the readers honour on the fill AND the stroke ( the verdict
     of the Siemens export ): the highlight keeps its own /GS0,
     the others answer /LsCa beside it */
  final op = a.opacity;
  if (op != null && op < 1.0) {
    final gs =
        '/LsCa << /Type /ExtGState /CA ${pdfNum(op)} /ca ${pdfNum(op)} >>';
    if (resources == '<< >>') {
      resources = '<< /ExtGState << $gs >> >>';
    } else if (resources.contains('/ExtGState')) {
      resources = resources.replaceFirst(
          '/ExtGState <<', '/ExtGState << $gs ');
    } else {
      resources = resources.replaceFirst(
          RegExp(r'>>\s*$'), '/ExtGState << $gs >> >>');
    }
    body = '/LsCa gs $body';
  }
  if (u != null) {
    final cx = (bl + brr) / 2;
    final cy = (bb + bt) / 2;
    final m = bakedRotationMatrix(rot, cx, cy);
    body = 'q ${m.map(pdfNum).join(' ')} cm $body Q';
  }
  final data = utf8.encode(body);
  final head = '<< /Type /XObject /Subtype /Form '
      '/BBox [ ${pdfNum(bl)} ${pdfNum(bb)} ${pdfNum(brr)} ${pdfNum(bt)} ] '
      '/Resources $resources /Length ${data.length} >>'
      '\nstream\n';
  return '$head$body\nendstream';
}

String buildImageObject(PdfAnnot a) {
  final bytes = a.imageBytes;
  if (bytes == null || bytes.isEmpty || a.imageWidth <= 0 || a.imageHeight <= 0) {
    throw ArgumentError('image JPEG incomplete');
  }
  final hex = bytes
      .map((b) => (b & 0xff).toRadixString(16).padLeft(2, '0'))
      .join();
  final data = '$hex>';
  return '<< /Type /XObject /Subtype /Image '
      '/Width ${a.imageWidth} /Height ${a.imageHeight} '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 '
      '/Filter [/ASCIIHexDecode /DCTDecode] /Length ${data.length} >>\n'
      'stream\n$data\nendstream';
}

/* lot 312: the widths of the glyphs of the base font ( the AFM
   of Helvetica, units per 1000 ): the cursor of the runs and the
   rules of the underline and the strike walk them. The table
   holds the exact units of the printable ASCII ( 32..126 ), the
   accented bytes read the width of their base letter, the rest
   answers the middle of the road: the error stays under a glyph,
   only the decorations and the cursor feel it. */
const List<int> _kHelvWidths = <int>[
  278, 278, 355, 556, 556, 889, 667, 191, 333, 333, //  ..)
  389, 584, 278, 333, 278, 278, // * ./
  556, 556, 556, 556, 556, 556, 556, 556, 556, 556, // 0 9
  333, 278, 584, 584, 584, 556, 1015, // : ?
  667, 667, 722, 722, 667, 611, 778, 722, 278, 500, // @ I
  667, 556, 833, 722, 778, 667, 778, 722, 667, 611, // J S
  722, 667, 944, 667, 667, 611, 333, 278, 333, 469, // T ]
  556, 333, // ^ `
  556, 556, 500, 556, 556, 278, 556, 556, 222, 222, // a j
  500, 222, 833, 556, 556, 556, // k p
  556, 333, 500, 278, 556, 500, 722, 500, 500, 500, // q z
  334, 260, 334, 584, // { ~
];

/* The base letter of the accented bytes of the Windows ANSI
   ( 192..255 ): the accent adds no width to a glyph of the base
   font, the ligatures and the signs answer their nearest
   letter. */
const String _kHelvHighBases = 'AAAAAAACEEEEIIIIDNOOOOO-OUUUUYPs'
    'aaaaaaaceeeeiiiidnooooo-ouuuuypy';
double _helvCharWidth(int byte) {
  if (byte >= 32 && byte <= 126) return _kHelvWidths[byte - 32].toDouble();
  if (byte >= 192 && byte <= 255) {
    return _helvCharWidth(_kHelvHighBases.codeUnitAt(byte - 192));
  }
  return 556;
}

/* The advance of one painted run: the glyphs pdfWinAnsiString
   writes walk their widths, the words outside the Windows ANSI
   ( the CJK of the world ) answer the default, their truth stays
   in /Contents and /RC. */
double _helvAdvance(String s, double fs) {
  var units = 0.0;
  for (final code in s.runes) {
    if (code >= 0x20 && code <= 0x7e) {
      units += _helvCharWidth(code);
      continue;
    }
    final byte = pdfCp1252(code);
    units += byte >= 0 ? _helvCharWidth(byte) : 556;
  }
  return units / 1000 * fs;
}

/* The face of the base font of one run: the flags pick one of
   the four standard variants, no embed, every reader owns
   them. */
String _helvFace(bool bold, bool italic) {
  if (bold && italic) return 'Helv-BoldOblique';
  if (bold) return 'Helv-Bold';
  if (italic) return 'Helv-Oblique';
  return 'Helv';
}

/* The rgb of a mark colour ( 0xffRRGGBB ), the runs paint their
   own ink, the annotation answers the rest. */
List<double> _rgbOfMarkColor(int color) => [
      ((color >> 16) & 0xff) / 255,
      ((color >> 8) & 0xff) / 255,
      (color & 0xff) / 255,
    ];

/* lot 312: the words of the free text draw line by line, run by
   run. The runs own their flags ( bold, oblique, the underline,
   the strike, the superscript ), their size and their colour;
   the plain words of /Contents walk the same path when the
   annotation carries no runs ( the legacy files ). Every line
   paints, the words never drop behind the first line again, the
   readers scroll what the rect holds. */
String _freeTextBody(
    PdfAnnot a, double l, double t, double w, double h,
    List<double> c) {
  final double fsBase = h * 0.7 < 6 ? 6.0 : h * 0.7;
  final lines = <List<Map<String, dynamic>>>[
    <Map<String, dynamic>>[]
  ];
  void addSeg(Map<String, dynamic> r, String words,
      List<Map<String, dynamic>>? pieces) {
    if (words.isEmpty && (pieces == null || pieces.isEmpty)) return;
    final seg = Map<String, dynamic>.of(r);
    seg['tx'] = words;
    seg['pc'] = pieces;
    lines.last.add(seg);
  }

  /* lot 313: the pieces of one line of a run ( the 'pc' the save
     shaped, one list per line of the run, one map per piece ):
     the latin keeps its face, the glyphs carry their ids */
  List<Map<String, dynamic>>? piecesOf(dynamic raw) {
    if (raw is! List) return null;
    final out = <Map<String, dynamic>>[];
    for (final p in raw) {
      if (p is Map<String, dynamic>) {
        out.add(p);
      } else if (p is Map) {
        out.add(Map<String, dynamic>.from(p));
      }
    }
    return out.isEmpty ? null : out;
  }

  if (a.runs != null && a.runs!.isNotEmpty) {
    for (final r in a.runs!) {
      final tx = r['tx'];
      if (tx is! String) continue;
      final parts = tx.split('\n');
      final runPieces = r['pc'] is List ? r['pc'] as List : null;
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) lines.add(<Map<String, dynamic>>[]);
        /* the words of a line longer than the guard never bloat
           the appearance, the readers own the wrap */
        final words =
            parts[i].length > 200 ? parts[i].substring(0, 200) : parts[i];
        addSeg(
            r,
            words,
            runPieces == null
                ? null
                : piecesOf(
                    i < runPieces.length ? runPieces[i] : null));
      }
    }
  } else {
    var first = true;
    for (final line in a.contents.split('\n')) {
      if (!first) lines.add(<Map<String, dynamic>>[]);
      first = false;
      addSeg(const <String, dynamic>{},
          line.length > 200 ? line.substring(0, 200) : line, null);
    }
  }

  final sb = StringBuffer('q ');
  var y = t - fsBase * 0.85;
  /* lot 358: the line height of the /DS stretches the walk of
     the lines */
  final lh = lineHeightOfDefaultStyle(a.defaultStyle) ?? 1.0;
  final leading = fsBase * 1.25 * lh;
  for (final line in lines) {
    var x = l + 2;
    /* lot 358: the justification /Q: the width of the line
       answers the shift of its start, the centre and the
       right ride the freed space */
    if (a.align != null && a.align! > 0 && line.isNotEmpty) {
      var lw = 0.0;
      for (final r in line) {
        lw += _segAdvance(r, fsBase);
      }
      final avail = w - 4;
      if (lw < avail) {
        x += (avail - lw) * (a.align == 1 ? 0.5 : 1.0);
      }
    }
    for (final r in line) {
      final painted = r['tx'] as String;
      final fsRun = r['fs'] is num ? (r['fs'] as num).toDouble() : fsBase;
      final sup = r['p'] == 1;
      final size = sup ? fsRun * 0.662 : fsRun;
      final baseline = sup ? y + fsRun * 0.33 : y;
      final ink = r['c'] is int ? _rgbOfMarkColor(r['c'] as int) : c;
      /* lot 313: the wide runs read their pieces, the glyphs paint
         in the embedded font of the save ( regular only, the
         bold and the oblique stay the truth of /RC the way the
         other editors leave it ), the latin pieces keep their
         face of the base font, the advance of every piece walks
         the cursor and the rules */
      final pieces = r['pc'] as List?;
      final double advance;
      if (pieces != null && pieces.isNotEmpty) {
        var px = x;
        for (final raw in pieces) {
          if (raw is! Map) continue;
          final pk = raw['k'];
          final pg = raw['g'];
          if (pk is String && pg is List) {
            final gids = <int>[
              for (final g in pg)
                if (g is int) g
            ];
            if (gids.isEmpty) continue;
            final gw =
                raw['w'] is num ? (raw['w'] as num).toDouble() : 1.0;
            sb.write('${pdfNum(ink[0])} ${pdfNum(ink[1])} '
                '${pdfNum(ink[2])} rg '
                'BT /${pdfFontResourceName(pk)} '
                '${pdfNum(size)} Tf ${pdfNum(px)} ${pdfNum(baseline)} '
                'Td ${_gidsHex(gids)} Tj ET ');
            px += gw * size;
          } else if (raw['t'] is String) {
            final words = raw['t'] as String;
            if (words.isNotEmpty) {
              sb.write('${pdfNum(ink[0])} ${pdfNum(ink[1])} '
                  '${pdfNum(ink[2])} rg '
                  'BT /${_helvFace(r['b'] == 1, r['i'] == 1)} '
                  '${pdfNum(size)} Tf ${pdfNum(px)} '
                  '${pdfNum(baseline)} Td '
                  '${pdfWinAnsiString(words)} Tj ET ');
            }
            px += _helvAdvance(words, size);
          }
        }
        advance = px - x;
      } else {
        advance = _helvAdvance(painted, size);
        if (painted.isNotEmpty) {
          sb.write('${pdfNum(ink[0])} ${pdfNum(ink[1])} '
              '${pdfNum(ink[2])} rg '
              'BT /${_helvFace(r['b'] == 1, r['i'] == 1)} '
              '${pdfNum(size)} Tf ${pdfNum(x)} ${pdfNum(baseline)} '
              'Td ${pdfWinAnsiString(painted)} Tj ET ');
        }
      }
      /* the underline and the strike draw their rule as a filled
         rect under and over the baseline, the width of the run
         walks the glyph table */
      final rule = size * 0.08 < 0.4 ? 0.4 : size * 0.08;
      if (r['u'] == 1) {
        sb.write('${pdfNum(ink[0])} ${pdfNum(ink[1])} '
            '${pdfNum(ink[2])} rg ${pdfNum(x)} '
            '${pdfNum(baseline - size * 0.14)} ${pdfNum(advance)} '
            '${pdfNum(rule)} re f ');
      }
      if (r['s'] == 1) {
        sb.write('${pdfNum(ink[0])} ${pdfNum(ink[1])} '
            '${pdfNum(ink[2])} rg ${pdfNum(x)} '
            '${pdfNum(baseline + size * 0.28)} ${pdfNum(advance)} '
            '${pdfNum(rule)} re f ');
      }
      x += advance;
    }
    y -= leading;
  }
  sb.write('Q');
  return sb.toString();
}

/* lot 358: the line height of the /DS default style of a free
   text ( the readers stamp 'line-height:1.3', our own save
   writes it ): null answers the plain walk of before */
double? lineHeightOfDefaultStyle(String? ds) {
  if (ds == null) return null;
  final m = RegExp(r'line-height:\s*([0-9]+(?:\.[0-9]+)?)')
      .firstMatch(ds.toLowerCase());
  final v = m == null ? null : double.tryParse(m[1]!);
  return v == null || v <= 0 ? null : v;
}

/* lot 358: the advance of one run of a line ( pure, the
   justification walks the whole line before it draws ): the
   pieces of the wide runs weigh their glyphs, the latin keeps
   the table of the base font */
double _segAdvance(Map<String, dynamic> r, double fsBase) {
  final fsRun = r['fs'] is num ? (r['fs'] as num).toDouble() : fsBase;
  final size = r['p'] == 1 ? fsRun * 0.662 : fsRun;
  final pieces = r['pc'] as List?;
  if (pieces != null && pieces.isNotEmpty) {
    var adv = 0.0;
    for (final raw in pieces) {
      if (raw is! Map) continue;
      final pk = raw['k'];
      final pg = raw['g'];
      if (pk is String && pg is List) {
        var gids = 0;
        for (final g in pg) {
          if (g is int) gids++;
        }
        if (gids == 0) continue;
        adv +=
            (raw['w'] is num ? (raw['w'] as num).toDouble() : 1.0) *
                size;
      } else if (raw['t'] is String) {
        adv += _helvAdvance(raw['t'] as String, size);
      }
    }
    return adv;
  }
  return _helvAdvance(r['tx'] as String? ?? '', size);
}

/* lot 313: the ids of the glyphs as the hex string of the
   appearance, the Identity-H encoding of the embedded fonts
   reads every id as its four hex digits */
String _gidsHex(List<int> gids) {
  final out = StringBuffer('<');
  for (final gid in gids) {
    out.write(gid.toRadixString(16).padLeft(4, '0'));
  }
  out.write('>');
  return out.toString();
}

/* Lot 420: one seat of a /Annots array as the comment threads of
   the file read it. The message carries its words, its author, its
   dates, its review state and its parent ( /IRT, ISO 32000-1,
   12.5.6.2 ); the roots of the threads carry the private /LThread
   of the save. The reader of the opening fills these plain facts
   ( readSeatNotes, in the stamper ), the model assembles its
   trees from them, pure and tested. */
class PdfSeatNote {
  const PdfSeatNote({
    required this.seat,
    required this.page,
    required this.subtype,
    required this.rect,
    this.parent,
    this.contents = '',
    this.author = '',
    this.created = '',
    this.modified = '',
    this.nm,
    this.color,
    this.stateModel,
    this.state,
    this.locked = false,
    this.marked = false,
    this.hasThread = false,
    this.threadRoot,
    this.replyType,
  });

  /// The object number of the annotation in the file.
  final int seat;

  /// The 1-based page of the annotation ( the order of the pages ).
  final int page;

  /// The /Subtype name ( Highlight, Text, FreeText, Square ... ).
  final String subtype;

  /// The /Rect [ left bottom right top ] in the user space.
  final List<double> rect;

  /// The object number of the annotation this message answers
  /// ( /IRT ), null for a root.
  final int? parent;

  /// The /Contents of the message.
  final String contents;

  /// The /T author of the message.
  final String author;

  /// The /CreationDate of the message.
  final String created;

  /// The /M modification date of the message.
  final String modified;

  /// The /NM unique name of the annotation.
  final String? nm;

  /// The /C colour of the annotation, null when it carries none.
  final List<double>? color;

  /// The /StateModel of the review ( Review, Marked ).
  final String? stateModel;

  /// The /State of the review ( None, Accepted ... Marked ).
  final String? state;

  /// The Locked flag of /F ( bit 8, ISO 32000-1, table 165 ).
  final bool locked;

  /// The private /LThread /Marked of the roots of the save.
  final bool marked;

  /// True when the annotation carries the private /LThread of the
  /// roots ( a thread without words still answers its thread ).
  final bool hasThread;

  /// The private /LThread /Root of a root whose /Contents already
  /// holds the words of its object ( a text box ).
  final String? threadRoot;

  /// The /RT relation of a reply ( R ).
  final String? replyType;

  /// The map of the seat for the voyage of the isolate of the
  /// opening ( the readers of the threads rebuild it ).
  Map<String, dynamic> toMap() => {
        's': seat,
        'p': page,
        'st': subtype,
        'r': rect,
        'pa': parent,
        'c': contents,
        'a': author,
        'cr': created,
        'mo': modified,
        'nm': nm,
        'col': color,
        'sm': stateModel,
        'sx': state,
        'lk': locked,
        'mk': marked,
        'th': hasThread,
        'tr': threadRoot,
        'rt': replyType,
      };

  /// The seat back from its map, null when the shape is broken.
  static PdfSeatNote? fromMap(Map<String, dynamic> m) {
    final seat = m['s'];
    final page = m['p'];
    final sub = m['st'];
    final rawRect = m['r'];
    if (seat is! int || page is! int || sub is! String) return null;
    if (rawRect is! List || rawRect.length != 4) return null;
    final rect = <double>[];
    for (final x in rawRect) {
      if (x is! num) return null;
      rect.add(x.toDouble());
    }
    List<double>? nums(dynamic raw) {
      if (raw is! List) return null;
      final out = <double>[];
      for (final x in raw) {
        if (x is! num) return null;
        out.add(x.toDouble());
      }
      return out;
    }

    String str(String k) => m[k] is String ? m[k] as String : '';
    final pa = m['pa'];
    return PdfSeatNote(
      seat: seat,
      page: page,
      subtype: sub,
      rect: rect,
      parent: pa is int ? pa : null,
      contents: str('c'),
      author: str('a'),
      created: str('cr'),
      modified: str('mo'),
      nm: m['nm'] is String ? m['nm'] as String : null,
      color: nums(m['col']),
      stateModel: m['sm'] is String ? m['sm'] as String : null,
      state: m['sx'] is String ? m['sx'] as String : null,
      locked: m['lk'] == true,
      marked: m['mk'] == true,
      hasThread: m['th'] == true,
      threadRoot: m['tr'] is String ? m['tr'] as String : null,
      replyType: m['rt'] is String ? m['rt'] as String : null,
    );
  }
}
