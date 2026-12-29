/* Lot 361: the text pipeline of the OCR words. The confidence
   filter drops the words the recognition doubts ( a doubtful
   word pollutes the search and the copy more than it helps ),
   the NFC composition folds the diacritics the dictionaries
   may emit apart, the line bands sort the words in the reading
   order ( the flow is the source of truth of the copy in the
   simple readers, it weighs more than the paragraph
   regrouping ), and the hyphen at the end of a line stays what
   the page printed: the reconstitution on copy is risky, the
   raw text never invents the joint.
   Pure code, the test suite walks it.
    */

import 'dart:math' as math;

import 'ocr_worker_protocol.dart' show OcrWorkerWord;

/// The mean softmax score under which a word never enters the
/// text. The recognition models answer 0.9+ on a clean print,
/// the junk of a photo or of a border sits under 0.4: the 0.5
/// cut keeps the doubtful letters out and the honest ones in.
const double kOcrMinScore = 0.5;

/// The words that carry enough confidence ( pure, the tests
/// walk it ).
List<OcrWorkerWord> ocrKeepConfident(List<OcrWorkerWord> words,
        [double minScore = kOcrMinScore]) =>
    [for (final w in words) if (w.score >= minScore) w];

/* The NFC pairs: a base letter + one combining mark fold into
   the precomposed letter. The table covers the Latin, Greek and
   Cyrillic sequences the dictionaries of the base pack can
   emit apart, everything else stays as it came */
const Map<String, String> _nfcPairs = <String, String>{
  // Latin, lowercase, the marks of the French and European
  // prints: grave, acute, circumflex, tilde, diaeresis, ring
  'a\u0300': 'à', 'a\u0301': 'á', 'a\u0302': 'â',
  'a\u0303': 'ã', 'a\u0308': 'ä', 'a\u030A': 'å',
  'e\u0300': 'è', 'e\u0301': 'é', 'e\u0302': 'ê', 'e\u0308': 'ë',
  'i\u0300': 'ì', 'i\u0301': 'í', 'i\u0302': 'î', 'i\u0308': 'ï',
  'o\u0300': 'ò', 'o\u0301': 'ó', 'o\u0302': 'ô',
  'o\u0303': 'õ', 'o\u0308': 'ö',
  'u\u0300': 'ù', 'u\u0301': 'ú', 'u\u0302': 'û', 'u\u0308': 'ü',
  'y\u0301': 'ý', 'y\u0308': 'ÿ',
  'c\u0327': 'ç', 'n\u0303': 'ñ',
  // Latin, uppercase
  'A\u0300': 'À', 'A\u0301': 'Á', 'A\u0302': 'Â',
  'A\u0303': 'Ã', 'A\u0308': 'Ä', 'A\u030A': 'Å',
  'E\u0300': 'È', 'E\u0301': 'É', 'E\u0302': 'Ê', 'E\u0308': 'Ë',
  'I\u0300': 'Ì', 'I\u0301': 'Í', 'I\u0302': 'Î', 'I\u0308': 'Ï',
  'O\u0300': 'Ò', 'O\u0301': 'Ó', 'O\u0302': 'Ô',
  'O\u0303': 'Õ', 'O\u0308': 'Ö',
  'U\u0300': 'Ù', 'U\u0301': 'Ú', 'U\u0302': 'Û', 'U\u0308': 'Ü',
  'Y\u0301': 'Ý', 'C\u0327': 'Ç', 'N\u0303': 'Ñ',
  // Greek, the tonos and the dialytika of the modern prints
  '\u03B1\u0301': '\u03AC', '\u03B5\u0301': '\u03AD',
  '\u03B7\u0301': '\u03AE', '\u03B9\u0301': '\u03AF',
  '\u03B9\u0308': '\u03CA', '\u03BF\u0301': '\u03CC',
  '\u03C5\u0301': '\u03CD', '\u03C5\u0308': '\u03CB',
  '\u03C9\u0301': '\u03CE',
  '\u0391\u0301': '\u0386', '\u0395\u0301': '\u0388',
  '\u0397\u0301': '\u0389', '\u0399\u0301': '\u038A',
  '\u0399\u0308': '\u03AA', '\u039F\u0301': '\u038C',
  '\u03A5\u0301': '\u038E', '\u03A5\u0308': '\u03AB',
  '\u03A9\u0301': '\u038F',
  // Cyrillic, the breve of the short signs and the two yos
  '\u0438\u0306': '\u0439', '\u0418\u0306': '\u0419',
  '\u0435\u0308': '\u0451', '\u0415\u0308': '\u0401',
};

/* The NFC triples: the Greek iota and upsilon with dialytika
   AND tonos, the only two precomposed letters that carry two
   marks */
const Map<String, String> _nfcTriples = <String, String>{
  '\u03B9\u0308\u0301': '\u0390', // ι + diaeresis + tonos -> ΐ
  '\u03C5\u0308\u0301': '\u03B0', // υ + diaeresis + tonos -> ΰ
};

/// The NFC composition of one string: the sequences the table
/// covers fold, an unknown mark stays beside its letter ( the
/// walk never throws, never invents a letter ). Pure, the
/// tests walk it.
String nfcCompose(String s) {
  if (s.length < 2) return s;
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    if (i + 3 <= s.length) {
      final triple = _nfcTriples[s.substring(i, i + 3)];
      if (triple != null) {
        out.write(triple);
        i += 3;
        continue;
      }
    }
    if (i + 2 <= s.length) {
      final pair = _nfcPairs[s.substring(i, i + 2)];
      if (pair != null) {
        out.write(pair);
        i += 2;
        continue;
      }
    }
    out.write(s[i]);
    i++;
  }
  return out.toString();
}

/// The line bands of the words of one page: the vertical
/// centers band the words ( a center further than half of the
/// taller word of the pair opens a new band ), the words of a
/// band read left to right. The bands answer the lines of the
/// print, the flow they carry is the source of truth of the
/// copy. Pure, the tests walk it.
List<List<OcrWorkerWord>> ocrLineBands(List<OcrWorkerWord> words) {
  final sorted = [...words]..sort((a, b) {
      final ca = a.y + a.h / 2.0;
      final cb = b.y + b.h / 2.0;
      if (ca != cb) return ca.compareTo(cb);
      return a.x.compareTo(b.x);
    });
  final bands = <List<OcrWorkerWord>>[];
  for (final w in sorted) {
    final c = w.y + w.h / 2.0;
    if (bands.isNotEmpty) {
      final head = bands.last.first;
      final ref = head.y + head.h / 2.0;
      final tol = (w.h > head.h ? w.h : head.h) / 2.0;
      if ((c - ref).abs() <= tol) {
        bands.last.add(w);
        continue;
      }
    }
    bands.add([w]);
  }
  for (final band in bands) {
    band.sort((a, b) => a.x.compareTo(b.x));
  }
  return bands;
}

/// Assigns stable line ids and reading indices in the CURRENT coordinate
/// space. For realign this runs on the deskewed cache before any inverse
/// transform. The returned list is already in reading order.
List<OcrWorkerWord> ocrAssignLineIds(List<OcrWorkerWord> words) {
  final out = <OcrWorkerWord>[];
  final bands = ocrLineBands(words);
  for (var lineId = 0; lineId < bands.length; lineId++) {
    final band = bands[lineId];
    final paragraphBreak = lineId == 0
        ? false
        : _ocrParagraphBreakBetweenWorkerLines(
            bands[lineId - 1], band, honorQuad: false);
    for (var lineIndex = 0; lineIndex < band.length; lineIndex++) {
      final w = band[lineIndex];
      out.add(OcrWorkerWord(
        w.text,
        w.score,
        w.x,
        w.y,
        w.w,
        w.h,
        quad: w.quad,
        lineId: lineId,
        lineIndex: lineIndex,
        paragraphBreakBefore: paragraphBreak,
      ));
    }
  }
  return out;
}

/// Reads identified words by lineId then lineIndex. Without a complete set of
/// identifiers, the historical geometric bands remain the compatibility path.
List<OcrWorkerWord> ocrReadingOrder(List<OcrWorkerWord> words) {
  if (words.isNotEmpty &&
      words.every((w) => w.lineId >= 0 && w.lineIndex >= 0)) {
    return [...words]
      ..sort((a, b) {
        final line = a.lineId.compareTo(b.lineId);
        if (line != 0) return line;
        final index = a.lineIndex.compareTo(b.lineIndex);
        if (index != 0) return index;
        final x = a.x.compareTo(b.x);
        return x != 0 ? x : a.y.compareTo(b.y);
      });
  }
  return [for (final band in ocrLineBands(words)) ...band];
}

/// The text of one page in the reading order: the words the
/// recognition doubts drop out, the remaining ones read band by
/// band, one band answers one line. Identified realign words keep their
/// OCR-space lines even after their boxes return to an inclined original.
/// The hyphen at the end of a line stays: the page printed it, the
/// dehyphenation belongs to the reader that wants it.
String ocrPageText(List<OcrWorkerWord> words,
    {double minScore = kOcrMinScore}) {
  final confident = ocrKeepConfident(words, minScore);
  if (confident.isEmpty) return '';
  final identified = confident.every((w) => w.lineId >= 0 && w.lineIndex >= 0);
  final lines = identified
      ? _ocrIdentifiedWorkerLines(ocrReadingOrder(confident))
      : ocrLineBands(confident);
  final out = StringBuffer();
  for (var i = 0; i < lines.length; i++) {
    if (i > 0) {
      out.write(_ocrParagraphBreakBetweenWorkerLines(lines[i - 1], lines[i])
          ? ' \n'
          : ' ');
    }
    out.write([for (final w in lines[i]) nfcCompose(w.text)].join(' '));
  }
  return out.toString();
}

/// The lines of words that already carry OCR-space identifiers. Their
/// reading order never changes: only the separator between two lines
/// depends on the vertical blank of the print.
List<List<OcrWorkerWord>> _ocrIdentifiedWorkerLines(
    List<OcrWorkerWord> ordered) {
  final lines = <List<OcrWorkerWord>>[];
  var currentLine = -1;
  for (final w in ordered) {
    if (lines.isEmpty || currentLine != w.lineId) {
      lines.add(<OcrWorkerWord>[]);
      currentLine = w.lineId;
    }
    lines.last.add(w);
  }
  return lines;
}

/// A blank taller than one printed line opens a real paragraph. Ordinary
/// leading, including double spacing, stays inside the same paragraph.
bool _ocrParagraphBreakBetweenWorkerLines(
    List<OcrWorkerWord> previous, List<OcrWorkerWord> next,
    {bool honorQuad = true}) {
  final marked = next.first.paragraphBreakBefore;
  if (marked != null) return marked;
  /* An inverse-deskew quad no longer describes the OCR-space vertical
     spacing. Without the frozen marker, keep the historical line break
     instead of reflowing text from restored coordinates. Line assignment
     before a forward transform opts out: its quads are the new OCR-space
     geometry, not an inverse-transform artifact. */
  if (honorQuad && next.any((w) => w.quad != null)) return true;
  var previousBottom = previous.first.y + previous.first.h;
  var nextTop = next.first.y;
  var height = (previous.first.h > next.first.h
      ? previous.first.h
      : next.first.h);
  for (final w in previous) {
    final bottom = w.y + w.h;
    if (bottom > previousBottom) previousBottom = bottom;
    if (w.h > height) height = w.h;
  }
  for (final w in next) {
    if (w.y < nextTop) nextTop = w.y;
    if (w.h > height) height = w.h;
  }
  return nextTop - previousBottom > height;
}

/// The end of one walk of the OCR over the pages the user asked
/// for: the screen answers one dialog per end, the debug log
/// names it ( lot 392 ).
enum OcrWalkEnd {
  /// At least one page answered its text, the dialog shows it.
  text,

  /// No page of the walk could be rendered: the models were
  /// never asked, no recognition was attempted.
  neverAsked,

  /// Every page walked, the models read no word at all.
  nothing,

  /// The models read words, the confidence cut kept none of
  /// them: the recognition answered, what it read is doubtful.
  doubtful,
}

/// The end of one walk, read on its counts: [rendered] pages of
/// [pages] answered their image, the models read [wordsFound]
/// words, the confidence cut kept [wordsKept], [pagesWithText]
/// pages carry a text. Pure, the tests walk it.
OcrWalkEnd ocrWalkEnd({
  required int pages,
  required int rendered,
  required int wordsFound,
  required int wordsKept,
  required int pagesWithText,
}) {
  if (pagesWithText > 0) return OcrWalkEnd.text;
  if (pages <= 0 || rendered <= 0) return OcrWalkEnd.neverAsked;
  if (wordsFound <= 0) return OcrWalkEnd.nothing;
  return OcrWalkEnd.doubtful;
}

/// The translation key of the dialog one end answers, null when
/// the walk answers the text itself. The two keys of the
/// glossary: the walk that did not complete never wears the
/// words of a document without text ( lot 392 ). Pure, the
/// tests walk it.
String? ocrEndKey(OcrWalkEnd end) {
  switch (end) {
    case OcrWalkEnd.text:
      return null;
    /* the models were never asked, or the words they read all
       fell under the confidence floor: the recognition did not
       deliver, the document never said it carries no text */
    case OcrWalkEnd.neverAsked:
    case OcrWalkEnd.doubtful:
      return 'pdf-ocr-failed';
    case OcrWalkEnd.nothing:
      return 'pdf-ocr-none';
  }
}

/// The pages one walk of the OCR reads: every selected tile, the
/// current page alone when no tile is selected.
///
/// Lot 393: the screen built that list in one collection-if whose
/// `else` bound to the INNER if ( the dangling else of the
/// language ). A walk without a tile selection, the ordinary case,
/// carried no page at all: nothing rendered, the models never
/// asked, "Aucun texte n'a pas abouti" answered on the spot. The
/// pure function kills the trap, the test walks it.
List<int> ocrPagesToWalk(List<bool> sel, int currentPage) {
  final out = <int>[];
  for (var i = 0; i < sel.length; i++) {
    if (sel[i]) out.add(i + 1);
  }
  if (out.isNotEmpty) return out;
  return <int>[currentPage < 1 ? 1 : currentPage];
}

/// One OCR word placed on its page: the text the recognition
/// read, its box in the points of the page ( lot 400 ). A realigned word also
/// carries its quadrilateral and the line identity frozen in OCR space.
class PageOcrWord {
  const PageOcrWord(this.text, this.x, this.y, this.w, this.h,
      {this.quad,
      this.lineId = -1,
      this.lineIndex = -1,
      this.paragraphBreakBefore});

  /// The NFC composed text of the word.
  final String text;

  /// The left edge of the bounding box, in points of the page.
  final double x;

  /// The top edge of the bounding box, in points of the page.
  final double y;

  /// The width of the bounding box, in points of the page.
  final double w;

  /// The height of the bounding box, in points of the page.
  final double h;

  /// Eight coordinates in top-left, top-right, bottom-right, bottom-left
  /// order. Null keeps the historical axis-aligned selection.
  final List<double>? quad;

  /// OCR-space line identity and reading index, never recomputed after the
  /// inverse geometric transform.
  final int lineId;
  final int lineIndex;

  /// The paragraph separator frozen in OCR space, when available.
  final bool? paragraphBreakBefore;
}

bool _finiteQuad(List<double>? quad) =>
    quad != null && quad.length == 8 && quad.every((v) => v.isFinite);

/// Scales a quadrilateral into another coordinate space. An invalid quad or
/// a non-finite, non-positive scale answers null so the caller keeps its
/// historical rectangular fallback.
List<double>? ocrScaleQuad(List<double>? quad, double sx, double sy) {
  final q = quad;
  if (q == null ||
      !_finiteQuad(q) ||
      !sx.isFinite ||
      !sy.isFinite ||
      sx <= 0 ||
      sy <= 0) {
    return null;
  }
  final out = <double>[];
  for (var i = 0; i < 8; i += 2) {
    final x = q[i] * sx;
    final y = q[i + 1] * sy;
    if (!x.isFinite || !y.isFinite) return null;
    out.add(x);
    out.add(y);
  }
  return out;
}

/// The angle of the top edge, in radians in the page coordinate system whose
/// y axis points down. Null answers a degenerate or invalid quadrilateral.
double? ocrQuadAngleRad(List<double>? quad) {
  final q = quad;
  if (q == null || !_finiteQuad(q)) return null;
  final dx = q[2] - q[0];
  final dy = q[3] - q[1];
  if (dx == 0 && dy == 0) return null;
  final angle = math.atan2(dy, dx);
  return angle.isFinite ? angle : null;
}

/// Point-in-polygon test for the four corners of an OCR word. The boundary
/// counts as inside, and an invalid quad never claims the pointer.
bool ocrQuadContains(List<double>? quad, double x, double y) {
  final q = quad;
  if (q == null || !_finiteQuad(q) || !x.isFinite || !y.isFinite) {
    return false;
  }
  var inside = false;
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    final ax = q[2 * i];
    final ay = q[2 * i + 1];
    final bx = q[2 * j];
    final by = q[2 * j + 1];
    final dx = bx - ax;
    final dy = by - ay;
    final cross = (x - ax) * dy - (y - ay) * dx;
    final dot = (x - ax) * (x - bx) + (y - ay) * (y - by);
    final tolerance = 1e-9 * (dx.abs() + dy.abs() + 1);
    if (cross.abs() <= tolerance && dot <= tolerance) return true;
    if ((ay > y) != (by > y)) {
      final crossingX = ax + dx * (y - ay) / (by - ay);
      if (x < crossingX) inside = !inside;
    }
  }
  return inside;
}

/// The pointer margin of one OCR word, in logical pixels of the view.
const double kOcrWordHitPadding = 6.0;

/// Point-in-polygon test with a distance margin. The exact polygon keeps
/// its boundary rule; outside points claim the pointer only when they sit
/// within [padding] logical pixels of one of its four edges. A distant
/// bounding-box corner therefore never becomes a word by accident.
bool ocrQuadContainsPadded(List<double>? quad, double x, double y,
    [double padding = kOcrWordHitPadding]) {
  final q = quad;
  if (q == null ||
      !_finiteQuad(q) ||
      !x.isFinite ||
      !y.isFinite ||
      !padding.isFinite ||
      padding < 0) {
    return false;
  }
  if (ocrQuadContains(q, x, y)) return true;
  if (padding == 0) return false;
  final limit = padding * padding;
  for (var i = 0; i < 4; i++) {
    final j = (i + 1) % 4;
    final ax = q[2 * i];
    final ay = q[2 * i + 1];
    final bx = q[2 * j];
    final by = q[2 * j + 1];
    final dx = bx - ax;
    final dy = by - ay;
    final length2 = dx * dx + dy * dy;
    var t = 0.0;
    if (length2 > 0) {
      t = ((x - ax) * dx + (y - ay) * dy) / length2;
      if (t < 0) t = 0;
      if (t > 1) t = 1;
    }
    final px = ax + t * dx;
    final py = ay + t * dy;
    final ex = x - px;
    final ey = y - py;
    if (ex * ex + ey * ey <= limit) return true;
  }
  return false;
}

/// Maps one word read on a render of [pxPerPt] pixels per point
/// back to the points of its page, its text folded by the NFC
/// composition ( pure, the tests walk it ).
PageOcrWord ocrWordToPage(OcrWorkerWord w, double pxPerPt) {
  if (!pxPerPt.isFinite || pxPerPt <= 0) {
    throw ArgumentError.value(
        pxPerPt, 'pxPerPt', 'must be finite and strictly positive');
  }
  final scale = 1 / pxPerPt;
  return PageOcrWord(
    nfcCompose(w.text),
    w.x * scale,
    w.y * scale,
    w.w * scale,
    w.h * scale,
    quad: ocrScaleQuad(w.quad, scale, scale),
    lineId: w.lineId,
    lineIndex: w.lineIndex,
    paragraphBreakBefore: w.paragraphBreakBefore,
  );
}

/// One word of the selectable layer of a page: the page word and
/// the box it rides in the pixels of the view ( lot 400 ).
class OcrLayerWord {
  const OcrLayerWord(this.word, this.left, this.top, this.width,
      this.height, this.fontSize,
      {this.quad});

  final PageOcrWord word;

  /// The bounding box of the word, in pixels of the page view.
  final double left;
  final double top;
  final double width;
  final double height;

  /// The size of the invisible glyphs, the height of the
  /// printed line they answer.
  final double fontSize;

  /// The quadrilateral in view pixels, null for an ordinary rectangle.
  final List<double>? quad;

  int get lineId => word.lineId;
  int get lineIndex => word.lineIndex;
  bool? get paragraphBreakBefore => word.paragraphBreakBefore;
}

/// Indices of the layer words in reading order. Complete OCR-space identifiers
/// survive the inverse transform; ordinary pages keep their historical order.
List<int> ocrLayerReadingOrder(List<OcrLayerWord> words) {
  final identified = words.isNotEmpty &&
      words.every((w) => w.lineId >= 0 && w.lineIndex >= 0);
  final order = [for (var i = 0; i < words.length; i++) i];
  if (!identified) return order;
  order.sort((a, b) {
    final line = words[a].lineId.compareTo(words[b].lineId);
    if (line != 0) return line;
    final index = words[a].lineIndex.compareTo(words[b].lineIndex);
    if (index != 0) return index;
    final x = words[a].left.compareTo(words[b].left);
    return x != 0 ? x : words[a].top.compareTo(words[b].top);
  });
  return order;
}

/// The local text frame and the affine axes that map it onto a word quad.
/// Ordinary words keep their historical rectangle and font size.
class OcrLayerFrame {
  const OcrLayerFrame({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.fontSize,
    required this.hasQuad,
    required this.angleRad,
    required this.xAxisX,
    required this.xAxisY,
    required this.yAxisX,
    required this.yAxisY,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final double fontSize;
  final bool hasQuad;
  final double angleRad;
  final double xAxisX;
  final double xAxisY;
  final double yAxisX;
  final double yAxisY;
}

OcrLayerFrame _plainLayerFrame(OcrLayerWord word) => OcrLayerFrame(
      left: word.left,
      top: word.top,
      width: word.width,
      height: word.height,
      fontSize: word.fontSize,
      hasQuad: false,
      angleRad: 0,
      xAxisX: 1,
      xAxisY: 0,
      yAxisX: 0,
      yAxisY: 1,
    );

/// Builds the affine frame from the top-left, top-right and bottom-left
/// corners. The native reprojection is affine, including when the viewer
/// applies different horizontal and vertical scales.
OcrLayerFrame ocrLayerFrame(OcrLayerWord word) {
  final q = word.quad;
  if (q == null || !_finiteQuad(q)) return _plainLayerFrame(word);
  final left = q[0];
  final top = q[1];
  final xx = q[2] - left;
  final xy = q[3] - top;
  final yx = q[6] - left;
  final yy = q[7] - top;
  final width = math.sqrt(xx * xx + xy * xy);
  final height = math.sqrt(yx * yx + yy * yy);
  final angle = ocrQuadAngleRad(q);
  if (!width.isFinite ||
      !height.isFinite ||
      width <= 0 ||
      height <= 0 ||
      angle == null) {
    return _plainLayerFrame(word);
  }
  final xAxisX = xx / width;
  final xAxisY = xy / width;
  final yAxisX = yx / height;
  final yAxisY = yy / height;
  if (!xAxisX.isFinite ||
      !xAxisY.isFinite ||
      !yAxisX.isFinite ||
      !yAxisY.isFinite) {
    return _plainLayerFrame(word);
  }
  return OcrLayerFrame(
    left: left,
    top: top,
    width: width,
    height: height,
    fontSize: height * 0.72,
    hasQuad: true,
    angleRad: angle,
    xAxisX: xAxisX,
    xAxisY: xAxisY,
    yAxisX: yAxisX,
    yAxisY: yAxisY,
  );
}

/// The text each word of the layer carries, separator included (
/// lot 423 ). Every word rides its own transparent `Text`, and the
/// sweep of the reader concatenates the paragraphs it swept
/// WITHOUT any separator: the copy of a page read
/// "L'ensemblesera" and glued the lines into one, the space of
/// the print lived in no character at all. The separator is a
/// character of the span now: a space after every word and after
/// the last word of a line that continues its paragraph. A real
/// paragraph break carries a space BEFORE the newline, so removing
/// that newline at paste never glues two words. The final line keeps
/// its newline. The text is trimmed first, a space the recognition
/// already emitted never doubles. Pure, the tests walk it.
List<String> ocrLayerStrings(List<OcrLayerWord> placed) {
  final out = List<String>.filled(placed.length, '');
  if (placed.isEmpty) return out;
  final identified = placed.every((w) => w.lineId >= 0 && w.lineIndex >= 0);
  final lines = identified
      ? _ocrIdentifiedLayerLines(placed)
      : _ocrGeometricLayerLines(placed);
  for (var lineIndex = 0; lineIndex < lines.length; lineIndex++) {
    final line = lines[lineIndex];
    for (var wordIndex = 0; wordIndex < line.length; wordIndex++) {
      final i = line[wordIndex];
      final text = placed[i].word.text.trim();
      if (text.isEmpty) continue;
      if (wordIndex + 1 < line.length) {
        out[i] = '$text ';
        continue;
      }
      if (lineIndex + 1 == lines.length) {
        out[i] = '$text\n';
        continue;
      }
      out[i] = _ocrParagraphBreakBetweenLayerLines(
              placed, lines[lineIndex], lines[lineIndex + 1])
          ? '$text \n'
          : '$text ';
    }
  }
  return out;
}

/// The OCR-space lines of identified words, in reading order. The inverse
/// deskew never recomputes these identifiers from inclined rectangles.
List<List<int>> _ocrIdentifiedLayerLines(List<OcrLayerWord> placed) {
  final order = ocrLayerReadingOrder(placed);
  final lines = <List<int>>[];
  var currentLine = -1;
  for (final i in order) {
    if (lines.isEmpty || currentLine != placed[i].lineId) {
      lines.add(<int>[]);
      currentLine = placed[i].lineId;
    }
    lines.last.add(i);
  }
  return lines;
}

/// The historical geometric bands of words without complete identifiers.
List<List<int>> _ocrGeometricLayerLines(List<OcrLayerWord> placed) {
  final order = [for (var i = 0; i < placed.length; i++) i]
    ..sort((a, b) {
      final ca = placed[a].top + placed[a].height / 2.0;
      final cb = placed[b].top + placed[b].height / 2.0;
      if (ca != cb) return ca.compareTo(cb);
      return placed[a].left.compareTo(placed[b].left);
    });
  final lines = <List<int>>[];
  for (final i in order) {
    final a = placed[i];
    final ca = a.top + a.height / 2.0;
    if (lines.isNotEmpty) {
      final head = placed[lines.last.first];
      final ref = head.top + head.height / 2.0;
      final tol = (a.height > head.height ? a.height : head.height) / 2.0;
      if ((ca - ref).abs() <= tol) {
        lines.last.add(i);
        continue;
      }
    }
    lines.add([i]);
  }
  for (final line in lines) {
    line.sort((a, b) => placed[a].left.compareTo(placed[b].left));
  }
  return lines;
}

/// The same blank-line rule as the page text, read on view pixels.
bool _ocrParagraphBreakBetweenLayerLines(List<OcrLayerWord> placed,
    List<int> previous, List<int> next) {
  final marked = placed[next.first].paragraphBreakBefore;
  if (marked != null) return marked;
  if (next.any((i) => placed[i].quad != null)) return true;
  var previousBottom = placed[previous.first].top +
      placed[previous.first].height;
  var nextTop = placed[next.first].top;
  var height = (placed[previous.first].height > placed[next.first].height
      ? placed[previous.first].height
      : placed[next.first].height);
  for (final i in previous) {
    final bottom = placed[i].top + placed[i].height;
    if (bottom > previousBottom) previousBottom = bottom;
    if (placed[i].height > height) height = placed[i].height;
  }
  for (final i in next) {
    if (placed[i].top < nextTop) nextTop = placed[i].top;
    if (placed[i].height > height) height = placed[i].height;
  }
  return nextTop - previousBottom > height;
}

/// Places the words of a page in the box of its view: the boxes
/// of the points scale to the pixels of the view, an empty page
/// or an empty box answers nothing ( pure, the tests walk it ).
List<OcrLayerWord> ocrLayerPositions(List<PageOcrWord> words,
    double boxW, double boxH, double pdfW, double pdfH) {
  if (words.isEmpty ||
      !boxW.isFinite ||
      !boxH.isFinite ||
      !pdfW.isFinite ||
      !pdfH.isFinite ||
      pdfW <= 0 ||
      pdfH <= 0 ||
      boxW <= 0 ||
      boxH <= 0) {
    return const [];
  }
  final sx = boxW / pdfW;
  final sy = boxH / pdfH;
  if (!sx.isFinite || !sy.isFinite || sx <= 0 || sy <= 0) {
    return const [];
  }
  final out = <OcrLayerWord>[];
  for (final w in words) {
    final left = w.x * sx;
    final top = w.y * sy;
    final width = w.w * sx;
    final height = w.h * sy;
    final fontSize = height * 0.72;
    if (!left.isFinite ||
        !top.isFinite ||
        !width.isFinite ||
        !height.isFinite ||
        !fontSize.isFinite) {
      continue;
    }
    out.add(OcrLayerWord(w, left, top, width, height, fontSize,
        quad: ocrScaleQuad(w.quad, sx, sy)));
  }
  return out;
}
