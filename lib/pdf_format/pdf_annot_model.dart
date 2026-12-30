/* The model of the native PDF annotations ( lot 236 ): the subtypes
   of ISO 32000, the annotation itself with its rect in PDF page
   coordinates ( y up, /Rect order [ left bottom right top ] ), the
   parsing of a parsed dictionary and the small syntax helpers
   ( numbers, strings, names, rotations ). Pure Dart, shared by the
   render worker and the editor. The appearance streams live in
   pdf_annot_appearance.dart. Standard(s): ISO 32000 ( PDF ), the
   /Annots arrays of pages. */
import 'dart:convert';
import 'dart:math' as math;
import 'dart:math' show Random;

import 'package:lestang_outils/pdf_format/pdf_fonts.dart' show pdfCp1252;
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
  /* Lot 636: the display name of the layer, private /LLayer. */
  final String? layerName;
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
    this.layerName,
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
        'layerName': layerName,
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
      layerName:
          m['layerName'] is String ? m['layerName'] as String : null,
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
          m['rotation'] is num ? pdfNormDeg(m['rotation'] as num) : 0,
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
  /* lot 636: the private layer name travels in a nested dictionary,
     the other readers ignore it and the standard keys stay intact */
  final llayer = d['LLayer'];
  final layerName = llayer is Map<String, dynamic> &&
          llayer['Name'] is String
      ? pdfDecodedTextString(llayer['Name'] as String)
      : null;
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
    layerName: layerName,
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
        ? pdfNormDeg(d['Rotation'] as num)
        : (d['Rotate'] is num ? pdfNormDeg(d['Rotate'] as num) : 0),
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
   file never carries a negative nor a 360. Shared by the model and
   the appearance modules, so it stays public inside this package. */
int pdfNormDeg(num v) => ((v.round() % 360) + 360) % 360;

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
  final r = pdfNormDeg(rotation);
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
  final r = pdfNormDeg(rotation);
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
