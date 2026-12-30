/* The appearance of the native PDF annotations ( lot 236 ): the whole
   object body the stamper writes under its object number, the
   appearance streams of the marks, the image objects, the Helvetica
   metrics and the free text layout. Reads the model of
   pdf_annot_model.dart and writes the syntax of ISO 32000.
   Standard(s): ISO 32000 ( PDF ), the /Annots arrays of pages. */
import 'dart:convert';

import 'package:lestang_outils/pdf_format/pdf_annot_model.dart';
import 'package:lestang_outils/pdf_format/pdf_fonts.dart'
    show pdfCp1252, pdfFontResourceName;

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
    buf.write(' /Rotation ${pdfNormDeg(a.rotation)}');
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
  /* lot 636: the layer name stays in a private dictionary, the
     standard /T author and /Subj subject keep their meaning */
  if (a.layerName != null && a.layerName!.isNotEmpty) {
    buf.write(' /LLayer << /Name ${pdfMetadataString(a.layerName!)} >>');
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
  final rot = pdfNormDeg(a.rotation);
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
